"""路 B：ChatGPT 畫的「拆分部件表」→ 逐塊對位回 A-pose 全身圖 → Rigby2D 要的圖層。

用法：python align_parts.py <A-pose 透明底.png> <部件表透明底.png> <圖層輸出資料夾> <設定.json>

做法：
1. 部件表照連通區塊切開，每塊照「在全身圖上大概在哪」認名字（設定檔 parts_guess）。
2. 每塊在全身圖上找最像的位置：縮放 0.8～1.2、旋轉（手、袖子、根鬚 ±40 度，其他 ±10 度）、平移都試一遍，
   比的是部件每個像素跟全身圖同位置的顏色差（全身圖透明的地方當洋紅，放到背景上會被扣分）。
3. 把對到的縮放、旋轉、位移寫進對位報告，並存成跟全身圖同尺寸的透明圖層。

ChatGPT 的部件跟全身圖不是同一次畫的，形狀本來就有差，所以會另外算「對到之後還有多少像素對不上」。
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage

DOWN = 2   # 先縮一半找，再在原尺寸微調


def load(p):
    return np.asarray(Image.open(p).convert('RGBA'))


def transform(part, scale, rot):
    """部件（RGBA 裁切）縮放＋旋轉，回傳新 RGBA 與錨點（原中心）在新圖的位置。最近鄰，保留像素邊。"""
    h, w = part.shape[:2]
    M = cv2.getRotationMatrix2D((w / 2, h / 2), rot, scale)
    cos, sin = abs(M[0, 0]), abs(M[0, 1])
    nw, nh = int(h * sin + w * cos) + 2, int(h * cos + w * sin) + 2
    M[0, 2] += nw / 2 - w / 2
    M[1, 2] += nh / 2 - h / 2
    out = cv2.warpAffine(part, M, (nw, nh), flags=cv2.INTER_NEAREST, borderValue=(0, 0, 0, 0))
    return out, (nw / 2, nh / 2)


def search(target, part, guess, radius, scales, rots, down):
    """在 target（RGB，透明處已填洋紅）上找部件最像的地方。回傳 (分數, scale, rot, 左上角 x, y)。"""
    best = None
    tsm = cv2.resize(target, (target.shape[1] // down, target.shape[0] // down), interpolation=cv2.INTER_AREA) if down > 1 else target
    for s in scales:
        for r in rots:
            t, _ = transform(part, s, r)
            if down > 1:
                t = cv2.resize(t, (max(1, t.shape[1] // down), max(1, t.shape[0] // down)), interpolation=cv2.INTER_NEAREST)
            th, tw = t.shape[:2]
            gx, gy = guess[0] / down - tw / 2, guess[1] / down - th / 2
            rr = radius / down
            x0, y0 = int(max(0, gx - rr)), int(max(0, gy - rr))
            x1, y1 = int(min(tsm.shape[1], gx + rr + tw)), int(min(tsm.shape[0], gy + rr + th))
            win = tsm[y0:y1, x0:x1]
            if win.shape[0] < th or win.shape[1] < tw:
                continue
            mask = (t[..., 3] > 0).astype(np.float32)
            n = mask.sum()
            if n < 10:
                continue
            res = cv2.matchTemplate(win.astype(np.float32), t[..., :3].astype(np.float32), cv2.TM_SQDIFF,
                                    mask=np.dstack([mask] * 3))
            res[~np.isfinite(res)] = np.inf
            mn, _, loc, _ = cv2.minMaxLoc(res)
            score = mn / n
            if best is None or score < best[0]:
                best = (score, s, r, (x0 + loc[0]) * down, (y0 + loc[1]) * down)
    return best


def main(apose_path, parts_path, out_dir, cfg_path):
    cfg = json.load(open(cfg_path, encoding='utf-8'))
    os.makedirs(out_dir, exist_ok=True)
    A = load(apose_path)
    H, W = A.shape[:2]
    target = np.where(A[..., 3:] > 0, A[..., :3], np.array([255, 0, 255], np.uint8)).astype(np.uint8)
    P = load(parts_path)
    lab, n = ndimage.label(P[..., 3] > 0)
    blobs = [(i + 1, s) for i, s in enumerate(ndimage.find_objects(lab)) if (lab[s] == i + 1).sum() >= 300]

    guess = cfg['parts_guess']           # 名字 → [x, y]：部件在部件表上的大概中心
    where = cfg['apose_guess']           # 名字 → [x, y]：部件在全身圖上的大概中心
    loose = set(cfg.get('loose_rotation', []))
    report, placed, blobs_center = [], {}, {}   # blobs_center：名字 → 部件表中心、裁切、位置、縮放、旋轉
    for name, (px, py) in guess.items():
        # 部件表上離這個點最近的區塊
        def dist(b):
            s = b[1]
            cx, cy = (s[1].start + s[1].stop) / 2, (s[0].start + s[0].stop) / 2
            return (cx - px) ** 2 + (cy - py) ** 2
        idx, s = min(blobs, key=dist)
        crop = P[s].copy()
        crop[lab[s] != idx] = 0
        if name in cfg.get('place', {}):   # 閉眼：跟睜眼長得不一樣，比不出位置；直接蓋在全身圖的眼睛上，縮放跟頭一樣
            sc, rt = blobs_center['head'][5], blobs_center['head'][6]
            t, _ = transform(crop, sc, rt)
            cx, cy = cfg['place'][name]
            score, x, y = 0.0, int(round(cx - t.shape[1] / 2)), int(round(cy - t.shape[0] / 2))
        elif name in cfg.get('fit_bbox', {}):   # 形狀跟全身圖差太多（根鬚）：照全身圖上的外框對齊大小與中心
            bx0, by0, bx1, by1 = cfg['fit_bbox'][name]
            ch, cw = crop.shape[:2]
            sc, rt = ((bx1 - bx0) / cw + (by1 - by0) / ch) / 2, 0.0
            t, _ = transform(crop, sc, rt)
            score, x, y = 0.0, int(round((bx0 + bx1) / 2 - t.shape[1] / 2)), int(round((by0 + by1) / 2 - t.shape[0] / 2))
        else:
          rots = np.arange(-40, 41, 4) if name in loose else np.arange(-10, 11, 2.5)
          # 根鬚跟頭同色，會被吸到頭上：比對時把已經放好的頭當成背景
          tgt = target.copy()
          for other in cfg.get('avoid', {}).get(name, []):
              tgt[placed[other][..., 3] > 0] = (255, 0, 255)
          b = search(tgt, crop, where[name], 140, np.arange(*cfg.get('scales', [0.8, 1.2]), 0.04), rots, DOWN)
          # 原尺寸微調
          sc, rt = b[1], b[2]
          fine = search(tgt, crop, _center(crop, sc, rt, b[3], b[4]), 8,
                        np.arange(sc - 0.03, sc + 0.031, 0.01), np.arange(rt - 2, rt + 2.1, 1), 1)
          score, sc, rt, x, y = fine
        blobs_center[name] = ((s[1].start + s[1].stop) / 2, (s[0].start + s[0].stop) / 2, crop, x, y, sc, rt)
        t, _ = transform(crop, sc, rt)
        layer = np.zeros_like(A)
        th, tw = t.shape[:2]
        ys, xs = slice(max(0, y), min(H, y + th)), slice(max(0, x), min(W, x + tw))
        sub = t[ys.start - y:ys.stop - y, xs.start - x:xs.stop - x]
        layer[ys, xs] = np.where(sub[..., 3:] > 0, sub, layer[ys, xs])
        placed[name] = layer
        m = layer[..., 3] > 0
        on_bg = (m & (A[..., 3] == 0)).sum() / max(1, m.sum())
        diff = np.abs(layer[..., :3].astype(int) - A[..., :3].astype(int)).sum(-1)
        close = (m & (A[..., 3] > 0) & (diff < 90)).sum() / max(1, m.sum())
        report.append(dict(name=name, scale=round(float(sc), 3), rotate=round(float(rt), 1), x=int(x), y=int(y),
                           same_color=round(float(close), 2), off_body=round(float(on_bg), 2), err=round(float(score), 1)))
        print(report[-1])
        Image.fromarray(layer, 'RGBA').save(os.path.join(out_dir, name + '.png'))
    json.dump(report, open(os.path.join(out_dir, '對位報告.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


def _center(crop, sc, rt, x, y):
    t, _ = transform(crop, sc, rt)
    return (x + t.shape[1] / 2, y + t.shape[0] / 2)


if __name__ == '__main__':
    main(*sys.argv[1:5])
