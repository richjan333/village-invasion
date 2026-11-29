import subprocess, sys, glob
# frames with a small saturated cyan dot inside a bright white halo (the "blikátko"), HUD rows excluded
d = sys.argv[1]; start = int(sys.argv[2]) if len(sys.argv) > 2 else 30
files = sorted(glob.glob(d + "/f*.png"))[start:]
W, H = 960, 540
hits = []
for f in files:
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f, "-vf", "scale=%d:%d" % (W, H), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
    found = None
    for y in range(int(H * 0.2), int(H * 0.8)):
        row = y * W
        for x in range(8, W - 8):
            i = 3 * (row + x)
            r, g, b = raw[i], raw[i+1], raw[i+2]
            if r < 100 and g > 160 and b > 160:
                # bright white within 5 px (left or right / up)
                for dx in (-5, 5):
                    j = 3 * (row + x + dx)
                    if raw[j] > 200 and raw[j+1] > 200 and raw[j+2] > 200:
                        found = (x * 2, y * 2); break
                if found: break
        if found: break
    if found:
        hits.append((f[-12:-4], found))
print("frames %d with blink %d" % (len(files), len(hits)))
for h in hits[:8]: print(h)
