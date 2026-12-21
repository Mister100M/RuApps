#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$HOME/Desktop/RuApps.app"
if ! xcrun --find swiftc >/dev/null 2>&1; then
 echo "Не найден swiftc. Установите Xcode и Command Line Tools."
 echo "Затем проверьте: xcode-select -p"
 exit 1
fi
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
echo "Собираю RuApps..."
swiftc -parse-as-library -O -framework SwiftUI -framework AppKit "$ROOT/Sources/RuApps/main.swift" -o "$APP/Contents/MacOS/RuApps"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>RuApps</string>
<key>CFBundleIdentifier</key><string>pro.mister100m.ruapps</string>
<key>CFBundleName</key><string>RuApps</string>
<key>CFBundleDisplayName</key><string>RuApps</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
</dict></plist>
PLIST
cp "$ROOT/Catalog/apps.json" "$APP/Contents/Resources/apps.json"
echo "Готово: $APP"
open "$APP"
