# Meter Reader

Ashby, Wisconsin, November 1991. Pick up Arne’s handheld, walk the Elm and Oak book, and bring it back to the utility wagon. This short first-person Godot prototype gives you two mornings on the same block. The original [prototype design document](docs/Meter%20Reader%20-%20Prototype%20Game%20Design%20Document.md) is included for reference.

## Playing

Start with the depot dispatch. Find each meter by its address and the side listed in the book. File the four digits you see. On a clock meter, read left to right and take the number each hand just passed. Tap a dial for a closer look. If the handheld questions your entry, correct it or enter it again to confirm. You can estimate any open stop from the book. When all four entries are filed, wander as long as you like and dock at the wagon on Elm.

| | Keyboard and mouse | Touch |
| --- | --- | --- |
| Walk and look | WASD and mouse | Drag left to walk, drag right to look |
| Jog | Shift | Jog button |
| Interact | E or left click | Context button |
| Field book, paper map, watch | Tab, M, T | Book, Map, Watch |
| Enter reading | Digits, Backspace, Enter | Handheld keypad |
| Lower instrument or pause | Esc | Step back, lower control, or Pause |

The book pays $56.40 each day. Estimates count separately on the printout. Billing returns cost $2 each on the following morning. Aim to finish by noon. Finishing early buys free time. The afternoon and discoveries are unscored.

Each morning saves at the depot. **Continue shift** restarts that morning with the previous day’s billing and dog trust. **Settings** includes look sensitivity, inverted look, field of view, head movement and master volume. Local playtest events are recorded in Godot’s user data directory as `field_log.jsonl`.

## Credits

Design and original document by Matthew Koski. The town, utility equipment, dog and wagon were modelled in Blender for this prototype. The editable town is in [art/town](art/town/). The [field-guide cover](assets/textures/route14_cover.png) and [November turf](assets/textures/town_turf.jpg) were generated with ImageGen. The [cover prompt](art/cover/prompt.md) and [turf prompt](art/town/dormant_turf_prompt.md) accompany the art. Sounds for the handheld, boots, gate, dog, map, printer and street ambience were generated with ElevenLabs and bundled for offline playback. The outdoor loop runs for 12 seconds.

## Development

Install Git LFS with `git lfs install`, clone the repo, and run `git lfs pull`. Open `project.godot` in Godot 4.7.2 and press **F5** to run. See [AGENTS.md](AGENTS.md) for the asset workflow and project conventions.

To run the same project import, startup, and test checks as CI, use Python 3.11 or newer with Godot on your path.

```sh
GODOT_BIN=godot python3 .github/scripts/build.py check
```

## Releases

Each successful commit pushed to `main` gets a signed Android APK for ARM64 and ARMv7, Linux and Windows x86-64 builds, a universal macOS build with an ad-hoc signature, and SHA-256 checksums. Pull requests run the project checks. [Download the latest release](https://github.com/maccam912/meterreader/releases/latest).

Android uses the package ID `dev.maccam912.meterreader` and the signing alias `meterreader`. The release job uses the Actions secrets `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEY_PASSWORD`. CI assigns version `0.1.<code>`, where the code is the workflow run number times 1,000 plus the commit’s position in the push.
