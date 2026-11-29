#!/bin/sh
# Builds the tester package for Windows: build/Invaze_<branch>_<date>.zip with Invaze.exe, Invaze.pck and PRO_TESTERY.txt.
# Needs the Godot 4.7.1 export templates (windows_release_x86_64.exe) in the flatpak's export_templates folder.
# Usage: tools/export_windows.sh [--linux]   (--linux also exports build/linux for a quick check here)
set -e
cd "$(dirname "$0")/.."
BRANCH=$(git rev-parse --abbrev-ref HEAD)
SHA=$(git rev-parse --short HEAD)
DATE=$(date +%Y-%m-%d)
DIRTY=$(git diff --quiet HEAD -- scripts scenes shaders assets project.godot || echo "+změny")
echo "$BRANCH $SHA$DIRTY ($DATE)" > version.txt
mkdir -p build/windows
rm -f build/windows/Invaze.exe build/windows/Invaze.pck build/windows/Invaze.console.exe
godot --headless --path . --export-release "Windows" build/windows/Invaze.exe
[ -f build/windows/Invaze.pck ] || { echo "export failed"; exit 1; }
cp docs/PRO_TESTERY.txt build/windows/PRO_TESTERY.txt
# the guide in Windows line endings, so Notepad on old systems shows it right
sed -i 's/$/\r/' build/windows/PRO_TESTERY.txt
ZIP="build/Invaze_${BRANCH}_${DATE}.zip"
rm -f "$ZIP"
(cd build/windows && zip -q -9 -r "../$(basename "$ZIP")" Invaze.exe Invaze.console.exe Invaze.pck PRO_TESTERY.txt)
if [ "$1" = "--linux" ]; then
	mkdir -p build/linux
	godot --headless --path . --export-release "Linux" build/linux/Invaze.x86_64
fi
rm -f version.txt
ls -la build/windows "$ZIP"
