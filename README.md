# Audio Notify Toggle

A small macOS toggle for spoken agent updates. Open **Audio Notify Toggle** to enable them. Click the floating card to turn them off and quit. You can also use the Dock menu or press Q or Command-Q while the app is focused.

The card stays at the top right of the primary display across Spaces. If [Caffeinate](https://github.com/nagy135/caffeinate-gui) is open, the card sits just below it.

## Build and run

Requires macOS 13 or later and Apple Command Line Tools (`xcode-select --install`).

```sh
./scripts/build.sh
open "build/Audio Notify Toggle.app"
```

Drag the locally signed app into Applications to install it.

## Connect an agent

The app holds an empty, user-only file at `~/.cache/audio-notify-toggle-enabled`. It doesn't send audio or need credentials. Give your agent a delivery method and add this rule to its startup instructions.

> At the start of each turn and immediately before sending a spoken update, run `test -f "$HOME/.cache/audio-notify-toggle-enabled"`. Only send while the check succeeds. Leave the file to Audio Notify Toggle.

The toggle applies to processes using the same home directory. A helper watches for file removal and recreates the marker while the card is open. It removes the marker when the app quits or crashes, using the end of a pipe to detect exit. If a power loss stops both processes, launch and quit the app to clear a leftover marker.

Run `python3 scripts/test-marker.py` after building to check creation, duplicate launches, recovery after deletion, and cleanup in a temporary directory.
