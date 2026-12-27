# Shahrah: Open Road

An open-world 3D driving game that runs in the browser. Shahrah means highway in Urdu.

![Racing in Lahore at sunset](docs/lahore.jpg)

| | |
|---|---|
| ![Hunza Valley](docs/hunza.jpg) | ![Tokyo in the rain](docs/tokyo.jpg) |
| ![Dubai at night](docs/dubai.jpg) | ![Paris](docs/paris.jpg) |

## What is in it

- **10 maps built from real street data**: Lahore, Karachi, Islamabad, Faisalabad, Hunza Valley, Dubai, London, Paris, New York and Tokyo. Streets, street names, building outlines, rivers and parks are in their real places. Islamabad and Hunza use real terrain heights.
- **24 real cars**, from the Suzuki Carry and Corolla to the Skyline R34, F40 and Jesko. Buy them, paint them and tune the engine in three stages.
- **Events**: sprints, circuits, time trials, drift runs, police escapes and chai deliveries, about ten on every map.
- **Open driving**: traffic with rickshaws and truck-art lorries in Pakistan, speed cameras, and a police chase if you hit too much traffic.
- **Day, night, rain and fog**, street lamps, headlights, wet roads, tyre smoke, skid marks and sparks.
- **Recorded engine sounds** and a small radio.
- Keyboard, gamepad and touch controls.

## Run it

The game needs a small web server, because browsers do not load game files straight from a folder.

On Windows, double-click `play.bat` (it needs Python). On any system:

```
python -m http.server 8000
```

Then open http://localhost:8000.

It also works on GitHub Pages: Settings, Pages, deploy from the `main` branch. Nothing has to be built.

## Controls

| Key | Action |
|---|---|
| W A S D or arrows | Drive |
| Space | Handbrake |
| Shift | Nitro |
| C | Camera |
| Q | Look back |
| R | Back on the road |
| E or Enter | Start the event you are parked at |
| H, N | Horn, next radio station |
| L, K | Time of day, weather |
| Esc or P | Pause |

If the game runs slowly, set Graphics to Low in Settings.

## Code

| Path | Contents |
|---|---|
| `src/main.js` | Game loop, input, cameras, garage, police |
| `src/car.js` | Car physics and car models |
| `src/world.js`, `src/landmarks.js` | Roads, buildings, ground, trees, landmarks |
| `src/traffic.js`, `src/route.js` | Traffic, rival drivers, route finding |
| `src/events.js` | Races, checkpoints, medals |
| `src/env.js`, `src/fx.js`, `src/audio.js` | Sky, light, weather, effects, sound |
| `tools/` | Scripts that made the maps, cars and textures |

## Credits and licences

The car models, map data and one engine recording need credit when you share this game. See [CREDITS.md](CREDITS.md).
