"""Compose the actual GLB renders; no geometry or image retouching."""
from pathlib import Path
from PIL import Image, ImageDraw
out=Path(__file__).resolve().parent
views=('left_side','three_quarter','top','back')
rows=(('aim_-0.6','Aim -0.6'),('aim_+0.0','Aim 0'),('aim_+0.6','Aim +0.6'),('rest','ArmB = 0 / rest'))
w=360;h=390
canvas=Image.new('RGB',(4*w,4*h+36),'#dddddd');d=ImageDraw.Draw(canvas)
for i,v in enumerate(views):d.text((i*w+10,10),v,fill='black')
for j,(folder,label) in enumerate(rows):
 for i,v in enumerate(views):
  im=Image.open(out/folder/f'{v}.png').convert('RGB');im.thumbnail((w-8,w-8))
  canvas.paste(im,(i*w+4,36+j*h+28));d.text((i*w+8,36+j*h+6),label,fill='black')
canvas.save(out/'all_pose_views.png')
