#!/bin/bash
# Runs while the image is being built. Fails the build if an extension is
# missing or is not the expected version.
# Usage: check-extensions.sh <pgvector> <vchord> <postgis>
set -euo pipefail

EXT_DIR="$(pg_config --sharedir)/extension"

check_extension() {
    local ext=$1 expected=$2 found
    local control="${EXT_DIR}/${ext}.control"

    if [[ ! -f "$control" ]]; then
        echo "❌ Extension ${ext} is not in the image"
        exit 1
    fi

    found=$(sed -n "s/^default_version *= *'\([^']*\)'.*/\1/p" "$control")
    if [[ "$found" != "$expected" ]]; then
        echo "❌ Extension ${ext}: expected ${expected}, found ${found:-nothing}"
        exit 1
    fi

    echo "✅ ${ext} ${found}"
}

check_extension vector "$1"
check_extension vchord "$2"
check_extension postgis "$3"
