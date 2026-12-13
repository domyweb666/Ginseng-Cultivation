"""v8 元嬰（壓扁更大，2026-12-12，從 finalize_v6_元嬰.py 複製）：輸出 妖怪鍋成品/v8/realm2.mp4、realm2_第0格.jpg、realm2_壓扁最大格.jpg，跟 v6/realm2.mp4 比 ffprobe。
以下是 v6 原說明：v6 元嬰（往下踹，2026-12-12）：轉 app 規格輸出 妖怪鍋成品/v6/realm2.mp4、realm2_第0格.jpg，跟 v5/realm2.mp4 比 ffprobe、算接縫。從 finalize_v5_元嬰.py 複製。
（從 妖怪鍋成品/工具/finalize_v4_元嬰.py 複製，放在元嬰自己的工具資料夾）
規格照 finalize_v3.py：HEVC（libx265 crf 20）、hvc1、1008x1260、24fps、yuv420p、無音軌、faststart、72 格。
只動元嬰的檔（同資料夾有別的代理在做別境），比對結果寫 v6/realm2_規格與接縫.txt。
在 人蔘精-生圖-2026-12-09/ 跑：python 分圖層試做-元嬰/工具/finalize_v6_元嬰.py
"""
import os, subprocess, json
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "妖怪鍋成品", "v8")
os.makedirs(OUT, exist_ok=True)
SRC = os.path.join(ROOT, "分圖層試做-元嬰", "元嬰_待機預覽_v8.mp4")
N = 72


def run(cmd):
    r = subprocess.run(cmd, capture_output=True)
    if r.returncode != 0:
        raise SystemExit(r.stderr.decode("utf-8", "replace"))
    return r.stdout.decode("utf-8", "replace")


dst = os.path.join(OUT, "realm2.mp4")
run(["ffmpeg", "-y", "-v", "error", "-i", SRC, "-frames:v", str(N), "-an", "-c:v", "libx265", "-crf", "20", "-preset", "medium",
     "-x265-params", "log-level=error", "-tag:v", "hvc1", "-pix_fmt", "yuv420p", "-movflags", "+faststart", dst])
run(["ffmpeg", "-y", "-v", "error", "-i", dst, "-frames:v", "1", "-q:v", "3", os.path.join(OUT, "realm2_第0格.jpg")])
run(["ffmpeg", "-y", "-v", "error", "-i", dst, "-vf", "select=eq(n\\,3)", "-frames:v", "1", "-q:v", "3", os.path.join(OUT, "realm2_壓扁最大格.jpg")])


def frames(p, n=None):
    cmd = ["ffmpeg", "-v", "error", "-i", p] + (["-frames:v", str(n)] if n else []) + ["-vf", "scale=336:420", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    raw = subprocess.run(cmd, capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(-1, 420, 336, 3).astype(np.float32)


def spec(p, srcp):
    js = json.loads(run(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", p]))
    v = [s for s in js["streams"] if s["codec_type"] == "video"][0]
    na = sum(1 for s in js["streams"] if s["codec_type"] == "audio")
    head = open(p, "rb").read(4096)
    fast = head.find(b"moov") != -1 and (head.find(b"mdat") == -1 or head.find(b"moov") < head.find(b"mdat"))
    fr = frames(p)
    dif = [float(np.abs(fr[k + 1] - fr[k]).mean()) for k in range(len(fr) - 1)]
    seam = float(np.abs(fr[0] - fr[-1]).mean())
    sf = frames(srcp, 2 * len(fr))
    n_ = len(fr)
    sd = [float(np.abs(sf[k + 1] - sf[k]).mean()) for k in range(n_ - 1)]
    sseam = float(np.abs(sf[n_] - sf[n_ - 1]).mean())
    return (f"{v['codec_name']} {v.get('profile')} tag={v.get('codec_tag_string')} {v['width']}x{v['height']} "
            f"{v['pix_fmt']} {v['r_frame_rate']} 格數={len(fr)} 秒={float(js['format']['duration']):.3f} 音軌={na} faststart={fast} "
            f"大小={os.path.getsize(p) / 1e6:.2f}MB 成品相鄰差={min(dif):.2f}~{max(dif):.2f} 成品末格接首格={seam:.2f} ｜ "
            f"來源相鄰差={min(sd):.2f}~{max(sd):.2f} 來源接縫={sseam:.2f} {'OK' if sseam <= max(sd) else '超出'}")


lines = [
    "v6 realm2 元嬰: " + spec(os.path.join(ROOT, "妖怪鍋成品", "v6", "realm2.mp4"),
                              os.path.join(ROOT, "分圖層試做-元嬰", "元嬰_待機預覽_v6.mp4")),
    "v8 realm2 元嬰: " + spec(dst, SRC),
]
print("\n".join(lines))
open(os.path.join(OUT, "realm2_規格與接縫.txt"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
