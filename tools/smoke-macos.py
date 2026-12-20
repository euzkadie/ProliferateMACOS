#!/usr/bin/env python3
"""Exercise the packaged ARM64 launcher, deck library, and a real Forge game."""
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time
import urllib.parse
import urllib.request


def ports():
    with socket.socket() as a, socket.socket() as b:
        for s in (a, b):
            s.bind(("127.0.0.1", 0))
        return a.getsockname()[1], b.getsockname()[1]


def run(app):
    binary = app / "Contents/MacOS/Proliferate"
    assert binary.is_file(), binary
    assert "arm64" in subprocess.check_output(["/usr/bin/file", str(binary)], text=True)
    with tempfile.TemporaryDirectory(prefix="proliferate-mac-smoke-") as temp:
        scratch = Path(temp)
        port, ws = ports()
        base = f"http://127.0.0.1:{port}"
        env = dict(os.environ, PROLIFERATE_NO_WINDOW="1", PROLIFERATE_QUIET="1",
                   PROLIFERATE_DATA_DIR=str(scratch / "data"), PROLIFERATE_DOCS_DIR=str(scratch / "docs"),
                   PROLIFERATE_PORT=str(port), PROLIFERATE_WS_PORT=str(ws),
                   PROLIFERATE_START_WAIT="120", PATH="/usr/bin:/bin", JAVA_HOME="/not-a-system-jdk")
        with (scratch / "launcher.log").open("wb") as log:
            proc = subprocess.Popen([str(binary)], env=env, cwd=scratch, stdout=log, stderr=log)
            def get(path, body=None):
                req = urllib.request.Request(base + path,
                    data=None if body is None else json.dumps(body).encode(),
                    headers={"Content-Type": "application/json", "Origin": base})
                with urllib.request.urlopen(req, timeout=6) as res:
                    data = res.read()
                    return json.loads(data) if "json" in res.headers["Content-Type"] else data
            try:
                for i in range(120):
                    if proc.poll() is not None:
                        raise RuntimeError("The packaged launcher exited before Forge became ready")
                    try:
                        decks = get("/api/decks")
                        if decks.get("ready"):
                            break
                    except (OSError, ValueError):
                        pass
                    time.sleep(1)
                else:
                    raise RuntimeError("Forge did not become ready within 120s")
                assert b"Proliferate" in get("/app/")
                cards = get("/api/card?" + urllib.parse.urlencode({"name": "Sol Ring"}))
                assert cards.get("found") and cards.get("name") == "Sol Ring", cards
                assert "example-mutant-menace.txt" in decks["mine"], decks["mine"]
                assert len(decks["precons"]) > 20
                game = get("/api/game/start", {
                    "format": "commander", "you": {"name": "Mac smoke", "deck": {"file": "example-mutant-menace.txt"}},
                    "opponents": [{"name": "Forge AI", "deck": {"random": True}}],
                    "seed": 11, "strongAi": False
                })
                assert game.get("ok") and game.get("ws") == f"ws://127.0.0.1:{ws}/", game
                assert len(game["players"]) == 2 and game["players"][1]["ai"], game
                stopped = get("/api/game/stop", {})
                assert stopped.get("ok"), stopped
                assert get("/api/app/quit", {}).get("ok")
                assert proc.wait(timeout=15) == 0
                assert "arm64" in subprocess.check_output(["/usr/bin/file", str(app / "Contents/runtime/Contents/Home/bin/java")], text=True)
                print(f"PASS: packaged Apple Silicon launcher and bundled Java; {len(decks['precons'])} Commander precons, Sol Ring lookup, local game versus Forge AI, clean shutdown.")
            except BaseException:
                for candidate in (scratch / "launcher.log", scratch / "data/logs/server.log"):
                    if candidate.is_file():
                        print(candidate.name + ":", candidate.read_text(errors="replace")[-7000:], file=sys.stderr)
                raise
            finally:
                if proc.poll() is None:
                    proc.terminate()
                    try:
                        proc.wait(timeout=8)
                    except subprocess.TimeoutExpired:
                        proc.kill()
                        proc.wait()


if __name__ == "__main__":
    run(Path(sys.argv[1]).resolve())
