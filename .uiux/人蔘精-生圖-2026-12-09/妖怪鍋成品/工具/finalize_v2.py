"""妖怪鍋六境 v2（finalize.py 改的，輸出到 妖怪鍋成品/v2/；化神沿用上一輪）
原說明：妖怪鍋六境：轉成 app 用的 mp4、出總覽對照圖與總覽影片。
在 人蔘精-生圖-2026-12-09/ 底下跑：python 妖怪鍋成品/工具/finalize.py
- realm0.mp4…realm5.mp4：從各境「<境>_待機預覽_特效_妖怪鍋.mp4」取第一輪，
  轉成跟 app 現在一樣的規格：HEVC（libx265 crf 20）、hvc1、1008x1260、24fps、yuv420p、無音軌、faststart。
- realmN_第0格.jpg：第 0 格靜態圖（app 的 Assets 用同一支影片第 0 格的 JPEG 墊底，品質 85）
- 六境總覽_原版vs妖怪鍋.png：上排原版、下排妖怪鍋，每格手機實際大小 336x420
- 六境總覽_妖怪鍋.mp4：3x2 六格同時播，每格 336x420，12 秒（2、3、4 秒的公倍數，每格都剛好整數輪）
"""
import os, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = "."
OUT = os.path.join(ROOT, "妖怪鍋成品", "v2")
os.makedirs(OUT, exist_ok=True)
SRC_SUFFIX = {"化神": "_妖怪鍋"}  # 化神沒改，沿用上一輪
REALMS = [("築基", 2), ("金丹", 4), ("元嬰", 3), ("化神", 4), ("渡劫", 3), ("飛升", 3)]
SHOW = {"築基": 14, "金丹": 30, "元嬰": 54}  # 總覽圖用哪一格：築基挑上顎合起來那下，其他用第 0 格


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        raise SystemExit(" ".join(cmd) + "\n" + r.stderr[-1500:])
    return r.stdout


def frame(mp4, k):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", mp4, "-vf", f"select=eq(n\\,{k}),scale=336:420:flags=lanczos",
                          "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
    return Image.frombytes("RGB", (336, 420), raw)


font_p = "C:/Windows/Fonts/msjh.ttc"
font = ImageFont.truetype(font_p, 26) if os.path.exists(font_p) else ImageFont.load_default()
font_s = ImageFont.truetype(font_p, 22) if os.path.exists(font_p) else ImageFont.load_default()

tiles_old, tiles_new = [], []
for i, (r, sec) in enumerate(REALMS):
    d = os.path.join(ROOT, f"分圖層試做-{r}")
    src = os.path.join(d, f"{r}_待機預覽_特效{SRC_SUFFIX.get(r, '_妖怪鍋_v2')}.mp4")
    old = os.path.join(d, f"{r}_待機預覽_特效_妖怪鍋.mp4")  # 對照：上一輪妖怪鍋
    cg = os.path.join(d, f"{r}_前後對照_妖怪鍋_v2_336x420.gif")
    if os.path.exists(cg):
        import shutil
        shutil.copy(cg, os.path.join(OUT, f"{r}_前後對照_妖怪鍋_v2_336x420.gif"))
    n = sec * 24
    dst = os.path.join(OUT, f"realm{i}.mp4")
    run(["ffmpeg", "-y", "-v", "error", "-i", src, "-frames:v", str(n), "-an", "-c:v", "libx265", "-crf", "20", "-preset", "medium",
         "-x265-params", "log-level=error", "-tag:v", "hvc1", "-pix_fmt", "yuv420p", "-movflags", "+faststart", dst])
    run(["ffmpeg", "-y", "-v", "error", "-i", dst, "-frames:v", "1", "-q:v", "3", os.path.join(OUT, f"realm{i}_第0格.jpg")])
    k = SHOW.get(r, 0)
    tiles_old.append(frame(old, k))
    tiles_new.append(frame(src, k))
    print(r, "->", dst, os.path.getsize(dst), "bytes")

# 總覽對照圖
LW, TH = 150, 50
sheet = Image.new("RGB", (LW + 6 * 336 + 5 * 8, TH + 2 * 420 + 8), (250, 247, 240))
dr = ImageDraw.Draw(sheet)
for i, (r, _) in enumerate(REALMS):
    x = LW + i * (336 + 8)
    dr.text((x + 168, TH // 2), f"{'①②③④⑤⑥'[i]} {r}", fill=(60, 40, 30), font=font, anchor="mm")
    sheet.paste(tiles_old[i], (x, TH))
    sheet.paste(tiles_new[i], (x, TH + 420 + 8))
dr.text((LW // 2, TH + 210), "妖怪鍋 v1", fill=(60, 40, 30), font=font, anchor="mm")
dr.text((LW // 2, TH + 420 + 8 + 210), "v2", fill=(150, 30, 30), font=font, anchor="mm")
sheet.save(os.path.join(OUT, "六境總覽_v1vs妖怪鍋_v2.png"))
print("總覽圖 ok", sheet.size)

# 總覽影片：3x2，每格各自重播到 12 秒
ins, flt = [], []
for i, (r, sec) in enumerate(REALMS):
    ins += ["-stream_loop", "-1", "-i", os.path.join(OUT, f"realm{i}.mp4")]
    flt.append(f"[{i}:v]scale=336:420:flags=lanczos,setpts=PTS-STARTPTS[v{i}]")
flt.append("[v0][v1][v2]hstack=3[top];[v3][v4][v5]hstack=3[bot];[top][bot]vstack=2[out]")
run(["ffmpeg", "-y", "-v", "error"] + ins + ["-filter_complex", ";".join(flt), "-map", "[out]", "-t", "12", "-r", "24",
     "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart", os.path.join(OUT, "六境總覽_妖怪鍋_v2.mp4")])
print("總覽影片 ok")
