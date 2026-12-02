# Meter Reader

An Android-first 3D mystery prototype built with Godot 4.7.2 and the Compatibility renderer. The main scene contains one empty `Node3D`. Running the project opens a blank window.

## Development

Install Git LFS with `git lfs install`, clone the repo, and run `git lfs pull`. Open `project.godot` in Godot 4.7.2 and press **F5** to run. See [AGENTS.md](AGENTS.md) for the asset workflow and project conventions.

To run the same project import, startup, and test checks as CI, use Python 3.11 or newer with Godot on your path.

```sh
GODOT_BIN=godot python3 .github/scripts/build.py check
```

## Releases

Each successful commit pushed to `main` gets a signed Android APK for ARM64 and ARMv7, Linux and Windows x86-64 builds, a universal macOS build with an ad-hoc signature, and SHA-256 checksums. Pull requests run the project checks. [Download the latest release](https://github.com/maccam912/meterreader/releases/latest).

Android uses the package ID `dev.maccam912.meterreader` and the signing alias `meterreader`. The release job uses the Actions secrets `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEY_PASSWORD`. CI assigns version `0.1.<code>`, where the code is the workflow run number times 1,000 plus the commit’s position in the push.
