#!/usr/bin/env python3
"""The landing page's music (issue #230): one of the game's night tracks, made small for the web.

    python3 tools/site_music.py            # needs ffmpeg
    python3 tools/site_music.py --check    # fails if the page's file is missing

The track is Deovandski's (made with Suno; game/assets/music/, listed in
game/data/music.json), so the game's file stays the one source: this writes
a 64 kbps AAC copy to site/audio/<track>.m4a, which every browser plays
(iPhones included), at about a third of the game file's size. The page
(site/index.html, data-site-music) plays it at 30% volume. Run it again if
the track changes; change TRACK to pick another night track.
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TRACK = "sincera"          # a night track ("night" in game/data/music.json)
SRC = ROOT / "game" / "assets" / "music" / f"{TRACK}.ogg"
OUT = ROOT / "site" / "audio" / f"{TRACK}.m4a"


def main() -> None:
    tracks = json.loads((ROOT / "game" / "data" / "music.json").read_text(encoding="utf-8"))["tracks"]
    if "night" not in tracks.get(TRACK, {}).get("vibes", []):
        sys.exit(f"site_music: {TRACK} isn't a night track in game/data/music.json")
    page = (ROOT / "site" / "index.html").read_text(encoding="utf-8")
    if f"audio/{TRACK}.m4a" not in page:
        sys.exit(f"site_music: site/index.html doesn't play audio/{TRACK}.m4a")
    if "--check" in sys.argv[1:]:
        if not OUT.exists():
            sys.exit(f"site_music: {OUT.relative_to(ROOT)} is missing: run python3 tools/site_music.py")
        print(f"site music: {OUT.relative_to(ROOT)} is there")
        return
    OUT.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(SRC), "-vn", "-map_metadata", "-1",
                    "-c:a", "aac", "-b:a", "64k", "-ar", "44100", "-movflags", "+faststart", str(OUT)], check=True)
    print(f"wrote {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB) from {SRC.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
