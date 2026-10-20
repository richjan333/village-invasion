import os, re, subprocess, sys
from pathlib import Path
raw = Path('/home/rich/chat.token.tripo').read_text().strip()
key = re.search(r'tsk_[A-Za-z0-9_\-]+', raw).group(0)
env = os.environ.copy()
env['TRIPO_API_KEY'] = key
sys.exit(subprocess.call(['tripo', *sys.argv[1:]], env=env))
