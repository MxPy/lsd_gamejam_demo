---
name: godot-export
description: Export a release build of the Godot project (Windows, Web for itch.io, etc.) from the command line and sanity-check it. Use when the user wants to build, package, ship or upload the game, or asks whether export is set up.
disable-model-invocation: true
allowed-tools: Bash(bash scripts/godot.sh:*), Bash(bash scripts/godot-check.sh:*)
---

# Export a build

Exports are slow, write large files and are not reversible by editing code, so confirm with the user which preset and output they want before running one.

## Preconditions — check each, report what is missing
1. **Export templates for the exact editor version are installed.** On this machine only `4.5.2.stable` templates were found under `%APPDATA%\Godot\export_templates\`; for 4.7.x the user must install them: Editor → *Manage Export Templates* → Download and Install. Without them every export fails.
2. **A preset exists**: `export_presets.cfg` in the project root (created in the editor: Project → Export → Add…). It may contain secrets (keystore passwords) — keep `export_presets.cfg` committed only if it has none; credentials go in `.godot/export_credentials.cfg` (already ignored).
3. Parse check is green: `bash scripts/godot-check.sh`.
4. The game ran without errors in the last `godot-verify` pass.

## Export
Output goes to `build/` (ignored by git). Use the **console** executable via the wrapper and the exact preset name:
```
mkdir -p build/windows build/web
bash scripts/godot.sh --headless --path . --export-release "Windows Desktop" build/windows/game.exe
bash scripts/godot.sh --headless --path . --export-release "Web" build/web/index.html
```
- `--export-debug` instead of `--export-release` for a debug build; `--export-pack` for a `.pck` only.
- Preset names are case-sensitive and must match `export_presets.cfg` (`name="..."`).
- Close the editor or expect it to hold file locks on `.godot/`; if the first import is missing, run `bash scripts/godot.sh --headless --path . --import` once (editor closed).
- Exit code != 0 or any `ERROR:` line = failed export; show the lines to the user.

## Web / itch.io notes
- The web build must be served over HTTP(S); `index.html` opened from disk does not run.
- Zip the **contents** of `build/web/` (with `index.html` at the zip root) and upload as "HTML5 / playable in browser".
- Prefer the preset with thread support **off** unless the host sends the cross-origin-isolation headers; check the preset's *Thread Support* option.

## After
Run the built game once (Windows: launch the exe) and report whether it starts. Do not upload or publish anything yourself.
