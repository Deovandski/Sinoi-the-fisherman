package com.wizarddeo.sinoishare;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;

import java.io.File;
import java.io.FileNotFoundException;
import java.io.IOException;

/**
 * Lends a file from the game's cache folder to the app the player shares it
 * with (issue #215): read-only, by name, and nothing outside that folder.
 * Android needs a content:// address for that; a file path won't do. Written
 * here instead of AndroidX's FileProvider so the plugin needs no library.
 *
 * content://<package>.sinoishare/<file name>
 */
public class SinoiShareFiles extends ContentProvider {

    /** The address for `file`, or null when it isn't directly in the cache folder. */
    static Uri uriFor(Context context, File file) {
        try {
            File cache = context.getCacheDir().getCanonicalFile();
            File f = file.getCanonicalFile();
            if (!cache.equals(f.getParentFile()) || !f.isFile()) {
                return null;
            }
            return new Uri.Builder().scheme("content").authority(context.getPackageName() + ".sinoishare")
                    .appendPath(f.getName()).build();
        } catch (IOException e) {
            return null;
        }
    }

    private File fileFor(Uri uri) throws FileNotFoundException {
        String name = uri.getLastPathSegment();
        Context context = getContext();
        if (context == null || name == null || name.isEmpty() || !name.equals(new File(name).getName()) || name.startsWith(".")) {
            throw new FileNotFoundException("not a shared file");
        }
        File f = new File(context.getCacheDir(), name);
        if (!f.isFile()) {
            throw new FileNotFoundException("gone");
        }
        return f;
    }

    @Override
    public boolean onCreate() {
        return true;
    }

    @Override
    public ParcelFileDescriptor openFile(Uri uri, String mode) throws FileNotFoundException {
        if (!"r".equals(mode)) {
            throw new SecurityException("read only");
        }
        return ParcelFileDescriptor.open(fileFor(uri), ParcelFileDescriptor.MODE_READ_ONLY);
    }

    @Override
    public String getType(Uri uri) {
        String name = uri.getLastPathSegment();
        if (name != null && name.endsWith(".png")) {
            return "image/png";
        }
        return "application/octet-stream";
    }

    /** The name and size, which share targets ask for. */
    @Override
    public Cursor query(Uri uri, String[] projection, String selection, String[] selectionArgs, String sortOrder) {
        File f;
        try {
            f = fileFor(uri);
        } catch (FileNotFoundException e) {
            return null;
        }
        String[] cols = projection != null ? projection : new String[] {OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE};
        MatrixCursor cursor = new MatrixCursor(cols, 1);
        Object[] row = new Object[cols.length];
        for (int i = 0; i < cols.length; i++) {
            if (OpenableColumns.DISPLAY_NAME.equals(cols[i])) {
                row[i] = f.getName();
            } else if (OpenableColumns.SIZE.equals(cols[i])) {
                row[i] = f.length();
            }
        }
        cursor.addRow(row);
        return cursor;
    }

    @Override
    public Uri insert(Uri uri, ContentValues values) {
        throw new UnsupportedOperationException("read only");
    }

    @Override
    public int delete(Uri uri, String selection, String[] selectionArgs) {
        throw new UnsupportedOperationException("read only");
    }

    @Override
    public int update(Uri uri, ContentValues values, String selection, String[] selectionArgs) {
        throw new UnsupportedOperationException("read only");
    }
}
