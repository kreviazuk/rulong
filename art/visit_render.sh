#!/bin/sh
# From MapleBay after art/visits.py. Requires libpng and a C++17 compiler.
set -eu
out=docs/previews/visits
mkdir -p "$out"
temp=$(mktemp -d "${TMPDIR:-/tmp}/maple-room.XXXXXX")
trap 'rm -rf "$temp"' EXIT
if command -v pkg-config >/dev/null && pkg-config --exists libpng; then
  c++ -std=c++17 -O3 art/donki_preview/shots.cpp $(pkg-config --cflags --libs libpng) -lz -o "$temp/shots"
else
  c++ -std=c++17 -O3 -I/usr/local/include -L/usr/local/lib art/donki_preview/shots.cpp -lpng -lz -o "$temp/shots"
fi
if [ "$#" = 0 ]; then set -- florist bakery diner; fi
for shop in "$@"; do
  "$temp/shots" "$out/$shop.png" 1680 1050 2 0 1.16 1.65 -.088 .735 1 21.65 0 room "assets/venues/$shop/interior/visit.glb"
  echo "$out/$shop.png"
done
