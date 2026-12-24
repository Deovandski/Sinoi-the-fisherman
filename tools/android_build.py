#!/usr/bin/env python3
"""Get the Android app ready for a Gradle build (issue #215).

The app is built with Gradle so it can carry the game's own Android plugin
(the phone's share sheet, android/sinoi-share/). This script:

1. builds the plugin (android/sinoi-share/, `gradlew assembleRelease`) and copies
   sinoi-share.aar to game/addons/sinoi_share/bin/, where the export plugin finds it;
2. installs Godot's Android build template into game/android/build/ from the
   export templates (tools/get_godot.py --templates android, checked against
   tools/godot.sha512), as the editor's "Install Android Build Template" does;
3. pins the template's Gradle like the plugin's: the same checked wrapper jar,
   distributionSha256Sum on the Gradle download, and dependency verification
   (android/godot-build/verification-metadata.xml), so every download the
   build makes is checked against a checksum in the repo.

Then export as usual:

    python3 tools/get_godot.py --templates android
    python3 tools/android_build.py
    godot --headless --path game --export-debug "Android" ../build/android/sinoi.apk

Needs Java 17+ and the Android SDK (ANDROID_HOME); see docs/BUILDING.md.

    python3 tools/android_build.py --write-verification
        after a Godot or Gradle upgrade: does a debug export and writes the
        template's checksums afresh (android/godot-build/verification-metadata.xml).
        Read the diff before committing it.
"""
import argparse
import hashlib
import os
import pathlib
import shutil
import subprocess
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLUGIN = ROOT / "android" / "sinoi-share"
AAR_OUT = ROOT / "game" / "addons" / "sinoi_share" / "bin" / "sinoi-share.aar"
TEMPLATE_DIR = ROOT / "game" / "android"
VERIFY = ROOT / "android" / "godot-build" / "verification-metadata.xml"

# Gradle 8.11.1, the version Godot 4.7.2's build template asks for (its
# gradle-wrapper.properties), from https://gradle.org/release-checksums/.
GRADLE_DIST_SHA256 = "f397b287023acdba1e9f6fc5ea72d22dd63669d59ed4a289a29b1a76eee151c6"
GRADLE_WRAPPER_JAR_SHA256 = "2db75c40782f5e8ba1fc278a5574bab070adccb2d21ca5a6e5ed840888448046"


def fail(msg: str) -> None:
    print("android_build: " + msg, file=sys.stderr)
    sys.exit(1)


def sha256(path: pathlib.Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def pinned() -> str:
    """4.7.2-stable, from tools/godot.sha512 (the one place the Godot version is written)."""
    sys.path.insert(0, str(ROOT / "tools"))
    import get_godot  # noqa: E402
    return get_godot.read_sums(ROOT / "tools" / "godot.sha512")[0]


def check_wrapper(project: pathlib.Path) -> None:
    jar = project / "gradle" / "wrapper" / "gradle-wrapper.jar"
    if sha256(jar) != GRADLE_WRAPPER_JAR_SHA256:
        fail(f"{jar.relative_to(ROOT)} isn't Gradle's own wrapper (checksum differs)")
    props = (project / "gradle" / "wrapper" / "gradle-wrapper.properties").read_text()
    if "distributionSha256Sum=" + GRADLE_DIST_SHA256 not in props:
        fail(f"{project.relative_to(ROOT)}'s Gradle download isn't pinned to {GRADLE_DIST_SHA256}")


def build_plugin() -> None:
    check_wrapper(PLUGIN)
    gradlew = PLUGIN / ("gradlew.bat" if os.name == "nt" else "gradlew")
    subprocess.run([str(gradlew), "--no-daemon", "-q", "assembleRelease"], cwd=PLUGIN, check=True)
    aar = PLUGIN / "build" / "outputs" / "aar" / "sinoi-share-release.aar"
    if not aar.exists():
        fail("the plugin built no AAR")
    AAR_OUT.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(aar, AAR_OUT)
    print(f"plugin: {AAR_OUT.relative_to(ROOT)} ({aar.stat().st_size} bytes)")


def install_template(version: str) -> None:
    import get_godot  # noqa: E402  (on the path since pinned())
    source = get_godot.templates_dir(version) / "android_source.zip"
    if not source.exists():
        fail(f"{source} is missing: run python3 tools/get_godot.py --templates android first")
    build = TEMPLATE_DIR / "build"
    if build.exists():
        shutil.rmtree(build)
    build.mkdir(parents=True)
    with zipfile.ZipFile(source) as z:
        z.extractall(build)
    (build / "gradlew").chmod(0o755)
    (build / ".gdignore").write_text("")
    (TEMPLATE_DIR / ".build_version").write_text(version.replace("-", "."))   # as the editor writes it
    # The same checked wrapper and Gradle download as the plugin's.
    wrapper = build / "gradle" / "wrapper"
    shutil.copyfile(PLUGIN / "gradle" / "wrapper" / "gradle-wrapper.jar", wrapper / "gradle-wrapper.jar")
    props = wrapper / "gradle-wrapper.properties"
    text = props.read_text()
    if "gradle-8.11.1-bin.zip" not in text:
        fail("Godot's build template asks for another Gradle: update GRADLE_* here and the plugin's wrapper")
    lines = [line for line in text.splitlines() if not line.startswith("distributionSha256Sum=")]
    lines.append("distributionSha256Sum=" + GRADLE_DIST_SHA256)
    props.write_text("\n".join(lines) + "\n")
    check_wrapper(build)
    if VERIFY.exists():
        shutil.copyfile(VERIFY, build / "gradle" / "verification-metadata.xml")
    print(f"template: Godot {version}'s Android build template in {build.relative_to(ROOT)}, Gradle pinned"
          + ("" if VERIFY.exists() else " (no verification-metadata.xml yet: run --write-verification)"))


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--write-verification", action="store_true",
                    help="write the template build's checksums afresh (after a Godot or Gradle upgrade)")
    ap.add_argument("--no-plugin", action="store_true", help="skip building the plugin (it's already in place)")
    args = ap.parse_args()
    version = pinned()
    if not args.no_plugin:
        build_plugin()
    install_template(version)
    if args.write_verification:
        build = TEMPLATE_DIR / "build"
        (build / "gradle" / "verification-metadata.xml").unlink(missing_ok=True)
        # The tasks and properties Godot's export passes (as its --verbose log shows),
        # debug and release, so the same libraries and plugins resolve as in a real export.
        gradlew = build / ("gradlew.bat" if os.name == "nt" else "gradlew")
        cmd = [str(gradlew), "--no-daemon", "-q", "--write-verification-metadata", "sha256",
               "validateJavaVersion", "assembleStandardDebug", "assembleStandardRelease",
               "-p", str(build), f"-Paddons_directory={ROOT / 'game' / 'addons'}",
               "-Pexport_package_name=com.deovandski.sinoithefisherman", "-Pexport_enabled_abis=armeabi-v7a|arm64-v8a",
               f"-Pplugins_local_binaries={AAR_OUT}", "-Pplugins_remote_binaries=", "-Pplugins_maven_repos=",
               "-Pperform_zipalign=true", "-Pperform_signing=false", "-Pcompress_native_libraries=false"]
        subprocess.run(cmd, cwd=build, check=True)
        VERIFY.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(build / "gradle" / "verification-metadata.xml", VERIFY)
        print(f"wrote {VERIFY.relative_to(ROOT)}: read the diff before committing it")


if __name__ == "__main__":
    main()
