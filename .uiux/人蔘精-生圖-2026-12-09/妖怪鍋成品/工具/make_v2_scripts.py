"""妖怪鍋 v2：從各境的 _妖怪鍋.py 複製一份 _妖怪鍋_v2.py，插入鍋子的小動畫（2026-12-12）。
在 人蔘精-生圖-2026-12-09/ 底下跑：python 妖怪鍋成品/工具/make_v2_scripts.py [境界…]
輸出名改成 _妖怪鍋_v2；前後對照 gif 左邊是上一輪妖怪鍋、右邊是 v2；檢查格放 檢查格_妖怪鍋_v2/。
"""
import os, sys

HEAD = '''import sys as _sys
_sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "妖怪鍋成品", "工具"))
import monster_fx as mfx
'''


def rename(s, realm):
    s = s.replace('"檢查格_妖怪鍋"', '"檢查格_妖怪鍋_v2"')
    s = s.replace(f'"{realm}_待機預覽_特效_336x420.gif"', f'"{realm}_待機預覽_特效_妖怪鍋_336x420.gif"')  # 對照左邊：上一輪妖怪鍋
    s = s.replace(f"{realm}_待機預覽_特效_妖怪鍋.mp4", f"{realm}_待機預覽_特效_妖怪鍋_v2.mp4")
    s = s.replace(f'"{realm}_待機預覽_特效_妖怪鍋_336x420.gif")\n', f'"{realm}_待機預覽_特效_妖怪鍋_v2_336x420.gif")\n', 1)
    s = s.replace(f"{realm}_前後對照_妖怪鍋_336x420.gif", f"{realm}_前後對照_妖怪鍋_v2_336x420.gif")
    return s


def rep(s, a, b):
    assert s.count(a) == 1, (a[:80], s.count(a))
    return s.replace(a, b)


JOBS = {}

# ---------------- 元嬰：蚊香眼轉、舌頭跟著晃、被踩那下鍋身壓扁回彈 ----------------
def yuanying(s):
    s = rep(s, 'print("鍋口前緣", int((pot_front[..., 3] > 0.5).sum()), "鍋前塵土", int((dust_front[..., 3] > 0.5).sum()))\n',
            'print("鍋口前緣", int((pot_front[..., 3] > 0.5).sum()), "鍋前塵土", int((dust_front[..., 3] > 0.5).sum()))\n' + HEAD + '''
# ===== 妖怪鍋 v2：鍋子的小動畫 =====
pot_plain = gem("gemini分層_鍋子", 1)  # 沒有臉的舊鍋，舌頭動的時候墊在底下
front_ratio = np.clip(pot_front[..., 3] / np.maximum(pot[..., 3], 1e-3), 0, 1)[..., None]
EYES = [((545.0, 1595.0), 80.0), ((950.0, 1590.0), 72.0)]  # 蚊香眼圓心、半徑（1792x2240）
TONGUE_ROOT = (497.0, 1462.0)
_tm = mfx.soft_ellipse(H, W, (428.0, 1482.0), 104.0, 66.0, 6.0)
_rgb = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0)
_pink = ((_rgb[..., 0] > 0.55) & (_rgb[..., 0] - _rgb[..., 1] > 0.15) & (_rgb[..., 2] > 0.3) & (_tm > 0.3)).astype(np.uint8)
_pink = cv2.morphologyEx(_pink, cv2.MORPH_CLOSE, disk(5))
_n, _lab, _st, _ = cv2.connectedComponentsWithStats(_pink)
_pink = (_lab == 1 + int(np.argmax(_st[1:, cv2.CC_STAT_AREA]))).astype(np.uint8) if _n > 1 else _pink
_cn, _ = cv2.findContours(_pink, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
_pink = np.zeros_like(_pink)
cv2.drawContours(_pink, _cn, -1, 1, -1)
tongue_m = cv2.GaussianBlur(cv2.dilate(_pink, disk(11)).astype(np.float32), (0, 0), 1.5)  # 舌頭（粉紅色那塊＋一圈描邊）
SQ_C = (659.0, 1999.0)  # 鍋底中間，壓扁時這裡不動
STOMP_T = 0.72  # 角色往下壓最低那下（fy 最大在 t=0.75）前一點


def pot_v2(t):
    p = pot
    for c, r in EYES:  # 蚊香眼一輪轉兩圈
        p = mfx.rotate_in_circle(p, c, r, -720 * t)
    d = (t - STOMP_T) % 1.0
    v = math.exp(-6 * d) * math.cos(6 * math.pi * d)  # 被踩一下、彈兩下
    tang = 6 * math.sin(2 * math.pi * 2 * t) + 10 * v  # 舌頭平常晃，被踩那下甩一大下
    moved = mfx.warp(p * tongue_m[..., None], TONGUE_ROOT, -tang)
    p = mfx.replace_region(p, pot_plain, tongue_m, moved)
    sx, sy = 1 + 0.035 * v, 1 - 0.06 * v
    return mfx.warp(p, SQ_C, 0, sx, sy), mfx.warp(p * front_ratio, SQ_C, 0, sx, sy)
''')
    s = rep(s, "    over(f, pot)\n", "    POT_T, POTF_T = pot_v2(t)\n    over(f, POT_T)\n")
    s = rep(s, "    over(f, pot_front)\n", "    over(f, POTF_T)\n")
    return s


# ---------------- 飛升：睡臉呼吸、飄出 Z ----------------
def feisheng(s):
    s = rep(s, "# 絲帶：繞著身體，有幾段在本體前面\n", HEAD + '''
# ===== 妖怪鍋 v2：睡著的鍋子呼吸，飄出 Z =====
BREATH_C = (534.0, 1182.0)  # 鍋底中間
Z_FROM = (805.0, 975.0)


def body_v2(t):
    br = math.sin(2 * math.pi * t - 0.5)  # 一輪吸吐一次
    pt = mfx.warp(pot, BREATH_C, 0, 1 + 0.022 * br, 1 + 0.032 * br)
    pc = stack(pt * (1 - w_pot), cloud, pt * w_pot)
    return stack(pc * (1 - w_pc), char, pc * w_pc)


def draw_z(f, t, fy):
    for k, (ph, sz) in enumerate(((0.0, 46.0), (0.5, 62.0))):
        u = (t - ph) % 1.0
        if u > 0.8:
            continue
        v = u / 0.8
        a = min(1.0, v / 0.15) * (1 - max(0.0, (v - 0.6) / 0.4))
        x = Z_FROM[0] + 110 * v + 10 * math.sin(2 * math.pi * v)
        y = Z_FROM[1] + fy - 170 * v
        mfx.z_letter(f, x, y, sz * (0.6 + 0.5 * v), a, -12 + 8 * math.sin(2 * math.pi * v))


''' + "# 絲帶：繞著身體，有幾段在本體前面\n")
    s = rep(s, "    over(f, remap(body, xx - sdx, yy - sdy - fy))\n", "    over(f, remap(body_v2(t), xx - sdx, yy - sdy - fy))\n    draw_z(f, t, fy)\n")
    return s


JOBS["元嬰"] = ("anim_yuanying_妖怪鍋.py", yuanying)
JOBS["飛升"] = ("anim_feisheng_妖怪鍋.py", feisheng)


# ---------------- 金丹：偶爾眨眼、舌頭吐縮、眼淚滴一顆 ----------------
def jindan(s):
    s = rep(s, "pot = gem(MDIR, 2)\n", "pot = gem(MDIR, 2)\n" + HEAD + """
# ===== 妖怪鍋 v2：鍋子的小動畫 =====
pot_closed = gem(os.path.join("妖怪鍋", "鍋子圖層_v2閉眼"), 2)  # Gemini 畫的閉眼關鍵格（其他地方跟 pot 一樣）
pot_plain = gem("gemini分層_場景", 2)  # 沒有臉的舊鍋，舌頭縮進去時墊在底下
TONGUE_ROOT = (1125.0, 1442.0)
_tm = mfx.soft_ellipse(H, W, (1112.0, 1466.0), 62.0, 44.0, 5.0)
_rgb = np.where(pot[..., 3:4] > 0, pot[..., :3] / np.maximum(pot[..., 3:4], 1e-3), 0)
_pink = ((_rgb[..., 0] > 0.55) & (_rgb[..., 0] - _rgb[..., 1] > 0.15) & (_rgb[..., 2] > 0.3) & (_tm > 0.3)).astype(np.uint8)
_pink = cv2.morphologyEx(_pink, cv2.MORPH_CLOSE, disk(5))
_n, _lab, _st, _ = cv2.connectedComponentsWithStats(_pink)
_pink = (_lab == 1 + int(np.argmax(_st[1:, cv2.CC_STAT_AREA]))).astype(np.uint8) if _n > 1 else _pink
_cn, _ = cv2.findContours(_pink, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
_pink = np.zeros_like(_pink)
cv2.drawContours(_pink, _cn, -1, 1, -1)
tongue_m = cv2.GaussianBlur(cv2.dilate(_pink, disk(11)).astype(np.float32), (0, 0), 1.5)  # 舌頭（粉紅色那塊＋一圈描邊）
TEARS = [((1050.0, 1668.0), 0.50), ((1533.0, 1660.0), 0.02)]  # 淚從哪個眼角滴、一輪裡第幾刻開始


def pot_v2(t):
    b = mfx.pulse(t, 0.30, 0.012, 0.03, 0.022)  # 一輪眨一次眼（約 0.15 秒閉著）
    p = pot * (1 - b) + pot_closed * b
    sy = 0.5 + 0.5 * (0.5 + 0.5 * math.cos(2 * math.pi * t))  # 舌頭慢慢縮到一半再吐出來
    moved = mfx.warp(p * tongue_m[..., None], TONGUE_ROOT, 0, 1.0, sy)
    return mfx.replace_region(p, pot_plain, tongue_m, moved)


def draw_tears(f, t):
    for (x, y), t0 in TEARS:
        u = (t - t0) % 1.0
        if u > 0.4:
            continue
        v = u / 0.4
        a = min(1.0, v / 0.12) * (1 - max(0.0, (v - 0.7) / 0.3))
        mfx.teardrop(f, x, y + 170 * v * v, 50 * (1 + 0.15 * v), a)
""")
    s = rep(s, "    over(f, remap(pot, mx + rip, my))\n", "    over(f, remap(pot_v2(t), mx + rip, my))\n    draw_tears(f, t)\n")
    return s


# ---------------- 渡劫：兩半各自抖、哭嘴一開一合、噴淚一陣一陣 ----------------
def dujie(s):
    s = rep(s, "PL_C, PR_C = center_of(pot_l), center_of(pot_r)\n", "PL_C, PR_C = center_of(pot_l), center_of(pot_r)\n" + HEAD + """
# ===== 妖怪鍋 v2：鍋子的小動畫 =====
_cd = os.path.join("妖怪鍋", "鍋子圖層_v2閉嘴")  # Gemini 畫的閉嘴關鍵格
pl_closed, pr_closed = gem(1, _cd), gem(2, _cd)
MOUTH_L = mfx.soft_ellipse(H, W, (158.0, 1248.0), 66.0, 54.0, 6.0)[..., None]
MOUTH_R = mfx.soft_ellipse(H, W, (968.0, 1250.0), 60.0, 54.0, 6.0)[..., None]
EYE_L, EYE_R = (78.0, 1160.0), (1052.0, 1160.0)  # 眼角（淚從這裡噴）
SOBS = 3  # 一輪哭三聲


def sob(t, ph):
    # 0 = 嘴閉、1 = 嘴張最大；張的時間長、閉一下就又張
    # 開合只用一兩格換過去（第一版慢慢淡化，半開半閉時兩張嘴疊在一起像殘影）
    return mfx.smooth01((0.5 + 0.5 * math.cos(2 * math.pi * (SOBS * t + ph)) - 0.3) / 0.07)


def _jit(t, k, ph, amp):
    return amp * math.sin(2 * math.pi * k * t + ph)


def halves_v2(t, s):
    out = []
    for side, (p, pc, M, piv, ph, k) in enumerate(((pot_l, pl_closed, MOUTH_L, PL_C, 0.0, 17), (pot_r, pr_closed, MOUTH_R, PR_C, 0.33, 19))):
        o = sob(t, ph)
        lay = p * (1 - M * (1 - o)) + pc * M * (1 - o)
        sg = -1 if side == 0 else 1
        rot = sg * 3 * s + _jit(t, k, ph * 6, 2.2 * (0.35 + 0.65 * o))
        tx = sg * 12 * s + _jit(t, k + 2, ph * 6 + 1, 7 * (0.35 + 0.65 * o))
        ty = 5 * s + _jit(t, k - 3, ph * 6 + 2, 4 * (0.35 + 0.65 * o))
        out.append((lay, piv, rot, tx, ty, o, ph))
    return out


def _pt(p, piv, rot, tx, ty):
    c, sn = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    dx, dy = p[0] - piv[0], p[1] - piv[1]
    return piv[0] + c * dx - sn * dy + tx, piv[1] + sn * dx + c * dy + ty


def draw_sob_tears(f, t, halves):
    for side, (lay, piv, rot, tx, ty, o, ph) in enumerate(halves):
        eye = EYE_L if side == 0 else EYE_R
        sg = -1 if side == 0 else 1
        for n in range(SOBS * 3):  # 每哭一聲噴三顆
            t0 = (n // 3 - ph) / SOBS + (n % 3) * 0.035
            u = (t - t0) % 1.0
            if u > 0.22:
                continue
            v = u / 0.22
            spd = 150 + 40 * (n % 3)
            vx, vy = sg * spd * (0.9 - 0.2 * (n % 3)), -110 + 40 * (n % 3)
            x, y = eye[0] + vx * v, eye[1] + vy * v + 260 * v * v
            mx, my = vx, vy + 520 * v
            a = (1 - v ** 2)
            X, Y = _pt((x, y), piv, rot, tx, ty)
            mfx.teardrop(f, X, Y, 30 - 6 * (n % 3), a, math.degrees(math.atan2(-mx, my)))
""")
    s = rep(s, "    over(f, affine(pot_l, PL_C, -3 * s, -12 * s, 5 * s))\n    over(f, affine(pot_r, PR_C, 3 * s, 12 * s, 5 * s))\n",
            "    HV = halves_v2(t, s)\n    for lay, piv, rot, tx, ty, o, ph in HV:\n        over(f, affine(lay, piv, rot, tx, ty))\n    draw_sob_tears(f, t, HV)\n")
    return s


JOBS["金丹"] = ("anim_jindan_妖怪鍋.py", jindan)
JOBS["渡劫"] = ("anim_dujie_妖怪鍋.py", dujie)

if __name__ == "__main__":
    want = sys.argv[1:] or list(JOBS)
    for realm in want:
        name, fn = JOBS[realm]
        src = os.path.join(f"分圖層試做-{realm}", "工具", name)
        s = open(src, encoding="utf-8").read()
        s = "# 妖怪鍋 v2（make_v2_scripts.py 產生）：在上一輪妖怪鍋版上加鍋子的小動畫，輸出名加 _v2。\n" + rename(fn(s), realm)
        dst = src.replace(".py", "_v2.py")
        open(dst, "w", encoding="utf-8").write(s)
        print(realm, "->", dst)
