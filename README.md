# Chakkar

An open-world crime story for Windows, made with Godot 4.8 and C++.

You start with nothing: your father has died, the brick kiln owns his debt, and now it owns you. Twenty missions lead from Chakwal through Lahore, Faisalabad, Islamabad and Karachi to Dubai, London, Paris, New York and Tokyo, and back up to Hunza.

- One connected map. Six Pakistani places joined by highways, five foreign cities as islands joined by sea bridges.
- 39 cars, bikes, rickshaws, trucks and buses with their own physics and engine sounds.
- Spoken scenes in Urdu, English, French, Arabic and Japanese, with subtitles.
- Day and night, rain, fog, snow, dust and storms, different in every place.
- Shops, clothes, cars, homes, food, clinics, side jobs, police who have to drive to you.

## Play

Unzip the whole folder and start `Chakkar.exe`. Windows may say it does not know the publisher: choose "More info", then "Run anyway".

| Key | |
|---|---|
| W A S D | Walk, drive |
| Mouse, left, right | Look, hit or shoot, aim |
| Shift, Space, Ctrl | Run, jump or handbrake, roll |
| F, E | Get in or out, use or talk |
| R, mouse wheel | Reload, change weapon |
| Q | Eat, drink or use first aid |
| Tab, M | Phone, map |
| Enter, Esc | Skip a scene, pause |

If it runs slowly, pick **Low** under Settings. If it does not start, use `Chakkar (other graphics mode).bat`. Settings and saves are in `%APPDATA%\Chakkar`.

## Build

You need Godot 4.8 with its export templates, Python, SCons, MinGW-w64 and a `godot-cpp` checkout.

    GODOT_CPP=/path/to/godot-cpp native/build.sh
    godot --headless --import
    mkdir -p build/win
    godot --headless --export-release Windows build/win/Chakkar.exe

`src/` holds the game (GDScript), `native/` the C++ world builder, `story/story.txt` the script, `tests/` the checks. Run one with `godot --headless --fixed-fps 60 -- test=res://tests/life.gd`.

## Licences

See [CREDITS.md](CREDITS.md). The models, sounds, maps and voices keep their own licences. Some voices are for non-commercial use only, so the game cannot be sold with them.
