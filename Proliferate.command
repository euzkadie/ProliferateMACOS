#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:$PATH"
if [[ $# -eq 0 && -x "$PWD/dist/macos-arm64/Proliferate.app/Contents/MacOS/Proliferate" ]]; then
    exec /usr/bin/open "$PWD/dist/macos-arm64/Proliferate.app"
fi
project_jdk="$(cat "$PWD/dist/.build-macos/java-home.txt" 2>/dev/null || true)"
for home in "${JAVA_HOME:-}" "$project_jdk" /opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home "$(/usr/libexec/java_home -v 17 -a arm64 2>/dev/null || true)"; do
    [[ -x "$home/bin/javac" ]] || continue
    properties=$("$home/bin/java" -XshowSettings:properties -version 2>&1) || continue
    if grep -Eq 'os.arch = (aarch64|arm64)$' <<<"$properties" && grep -q 'java.specification.version = 17$' <<<"$properties"; then
        export JAVA_HOME="$home"
        export PATH="$home/bin:$PATH"
        if [[ $# -eq 0 ]]; then
            java bridge/Launcher.java setup
            set -- app
        fi
        exec java bridge/Launcher.java "$@"
    fi
done
echo 'Falta JDK 17 para Apple Silicon. Instala con brew install openjdk@17 y vuelve a abrir Proliferate.command.' >&2
exit 1
