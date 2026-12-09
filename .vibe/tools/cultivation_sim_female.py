"""女性版修為模擬（2026-12-10，跟 cultivation_sim.py 同一套節奏，女性起點改 14.3 的依據）。

做法：
1. 男性照原版 cultivation_sim.py（mv 是「幾年到某級」）。這裡把原版的 mv 轉成男性的「比值曲線」：
   在 (0, 0.9*入門)、(t1, 入門)…(t4, 圓滿) 之間線性內插，之後慢慢逼近化境（沒到）。
   所以男性用這支跑出來會跟原版一模一樣（自我檢查）。
2. 女性的比值 = 男性比值 × s(t)。s 是「女性體重比 1RM ÷ 男性體重比 1RM」，
   沒練時低、練久了高：s(t) = s0 + (s1 - s0)(1 - e^(-t/1))。再拿女性門檻判等級。
3. 女性 FFMI = f0 + G(1 - e^(-t/1.5))，先用 app 的換算變男性等值，再 (−17.5)×300。
"""
import sys, io, math
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

D = 10; C = [0, 50, 150, 300, 500, 750]; K = 300
TH = [0, 60, 300, 700, 1100, 1650, 2300, 3400, 4700, 6300, 7700, 9300, 11000, 12500, 14000, 15500, 18000, 21000]
R = ['築基', '金丹', '元嬰', '化神', '渡劫', '飛升']

# 門檻（Tables.swift，work/cultivation）
M = {  # key: (男, 女)
    'squat': ([0.75, 1.0, 1.25, 1.5, 2.0], [0.525, 0.7, 0.875, 1.05, 1.4]),
    'dead':  ([1.0, 1.25, 1.5, 2.0, 2.5], [0.7, 0.875, 1.05, 1.4, 1.75]),
    'bench': ([0.5, 0.75, 1.0, 1.25, 1.5], [0.3, 0.45, 0.6, 0.75, 0.9]),
    'ohp':   ([0.35, 0.5, 0.65, 0.8, 1.0], [0.21, 0.3, 0.39, 0.48, 0.6]),
    'row':   ([0.5, 0.75, 1.0, 1.25, 1.5], [0.3, 0.45, 0.6, 0.75, 0.9]),
    'pull':  ([1.03, 1.17, 1.33, 1.5, 1.67], [1.0, 1.1, 1.2, 1.33, 1.5]),
    'fsq':   ([0.55, 0.7, 0.9, 1.05, 1.45], [0.385, 0.49, 0.63, 0.735, 1.015]),
    'rdl':   ([0.75, 0.95, 1.1, 1.5, 1.9], [0.525, 0.665, 0.77, 1.05, 1.33]),
    'hip':   ([0.75, 1.0, 1.25, 1.5, 2.0], [0.75, 1.0, 1.25, 1.5, 2.0]),
    'incl':  ([0.4, 0.6, 0.8, 1.0, 1.2], [0.24, 0.36, 0.48, 0.6, 0.72]),
    'dip':   ([1.1, 1.27, 1.4, 1.6, 1.83], [1.0, 1.1, 1.2, 1.33, 1.5]),
    'curl':  ([0.25, 0.35, 0.5, 0.6, 0.7], [0.15, 0.21, 0.3, 0.36, 0.42]),
}
# 女/男 體重比 1RM 的比例 (s0 沒練, s1 練久)。Strength Level 各級距的男女比、
# OpenPowerlifting raw 中位數（蹲 ~0.75、臥 ~0.6、硬 ~0.77）、Roberts 2020 統合分析（相對進步男女相近、女上肢略多）。
S = {
    'squat': (0.62, 0.75), 'fsq': (0.62, 0.75), 'dead': (0.62, 0.77), 'rdl': (0.62, 0.77),
    'bench': (0.52, 0.62), 'incl': (0.52, 0.62), 'ohp': (0.52, 0.64), 'row': (0.52, 0.62),
    'curl': (0.52, 0.62),
    'hip': (0.85, 0.95),            # 臀推女生跟男生差不多重 → 體重比更接近
    'pull': (0.72, 0.80), 'dip': (0.72, 0.80),  # (體重+負重)/體重；女生第一下引體常要練幾個月
}

AVG_MV = (0.05, 0.5, 1.75, 4.5, 99)
KEEN_MV = (0.02, 0.3, 1.0, 2.5, 5.0)
KEEN_MV_CAP = (0.02, 0.3, 1.0, 2.5, 99)

PLANS = {
    # 原版：普通 6 門，勤 8 門（4 門會到化境）
    'avg_orig6': ('avg', [(k, AVG_MV) for k in ['squat', 'dead', 'bench', 'ohp', 'row', 'pull']]),
    'avg_female6': ('avg', [(k, AVG_MV) for k in ['squat', 'rdl', 'hip', 'bench', 'row', 'ohp']]),
    'keen_orig8': ('keen', [(k, KEEN_MV) for k in ['squat', 'dead', 'bench', 'row']]
                   + [(k, KEEN_MV_CAP) for k in ['ohp', 'pull', 'hip', 'rdl']]),
    'keen_female8': ('keen', [(k, KEEN_MV) for k in ['squat', 'hip', 'rdl', 'row']]
                     + [(k, KEEN_MV_CAP) for k in ['dead', 'bench', 'ohp', 'pull']]),
}

def male_ratio(th, mv, t):
    pts = [(0.0, 0.9 * th[0])]
    for i in range(5):
        if mv[i] < 50: pts.append((mv[i], th[i]))
        else:
            last_t, last_r = pts[-1]
            # 到不了化境：之後 10 年慢慢走到差距的九成
            pts.append((last_t + 10, last_r + 0.9 * (th[i] - last_r)))
            break
    for (t0, r0), (t1, r1) in zip(pts, pts[1:]):
        if t <= t1: return r0 + (r1 - r0) * (t - t0) / (t1 - t0)
    return pts[-1][1]

def lv(r, th): return sum(1 for x in th if r >= x - 1e-9)

# 女性換算（Sex.swift）
def male_eq(f, base_f=14.3, base_m=16.7, ceil_f=22.0, ceil_m=25.0):
    k = (ceil_f - base_f) / (ceil_m - base_m)
    return base_m + (f - base_f) / k

FFMI = {  # (起點, 長期增加量)
    ('M', 'avg'): (18.0, 2.2), ('M', 'keen'): (18.5, 3.3),
    ('F', 'avg'): (15.5, 1.7), ('F', 'keen'): (16.0, 2.5),
}

def parts(sex, plan, t, conv=None, s_scale=None, ffmi_override=None):
    kind, moves = PLANS[plan]
    days = (156 if kind == 'avg' else 234) * t
    mp = 0
    for key, mv in moves:
        mth, fth = M[key]
        r = male_ratio(mth, mv, t)
        if sex == 'M':
            mp += C[lv(r, mth)]
        else:
            s0, s1 = S[key]
            if s_scale: s0, s1 = s0 * s_scale, s1 * s_scale
            s = s0 + (s1 - s0) * (1 - math.exp(-t / 1.0))
            mp += C[lv(r * s, fth)]
    f0, g = ffmi_override or FFMI[(sex, kind)]
    f = f0 + g * (1 - math.exp(-t / 1.5))
    eq = f if sex == 'M' else (conv or male_eq)(f)
    return D * days, mp, K * max(0, eq - 17.5)

def times(sex, plan, **kw):
    out = []
    for th in TH:
        t = 0; hit = None
        while t < 45:
            if sum(parts(sex, plan, t, **kw)) >= th: hit = t; break
            t += 0.005
        out.append(hit)
    return out

def fmt(t):
    if t is None: return '—'
    if t < 0.08: return f'{round(t*52)}週'
    if t < 1: return f'{t*12:.1f}月'
    return f'{t:.2f}年'

REALM_IDX = [3, 6, 9, 12, 15]  # 金丹…飛升 初期
TARGET = {'avg': [1.5/12, 8/12, 2.5, 4.5, 7.0], 'keen': [1/12, 5/12, 1.5, 3.0, 5.0]}

def report(title, rows):
    print(f'\n## {title}')
    print('| 到達 | ' + ' | '.join(n for n, _ in rows) + ' |')
    for j, idx in enumerate(REALM_IDX):
        print(f'| {R[j+1]} | ' + ' | '.join(fmt(r[idx]) for _, r in rows) + ' |')

def pct(a, b): return f'{(a/b-1)*100:+.0f}%'

if __name__ == '__main__':
    # 自我檢查：男性比值模型應等於原版
    print('自我檢查（男性，比值模型 vs 原版應相同）')
    for plan in ['avg_orig6', 'keen_orig8']:
        print(plan, [fmt(times('M', plan)[i]) for i in REALM_IDX])

    results = {}
    for plan in PLANS:
        results[('M', plan)] = times('M', plan)
        results[('F', plan)] = times('F', plan)
    for kind, a, b in [('avg', 'avg_orig6', 'avg_female6'), ('keen', 'keen_orig8', 'keen_female8')]:
        report(f'{kind}：男 vs 女（現行規則）', [
            ('男', results[('M', a)]), ('女 同組功法', results[('F', a)]), ('女 女生常練組', results[('F', b)])])
        print('女/男 偏差：', ' '.join(f'{R[j+1]}{pct(results[("F",a)][i], results[("M",a)][i])}' for j, i in enumerate(REALM_IDX)))
        print('女/節奏表：', ' '.join(f'{R[j+1]}{pct(results[("F",a)][i], TARGET[kind][j])}' for j, i in enumerate(REALM_IDX)))
        print('男/節奏表：', ' '.join(f'{R[j+1]}{pct(results[("M",a)][i], TARGET[kind][j])}' for j, i in enumerate(REALM_IDX)))

    print('\n## 三份拆開（在男性到達該境界那一刻）')
    for plan in ['avg_orig6', 'keen_orig8', 'avg_female6']:
        for j, idx in enumerate(REALM_IDX):
            t = results[('M', plan if not plan.endswith('female6') else 'avg_orig6')][idx]
            pm = parts('M', plan, t); pf = parts('F', plan, t)
            print(f'{plan} {R[j+1]} t={fmt(t)}  道行 {pm[0]:.0f}/{pf[0]:.0f}  功法 男{pm[1]} 女{pf[1]}  體魄 男{pm[2]:.0f} 女{pf[2]:.0f}')

    print('\n## 體魄：女性 FFMI → 男性等值')
    for f in [14.6, 15.0, 15.5, 16.0, 17.0, 17.2, 18.0, 18.5, 19.0, 20.0, 22.0]:
        print(f'  女 {f:.1f} → 男等值 {male_eq(f):.2f} → 體魄 {K*max(0, male_eq(f)-17.5):.0f}')

    print('\n## 敏感度：s 整體 ×0.9 / ×1.1、女 FFMI 起點 ±0.5')
    for lab, kw in [('s×0.9', dict(s_scale=0.9)), ('s×1.1', dict(s_scale=1.1)),
                    ('avg f0=15.0', dict(ffmi_override=(15.0, 1.7))), ('avg f0=16.0 G=2.0', dict(ffmi_override=(16.0, 2.0)))]:
        r = times('F', 'avg_orig6', **kw)
        print(lab, ' '.join(f'{R[j+1]}{fmt(r[i])}({pct(r[i], results[("M","avg_orig6")][i])})' for j, i in enumerate(REALM_IDX)))
