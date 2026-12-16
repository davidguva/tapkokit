#!/bin/sh
# Copies the .tapkokit spec from a checkout of the Tapko app repo into this repo.
# Usage: scripts/sync-from-tapko.sh /path/to/Tapko
# The Tapko repo is the source of truth; never edit the copies here by hand.
# The only change made on the way: the link to KIT_STORE_API.md (a server
# document that is not public) becomes plain text.
set -eu
SRC="${1:?usage: $0 /path/to/Tapko}"
DST="$(cd "$(dirname "$0")/.." && pwd)"
for f in TAPKOKIT_FORMAT.md TAPKOKIT_FORMAT.html; do
  [ -f "$SRC/$f" ] || { echo "missing $SRC/$f" >&2; exit 1; }
done
sed 's#\[`KIT_STORE_API.md`\](KIT_STORE_API.md)#`KIT_STORE_API.md` (kept with the server, not published here)#' \
  "$SRC/TAPKOKIT_FORMAT.md" > "$DST/TAPKOKIT_FORMAT.md"
sed 's#<a href="KIT_STORE_API.md">\(<code>KIT_STORE_API.md</code>\)</a>#\1 (kept with the server, not published here)#' \
  "$SRC/TAPKOKIT_FORMAT.html" > "$DST/TAPKOKIT_FORMAT.html"
if grep -q 'href="KIT_STORE_API.md"\|](KIT_STORE_API.md)' "$DST/TAPKOKIT_FORMAT.md" "$DST/TAPKOKIT_FORMAT.html"; then
  echo "KIT_STORE_API.md link not rewritten; check the sed patterns" >&2; exit 1
fi
echo "Synced from $SRC ($(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown))"
