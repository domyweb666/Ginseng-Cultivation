"""叫 Gemini Nano Banana 3 把一張圖拆成多個圖層。
用法: python gemini_layers.py <原圖> <指令.txt> <輸出資料夾> [長寬比 4:5] [解析度 2K]
金鑰：先讀 ../.env 的 GEMINI_API_KEY，空的就用系統環境變數 GOOGLE_API_KEY。
輸出：layer_0.png（補好洞的背景）、layer_1.png…（透明圖層），順序照回應。
"""
import base64, json, os, sys, urllib.request, urllib.error

src, prompt_path, out = sys.argv[1:4]
aspect = sys.argv[4] if len(sys.argv) > 4 else "4:5"
size = sys.argv[5] if len(sys.argv) > 5 else "2K"
os.makedirs(out, exist_ok=True)


def load_key():
    env_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".env")
    if os.path.exists(env_path):
        for line in open(env_path, encoding="utf-8"):
            line = line.strip()
            if line.startswith("GEMINI_API_KEY="):
                k = line.split("=", 1)[1].strip()
                if k:
                    return k
    k = os.environ.get("GOOGLE_API_KEY", "").strip()
    if not k:
        raise SystemExit("找不到金鑰：.env 的 GEMINI_API_KEY 和系統的 GOOGLE_API_KEY 都是空的")
    return k


prompt = open(prompt_path, encoding="utf-8").read().strip()
if not prompt:
    raise SystemExit("指令檔是空的")
img_b64 = base64.b64encode(open(src, "rb").read()).decode()
body = {
    "model": "gemini-nano-banana-3",
    "input": [
        {"type": "image", "mime_type": "image/png", "data": img_b64},
        {"type": "text", "text": prompt},
    ],
    "generation_config": {"thinking_level": "high"},
    "response_format": {"type": "image", "aspect_ratio": aspect, "mime_type": "image/png", "image_size": size},
}
req = urllib.request.Request(
    "https://generativelanguage.googleapis.com/v1beta/interactions",
    data=json.dumps(body).encode(),
    method="POST",
    headers={"x-goog-api-key": load_key(), "Content-Type": "application/json", "Api-Revision": "2026-05-20"},
)
try:
    resp = urllib.request.urlopen(req, timeout=600)
except urllib.error.HTTPError as e:
    raise SystemExit(f"API 錯誤 {e.code}: {e.read()[:800].decode(errors='replace')}")
data = json.load(resp)
# 原始回應去掉圖片內容後存起來，方便查
def strip(o):
    if isinstance(o, dict):
        # 圖片 data 和 thinking 的 signature 都很長（一次回應可到 100 MB 以上），一律省略
        return {k: (f"<{len(v)} 字省略>" if isinstance(v, str) and len(v) > 2000 else strip(v)) for k, v in o.items()}
    if isinstance(o, list):
        return [strip(x) for x in o]
    return o
json.dump(strip(data), open(os.path.join(out, "_response.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

n = 0
for step in data.get("steps", []):
    if step.get("type") != "model_output":
        continue
    for c in step.get("content", []):
        if c.get("type") == "image" and c.get("data"):
            open(os.path.join(out, f"layer_{n}.png"), "wb").write(base64.b64decode(c["data"]))
            n += 1
        elif c.get("type") == "text":
            print("模型文字:", c.get("text", "")[:500])
if n == 0:
    raise SystemExit("回應裡沒有圖片，看 _response.json")
print("拿到圖層數", n)
