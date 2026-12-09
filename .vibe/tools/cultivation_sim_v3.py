"""人蔘修煉 第三代修為模擬（2026-12-10 多米定；app 的 Tables 照這裡的 REF 與 TH）：體魄改成「同性別健身族群排名」。
所有人物進步曲線與參考分布都是估計值，不是真實資料。"""
import math, random

# ---- 參考分布：有在練的人，FFMI（已身高校正）→ 累積比例（估計值） ----
REF = {
    "M": [(17.0, 0.00), (18.0, 0.04), (19.0, 0.13), (20.0, 0.32), (21.0, 0.57),
          (22.0, 0.78), (23.0, 0.91), (24.0, 0.97), (25.0, 0.995), (26.0, 0.9995)],
    "F": [(13.5, 0.00), (14.5, 0.04), (15.5, 0.15), (16.3, 0.33), (17.0, 0.55),
          (17.8, 0.76), (18.7, 0.90), (19.6, 0.965), (20.6, 0.993), (21.8, 0.9995)],
}

def pct(ffmi, sex):
    t = REF[sex]
    if ffmi <= t[0][0]:
        return 0.0
    for (x0, p0), (x1, p1) in zip(t, t[1:]):
        if ffmi <= x1:
            return p0 + (p1 - p0) * (ffmi - x0) / (x1 - x0)
    return t[-1][1]

K = 1000          # 體魄係數
P_CAP = 0.998     # 排名上限，避免量測誤差把分數推到無限大

def body_score(p):
    p = min(p, P_CAP)
    return int(K * -math.log(1 - p))   # 前50%≈690、前10%≈2300、前1%≈4600

# ---- 功法（沿用第二代點數） ----
TIER_PTS = [0, 50, 150, 300, 500, 750]

# ---- 門檻 ----
TH = [("築基", [0, 60, 300]), ("金丹", [800, 1200, 1700]), ("元嬰", [2300, 3400, 4700]),
      ("化神", [6300, 7700, 9300]), ("渡劫", [11000, 12500, 14000]), ("飛升", [15500, 18000, 21000])]
FLAT = [(r, i, v) for r, vs in TH for i, v in enumerate(vs)]

def stage(xp):
    out = FLAT[0]
    for f in FLAT:
        if xp >= f[2]:
            out = f
    return out

# ---- 人物 ----
# days: 一年記幾天；ffmi0/gain/tau：起點、總增幅、時間常數(年)
# moves：練幾個動作；tier_years：到達各階（入門..化境）的年數
P = {
    "男·普通":  dict(sex="M", days=156, ffmi0=19.0, gain=3.0, tau=1.6, moves=6, tier=[0.05, 0.6, 2.0, 6.0, 99], body=True, kungfu=True),
    "男·勤":    dict(sex="M", days=230, ffmi0=19.5, gain=4.0, tau=1.4, moves=9, tier=[0.0, 0.3, 1.2, 3.5, 8.0], body=True, kungfu=True),
    "女·普通":  dict(sex="F", days=156, ffmi0=15.3, gain=2.3, tau=1.6, moves=6, tier=[0.3, 0.9, 2.4, 6.5, 99], body=True, kungfu=True),
    "女·勤":    dict(sex="F", days=230, ffmi0=15.6, gain=3.1, tau=1.4, moves=9, tier=[0.15, 0.5, 1.5, 4.0, 9.0], body=True, kungfu=True),
    "沒量體組成": dict(sex="M", days=156, ffmi0=19.0, gain=3.0, tau=1.6, moves=6, tier=[0.05, 0.6, 2.0, 6.0, 99], body=False, kungfu=True),
    "只記修煉":  dict(sex="M", days=156, ffmi0=19.0, gain=3.0, tau=1.6, moves=6, tier=[0.05, 0.6, 2.0, 6.0, 99], body=False, kungfu=False),
}

def kungfu(cfg, y, rng_offsets):
    if not cfg["kungfu"]:
        return 0
    total = 0
    for off in rng_offsets[: cfg["moves"]]:
        lvl = sum(1 for ty in cfg["tier"] if y >= ty * off)
        total += TIER_PTS[lvl]
    return total

def run(cfg, years=10, step=1/52, prior_years=0.0):
    rng = random.Random(1)
    offs = [rng.uniform(0.8, 1.3) for _ in range(12)]
    best_body = 0
    hits = {}
    order = [r for r, _ in TH]
    first = None
    t = 0.0
    while t <= years:
        y = t + prior_years
        dao = int(cfg["days"] * t) * 10
        if cfg["body"]:
            f = cfg["ffmi0"] + cfg["gain"] * (1 - math.exp(-y / cfg["tau"]))
            best_body = max(best_body, body_score(pct(f, cfg["sex"])))
        xp = dao + kungfu(cfg, y, offs) + best_body
        r, i, _ = stage(xp)
        if first is None:
            first = r + ["初期", "中期", "後期"][i]
        for rr in order[: order.index(r) + 1]:
            hits.setdefault(rr, t)
        t += step
    return hits, first

def fmt(t):
    if t is None:
        return "—"
    if t < 1/52 + 1e-9:
        return "第一天"
    if t < 1:
        return f"{t*12:.0f} 個月" if t * 12 >= 1 else f"{t*52:.0f} 週"
    return f"{t:.1f} 年"

if __name__ == "__main__":
    realms = ["金丹", "元嬰", "化神", "渡劫", "飛升"]
    print("到達 | " + " | ".join(P))
    res = {n: run(c)[0] for n, c in P.items()}
    for r in realms:
        print(r + " | " + " | ".join(fmt(res[n].get(r)) for n in P))
    print()
    # 練很多年才裝 app
    for n in ["男·普通", "男·勤", "女·普通", "女·勤"]:
        h, first = run(P[n], prior_years=5.0)
        print(f"{n} 練 5 年才裝：第一天 {first}；" + "、".join(f"{r} {fmt(h.get(r))}" for r in realms[2:]))
    print()
    for s in "MF":
        print(s, [(round(x, 1), body_score(pct(x, s))) for x, _ in REF[s]])
