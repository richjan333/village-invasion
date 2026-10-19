"""Local reference sheets; input PNGs are actual renders of archived GLBs."""
import argparse
from pathlib import Path
from PIL import Image, ImageOps, ImageDraw

BASE = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument('round', choices=['05', '06', '07', '08', '09', '10'])
args = parser.parse_args()
current = BASE / 'docs/codex_kaja' / f'round{args.round}'
current_views = current/'aim_+0.0' if args.round in ('08', '09', '10') else current
previous = current.parent / f'round{int(args.round)-1:02}'
reference = Image.open(BASE / 'docs/reference/kaja_target.png').convert('RGB')

def sheet(name, ref_crop, view, previous_view=None, previous_crop=None):
    canvas = Image.new('RGB', (1500, 550), '#dedede')
    draw = ImageDraw.Draw(canvas)
    inputs = [(f'Reference - {view.replace(chr(95), chr(32))}', reference.crop(ref_crop)),
              (previous.name + (' (preview +1.0 rad)' if args.round == '08' else ''), Image.open(previous / f'{previous_view or view}.png').convert('RGB')),
              (current.name, Image.open(current_views / f'{view}.png').convert('RGB'))]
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
elif args.round not in ('08', '09', '10'):
    sheet('face_comparison.png', (585, 675, 857, 966), 'face_detail')
    shoe_view = 'shoes_detail' if (previous/'shoes_detail.png').exists() else 'left_side'
    sheet('shoe_comparison.png', (1150, 675, 1445, 966), 'shoes_detail', shoe_view)

if args.round in ('08', '09', '10'):
    canvas = Image.new('RGB', (1500, 1080), '#dedede')
    draw = ImageDraw.Draw(canvas)
    for column, angle in enumerate((-.6, 0., .6)):
        folder = current / f'aim_{angle:+.1f}'
        for row, view in enumerate(('three_quarter', 'hands_detail')):
            label = f'Gun {angle:+.1f} / ArmB {angle+1.5707963267948966:.4f} rad'
            draw.text((column*500+12, row*540+10), label, fill='#202020', font_size=22)
            img = ImageOps.contain(Image.open(folder/f'{view}.png').convert('RGB'), (490,490))
            canvas.paste(img, (column*500+5, row*540+45))
    canvas.save(current/'combined_aim_positions.png')

if args.round in ('09', '10'):
    canvas = Image.new('RGB', (1200, 650), '#dedede')
    draw = ImageDraw.Draw(canvas)
    for column, view in enumerate(('front', 'back')):
        draw.text((column*600+16, 12), f'Leg symmetry - {view}', fill='#202020', font_size=26)
        img = ImageOps.contain(Image.open(current/'rest'/f'{view}.png').convert('RGB'), (590,590))
        canvas.paste(img, (column*600+5, 50))
    canvas.save(current/'leg_symmetry.png')
