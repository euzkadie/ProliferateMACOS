# Proliferate on Apple Silicon

Open **Proliferate.app** in Finder. The launcher and embedded Java runtime are ARM64. On macOS it opens a standalone Chrome/Edge/Chromium window when available, or your default browser otherwise, and serves the game only on the local machine. Java, Maven, and Rosetta are not needed to run the bundle.

Your local data, decks, reports, browser profile and logs live under ~/Library/Application Support/Proliferate. The app bundle is not used as writable storage; moving the bundle does not move your decks. The bundled deck is the upstream public example, not the owner's library. The public build does not enable LAN or online rooms. Card images and optional online services use the same providers as upstream.

This local build is ad-hoc signed and **not notarized**. It has no automatic app updates: the Windows updater does not apply to a macOS bundle. A publicly distributed signed build would require a Developer ID, notarization and distribution of the corresponding GPL source. The repository's LICENSE, NOTICE and third-party notices apply; Original Proliferate by Smiles.

## Build and verify

1. Use an Apple Silicon Mac, the Xcode command line tools, and a Temurin 17 ARM64 JDK. Put its Contents/Home in JAVA_HOME and its bin on PATH.
2. From the project root, run java bridge/Launcher.java setup to build the pinned Forge revision, apply Proliferate's patches, and pack the card database.
3. Run bash tools/package-macos.sh. The app is created in dist/macos-arm64/Proliferate.app. The optional first argument selects a fresh output folder.
4. Run python3 tools/smoke-macos.py dist/macos-arm64/Proliferate.app. The smoke test sets a temporary data directory and independent loopback ports; it never imports or changes your personal decks.
