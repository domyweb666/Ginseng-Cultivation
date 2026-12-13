"""渡劫 v8（一大一小，從 finalize_v6_渡劫.py 複製，比對對象改 v6）：python 分圖層試做-渡劫/工具/finalize_v8_渡劫.py
輸出 妖怪鍋成品/v8/realm4.mp4、realm4_第0格.jpg、realm4_第0格放大_v6對v8.jpg、realm4_規格與接縫.txt
以下是 v6 原說明：妖怪鍋 v6 渡劫（燒焦斷口，從 妖怪鍋成品/工具/finalize_v5_渡劫.py 複製改路徑，比對對象改 v5）：轉 app 規格、出第 0 格、ffprobe 比 v5 規格、算接縫。
在 人蔘精-生圖-2026-12-09/ 底下跑：python 分圖層試做-渡劫/工具/finalize_v6_渡劫.py
輸出到 妖怪鍋成品/v6/（只寫 realm4 開頭的檔）：realm4.mp4、realm4_第0格.jpg、realm4_第0格放大_v5對v6.jpg、realm4_規格與接縫.txt
"""
import os, json, shutil, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

D = os.path.join("分圖層試做-渡劫")
OUT = os.path.join("妖怪鍋成品", "v8")
V3 = os.path.join("妖怪鍋成品", "v6")  # 變數名沿用，實際是上一版 v5
os.makedirs(OUT, exist_ok=True)
SRC = os.path.join(D, "渡劫_待機預覽_v8.mp4")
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

fp = "C:/Windows/Fonts/msjh.ttc"
font = ImageFont.truetype(fp, 24) if os.path.exists(fp) else ImageFont.load_default()
box = (0, 760, 1008, 1260)
a = Image.open(os.path.join(V3, "realm4_第0格.jpg")).crop(box)
b = Image.open(os.path.join(OUT, "realm4_第0格.jpg")).crop(box)
z = Image.new("RGB", (1008, 2 * 500 + 80), (250, 247, 240))
dz = ImageDraw.Draw(z)
dz.text((10, 6), "v6 第 0 格（原尺寸）", fill=(60, 40, 30), font=font)
z.paste(a, (0, 40))
dz.text((10, 546), "v8 第 0 格（原尺寸）", fill=(150, 30, 30), font=font)
z.paste(b, (0, 580))
z.save(os.path.join(OUT, "realm4_第0格放大_v6對v8.jpg"), quality=90)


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
lines = ["v6 realm4: " + json.dumps(pv3, ensure_ascii=False), "v8 realm4: " + json.dumps(pv4, ensure_ascii=False)]
diffkeys = [k for k in pv3 if k != "mb" and pv3[k] != pv4[k]]
lines.append("規格不同的欄位：" + ("無" if not diffkeys else ", ".join(diffkeys)))
fr = frames(dst, N)
dif = [float(np.abs(fr[k + 1] - fr[k]).mean()) for k in range(len(fr) - 1)]
sf = frames(SRC, 2 * N)
sd = [float(np.abs(sf[k + 1] - sf[k]).mean()) for k in range(N - 1)]
sseam = float(np.abs(sf[N] - sf[N - 1]).mean())
lines.append(f"成品相鄰差={min(dif):.2f}~{max(dif):.2f} 成品末格接首格={float(np.abs(fr[0] - fr[-1]).mean()):.2f} ｜ "
             f"來源相鄰差={min(sd):.2f}~{max(sd):.2f} 來源接縫（第 71 格接第 72 格）={sseam:.2f} {'OK' if sseam <= max(sd) else '超出'}")
open(os.path.join(OUT, "realm4_規格與接縫.txt"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("\n".join(lines))
