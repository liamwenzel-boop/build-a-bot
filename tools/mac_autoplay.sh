#!/bin/sh
# Relaunches the Mac preview and autoplays one mission: tools/mac_autoplay.sh dock pass|fail
pkill -f BuildABotPreview.app; sleep 0.5
open -n "${TMPDIR:-/tmp}/BuildABotPreview.app" --args -resetProgress -unlockAll -autoplay "$1:$2"
sleep "${3:-10}"
