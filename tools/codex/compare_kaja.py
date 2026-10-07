"""Local reference sheets; input PNGs are actual renders of archived GLBs."""
import argparse
from pathlib import Path
from PIL import Image, ImageOps, ImageDraw

BASE = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument('round', choices=['05', '06', '07'])
args = parser.parse_args()
current = BASE / 'docs/codex_kaja' / f'round{args.round}'
previous = current.parent / f'round{int(args.round)-1:02}'
reference = Image.open(BASE / 'docs/reference/kaja_target.png').convert('RGB')

def sheet(name, ref_crop, view, previous_view=None, previous_crop=None):
    canvas = Image.new('RGB', (1500, 550), '#dedede')
    draw = ImageDraw.Draw(canvas)
    inputs = [(f'Reference - {view.replace(chr(95), chr(32))}', reference.crop(ref_crop)),
              (previous.name, Image.open(previous / f'{previous_view or view}.png').convert('RGB')),
              (current.name, Image.open(current / f'{view}.png').convert('RGB'))]
    if previous_crop:
        inputs[1] = (inputs[1][0], inputs[1][1].crop(previous_crop))
    for i, (label, img) in enumerate(inputs):
        draw.text((i*500+14, 12), label, fill='#202020', font_size=24)
        img = ImageOps.contain(img, (490, 490))
        canvas.paste(img, (i*500+5+(490-img.width)//2, 50+(490-img.height)//2))
    canvas.save(current / name)

sheet('comparison.png', (0, 140, 835, 930), 'three_quarter')
sheet('hands_comparison.png', (865, 675, 1143, 966), 'hands_detail')
if args.round == '07':
    sheet('waist_comparison.png', (45, 490, 325, 660), 'waist_detail', 'left_side', (155,420,415,555))
else:
    sheet('face_comparison.png', (585, 675, 857, 966), 'face_detail')
    shoe_view = 'shoes_detail' if (previous/'shoes_detail.png').exists() else 'left_side'
    sheet('shoe_comparison.png', (1150, 675, 1445, 966), 'shoes_detail', shoe_view)
