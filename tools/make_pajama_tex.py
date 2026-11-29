# Kája's pyjamas from his day texture (C1, Rich: the opening): the beige jacket becomes a pale blue-and-white striped pyjama top,
# the jeans striped pyjama bottoms; skin, hair, glasses and shoes stay. Stripes run along the texture's v (the atlas islands are
# mostly upright, so they read as horizontal bands on the body).
#   flatpak run org.blender.Blender -b --python $PWD/tools/make_pajama_tex.py
import bpy, os
import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SRC = os.path.join(ROOT, "assets", "tripo", "kaja_rig_Color_77fa61e6-32a9-4a13-90be-2a3cd6adb315.jpg")
OUT = os.path.join(ROOT, "assets", "tripo", "kaja_pajama_color.jpg")

img = bpy.data.images.load(SRC)
w, h = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
rgb = px[:, :, :3]
r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
mx = rgb.max(axis=2)
mn = rgb.min(axis=2)
sat = (mx - mn) / np.maximum(mx, 1e-4)

# the jacket: light, warm, low saturation (beige / khaki); the jeans: blue dominant
jacket = (mx > 0.45) & (sat < 0.35) & (r >= b) & (g >= b * 0.95) & ~((r > 0.8) & (g > 0.8) & (b > 0.75))
jeans = (b > r * 1.15) & (b > g * 1.02) & (mx > 0.3) & (sat > 0.2)

yy = np.arange(h).reshape(h, 1) * np.ones((1, w))
band = ((yy // 14) % 2 == 0)
shade = (mx / np.maximum(mx.mean(), 1e-4)).clip(0.6, 1.25)[..., None]      # keep the folds and shading of the original

top_a = np.array([0.93, 0.95, 0.98]); top_b = np.array([0.55, 0.68, 0.9])
bot_a = np.array([0.62, 0.74, 0.92]); bot_b = np.array([0.36, 0.48, 0.74])
top = np.where(band[..., None], top_a, top_b) * shade * 0.85
bot = np.where(band[..., None], bot_a, bot_b) * shade * 0.85
rgb = np.where(jacket[..., None], top, rgb)
rgb = np.where(jeans[..., None], bot, rgb)
px[:, :, :3] = rgb.clip(0.0, 1.0)

out = bpy.data.images.new("pj", w, h)
out.pixels = px.ravel().tolist()
out.filepath_raw = OUT
out.file_format = "JPEG"
out.save()
print("saved", OUT, w, h, "jacket px", int(jacket.sum()), "jeans px", int(jeans.sum()))
