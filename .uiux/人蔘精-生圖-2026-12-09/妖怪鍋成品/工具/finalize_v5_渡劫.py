"""妖怪鍋 v5 渡劫（照 finalize_v4_渡劫.py 複製，改路徑；舊的比對對象改 v4）：轉 app 規格、出第 0 格、複製對照與拼回檢查圖、ffprobe 比 v4 規格、算接縫。
在 人蔘精-生圖-2026-12-09/ 底下跑：python 妖怪鍋成品/工具/finalize_v5_渡劫.py
輸出到 妖怪鍋成品/v5/（只寫渡劫的檔，別的境界的檔不碰）：
realm4.mp4、realm4_第0格.jpg、渡劫_前後對照_妖怪鍋_v5_336x420.gif（左 v4 右 v5）、
渡劫_拼回檢查_v5.png、渡劫_兩半原尺寸_v5.png、渡劫第0格放大_v5.jpg（上 v4 下 v5，下方鍋子那塊原尺寸）、規格與接縫_渡劫_v5.txt
"""
import os, json, shutil, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

D = os.path.join("分圖層試做-渡劫")
OUT = os.path.join("妖怪鍋成品", "v5")
V3 = os.path.join("妖怪鍋成品", "v4")  # 變數名沿用，實際是上一版 v4
os.makedirs(OUT, exist_ok=True)
SRC = os.path.join(D, "渡劫_待機預覽_特效_妖怪鍋_v5.mp4")
N = 72


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        raise SystemExit(" ".join(cmd) + "\n" + r.stderr[-1500:])
    return r.stdout


dst = os.path.join(OUT, "realm4.mp4")
run(["ffmpeg", "-y", "-v", "error", "-i", SRC, "-frames:v", str(N), "-an", "-c:v", "libx265", "-crf", "20", "-preset", "medium",
     "-x265-params", "log-level=error", "-tag:v", "hvc1", "-pix_fmt", "yuv420p", "-movflags", "+faststart", dst])
run(["ffmpeg", "-y", "-v", "error", "-i", dst, "-frames:v", "1", "-q:v", "3", os.path.join(OUT, "realm4_第0格.jpg")])
shutil.copy(os.path.join(D, "渡劫_前後對照_妖怪鍋_v5_336x420.gif"), os.path.join(OUT, "渡劫_前後對照_妖怪鍋_v5_336x420.gif"))
shutil.copy(os.path.join(D, "妖怪鍋", "v5_檢查", "拼回檢查.png"), os.path.join(OUT, "渡劫_拼回檢查_v5.png"))
shutil.copy(os.path.join(D, "妖怪鍋", "v5_檢查", "兩半原尺寸.png"), os.path.join(OUT, "渡劫_兩半原尺寸_v5.png"))

fp = "C:/Windows/Fonts/msjh.ttc"
font = ImageFont.truetype(fp, 24) if os.path.exists(fp) else ImageFont.load_default()
box = (0, 760, 1008, 1260)
a = Image.open(os.path.join(V3, "realm4_第0格.jpg")).crop(box)
b = Image.open(os.path.join(OUT, "realm4_第0格.jpg")).crop(box)
z = Image.new("RGB", (1008, 2 * 500 + 80), (250, 247, 240))
dz = ImageDraw.Draw(z)
dz.text((10, 6), "v4 第 0 格（原尺寸）", fill=(60, 40, 30), font=font)
z.paste(a, (0, 40))
dz.text((10, 546), "v5 第 0 格（原尺寸）", fill=(150, 30, 30), font=font)
z.paste(b, (0, 580))
z.save(os.path.join(OUT, "渡劫第0格放大_v5.jpg"), quality=90)


def probe(p):
    js = json.loads(run(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", p]))
    v = [s for s in js["streams"] if s["codec_type"] == "video"][0]
    na = sum(1 for s in js["streams"] if s["codec_type"] == "audio")
    head = open(p, "rb").read(4096)
    fast = head.find(b"moov") != -1 and (head.find(b"mdat") == -1 or head.find(b"moov") < head.find(b"mdat"))
    return dict(codec=v["codec_name"], profile=v.get("profile"), tag=v.get("codec_tag_string"), size=f"{v['width']}x{v['height']}",
                pix=v["pix_fmt"], fps=v["r_frame_rate"], frames=int(v.get("nb_frames", 0)), dur=round(float(js["format"]["duration"]), 3),
                audio=na, faststart=fast, mb=round(os.path.getsize(p) / 1e6, 2))


def frames(p, n):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-frames:v", str(n), "-vf", "scale=336:420", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(-1, 420, 336, 3).astype(np.float32)


pv3, pv4 = probe(os.path.join(V3, "realm4.mp4")), probe(dst)
lines = ["v4 realm4: " + json.dumps(pv3, ensure_ascii=False), "v5 realm4: " + json.dumps(pv4, ensure_ascii=False)]
diffkeys = [k for k in pv3 if k != "mb" and pv3[k] != pv4[k]]
lines.append("規格不同的欄位：" + ("無" if not diffkeys else ", ".join(diffkeys)))
fr = frames(dst, N)
dif = [float(np.abs(fr[k + 1] - fr[k]).mean()) for k in range(len(fr) - 1)]
sf = frames(SRC, 2 * N)
sd = [float(np.abs(sf[k + 1] - sf[k]).mean()) for k in range(N - 1)]
sseam = float(np.abs(sf[N] - sf[N - 1]).mean())
lines.append(f"成品相鄰差={min(dif):.2f}~{max(dif):.2f} 成品末格接首格={float(np.abs(fr[0] - fr[-1]).mean()):.2f} ｜ "
             f"來源相鄰差={min(sd):.2f}~{max(sd):.2f} 來源接縫（第 71 格接第 72 格）={sseam:.2f} {'OK' if sseam <= max(sd) else '超出'}")
open(os.path.join(OUT, "規格與接縫_渡劫_v5.txt"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("\n".join(lines))
