"""圖層總覽：python sheet.py <資料夾> [每格寬 450]，輸出 <資料夾>/_總覽.jpg（透明處墊棋盤格）"""
import sys, os, glob
from PIL import Image
d = sys.argv[1]; w = int(sys.argv[2]) if len(sys.argv) > 2 else 450
fs = sorted(glob.glob(os.path.join(d, "layer_*.png")), key=lambda p: int(p.rsplit("_", 1)[1][:-4]))
ims = []
for p in fs:
    im = Image.open(p).convert("RGBA"); h = int(w * im.height / im.width); im = im.resize((w, h), Image.LANCZOS)
    cb = Image.new("RGBA", (w, h), (255, 255, 255, 255)); px = cb.load()
    for y in range(h):
        for x in range(w):
            if ((x // 15) + (y // 15)) % 2: px[x, y] = (200, 200, 205, 255)
    cb.alpha_composite(im); ims.append(cb.convert("RGB"))
print([Image.open(p).size for p in fs])
cols = 3; rows = (len(ims) + 2) // 3
sh = Image.new("RGB", (cols * (w + 8), rows * (ims[0].height + 8)), (255, 255, 255))
for i, im in enumerate(ims):
    sh.paste(im, ((i % cols) * (w + 8), (i // cols) * (im.height + 8)))
sh.save(os.path.join(d, "_總覽.jpg"), quality=88)
