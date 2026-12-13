"""洋紅底 → 透明底，縮到 W×H，透明度二值化。用法：python key_magenta.py in.png out.png [W H]"""
import sys
import numpy as np
from PIL import Image, ImageFilter
src, dst = sys.argv[1], sys.argv[2]
W, H = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (1008, 1260)
a = np.asarray(Image.open(src).convert('RGB')).astype(int)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
mag = np.minimum(r, b) - g
bgm = (mag > 90) & (np.abs(r - b) < 90)
alpha = np.where(bgm, 0, 255).astype('uint8')
m = np.asarray(Image.fromarray(alpha).filter(ImageFilter.MinFilter(3)))
alpha[(m == 0) & (alpha == 255) & (mag > 30)] = 0
# 邊緣殘留的洋紅色偏：把紅藍拉回綠的附近
rgb = a.copy()
tint = (alpha == 255) & (mag > 10)
rgb[tint, 0] = np.minimum(r[tint], g[tint] + 40); rgb[tint, 2] = np.minimum(b[tint], g[tint])
im = Image.fromarray(np.dstack([rgb, alpha]).astype('uint8'), 'RGBA')
# 預乘縮放避免邊緣帶洋紅
pre = np.asarray(im).astype(float); pre[..., :3] *= pre[..., 3:] / 255
sm = np.asarray(Image.fromarray(pre.astype('uint8'), 'RGBA').resize((W, H), Image.LANCZOS)).astype(float)
al = sm[..., 3]
out = np.zeros_like(sm)
ok = al > 0
out[ok, :3] = np.clip(sm[ok, :3] * 255 / al[ok, None], 0, 255)
out[..., 3] = np.where(al >= 128, 255, 0)
out[out[..., 3] == 0] = 0
Image.fromarray(out.astype('uint8'), 'RGBA').save(dst)
ys, xs = np.nonzero(out[..., 3])
print(dst, 'bbox', xs.min(), ys.min(), xs.max(), ys.max())
