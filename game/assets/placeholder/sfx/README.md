# Sound effects: where each one came from

Every sound effect in the game was **made in code by Claude (AI), directed by Deovandski Skibinski Junior**. None is a recording, a sample, or a download from a sound library, and no other AI tool or author is involved. (The music is something else: Deovandski's own tracks, made with Suno, in `game/assets/music/`.)

- **How that was checked** (2026-12-31): running `tools/sound_gen.py` again gives all 29 files below, the same to the last sample, and the git history shows no sound effect in this repository that came from anywhere else.
- **Licence:** © Deovandski Skibinski Junior. The sounds are [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) and the scripts that make them are MIT, as the repository's [LICENSE](../../../../LICENSE) says.
- **They're placeholders:** a final sound with the same name in `game/assets/sfx/` takes over. Add where that one came from, its author and its licence here.
- **Shared through Vraki Atlas** (Deovandski, 2026-12-31: "bring over the fx it generates to atlas too so other places uses it"). The game keeps playing its own copies.
- **Loudness:** each file peaks at about 70% of full scale. The game then plays them at 15% (`Sound.SFX_LEVEL`), so expect to turn them down elsewhere too.

## Files in this folder

Made by [`tools/sound_gen.py`](../../../../tools/sound_gen.py), 32 kHz mono Ogg Vorbis. It runs on its own, needing only Python with numpy, and ffmpeg:

```
python3 tools/sound_gen.py --list               # the names
python3 tools/sound_gen.py --out DIR            # all of them, into another folder
python3 tools/sound_gen.py coin bite --out DIR  # only these
```

| Sound | Seconds | What it is | Made for | Added |
| --- | --- | --- | --- | --- |
| `ui_tap` | 0.05 | A button's tap | Menus (#74) | 2026-12-02 |
| `ui_back` | 0.07 | A tap that falls, for going back (nothing plays it yet) | Menus (#74) | 2026-12-02 |
| `coin` | 0.28 | One coin, two notes | Money (#74) | 2026-12-02 |
| `coins` | 0.70 | A heap of coins | A sale (#74) | 2026-12-02 |
| `cast` | 0.50 | A whoosh, then the lure's plop | Casting (#74) | 2026-12-02 |
| `bite` | 0.25 | A quick double blip under water | A fish bites (#74) | 2026-12-02 |
| `splash` | 0.45 | Water thrown up | A fish out of the water (#74) | 2026-12-02 |
| `throw_back` | 0.60 | A drop, then a small splash | Letting a fish go (#74) | 2026-12-02 |
| `reel` | 0.50 | A reel's clicks | The intro (#74) | 2026-12-02 |
| `creak` | 0.30 | A tight line, creaking | The line strains (#1210) | 2027-01-02 |
| `snap` | 0.25 | A line that snaps | The endings (#74) | 2026-12-02 |
| `fanfare` | 0.80 | Four rising notes | A catch, a success (#74) | 2026-12-02 |
| `escape` | 0.60 | Three falling notes | It got away (#74) | 2026-12-02 |
| `pack` | 0.12 | A soft thud | Into the backpack (#74) | 2026-12-02 |
| `shock` | 0.30 | An electric buzz | A Fihi bites (#74) | 2026-12-02 |
| `energy_out` | 0.60 | Three low beeps | Out of energy (#74) | 2026-12-02 |
| `sleep` | 1.60 | A short lullaby | Going to bed (#74) | 2026-12-02 |
| `travel` | 1.00 | Two bells | Leaving and arriving (#74) | 2026-12-02 |
| `snore` | 1.30 | A snore, in and out | The intro, bedtime (#74) | 2026-12-02 |
| `yawn` | 0.70 | A yawn | The intro (#74) | 2026-12-02 |
| `rumble` | 1.10 | A White Roundie's purr | White Roundies (#161) | 2026-12-03 |
| `spit` | 0.35 | "Ptoo", and the tick of a Steen stick landing | Bedtime (#171) | 2026-12-03 |
| `scratch` | 0.70 | A record scratch | Trouble on the road (#255) | 2026-12-04 |
| `prayer_tide` | 3.33 | One bar of a slow beat with surf, 72 beats a minute; loops | The Safe Fishing Prayer (#1063) | 2026-12-23 |
| `prayer_nets` | 2.86 | One bar of a hauling beat, 84 beats a minute; loops | The Safe Fishing Prayer (#1063) | 2026-12-23 |
| `prayer_dance` | 2.50 | One bar of a quick beat, 96 beats a minute; loops | The Safe Fishing Prayer (#1063) | 2026-12-23 |
| `village_low` | 0.45 | The village's low drums, several together | The Safe Fishing Prayer (#1063) | 2026-12-23 |
| `village_high` | 0.33 | The village's high drums | The Safe Fishing Prayer (#1063) | 2026-12-23 |
| `drum_low` | 0.30 | Sinoi's low drum | The Safe Fishing Prayer (#1063) | 2026-12-23 |
| `drum_high` | 0.22 | Sinoi's high drum | The Safe Fishing Prayer (#1063) | 2026-12-23 |

The three grooves are written in `game/data/prayer_beats.json`, which the script reads. Away from this repository, give it that file with `--beats`.

## Sounds with no file

The fight box makes these as the game starts, in [`game/scripts/fight/blip.gd`](../../../scripts/fight/blip.gd) (22 kHz mono). To have them as `.wav` files, with Godot 4.7:

```
godot --headless --path game --import     # once, after cloning
godot --headless --path game -s res://tests/export_blips.gd -- DIR
```

| Sound | Seconds | What it is | Made for | Added |
| --- | --- | --- | --- | --- |
| `tick` | 0.04 | A metronome's high tick | The mini-games | 2026-11-21 |
| `tock` | 0.06 | Its lower tock | The mini-games | 2026-11-21 |
| `hit` | 0.05 | A bright blip | A good tap | 2026-11-21 |
| `miss` | 0.12 | A low buzz | A missed tap | 2026-11-21 |
| `catch` | 0.25 | A soft, longer note | A fight won | 2026-11-21 |
| `sizzle1` | 0.22 | A light sizzle | Grill the Fish (#602) | 2026-12-12 |
| `sizzle2` | 0.28 | A stronger sizzle | Grill the Fish (#602) | 2026-12-12 |
| `sizzle3` | 0.34 | The strongest sizzle | Grill the Fish (#602) | 2026-12-12 |
| `steam` | 0.60 | A hiss of steam | Grill the Fish (#602) | 2026-12-12 |
| `surf` | 0.90 | A wave on rocks | Fog Navigation (#768) | 2026-12-17 |

`game/tests/test_sounds.gd` (CI) fails when a sound is missing from this list, or listed but gone.
