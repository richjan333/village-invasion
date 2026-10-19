"""Reference and six actual GLB views. No misleading crop equivalence."""
import sys
from pathlib import Path
from PIL import Image,ImageOps,ImageDraw
BASE=Path(__file__).resolve().parents[2]
model,rnd=sys.argv[1:3];dest=BASE/'docs/codex_chars'/model/f'round{rnd}'
canvas=Image.new('RGB',(2100,1450),'#d0d0d0');d=ImageDraw.Draw(canvas)
ref=Image.open(BASE/'docs/reference'/f'{model}_target.png').convert('RGB')
ref=ImageOps.contain(ref,(1000,740));canvas.paste(ref,((1050-ref.width)//2,45))
d.text((20,12),f'{model} r{rnd} | IMAGE_GEN REFERENCE',fill='black',font_size=25)
views=('three_quarter','left_side','front','back','face_detail','hands_detail')
for i,name in enumerate(views):
    x,y=[(1050,45),(1575,45),(0,850),(525,850),(1050,850),(1575,850)][i]
    d.text((x+10,y-30),f'GLB: {name}',fill='black',font_size=22)
    img=ImageOps.contain(Image.open(dest/f'{name}.png').convert('RGB'),(520,570))
    canvas.paste(img,(x+(520-img.width)//2,y))
canvas.save(dest/'comparison.png')
print(dest/'comparison.png')
