set -eu
label=io.github.quotaboard.hotkey
app="$HOME/Applications/Quota Board.app"
job="$HOME/Library/LaunchAgents/$label.plist"
folder="$HOME/Library/Application Support/Quota Board"
helper="$folder/hotkey"
domain="gui/$(id -u)"

case "$1" in
    install)
        if [[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist" 2>/dev/null || true)" != io.github.quotaboard.app ]]; then
            echo "Run make install first."
            exit 1
        fi
        if [[ -e "$job" || -e "$helper" ]]; then
            echo "Shortcut already installed. Use make unhotkey first to replace it."
            exit 1
        fi
        mkdir -p "$folder" "$HOME/Library/LaunchAgents"
        xcrun swiftc -swift-version 6 -O Sources/Shortcut.swift -o "$helper"
        codesign --force --sign - --identifier "$label" "$helper"
        plutil -create xml1 "$job"
        plutil -insert Label -string "$label" "$job"
        plutil -insert ProgramArguments -array "$job"
        plutil -insert ProgramArguments.0 -string "$helper" "$job"
        plutil -insert LimitLoadToSessionType -string Aqua "$job"
        plutil -insert RunAtLoad -bool YES "$job"
        plutil -lint "$job"
        launchctl bootstrap "$domain" "$job"
        sleep 1
        if ! launchctl print "$domain/$label" | grep -q 'state = running'; then
            echo "Could not start shortcut. Check Control-Option-Q conflicts, then use make unhotkey."
            exit 1
        fi
        echo "Control-Option-Q toggles Quota Board."
        ;;
    remove)
        if launchctl print "$domain/$label" >/dev/null 2>&1; then
            launchctl bootout "$domain/$label"
        fi
        rm -f "$job" "$helper"
        ;;
    *)
        echo "Use make hotkey or make unhotkey."
        exit 1
        ;;
esac
