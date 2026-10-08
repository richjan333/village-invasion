"""Create a six-angle reference comparison from actual exported GLB renders."""
import sys
from pathlib import Path
from PIL import Image,ImageOps,ImageDraw
BASE=Path(__file__).resolve().parents[2];rnd=sys.argv[1];dest=BASE/'docs/codex_milan'/f'round{rnd}'
ref=Image.open(BASE/'docs/reference/milan_target.png').convert('RGB')
w,h=ref.size
# Reference sheet contains three full body views plus face/hand inserts.
crops={'three_quarter':(0,0,.40,.94),'left_side':(0,0,.40,.94),
 'front':(.41,.06,.66,.62),'back':(.72,.07,.985,.63),
 'face_detail':(.40,.63,.60,.93),'hands_detail':(.60,.63,.79,.93)}
canvas=Image.new('RGB',(1800,1260),'#d0d0d0');draw=ImageDraw.Draw(canvas)
for i,(view,rect) in enumerate(crops.items()):
 x=(i%3)*600;y=(i//3)*630
 draw.text((x+10,y+8),f'Milan r{rnd} - {view}',fill='black',font_size=23)
 inputs=[ref.crop(tuple(int(a*b) for a,b in zip(rect,(w,h,w,h)))),Image.open(dest/f'{view}.png').crop((130,20,570,690)) if view not in ('face_detail','hands_detail') else Image.open(dest/f'{view}.png')]
 for j,img in enumerate(inputs):
  img=ImageOps.contain(img,(292,570));canvas.paste(img,(x+j*300+(300-img.width)//2,y+45+(570-img.height)//2))
canvas.save(dest/'comparison.png')
