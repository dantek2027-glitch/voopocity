#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/Payload/VoopoCity.app
APP=build/Payload/VoopoCity.app
cp iOS/Info.plist "$APP/Info.plist"
cp -R Game "$APP/"
python3 iOS/icon.py "$APP/AppIcon60@3x.png"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
xcrun --sdk iphoneos clang -arch arm64 -isysroot "$SDK" -miphoneos-version-min=15.0 -fobjc-arc -O2 -fvisibility=hidden -framework UIKit -framework WebKit -framework Foundation -framework CoreGraphics iOS/main.m -o "$APP/VoopoCity"
plutil -lint "$APP/Info.plist"
codesign --force --sign - --timestamp=none "$APP"
codesign --verify --verbose "$APP"
(cd build && zip -q -r VoopoCity.ipa Payload)
python3 - <<'PY'
import zipfile,plistlib
with zipfile.ZipFile('build/VoopoCity.ipa') as z:
    p='Payload/VoopoCity.app/'
    assert z.testzip() is None
    for n in ['VoopoCity','Info.plist','Game/index.html','Game/style.css','Game/game.js','Game/simulation.js','Game/skins.js','AppIcon60@3x.png']:
        assert p+n in z.namelist(),n
    assert plistlib.loads(z.read(p+'Info.plist'))['CFBundleIdentifier']=='io.voopocity.game'
    print('IPA structure checked.')
PY
