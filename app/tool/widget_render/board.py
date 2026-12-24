import sys, os, glob, re
from PIL import Image, ImageDraw, ImageFont
src, prefix, out, = sys.argv[1], sys.argv[2], sys.argv[3]
samples = sys.argv[4].split(',')
sizes = sys.argv[5].split(',')
configs = sys.argv[6].split(',')  # e.g. light_1.0
scale = float(sys.argv[7]) if len(sys.argv) > 7 else 0.5
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 18) if os.path.exists('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf') else ImageFont.load_default()
def load(s, z, c):
    p = os.path.join(src, f'{prefix}_{s}_{z}_{c}.png')
    if not os.path.exists(p): return None
    im = Image.open(p).convert('RGB')
    return im.resize((int(im.width*scale), int(im.height*scale)), Image.LANCZOS)
for c in configs:
    grid = [[load(s, z, c) for z in sizes] for s in samples]
    colw = [max((grid[r][k].width if grid[r][k] else 0) for r in range(len(samples))) for k in range(len(sizes))]
    rowh = [max((im.height if im else 0) for im in row) for row in grid]
    W = 90 + sum(colw) + 10*len(sizes); H = 40 + sum(rowh) + 10*len(samples)
    b = Image.new('RGB', (W, H), (240, 240, 240)); d = ImageDraw.Draw(b)
    x = 90
    for k, z in enumerate(sizes):
        d.text((x, 10), z, fill=(0,0,0), font=font); x += colw[k] + 10
    y = 40
    for r, s in enumerate(samples):
        d.text((5, y + 5), s, fill=(0,0,0), font=font)
        x = 90
        for k in range(len(sizes)):
            if grid[r][k]: b.paste(grid[r][k], (x, y))
            x += colw[k] + 10
        y += rowh[r] + 10
    b.save(out.replace('.png', f'_{c}.png'))
    print(out.replace('.png', f'_{c}.png'), b.size)
