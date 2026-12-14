#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/Payload/VoopoCity.app
APP=build/Payload/VoopoCity.app
cp iOS/Info.plist "$APP/Info.plist"
cp -R Assets "$APP/"
python3 iOS/icon.py "$APP/AppIcon60@3x.png"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
xcrun --sdk iphoneos swiftc -target arm64-apple-ios15.0 -sdk "$SDK" -O -whole-module-optimization -framework UIKit -framework SpriteKit -framework CoreGraphics -framework QuartzCore -framework Foundation iOS/Model.swift iOS/Art.swift iOS/World.swift iOS/NativeUI.swift iOS/Main.swift -o "$APP/VoopoCity"
plutil -lint "$APP/Info.plist"
codesign --force --sign - --timestamp=none "$APP"
codesign --verify --verbose "$APP"
(cd build && zip -q -r VoopoCity.ipa Payload)
python3 - <<'PY'
import zipfile,plistlib
with zipfile.ZipFile('build/VoopoCity.ipa') as z:
    p='Payload/VoopoCity.app/'
    assert z.testzip() is None
    for n in ['VoopoCity','Info.plist','Assets/ciudad.jpg','Assets/refugio.jpg','Assets/dantek202.png','Assets/PedroPony.png','Assets/Referi_.png','Assets/killermidasyt.png','Assets/Ankor.png','AppIcon60@3x.png']:
        assert p+n in z.namelist(),n
    assert plistlib.loads(z.read(p+'Info.plist'))['CFBundleIdentifier']=='io.voopocity.game'
    assert plistlib.loads(z.read(p+'Info.plist'))['CFBundleVersion']=='2'
    assert not any(n.startswith(p+'Game/') for n in z.namelist()),'Native version must not include a web UI'
    print('IPA structure checked.')
PY
