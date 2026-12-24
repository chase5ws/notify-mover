#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
LABEL=io.github.chase5ws.notify-mover
APP="$HOME/Applications/NotifyMover.app"
BIN="$APP/Contents/MacOS/NotifyMover"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/notify-mover.log"
case "${1:-}" in
install)
  DISPLAY_NAME="${2:-auto}"
  mkdir -p "$APP/Contents/MacOS" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
  cp Info.plist "$APP/Contents/Info.plist"
  swiftc -O -swift-version 5 Sources/NotificationMover.swift Sources/main.swift -o "$BIN"
  codesign --force --sign - "$APP"
  rm -f "$PLIST"
  plutil -create xml1 "$PLIST"
  plutil -insert Label -string "$LABEL" "$PLIST"
  plutil -insert ProgramArguments -array "$PLIST"
  plutil -insert ProgramArguments.0 -string "$BIN" "$PLIST"
  plutil -insert ProgramArguments.1 -string --display "$PLIST"
  plutil -insert ProgramArguments.2 -string "$DISPLAY_NAME" "$PLIST"
  plutil -insert RunAtLoad -bool true "$PLIST"
  plutil -insert KeepAlive -bool true "$PLIST"
  plutil -insert StandardOutPath -string "$LOG" "$PLIST"
  plutil -insert StandardErrorPath -string "$LOG" "$PLIST"
  launchctl bootout "gui/$UID/$LABEL" 2>/dev/null || true
  launchctl bootstrap "gui/$UID" "$PLIST"
  echo "Installed. Allow NotifyMover in System Settings > Privacy & Security > Accessibility."
  ;;
uninstall)
  launchctl bootout "gui/$UID/$LABEL" 2>/dev/null || true
  rm -f "$PLIST"
  rm -rf "$APP"
  echo "Removed"
  ;;
status)
  launchctl print "gui/$UID/$LABEL" >/dev/null 2>&1 && echo "running" || echo "not running"
  tail -3 "$LOG" 2>/dev/null || true
  ;;
*) echo "usage: install.sh install [display name|auto|active] | uninstall | status" >&2; exit 64 ;;
esac
