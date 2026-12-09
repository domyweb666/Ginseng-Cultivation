import sys, os
from PIL import Image, ImageDraw, ImageFont
src, out, names = sys.argv[1], sys.argv[2], sys.argv[3].split('|')
W = 330
ims = []
for n in names:
    p = os.path.join(src, n + '.png')
    im = Image.open(p).convert('RGB')
    h = int(im.height * W / im.width)
    ims.append((n, im.resize((W, h), Image.LANCZOS)))
cols = 4
rows = (len(ims) + cols - 1) // cols
H = max(i.height for _, i in ims) + 28
sheet = Image.new('RGB', (cols * (W + 10) + 10, rows * H + 10), (40, 40, 40))
dr = ImageDraw.Draw(sheet)
try:
    f = ImageFont.truetype(r'C:\Windows\Fonts\msjh.ttc', 16)
except Exception:
    f = None
for k, (n, im) in enumerate(ims):
    x = 10 + (k % cols) * (W + 10); y = 10 + (k // cols) * H
    sheet.paste(im, (x, y + 24))
    dr.text((x, y + 2), n[:30], fill=(255, 255, 0), font=f)
sheet.save(out, quality=85)
print(out, sheet.size)
