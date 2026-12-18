package com.wizarddeo.sinoishare;

import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import android.util.Log;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.io.File;

/**
 * The phone's own share sheet for Sinoi the Fisherman (issue #215).
 *
 * The game calls it through ShareLink (game/scripts/ui/share_link.gd):
 *
 *   var share = Engine.get_singleton("SinoiShare")
 *   share.shareText("Sinoi the Fisherman", "Try it! https://...")
 *   share.shareImage(OS.get_cache_dir().path_join("photo.png"), "image/png", "My Sabala")
 *
 * It sends nothing itself: it only opens Android's share sheet, and the player
 * picks where it goes (or backs out). A picture is lent to the app they pick
 * through SinoiShareFiles, read-only, and only if it's in the game's cache.
 */
public class SinoiShare extends GodotPlugin {
    private static final String TAG = "SinoiShare";

    public SinoiShare(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "SinoiShare";
    }

    /** Text (and a link in it) to the share sheet. */
    @UsedByGodot
    public void shareText(String title, String text) {
        Intent send = new Intent(Intent.ACTION_SEND);
        send.setType("text/plain");
        send.putExtra(Intent.EXTRA_SUBJECT, title);
        send.putExtra(Intent.EXTRA_TEXT, text);
        open(Intent.createChooser(send, title));
    }

    /** A picture in the game's cache folder (and a line of text) to the share sheet. */
    @UsedByGodot
    public void shareImage(String path, String mime, String text) {
        Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        Uri uri = SinoiShareFiles.uriFor(activity, new File(path));
        if (uri == null) {
            Log.w(TAG, "Not shared: the picture isn't in the game's cache folder.");
            return;
        }
        Intent send = new Intent(Intent.ACTION_SEND);
        send.setType(mime);
        send.putExtra(Intent.EXTRA_STREAM, uri);
        send.putExtra(Intent.EXTRA_TEXT, text);
        send.setClipData(ClipData.newRawUri(null, uri));   // the preview and the grant
        send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        Intent chooser = Intent.createChooser(send, null);
        chooser.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        open(chooser);
    }

    private void open(Intent chooser) {
        Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                activity.startActivity(chooser);
            } catch (RuntimeException e) {
                Log.w(TAG, "The share sheet didn't open", e);
            }
        });
    }
}
