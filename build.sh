#!/bin/zsh
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
d="$stage/花花.app/Contents"
mkdir -p "$d"/{MacOS,Resources}
swiftc main.swift Sources/Shelf.swift Sources/Ledge.swift Sources/Comfort.swift Sources/Bond.swift Sources/Post.swift Sources/Life.swift Sources/Care.swift Sources/Desktop.swift Sources/DesktopTest.swift -o "$d/MacOS/Huahua" -framework Cocoa -framework WebKit
cp -X Art/*.{js,html,icns,jpg,css} "$d/Resources/"
source Sources/maps.sh
cp -X Frames/home/{tools,dishes,brush,comfort}.{png,json} "$d/Resources/"
for f in Art/style*.png(N);do cp -X "$f" "$d/Resources/";done
cp -X Info.plist "$d/"
codesign -fs - "$stage/花花.app"
codesign --verify --strict "$stage/花花.app"
mkdir -p 花花.app/Contents
cp -RX "$stage/花花.app/Contents/" 花花.app/Contents/
rm -r "$stage/花花.app"
rmdir "$stage"
