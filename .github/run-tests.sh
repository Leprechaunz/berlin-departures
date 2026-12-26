#!/bin/bash
# Runs inside the connectiq-tester image. Its own script only supports strict type checks (-l 3).
set -euo pipefail
device=$1

openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -outform DER -nocrypt -out /tmp/key.der
monkeyc -f monkey.jungle -d "$device" -o /tmp/tests.prg -y /tmp/key.der -t -l 1

export DISPLAY=:1
Xvfb "$DISPLAY" -screen 0 1280x1024x24 &
simulator > /dev/null 2>&1 &
sleep 5

# monkeydo returns 1 even when all tests pass, so the last line decides
timeout 120 monkeydo /tmp/tests.prg "$device" -t | tee /tmp/result.txt || true
tail -1 /tmp/result.txt | grep -q '^PASSED'
