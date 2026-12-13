"""元嬰 v4：只把角色圖層的藍袍改成朱紅（不用 AI，程式換色）。
用法: python 工具/recolor_robe_v4.py <角色圖層 layer_1.png> <輸出資料夾>
做法：在 Lab 色彩空間裡挑出偏藍的像素（色相 230~320 度、彩度夠），
把色相轉到朱紅（約 36 度，參考第一輪 char_3 的紅衣），彩度放大、亮度微調。
用柔權重（色相、彩度兩邊都漸變），描邊、臉、芽、劍、皮帶這些不偏藍的地方權重是 0，一個像素都不動。
白色的雲紋、滾邊、腰帶留白（「元嬰霧白配紅」），只有白布上偏藍的陰影會跟著暖一點；
另外把袍子上的白色雲紋與滾邊（藍布旁邊的白）帶一點金。
alpha 原封不動，所以輪廓、位置、大小跟舊角色層完全一樣。
"""
import sys, os
import numpy as np, cv2
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
im = np.array(Image.open(src).convert("RGBA"))
rgb, al = im[..., :3], im[..., 3]
f = rgb.astype(np.float32) / 255
lab = cv2.cvtColor(f, cv2.COLOR_RGB2LAB)  # L 0..100, a/b 約 -128..127
L, A, B = lab[..., 0], lab[..., 1], lab[..., 2]
C = np.hypot(A, B)
h = np.degrees(np.arctan2(B, A)) % 360


def ramp(x, a, b):
    return np.clip((x - a) / (b - a), 0, 1)


# 偏藍權重：色相 230~320 度（兩邊各漸變 15 度）、彩度 5~14 漸變
w_hue = ramp(h, 215, 235) * (1 - ramp(h, 315, 335))
w = (w_hue * ramp(C, 5, 14)).astype(np.float32)

RED_H = np.radians(float(os.environ.get("RED_HUE", "40")))
GAIN = float(os.environ.get("RED_GAIN", "2.1"))
newC = np.minimum(C * GAIN, 92)
# 藍布本來就偏亮，朱紅深一點才不會變粉紅：亮的壓多一點，暗的少壓
newL = L * (0.93 - 0.10 * ramp(L, 55, 80))
nA, nB = newC * np.cos(RED_H), newC * np.sin(RED_H)
lab2 = lab.copy()
lab2[..., 0] = L * (1 - w) + newL * w
lab2[..., 1] = A * (1 - w) + nA * w
lab2[..., 2] = B * (1 - w) + nB * w

# 金滾邊：藍布附近、本身是白（亮、彩度低）的地方帶一點金。腰帶那條大白布離藍布遠的中間不會被染到
blue_core = (w > 0.6).astype(np.uint8)
near = cv2.GaussianBlur(cv2.dilate(blue_core, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (17, 17))).astype(np.float32), (0, 0), 3)
whiteish = ramp(L, 62, 80) * (1 - ramp(C, 14, 24)) * (1 - w)
GOLD = float(os.environ.get("GOLD", "1.0"))
wg = np.clip(near * whiteish * GOLD, 0, 1)
gold_a, gold_b = 6.0, 38.0  # 暖金
lab2[..., 1] = lab2[..., 1] * (1 - wg) + gold_a * wg
lab2[..., 2] = lab2[..., 2] * (1 - wg) + gold_b * wg
lab2[..., 0] = lab2[..., 0] * (1 - 0.12 * wg)

rgb2 = np.clip(cv2.cvtColor(lab2, cv2.COLOR_LAB2RGB), 0, 1)
res = np.dstack([(rgb2 * 255 + 0.5).astype(np.uint8), al])
Image.fromarray(res, "RGBA").save(os.path.join(out, "layer_1.png"))
Image.fromarray((w * 255).astype(np.uint8)).save(os.path.join(out, "_換色權重.png"))
print("換色像素（權重>0.5）", int((w > 0.5).sum()), "金邊像素", int((wg > 0.3).sum()))
