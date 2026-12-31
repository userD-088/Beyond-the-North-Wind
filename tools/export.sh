#!/bin/sh
# Builds the folder for players and its ZIP in build/:  sh tools/export.sh
# Needs Godot 4.8 as "godot" with its export templates, and a graphics driver so the shaders can be translated beforehand.
cd "$(dirname "$0")/.." || exit 1
name="Jenseits des Nordwindes"
rm -rf "build/$name" "build/$name.zip"
mkdir -p "build/$name"
godot --path . --export-release Windows "build/$name/$name.exe" || exit 1
godot --headless --path . -s tools/licences.gd -- "$PWD/build/$name/Lizenzen.txt" || exit 1
cp tools/LIESMICH.txt "build/$name/"
cp -r data lang "build/$name/"
cd build && zip -q -9 -r "$name.zip" "$name" && ls -l "$name" "$name.zip"
