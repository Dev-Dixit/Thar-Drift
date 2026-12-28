# Thar Drift

A one-touch sandboarding and kite-fighting game in the Thar desert. Mira is thrown off dunes, slides over ropes and rooftops, cuts rival kites and shakes off the palace guard, while the day turns to night. Version 1.2.0.

![Golden evening by the fort](docs/images/fort.png)
![Riding the festival ropes](docs/images/rope.png)
![Dusk with five ribbons on the kite](docs/images/dusk.png)

Made with Godot 4.7.2. All art, sound and music is made by code in this repo.

## How to play

| Do this | What happens |
| :- | :- |
| Tap | Jump |
| Hold in the air | Backflip, let go to level out |
| Land on ropes, roofs, walls and awnings | Slide, ride, bounce |
| Land on a downhill | More speed. Flat landings cost some |
| Flip through a bright string | The kite is cut: "Kai po che!" Passing without a flip costs your ribbons |
| Hit a rock with two ribbons | It breaks and costs both. With fewer you fall |
| Chain tricks before the ribbons fade | Higher combo, faster ride, and the kite fills up |
| Tap in the air when the kite glows | Glide |

On a computer use the mouse, Space or the up arrow. Esc pauses and closes screens. **Calm ride** (the lotus) has no score, no guard, no rivals and no end.

From 1,500 m a kite master comes along: cut his string three times in 25 seconds and his kite is yours. Points only count once you have landed.

Six **big moments** change the rules for about half a minute: a run over the rooftops of a blue town, a storm wall that tricks push back, a kite festival, a camel caravan to hop along, a bridge that falls behind you, and a plunge down an old stepwell.

**Journey:** a gust took the golden kite of Mira's grandfather. Follow it past eight places. Every place you reach gives you its postcard, and rides may start there.

**Daily ride:** one track a day, the same for everybody, three tries. Your best try rides along as a ghost. It needs no connection.

**Riders:** Mira cuts strings from further away, Kabir gets a burst for landing on the drum beat, Tara can jump once more in the air, Dadi rides through rocks but flips slowly.

## Install the APK on a phone

1. Copy `release/thar-drift.apk` to an Android phone (arm64, so any phone from the last years).
2. Open it in the Files app and allow installing from this source when asked.
3. Newer versions install over older ones and keep your progress, because the signing key stays the same.

With a cable and USB debugging:

```bash
adb install -r release/thar-drift.apk
```

## Set up a machine (Ubuntu 24.04)

```bash
bash tools/setup.sh
```

```bash
godot --headless --path . --import
```

The setup installs Godot, the export templates, a virtual screen and the Android signing tools. To make the audio again you also need `ffmpeg` and Python with `numpy`. The web check needs Chrome or Chromium and installs the Python package `playwright` by itself.

## Test

```bash
bash tools/verify.sh
```

Runs all 19 checks in about 6 minutes and ends with `VERIFY: ALL PASS`. Names run only some of them: `bash tools/verify.sh bot terrain`.

```bash
bash tools/shots.sh
```

Saves the review pictures to `shots/`.

```bash
timeout 300 godot --headless --path . -s tests/fun_report.gd
```

Measures how exciting a ride is: empty road, gaps, launches, variety and how far different players get.

## Tune

Every number that shapes the feel is in `content/tuning.json`, with its allowed range. Dune shapes are in `content/pieces.json`, colours in `palettes.json`, goals, riders and kites in their own files.

Try values live on a real phone: tap the top-left corner five times quickly, or add `?debug=1` to the web address. The panel has sliders, seed, region, time of day, weather, frame rate and draw calls. **Copy values** puts a complete `tuning.json` on the clipboard. Run `verify.sh` after changing it, the bot tells you if the game got unfair.

Audio is baked by `python3 tools/make_audio.py` (sand, cloth and voices in `tools/grains.py`, see `docs/AUDIO_SOURCES.md`). `bash tools/listen.sh mix out.wav` records what the game really plays, and `tools/check_repeat.py` looks for loops. Icons and splash are made by `python3 tools/make_images.py`.

## Export

```bash
bash tools/export.sh
```

Writes `release/thar-drift.apk` and `release/web/`. Add `android` or `web` to export one of them.

## Host the web build

Copy `release/web/` to any static host. No special headers are needed, because the build is single-threaded. Example for nginx:

```nginx
server {
    listen 80;
    server_name example.com;
    root /var/www/thar-drift;
    index index.html;

    include /etc/nginx/mime.types;
    types { application/wasm wasm; }

    gzip on;
    gzip_comp_level 6;
    gzip_min_length 1024;
    gzip_types application/wasm application/javascript text/javascript application/octet-stream;

    location / {
        add_header Cache-Control "no-cache";
        try_files $uri $uri/ =404;
    }
}
```

With gzip a first visit loads about 14 MB. Serve it over https, browsers limit some features otherwise.

## Still needed for the Play Store

- Your own release key, kept secret. `tools/debug.keystore` is public and only for testing.
- An app bundle (AAB). This needs Godot's Gradle build and the full Android SDK.
- A higher `version/code` in `export_presets.cfg` for every upload, and the target API level Google asks for at that time.
- A package name you own instead of `org.thardrift.game`. It can never change after the first upload.
- A store listing: descriptions, screenshots, a 1024 x 500 picture, content rating and the data safety form. The game collects nothing and never goes online.

## Where things are

`sim/` is the game without any drawing, `render/` draws it, `ui/` holds the screens, `audio/` the sound, `content/` the numbers, `bot/` and `tests/` the checks. `GAME_SPEC.md` says what the game should be, `docs/DECISIONS.md` why it is built this way, `docs/REVIEW.md` how the look was checked and `docs/FUN_REVIEW.md` what every new moment asks of the player.

Fonts: Yatra One and Mukta, SIL Open Font License, see `ui/fonts/`.
