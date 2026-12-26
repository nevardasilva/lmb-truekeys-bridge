#!/bin/sh
# Needs: pip install ziglang==0.17.1
set -e
cd "$(dirname "$0")"
python3 -m ziglang cc -target x86_64-windows-gnu -O2 -Wall -Wextra -s -shared -o tk_bridge.dll src/tk_bridge.c
rm -f tk_bridge.lib tk_bridge.pdb
