#!/bin/sh
# Launch from a file manager or from another directory.
set -eu
cd -- "$(dirname -- "$0")"
if [ ! -x ./afterglow ]; then
    make
fi
exec ./afterglow "$@"
