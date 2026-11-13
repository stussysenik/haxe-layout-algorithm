#!/bin/sh
# status.sh — the board, derived from the ledger and never stored.
cd "$(dirname "$0")" || exit 1
exec haxe -cp tasks --run Board
