# Meter Reader

Ashby, Wisconsin, November 1991. Pick up Arne’s handheld and walk Route 14 in the order you choose. The campaign covers five shifts and fifty paid house calls across Oak Ward, Mill Flats, and Spur End. The three neighborhoods are connected on foot. When a sheet takes you back to familiar houses, their readings have advanced. The original [prototype design document](docs/Meter%20Reader%20-%20Prototype%20Game%20Design%20Document.md) is included for reference.

The [full-game design](docs/Meter%20Reader%20-%20Game%20Design%20Document.md) expands the prototype into a fifteen-shift career and includes the solution to the 1117 Oak mystery.

## Playing

Start with the depot dispatch. Find each meter by its address and the side listed in the book. File the digits on the face, including leading zeros. Houses use electric odometers, four- or five-dial electric meters, and four-dial gas meters. On a clock meter, read left to right and take the number each hand just passed. Tap a dial for a closer look. If the handheld questions your entry, correct it or enter it again to confirm. Each morning’s sheet has ten addresses. Part the brush, lift a cover, knock, or wipe away snow where needed. Estimate any account you can’t reach. Explore the neighborhood and investigate Arne’s clues during the shift. Filing the tenth paid read or estimate brings up the printout immediately. Choose **Next morning** to take the next sheet. Your utility wagon is marked on the map and opens your field book.

You can read the houses in any order. The handheld suggests a nearby open account on the same street before sending you to the next street. The paper map opens to your neighborhood, with an arrow showing where you stand and which way you face. The **W** marks your utility wagon on its district sheet. In the handheld, **Field notes** keeps observations you’ve made on the job. Arne’s old card for 1117 Oak is yours to follow or leave alone.

| | Keyboard and mouse | Touch |
| --- | --- | --- |
| Walk and look | WASD and mouse | Drag left to walk, drag right to look |
| Interact | E or left click | Context button |
| Field book, paper map, watch | Tab, M, T | Book, Map, Watch |
| Enter reading | Digits, Backspace, Enter | Handheld keypad |
| Lower instrument or pause | Esc | Step back, lower control, or Pause |

The book pays $56.40 each day. Estimates count separately on the printout. Billing returns cost $2 each on the following morning. Take as long as you like between calls. Your watch shows the date and the number of paid entries filed.

The game saves at morning dispatch, after field actions, when you pause, and when the sheet closes. **Continue shift** restores the active sheet, position, readings, and observations. **Settings** includes look sensitivity, inverted look, field of view, head movement and master volume. Local playtest events are recorded in Godot’s user data directory as `field_log.jsonl`.

## Credits

Design and original document by Matthew Koski. The town, utility equipment, dog and wagon were modelled in Blender for this prototype. The editable town is in [art/town](art/town/). The [field-guide cover](assets/textures/route14_cover.png) and [November turf](assets/textures/town_turf.jpg) were generated with ImageGen. The [cover prompt](art/cover/prompt.md) and [turf prompt](art/town/dormant_turf_prompt.md) accompany the art. Sounds for the handheld, boots, gate, dog, map, printer and street ambience were generated with ElevenLabs and bundled for offline playback. Footfalls use separate short takes for paved streets and yards, timed to ground travel. The outdoor loop runs for 12 seconds.

The handheld and printout use Ashby Matrix, an original impact-printer face. Its [editable source](art/type/make_ashby_matrix.py) is included. The depot worktop, form stock, and book cloth were generated with ImageGen. [Interface art prompts](art/interface/)

## Development

Install Git LFS with `git lfs install`, clone the repo, and run `git lfs pull`. Open `project.godot` in Godot 4.7.2 and press **F5** to run. See [AGENTS.md](AGENTS.md) for the asset workflow and project conventions.

To run the same project import, startup, and test checks as CI, use Python 3.11 or newer with Godot on your path.

```sh
GODOT_BIN=godot python3 .github/scripts/build.py check
```

For a temporary playtest, open **Settings** and tap or click the **Field settings** heading five times in quick succession. Pick a weekday and a starting point. **Choose a meter** lists all ten houses on that day's sheet, including their access conditions. The 1117 Oak options let you visit its service drop or start at an available hatch stage.

Reopen **Field tests** from Pause or press **F8** while walking. **End test session** returns to the title, where **Continue shift** loads your regular route. **Hide field tests** also removes the menu until you unlock it again. Test events go to `field_test_log.jsonl` in Godot's user data directory.

## Releases

Each successful commit pushed to `main` gets a signed Android APK for ARM64 and ARMv7, Linux and Windows x86-64 builds, a universal macOS build with an ad-hoc signature, and SHA-256 checksums. Pull requests run the project checks. [Download the latest release](https://github.com/maccam912/meterreader/releases/latest).

Android uses the package ID `dev.maccam912.meterreader` and the signing alias `meterreader`. The release job uses the Actions secrets `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEY_PASSWORD`. CI assigns version `0.1.<code>`, where the code is the workflow run number times 1,000 plus the commit’s position in the push.
