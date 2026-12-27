<p align="center"><img src="docs/logo.png" alt="Chakkar" width="640"></p>

<p align="center">An open-world 3D driving and street-life game that runs in the browser, alone or with friends.<br><i>Chakkar</i> is Urdu for a lap, a spin, and a drive with nowhere to be.</p>

![Sunset in Lahore](docs/lahore.jpg)

| | |
|---|---|
| ![Police helicopter over a wet Lahore street](docs/lahore-rain.jpg) | ![Tokyo in the rain](docs/tokyo.jpg) |
| ![Hunza in winter](docs/hunza-winter.jpg) | ![Cholistan rally](docs/cholistan.jpg) |

## Play

Turn on GitHub Pages (Settings, Pages, deploy from the `main` branch, root folder) and open the address it shows. Nothing has to be built.

On your own computer the game needs a small web server, because browsers do not load game files straight from a folder. On Windows, double-click `play.bat` (it needs Python). On any system:

```
python -m http.server 8000
```

Then open http://localhost:8000.

## What is in it

- **One connected Pakistan.** Chakwal, Lahore, Islamabad, Faisalabad, Karachi and Hunza are joined by roads: follow a green sign out of one city, drive a shortened motorway or mountain road, and arrive in the next after a short loading screen. Buses run between them too.
- **27 maps.** Eleven cities and valleys built from real street data: Chakwal, Lahore, Karachi, Islamabad, Faisalabad, Hunza, Dubai, London, Paris, New York and Tokyo. Eight of them come back in another season: Hunza in snow, Basant kites over Lahore, Karachi in the monsoon, autumn in Islamabad and Paris, snow in New York, cherry blossom in Tokyo, fog in London. Three were made for driving: the Cholistan desert rally with Derawar Fort, Ravi Raceway and the stunt yard. The rest are the highways between the cities.
- **On foot.** Walk, run, jump, dodge, block and fight. Talk to people, or pick a fight and see who fights back. Cricket bat, knife, pistol, submachine gun, shotgun and rifle. Take any car, bike, rickshaw, truck or bus you see.
- **Characters and clothes.** 44 characters to buy and wear, with dyes, patterns, hats and glasses, changed at a tailor you walk into.
- **Shops inside the world.** Buy cars at showrooms, clothes at tailors, food at dhabas, tuning at workshops. Pay for it with taxi fares, food deliveries, cargo between cities, bounties, races, missions, or a shop of your own. The phone (Tab) has work, bank, garage, buses, map and radio.
- **Food, shops and trouble.** Eat and drink to heal. Clothes, arms, food and general stores, hospitals, cash machines, a workshop that buys stolen cars, and gang hideouts to clear.
- **Police.** A crime needs a witness who phones it in, or an officer who sees it. Cars are sent one at a time from outside the neighbourhood, and officers get out to arrest you. At five stars there are road blocks and a helicopter. Get out of sight or repaint at a workshop to lose them.
- **A story in 61 missions** over six acts, with film scenes before the missions, Urdu speech for every line, an ending you choose, and 20 side missions: chases, tails, robberies, bodyguard work, boss fights and more. Also taxi work, golden cups to find, stunt ramps, daily challenges, driver levels, and a skill chain that pays for near misses, drifts, jumps and smashed street furniture.
- **Races**: sprints, circuits, time trials, drift runs, police escapes and chai deliveries.
- **Friends.** Make a private room and share the code, or join the open street of a map. You see each other's cars and people, talk, crash and race together.
- **10 motorbikes** with riders, from a Honda CD70 and CG125 to a Ninja ZX-6R.
- **24 real cars** to buy, paint and tune, with bodywork that dents and parts that break off.
- **Recorded sound.** Every car and bike has its own engine recording or its own mix of them, plus tyres, crashes, weapons, voices, horns, sirens and streets.
- **Picture**: moving clouds and a real sun path, soft shadows, ambient occlusion, reflections on wet roads and water, sun shafts, bloom, motion blur, colour grading, normal and roughness maps, rooms behind windows, light through leaves, rain, snow, falling leaves, dust and lightning.

## Controls

| Key | Action |
|---|---|
| W A S D or arrows | Drive or walk |
| Space | Handbrake, or jump on foot |
| Shift | Nitro, or run on foot |
| F | Get out, get in, take the nearest car |
| E or Enter | Say yes: start a race or a job, join a friend's race |
| T, X | Taxi sign, give up the job |
| V, R | Bring my own car, back on the road (R reloads on foot) |
| Left click, right click | Punch or shoot, block or aim |
| C, G on foot | Dodge, eat or drink |
| 1 to 7, wheel | Choose a weapon |
| C, Q | Camera, look back |
| Tab | Phone: work, bank, garage, bus, map, radio, camera |
| M | Big map: click to set a route |
| Y | Talk to friends |
| H, N | Horn, next radio station |
| L, K | Time of day, weather |
| Esc or P | Pause |

A gamepad and touch buttons work too. If the game runs slowly, set Graphics to Low in Settings. The game also lowers its own resolution to stay smooth.

## Playing together

Browsers connect to each other directly with WebRTC, so there is no game server to pay for. This also means that players in one room can see each other's internet address. Traffic, police and people on the street are separate for every player; cars, drivers on foot, chat and races are shared.

## Code

| Path | Contents |
|---|---|
| `src/main.js` | Game loop, input, cameras, garage |
| `src/car.js`, `src/traffic.js`, `src/route.js` | Car physics and bodywork, traffic, rival and police drivers, route finding |
| `src/world.js`, `src/landmarks.js`, `src/gen.js` | Roads, buildings, ground, trees, seasons, landmarks, made-up maps |
| `src/play.js`, `src/jobs.js`, `src/street.js`, `src/people.js` | Walking, police, skills, story, breakable street objects, crowds |
| `src/combat.js`, `src/law.js`, `src/town.js` | Fights, weapons and food; crimes, witnesses and police; shops, hideouts and talking |
| `src/story.js`, `src/wear.js`, `src/props.js` | The missions and their words, clothes, things people hold and wear |
| `src/events.js` | Races, checkpoints, medals |
| `src/net.js` | Friends: rooms, name tags, chat, shared races |
| `src/sky.js`, `src/env.js`, `src/post.js`, `src/fx.js` | Sky, light, weather, picture effects, particles |
| `src/audio.js` | Engines and every other sound |
| `tools/` | Scripts that made the maps, cars, people and textures |

## Credits and licences

The car models, motorbike models, map data and some of the engine recordings need credit when you share this game. See [CREDITS.md](CREDITS.md).
