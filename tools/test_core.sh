#!/bin/sh
# Builds the game core with the Mac's Swift compiler and runs the headless tests.
set -e
cd "$(dirname "$0")/.."
out="${TMPDIR:-/tmp}/buildabot-core-tests"
swiftc -O -o "$out" BuildABot/Core/*.swift Tests/main.swift
"$out" BuildABot/Resources/game-data.json
