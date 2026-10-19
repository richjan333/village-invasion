"""Build villager_cap; --round=01 or --round=02, headless Blender."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from villagers import build
build('villager_cap')

# This host hangs in PulseAudio teardown after background exports.
import os
sys.stdout.flush(); sys.stderr.flush(); os._exit(0)
