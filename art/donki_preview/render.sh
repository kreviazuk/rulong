#!/bin/sh
# Run from the project root on macOS with libpng and Node.js.
set -eu
base=$(mktemp -d "${TMPDIR:-/tmp}/donki-render.XXXXXX")
trap 'rm -rf "$base"' EXIT
out=docs/previews/donki
mkdir -p "$out" "$base/thumbs"
if command -v pkg-config >/dev/null && pkg-config --exists libpng; then
  c++ -std=c++17 -O3 art/donki_preview/shots.cpp $(pkg-config --cflags --libs libpng) -lz -o "$base/shots"
else
  c++ -std=c++17 -O3 -I/usr/local/include -L/usr/local/lib -I/opt/homebrew/include -L/opt/homebrew/lib art/donki_preview/shots.cpp -lpng -lz -o "$base/shots"
fi
node - "$base" <<'JS'
const fs=require('fs'), path=require('path'), out=process.argv[2];
const dept=JSON.parse(fs.readFileSync("data/donki.json","utf8")), display=JSON.parse(fs.readFileSync("data/donki_display.json","utf8"));
let manifest=[], racks=[];
for (let [i,d] of dept.entries()) {
  const side=i%2 ? 1:-1;
  for(let {id} of d.items){
    let model="assets/venues/donki/products/"+d.id+"/"+id+".glb";
    fs.accessSync(model,fs.constants.R_OK);
    const entries = display[id];
    if(!entries.length || entries.some(row=>row.length!==5 || !row.every(Number.isFinite))) throw Error(id);
    manifest.push(model+" "+entries.length, ...entries.map(row=>row.join(" ")));
  }
  const z=+(4-3.8*Math.floor(i/2)).toFixed(2);
  racks.push([d.id,side*5.45,z,-.30*side].join(" "));
}
fs.writeFileSync(path.join(out,"products.txt"),manifest.join("\n")+"\n");
fs.writeFileSync(path.join(out,"racks.txt"),racks.join("\n")+"\n");
JS
shoot(){
  name=$1; shift
  "$base/shots" "$out/$name.png" "$@" < "$base/products.txt"
  echo "$out/$name.png"
}
shoot store 1960 1440 2 0 2.82 0 -.09 .88 1 28 0
shoot aisle 1920 980 2 0 1.37 -3 0 .143 1 16.22 12.8
while read -r dept x z eye; do
  shoot "$dept" 1700 820 2 "$x" 1.42 "$z" "$eye" .31 1 9.4 11.7 cut
done < "$base/racks.txt"
for f in "$out"/*.png; do
  if [ "$(basename "$f")" != catalogue.png ]; then
    sips -Z 950 "$f" --out "$base/thumbs/$(basename "$f")" >/dev/null
  fi
done
DONKI_THUMBS="$base/thumbs" node art/donki_preview/pack.js
node art/donki_preview/verify.js
