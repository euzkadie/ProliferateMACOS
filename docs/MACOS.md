# Build Proliferate for Apple Silicon

**Original Proliferate by Smiles.** Unofficial macOS port of
[Proliferate 0.2.3](https://github.com/cmiles7888/Proliferate), modified December 20, 2026.

## Build

You need an Apple Silicon Mac, the Xcode Command Line Tools, Git, and a
[Temurin JDK 17 for macOS aarch64](https://adoptium.net/temurin/releases/?version=17&os=mac&arch=aarch64).
Install the Xcode tools with `xcode-select --install` if you do not have them. The JDK is for
**building** only. Setup downloads Maven and builds the pinned Forge revision with Proliferate's patches,
so allow a few minutes on the first run and keep an internet connection.

```bash
git clone --branch macos-arm64 --single-branch https://github.com/euzkadie/ProliferateMACOS.git
cd ProliferateMACOS
export JAVA_HOME="$(/usr/libexec/java_home -v 17 -a arm64)"
export PATH="$JAVA_HOME/bin:$PATH"
java -version
java bridge/Launcher.java setup
bash tools/package-macos.sh
open dist/macos-arm64/Proliferate.app
```

If you unpacked the JDK rather than installing it, point `JAVA_HOME` to its `Contents/Home`
directory instead. To rebuild without replacing the previous app, pass a fresh directory to
`bash tools/package-macos.sh dist/macos-arm64-test`.

## Run and verify

Double-click `Proliferate.app` in Finder. The bundle includes ARM64 Java and Forge, so there is
no need for a separate Java installation or Rosetta when playing. The app opens a Chrome, Edge
or Chromium app window if available, or opens the default browser. The game server listens
locally; this preview is for solo play against Forge's AI. It does not use the Windows auto-updater.
Card images and optional deck insights may use upstream online providers.

Decks, reports and logs are kept under `~/Library/Application Support/Proliferate`. Moving or
rebuilding the app does not move your decks. The only bundled example deck is the upstream
public sample. The app is ad-hoc signed for local builds and is **not notarized**.

To check a build without touching your everyday profile, use Python 3:

```bash
python3 tools/smoke-macos.py dist/macos-arm64/Proliferate.app
codesign --verify --deep --strict dist/macos-arm64/Proliferate.app
```

The smoke test uses an isolated data directory and loopback ports. It checks startup,
card lookup, precons and starting a local game. The first build was tested on an M4 Pro
with macOS 27.2.1; Intel and older macOS versions have not been tested.

## Import a TOLARIA deck

In TOLARIA STOCKADE, choose **Export CSV** on a saved deck. In Proliferate, go to
**Deck Library → Import list → Open deck file…** and select that CSV. Review the
deck in **Open in Deck Lab** or choose **Save to library** to keep it as a normal
Proliferate deck. The import reads the file locally and preserves card quantities,
commander(s), and sideboard. Use one deck per CSV.

## Credits and source

- Original Proliferate: **Smiles**. Original Forge-to-web bridge: **Tyler Domingue**.
- Rules engine and opponents: [Forge and its contributors](https://github.com/Card-Forge/forge),
  pinned in [`engine/FORGE_COMMIT`](../engine/FORGE_COMMIT).
- License and attribution: [GPL-3.0-or-later](../LICENSE), [NOTICE](../NOTICE.md), and
  [third-party notices](../tools/release/THIRD-PARTY-NOTICES.txt).

This is unofficial fan content and is not endorsed by Wizards of the Coast.
