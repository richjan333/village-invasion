"""Build villager_scarf; --round=01, --round=02 or --round=03, headless Blender."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from villagers import build
build('villager_scarf')

# This host hangs in PulseAudio teardown after background exports.
import os
sys.stdout.flush(); sys.stderr.flush(); os._exit(0)
