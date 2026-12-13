"""叫 Gemini Nano Banana 3（可餵多張參考圖）。gemini_layers.py 的多圖版。
用法: python gem.py <指令.txt> <輸出資料夾> <長寬比> <解析度> <圖1> [圖2 ...]
金鑰：人蔘精-生圖-2026-12-09/.env 的 GEMINI_API_KEY，空的就用 GOOGLE_API_KEY。
輸出：layer_0.png、layer_1.png…（照回應順序）、_response.json（去掉圖片內容）。
"""
import base64, json, os, sys, urllib.request, urllib.error

prompt_path, out, aspect, size = sys.argv[1:5]
imgs = sys.argv[5:]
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
        raise SystemExit("找不到金鑰")
    return k


prompt = open(prompt_path, encoding="utf-8").read().strip()
inp = []
for p in imgs:
    mime = "image/jpeg" if p.lower().endswith((".jpg", ".jpeg")) else "image/png"
    inp.append({"type": "image", "mime_type": mime, "data": base64.b64encode(open(p, "rb").read()).decode()})
inp.append({"type": "text", "text": prompt})
body = {
    "model": "gemini-nano-banana-3",
    "input": inp,
    "generation_config": {"thinking_level": "high"},
    "response_format": {"type": "image", "aspect_ratio": aspect, "mime_type": "image/png", "image_size": size},
}
req = urllib.request.Request(
    "https://generativelanguage.googleapis.com/v1beta/interactions",
    data=json.dumps(body).encode(), method="POST",
    headers={"x-goog-api-key": load_key(), "Content-Type": "application/json", "Api-Revision": "2026-05-20"},
)
try:
    resp = urllib.request.urlopen(req, timeout=900)
except urllib.error.HTTPError as e:
    raise SystemExit(f"API 錯誤 {e.code}: {e.read()[:800].decode(errors='replace')}")
data = json.load(resp)


def strip(o):
    if isinstance(o, dict):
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
print("拿到圖數", n, "用量", json.dumps(data.get("usage", {}), ensure_ascii=False)[:400])
