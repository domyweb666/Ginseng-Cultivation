"""妖怪鍋 v5（只改化神，從 妖怪鍋成品/工具/finalize_v4_飛升.py 複製改的）：轉成 app 規格輸出到 妖怪鍋成品/v5/realm3.mp4，ffprobe 跟 v3/realm3.mp4 逐項比，算接縫，寫進 v5/realm3_規格與接縫.txt。
在 人蔘精-生圖-2026-12-09/ 底下跑：python 分圖層試做-化神/工具/finalize_v5_化神.py
"""
import os, json, shutil, subprocess
import numpy as np

OUT = os.path.join("妖怪鍋成品", "v5")
os.makedirs(OUT, exist_ok=True)
D = "分圖層試做-化神"
SRC = os.path.join(D, "化神_待機預覽_特效_妖怪鍋_v5.mp4")
OLD = os.path.join("妖怪鍋成品", "v3", "realm3.mp4")
N = 96  # 4 秒 x 24


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        raise SystemExit(" ".join(cmd) + "\n" + r.stderr[-1500:])
    return r.stdout


dst = os.path.join(OUT, "realm3.mp4")
run(["ffmpeg", "-y", "-v", "error", "-i", SRC, "-frames:v", str(N), "-an", "-c:v", "libx265", "-crf", "20", "-preset", "medium",
     "-x265-params", "log-level=error", "-tag:v", "hvc1", "-pix_fmt", "yuv420p", "-movflags", "+faststart", dst])
run(["ffmpeg", "-y", "-v", "error", "-i", dst, "-frames:v", "1", "-q:v", "3", os.path.join(OUT, "realm3_第0格.jpg")])


def probe(p):
    js = json.loads(run(["ffprobe", "-v", "error", "-count_frames", "-show_streams", "-show_format", "-of", "json", p]))
    v = [s for s in js["streams"] if s["codec_type"] == "video"][0]
    head = open(p, "rb").read(4096)
    fast = head.find(b"moov") != -1 and (head.find(b"mdat") == -1 or head.find(b"moov") < head.find(b"mdat"))
    return {"codec": v["codec_name"], "profile": v.get("profile"), "tag": v.get("codec_tag_string"), "size": f"{v['width']}x{v['height']}",
            "pix_fmt": v["pix_fmt"], "fps": v["r_frame_rate"], "frames": v.get("nb_read_frames"), "sec": round(float(js["format"]["duration"]), 3),
            "audio": sum(1 for s in js["streams"] if s["codec_type"] == "audio"), "faststart": fast}


def frames(p, n):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-frames:v", str(n), "-vf", "scale=336:420", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(-1, 420, 336, 3).astype(np.float32)


a, b = probe(dst), probe(OLD)
lines = [f"{k}: v5={a[k]} v3={b[k]} {'同' if a[k] == b[k] else '不同'}" for k in a]
lines.append(f"大小: v5={os.path.getsize(dst) / 1e6:.2f}MB v3={os.path.getsize(OLD) / 1e6:.2f}MB")
sf = frames(SRC, 2 * N)  # 來源重播三輪，第 N-1 格接第 N 格就是接縫
sd = [float(np.abs(sf[k + 1] - sf[k]).mean()) for k in range(N - 1)]
seam = float(np.abs(sf[N] - sf[N - 1]).mean())
same = float(np.abs(sf[N] - sf[0]).mean())
lines.append(f"接縫（來源）: 相鄰差 {min(sd):.2f}~{max(sd):.2f}，第 95 格接第 96 格 {seam:.2f} {'OK' if seam <= max(sd) else '超出'}；第 96 格跟第 0 格差 {same:.2f}（重播是同一格）")
fr = frames(dst, N)
dif = [float(np.abs(fr[k + 1] - fr[k]).mean()) for k in range(N - 1)]
lines.append(f"成品: 相鄰差 {min(dif):.2f}~{max(dif):.2f}，末格接首格 {float(np.abs(fr[0] - fr[-1]).mean()):.2f}（關鍵格對預測格，壓縮雜訊多 0.5～1 屬正常）")
open(os.path.join(OUT, "realm3_規格與接縫.txt"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("\n".join(lines))
