#!/usr/bin/env bash
# Run the game on Rich's gaming PC (192.168.1.45, SteamOS desktop, RX 7700 XT) from the server and bring the results back.
# The server keeps Gitea, Codex, Hermes and the night jobs; Godot runs, screenshots and FPS measurements go to the PC.
#
#   tools/pc_run.sh [-b <branch>] [-s <local worktree>] [-o <server out dir>] [-t <seconds>] [-i] [-H] -- <godot user args...>
#
#   -b  branch/commit from Gitea to check out on the PC (default testing-v3; must be pushed)
#   -s  instead of a branch: rsync this server worktree (uncommitted scripts included, no .git/.godot) onto the PC copy
#   -o  server directory for the results (default /mnt/disk3/ai/projekty/pc_out/<timestamp>)
#   -t  timeout of the Godot run (default 300 s)
#   -i  run `--import` first (needed after new assets or class_name)
#   -H  headless (tests without a window); default is a real window on the PC's GPU
#   -E  extra engine args before `--path` (e.g. "--write-movie @OUT@/f.png --fixed-fps 30 --quit-after 300")
#
# In the args, @OUT@ is replaced by the PC's output folder, e.g.
#   tools/pc_run.sh -- --start=chodba --p4x=5270 --nospawn --god --shot=@OUT@/ship.png --shot-delay=6
#   tools/pc_run.sh -- --perfprobe=jzd --perf-warm=8 --perf-secs=20 --jzd=finale --god --infammo
# The Godot log is copied back as godot.log; grep it for PERFPROBE / SAVETEST lines.
#
# The PC copy is a separate git worktree (~/projekty/vi-agent) of Rich's own checkout ~/projekty/village-invasion:
# Rich's own working files are never touched. A window opens on the PC's screen while it runs.
set -euo pipefail

PC=deck@192.168.1.45
KEY="$HOME/.ssh/id_ed25519_voxel_server"
SSH=(ssh -o BatchMode=yes -o ConnectTimeout=8 -i "$KEY" "$PC")
GODOT='$HOME/godot/Godot_v4.7.2-stable_linux.x86_64'
REMOTE_REPO='~/projekty/village-invasion'
REMOTE_WT='~/projekty/vi-agent'

branch=testing-v3; src=""; out=""; tmo=300; imp=0; headless=0; extra=""
while getopts "b:s:o:t:iHE:" o; do
	case $o in
		b) branch=$OPTARG ;; s) src=$OPTARG ;; o) out=$OPTARG ;; t) tmo=$OPTARG ;;
		i) imp=1 ;; H) headless=1 ;; E) extra=$OPTARG ;; *) sed -n 2,25p "$0"; exit 2 ;;
	esac
done
shift $((OPTIND - 1))
[ "${1:-}" = "--" ] && shift
stamp=$(date +%Y%m%d-%H%M%S)
out=${out:-/mnt/disk3/ai/projekty/pc_out/$stamp}
mkdir -p "$out"
rout="projekty/vi-out/$stamp"

if ! "${SSH[@]}" true 2>/dev/null; then
	echo "pc_run: the gaming PC does not answer (is it on and in desktop mode?)" >&2
	exit 3
fi

if [ -n "$src" ]; then
	rsync -a --delete -e "ssh -o BatchMode=yes -i $KEY" \
		--exclude .git --exclude .godot --exclude '*.import' --exclude override.cfg --exclude work \
		"$src"/ "$PC:${REMOTE_WT#\~/}/"
else
	# -f: leftovers of an earlier -s run (uncommitted copies) are thrown away; untracked .import/.godot stay
	"${SSH[@]}" "cd $REMOTE_REPO && git fetch -q origin && cd $REMOTE_WT && { git checkout -q -f --detach origin/$branch 2>/dev/null || git checkout -q -f --detach $branch; }"
fi

rhome=$("${SSH[@]}" 'echo $HOME')
args=()
for a in "$@"; do args+=("$(printf '%q' "${a//@OUT@/$rhome/$rout}")"); done
extra=${extra//@OUT@/$rhome/$rout}
win='--resolution 1920x1080'
[ $headless = 1 ] && win='--headless'

"${SSH[@]}" bash -s <<EOF
set -e
mkdir -p \$HOME/$rout
cd $REMOTE_WT
printf '[display]\nwindow/vsync/vsync_mode=0\n' > override.cfg
export XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-0 DISPLAY=:0
if [ $imp = 1 ]; then timeout 900 $GODOT --headless --path . --import > \$HOME/$rout/import.log 2>&1 || true; fi
git log --oneline -1 > \$HOME/$rout/commit.txt
timeout $tmo $GODOT $win $extra --path . -- ${args[*]} > \$HOME/$rout/godot.log 2>&1 || echo "exit \$?" >> \$HOME/$rout/godot.log
EOF
rsync -a -e "ssh -o BatchMode=yes -i $KEY" "$PC:$rout/" "$out/"
"${SSH[@]}" "rm -rf \$HOME/$rout"
echo "pc_run: results in $out ($(cat "$out/commit.txt" 2>/dev/null))"
grep -E "PERFPROBE|SAVETEST|TEST (OK|PASS|FAIL)|SCRIPT ERROR" "$out/godot.log" | head -20 || true
