"""Contact sheets of Blender renders; run after all render batches finish."""
from pathlib import Path
from PIL import Image,ImageOps,ImageDraw
out=Path(__file__).resolve().parent;base=out.parents[2]
reference=Image.open(base/'docs/reference/kaja_target.png').convert('RGB')
def panel(canvas,image,col,row,label,size=500):
 draw=ImageDraw.Draw(canvas);x=col*size;y=row*(size+38)
 draw.text((x+12,y+8),label,fill='#202020',font_size=20)
 im=ImageOps.contain(image.convert('RGB'),(size-10,size-10));canvas.paste(im,(x+5+(size-10-im.width)//2,y+38+(size-10-im.height)//2))
for name,crop,view in [('comparison.png',(0,140,835,930),'three_quarter'),('hands_comparison.png',(865,675,1143,966),'hands_detail')]:
 canvas=Image.new('RGB',(1500,538),'#dedede')
 for col,(label,im) in enumerate([('Reference',reference.crop(crop)),('r10',Image.open(out.parent/'round10'/'aim_+0.0'/f'{view}.png')),('r11',Image.open(out/'aim_+0.0'/f'{view}.png'))]):panel(canvas,im,col,0,label)
 canvas.save(out/name)
for hand in ('firing','support'):
 canvas=Image.new('RGB',(1500,1076),'#dedede')
 for row,mode in enumerate(('shape','wire')):
  for col,view in enumerate(('side','top','front')):panel(canvas,Image.open(out/'details'/f'{hand}_{view}_{mode}.png'),col,row,f'{hand} / {view} / {mode}')
 canvas.save(out/f'{hand}_six_views.png')
canvas=Image.new('RGB',(1500,1076),'#dedede')
for col,angle in enumerate((-.6,0.,.6)):
 for row,view in enumerate(('three_quarter','hands_detail')):panel(canvas,Image.open(out/f'aim_{angle:+.1f}'/f'{view}.png'),col,row,f'Gun {angle:+.1f}; ArmB {angle+1.57079632679:.4f} rad')
canvas.save(out/'combined_aim_positions.png')
