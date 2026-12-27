#!/bin/zsh
set -eu
exec python3 -IB "${0:A:h}/update_superbmod.py"
