# Working on Meter Reader

Meter Reader is an Android-first 3D mystery prototype in Godot 4.7.2. Keep changes scoped to the feature the owner asks for. The first commit is a blank starting point.

## Asset production

- **Downloaded assets.** You may download third-party assets only if their creators have released them under CC0. Credit the creator of each downloaded asset in the project credits.
- **Sound.** Generate sound effects, ambience, and voice with ElevenLabs during development. Read `ELEVENLABS_API_KEY` from the local environment and bundle finished clips in `assets/audio/` for offline playback. For loops, specify the intended duration and audition the join in-game.
- **Textures.** Use ImageGen for texture artwork. Keep the generation prompt with the source art. For tileable materials, request even lighting and check the repeat at the scale the player will see. Put runtime textures in `assets/textures/`.
- **Models.** Author 3D models in Blender. Keep editable `.blend` files in `art/` and export game-ready `.glb` files to `assets/models/`. Godot skips the source art folder so CI can build from the committed exports.
- Git LFS tracks the binary source and runtime formats in `.gitattributes`. Commit Godot import settings and resource UID files alongside their assets. Keep service credentials in the local environment.

## Running and shipping

- Keep the Godot Compatibility renderer working on Android. When adding input, make the primary interaction usable on a touchscreen. Check changes to controls or rendering on an Android device or emulator.
- Until Meter Reader is published on Google Play, save formats may change freely. Skip migrations and compatibility work for older prototype saves. New games and saves made by the current build should work.
- Run the project checks documented in `README.md` before pushing. The workflow signs Android builds and publishes releases for Android, Linux, Windows, and macOS.
