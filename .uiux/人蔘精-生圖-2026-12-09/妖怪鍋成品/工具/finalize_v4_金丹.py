"""妖怪鍋 v4：只有金丹換成新構圖「咬不動」（2026-12-12）。
2026-12-12 晚改：來源換成圖層修正版（上排前牙疊到人蔘精前面），只覆蓋 v4/realm1.mp4 與 realm1_第0格.jpg
（第一次跑會先把舊的改名成 realm1_舊圖層.mp4、realm1_第0格_舊圖層.jpg）；
手機大小 gif、前後對照（左舊圖層、右新圖層）、規格與接縫都寫在 分圖層試做-金丹v2-咬不動/，v4 其他檔不動。
以下是原本的說明：
在 人蔘精-生圖-2026-12-09/ 底下跑：python 妖怪鍋成品/工具/finalize_v4_金丹.py
- v4/realm1.mp4：從 分圖層試做-金丹v2-咬不動/金丹v2_待機預覽_特效.mp4 取第一輪（96 格、4 秒），
  轉成跟 v3 一樣的規格：HEVC（libx265 crf 20）、hvc1、1008x1260、24fps、yuv420p、無音軌、faststart
- v4/realm1_第0格.jpg：第 0 格（app 靜態墊底圖）
- v4/金丹_前後對照_v3vs咬不動_336x420.gif：左 v3、右新版，手機大小
- v4/規格與接縫_金丹.txt：ffprobe 逐項比 v3 與 v4，加接縫（來源那支第 95 格接第 96 格）
"""
import os, subprocess, json
import numpy as np

OUT = os.path.join("妖怪鍋成品", "v4")
V3 = os.path.join("妖怪鍋成品", "v3", "realm1.mp4")
SRC_DIR = "分圖層試做-金丹v2-咬不動"
SRC = os.path.join(SRC_DIR, "金丹v2_待機預覽_特效_v2圖層.mp4")
os.makedirs(OUT, exist_ok=True)
N = 96


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        raise SystemExit(" ".join(cmd) + "\n" + r.stderr[-1500:])
    return r.stdout


dst = os.path.join(OUT, "realm1.mp4")
for name, old in (("realm1.mp4", "realm1_舊圖層.mp4"), ("realm1_第0格.jpg", "realm1_第0格_舊圖層.jpg")):
    if not os.path.exists(os.path.join(OUT, old)):
        os.rename(os.path.join(OUT, name), os.path.join(OUT, old))
run(["ffmpeg", "-y", "-v", "error", "-i", SRC, "-frames:v", str(N), "-an", "-c:v", "libx265", "-crf", "20", "-preset", "medium",
     "-x265-params", "log-level=error", "-tag:v", "hvc1", "-pix_fmt", "yuv420p", "-movflags", "+faststart", dst])
run(["ffmpeg", "-y", "-v", "error", "-i", dst, "-frames:v", "1", "-q:v", "3", os.path.join(OUT, "realm1_第0格.jpg")])

# 前後對照（左舊圖層、右新圖層，手機大小），放在金丹 v2 資料夾
cmp_gif = os.path.join(SRC_DIR, "金丹_前後對照_舊圖層vs新圖層_336x420.gif")
run(["ffmpeg", "-y", "-v", "error", "-i", os.path.join(OUT, "realm1_舊圖層.mp4"), "-i", dst, "-filter_complex",
     "[0:v]scale=336:420:flags=lanczos,trim=end_frame=96,setpts=PTS-STARTPTS[a];[1:v]scale=336:420:flags=lanczos,trim=end_frame=96,setpts=PTS-STARTPTS[b];"
     "[a][b]hstack=inputs=2,fps=24,split[x][y];[x]palettegen=max_colors=200[p];[y][p]paletteuse=dither=sierra2_4a",
     "-frames:v", str(N), "-loop", "0", cmp_gif])


def probe(p):
    j = json.loads(run(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-count_frames", "-of", "json", p]))
    v = [s for s in j["streams"] if s["codec_type"] == "video"][0]
    a = [s for s in j["streams"] if s["codec_type"] == "audio"]
    head = open(p, "rb").read(4096)
    moov_first = head.find(b"moov") != -1 and (head.find(b"mdat") == -1 or head.find(b"moov") < head.find(b"mdat"))
    return {"codec": v["codec_name"], "profile": v.get("profile"), "tag": v.get("codec_tag_string"), "size": f'{v["width"]}x{v["height"]}',
            "pix_fmt": v["pix_fmt"], "fps": v["r_frame_rate"], "frames": int(v.get("nb_read_frames", 0)),
            "duration": round(float(j["format"]["duration"]), 3), "audio": len(a), "faststart": moov_first,
            "MB": round(os.path.getsize(p) / 1e6, 2)}


def frames(p, n):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-frames:v", str(n), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(-1, 1260, 1008, 3).astype(np.int16)


a, b = probe(V3), probe(dst)
lines = ["項目\tv3 realm1\tv4 realm1（新圖層）\t一樣？"]
for k in a:
    same = "（大小不比）" if k == "MB" else ("一樣" if a[k] == b[k] else "不同")
    lines.append(f"{k}\t{a[k]}\t{b[k]}\t{same}")
fr = frames(dst, N)
adj = [np.abs(fr[i + 1] - fr[i]).mean() for i in range(N - 1)]
seam = np.abs(fr[0] - fr[-1]).mean()
src = frames(SRC, N + 1)  # 來源重播 3 輪，第 96 格就是下一輪第 0 格
sadj = [np.abs(src[i + 1] - src[i]).mean() for i in range(N)]
lines.append(f"成品相鄰差 {min(adj):.2f}~{max(adj):.2f}，成品末格接首格 {seam:.2f}")
lines.append(f"來源相鄰差 {min(sadj[:-1]):.2f}~{max(sadj[:-1]):.2f}，來源第 95 格接第 96 格（接縫） {sadj[-1]:.2f}")
txt = "\n".join(lines)
open(os.path.join(SRC_DIR, "規格與接縫_v2圖層.txt"), "w", encoding="utf-8").write(txt + "\n")
print(txt)
