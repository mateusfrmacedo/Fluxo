#!/bin/bash
set -eu
mkdir -p build
(
cd build
if [ ! -f yt-dlp_macos ]; then gh release download 2026.12.12 -R yt-dlp/yt-dlp -p yt-dlp_macos; fi
if [ ! -f ffmpeg-9.0.1-ntr2-macos-arm64.zip ]; then gh release download 9.0.1-ntr2 -R Nothing-Software/FFmpeg-Builds -p '*macos-arm64.zip'; fi
if [ ! -f deno-aarch64-apple-darwin.zip ]; then gh release download v2.9.5 -R denoland/deno -p deno-aarch64-apple-darwin.zip; fi
shasum -a 256 -c ../checksums.txt
)
app=build/disk/Fluxo.app
dir="$app/Contents"
mkdir -p "$dir"/{MacOS,Resources,Helpers} build/Icon.iconset
swift Icon.swift
for n in 16 32 128 256 512; do
  sips -z "$n" "$n" build/icon.png --out "build/Icon.iconset/icon_${n}x$n.png" >/dev/null
  sips -z "$((2*n))" "$((2*n))" build/icon.png --out "build/Icon.iconset/icon_${n}x$n@2x.png" >/dev/null
done
iconutil -c icns build/Icon.iconset -o "$dir/Resources/Icon.icns"
cp -R Languages/*.lproj "$dir/Resources/"
cp -R Notices "$dir/Resources/"
cp build/yt-dlp_macos "$dir/Helpers/yt-dlp"
unzip -oq build/ffmpeg-9.0.1-ntr2-macos-arm64.zip -d build/media
cp build/media/{ffmpeg,ffprobe,*.dylib} "$dir/Helpers/"
cp build/media/*.txt "$dir/Resources/Notices/"
unzip -oq build/deno-aarch64-apple-darwin.zip deno -d "$dir/Helpers"
chmod +x "$dir"/Helpers/*
for f in "$dir"/Helpers/*; do codesign --verify "$f" 2>/dev/null || codesign -fs - "$f"; done
cat > "$dir/Info.plist" <<PLIST
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>pt</string>
<key>CFBundleIdentifier</key><string>com.mateusfrmacedo.Fluxo</string>
<key>CFBundleExecutable</key><string>Fluxo</string>
<key>CFBundleName</key><string>Fluxo</string>
<key>CFBundleIconFile</key><string>Icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.5.0</string>
<key>CFBundleVersion</key><string>11</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
swiftc -O -parse-as-library -target arm64-apple-macos14.0 Fluxo.swift Preview.swift Failure.swift Language.swift Settings.swift -o "$dir/MacOS/Fluxo"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
python3 -m venv build/env
build/env/bin/python -m pip install -q dmgbuild==2.0.0
swift Installer.swift
build/env/bin/dmgbuild -s installer.py Fluxo build/Fluxo.dmg
hdiutil verify build/Fluxo.dmg >/dev/null
(cd build && shasum -a 256 Fluxo.dmg > SHA256.txt)
