"""用 SAM 2.1 照點位切遮罩。
用法: python seg.py <原圖> <輸出資料夾> <設定.json>
設定.json: {"角色": {"pos": [[x,y],...], "neg": [[x,y],...], "box": [x0,y0,x1,y1] 可省略}, ...}
"""
import json, sys, os
import numpy as np, torch
from PIL import Image
from transformers import Sam2Model, Sam2Processor

src, out, cfgp = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(out, exist_ok=True)
cfg = json.load(open(cfgp, encoding="utf-8"))
img = Image.open(src).convert("RGB")
mid = "facebook/sam2.1-hiera-large"
proc = Sam2Processor.from_pretrained(mid)
model = Sam2Model.from_pretrained(mid).to("cuda").eval()

for name, c in cfg.items():
    pts = c["pos"] + c.get("neg", [])
    labels = [1] * len(c["pos"]) + [0] * len(c.get("neg", []))
    kw = dict(images=img, input_points=[[pts]], input_labels=[[labels]], return_tensors="pt")
    if "box" in c:
        kw["input_boxes"] = [[c["box"]]]
    inputs = proc(**kw).to("cuda")
    with torch.no_grad():
        o = model(**inputs, multimask_output=False)
    masks = proc.post_process_masks(o.pred_masks.cpu(), inputs["original_sizes"])[0]
    m = masks[0, 0].numpy() > 0
    score = float(o.iou_scores[0, 0, 0])
    Image.fromarray((m * 255).astype(np.uint8)).save(f"{out}/mask_{name}.png")
    a = np.array(img).astype(float)
    a[~m] = a[~m] * 0.25
    Image.fromarray(a.astype(np.uint8)).save(f"{out}/check_{name}.jpg", quality=80)
    print(name, "score", round(score, 3), "pixels", int(m.sum()))
