# 妖怪廚房（爬塔）一年數值模擬。跑法：python .vibe/tools/tower_sim.py
# 修為照 RencanCore 現在的規則算（Tables.swift、Cultivation.swift），這裡只是照抄一份來跑假資料；
# 爬塔的參數（PARAMS）是這支調出來的，要改先改這裡重跑，再改 RencanCore 的 TowerTables。
import io
import math
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

# ---- RencanCore 現有規則（不准改，只是照抄）----
POINTS_PER_TRAIN_DAY = 10
MOVE_LEVEL_POINTS = [0, 50, 150, 300, 500, 750]
THRESHOLDS = [0, 60, 300, 800, 1200, 1700, 2300, 3400, 4700]
STAGE_NAMES = ["築基初期", "築基中期", "築基後期", "金丹初期", "金丹中期", "金丹後期", "元嬰初期", "元嬰中期", "元嬰後期"]
MALE_REF = [(17, 0), (18, 0.04), (19, 0.13), (20, 0.32), (21, 0.57), (22, 0.78), (23, 0.91), (24, 0.97), (25, 0.995), (26, 0.9995)]
FEMALE_REF = [(13.5, 0), (14.5, 0.04), (15.5, 0.15), (16.3, 0.33), (17, 0.55), (17.8, 0.76), (18.7, 0.90), (19.6, 0.965), (20.6, 0.993), (21.8, 0.9995)]
MOVES = {  # 名字: (排, 男門檻, 女門檻)
    "squat": ("腿", [0.75, 1.0, 1.25, 1.5, 2.0], [0.525, 0.7, 0.875, 1.05, 1.4]),
    "hipThrust": ("腿", [0.75, 1.0, 1.25, 1.5, 2.0], [0.75, 1.0, 1.25, 1.5, 2.0]),
    "bench": ("推", [0.5, 0.75, 1.0, 1.25, 1.5], [0.3, 0.45, 0.6, 0.75, 0.9]),
    "ohp": ("推", [0.35, 0.5, 0.65, 0.8, 1.0], [0.21, 0.3, 0.39, 0.48, 0.6]),
    "dead": ("拉", [1.0, 1.25, 1.5, 2.0, 2.5], [0.7, 0.875, 1.05, 1.4, 1.75]),
    "row": ("拉", [0.5, 0.75, 1.0, 1.25, 1.5], [0.3, 0.45, 0.6, 0.75, 0.9]),
    "curl": ("拉", [0.25, 0.35, 0.5, 0.6, 0.7], [0.15, 0.21, 0.3, 0.36, 0.42]),
    "plank": ("居家", [10, 40, 75, 95, 120], [15, 35, 60, 80, 95]),
    "pushUp": ("居家", [1 + r / 30 for r in [5, 20, 40, 50, 60]], [1 + r / 30 for r in [1, 7, 20, 25, 30]]),
}
RANKS = [(0, -1), (8, -1), (24, -1), (50, 1), (150, 2), (300, 3)]  # (天數, 大境界)
GROUPS = ["腿", "推", "拉", "居家"]


def physique_points(ffmi, female):
    table = FEMALE_REF if female else MALE_REF
    share = 0.0
    if ffmi > table[0][0]:
        share = table[-1][1]
        for (f0, s0), (f1, s1) in zip(table, table[1:]):
            if ffmi <= f1:
                share = s0 + (s1 - s0) * (ffmi - f0) / (f1 - f0)
                break
    return int(-math.log(1 - min(share, 0.998)) * 1000)


def stage_rank(points):
    return max(i for i, t in enumerate(THRESHOLDS) if points >= t)


# ---- 爬塔參數（這支要定的）----
PARAMS = dict(
    zones=6,
    floors=10,
    monsters_per_floor=5,
    floor_seconds_at_entry=45 * 60,  # 攻擊剛好等於這一區的入場門檻、沒帶對招時，清一層幾秒
    boss_seconds_at_gate=10 * 60,  # 修為剛到關主門檻時，關主打多久
    min_attack=10,  # 攻擊最少算這麼多（一個修煉日的道行），修為 0 也打得動
    counter_bonus_per_level=0.10,  # 帶對招：那一招每一階快一成
    sect_bonus_per_rank=0.04,  # 同門助戰：宗門每一階快 4%
    seclusion_base_hours=8,
    seclusion_days_per_hour=10,
    seclusion_max_hours=24,
    stones_per_kill=[2, 3, 4, 6, 8, 10],
    boss_stone_kills=10,  # 關主給幾隻小怪的份
)
# 十件外觀的價格（靈石），由便宜到貴。
COSMETIC_PRICES = [300, 800, 1500, 2500, 4000, 6000, 8000, 10000, 13000, 16000]
# 每區三種小怪各怕哪一排（十八種）；樓層照這三種輪。四排在六區裡各出現 4 或 5 次。
ZONE_WEAK = [["腿", "推", "拉"], ["推", "拉", "居家"], ["拉", "居家", "腿"], ["居家", "腿", "推"], ["腿", "拉", "居家"], ["推", "居家", "腿"]]


def zone_entry_attack(zone):  # zone 從 0 起
    return max(THRESHOLDS[zone], PARAMS["min_attack"])


def monster_hp(zone):
    return zone_entry_attack(zone) * PARAMS["floor_seconds_at_entry"] / PARAMS["monsters_per_floor"]


def boss_hp(zone):
    return THRESHOLDS[zone + 1] * PARAMS["boss_seconds_at_gate"]


def seclusion_cap_hours(train_days, base=None):
    base = PARAMS["seclusion_base_hours"] if base is None else base
    return min(PARAMS["seclusion_max_hours"], base + train_days // PARAMS["seclusion_days_per_hour"])


# ---- 假資料：一個人一年怎麼練 ----
def curve(start, end, month, tau=6.0):
    return start + (end - start) * (1 - math.exp(-month / tau)) / (1 - math.exp(-12 / tau))


PROFILES = {
    "普通（每週 3 天、六門、每月量一次）": dict(
        female=False, height=1.75, lean=(57.4, 59.4), weekdays=[0, 2, 4],
        moves={"squat": (0.6, 1.25), "bench": (0.45, 0.9), "dead": (0.8, 1.5), "ohp": (0.3, 0.55), "row": (0.45, 0.85), "plank": (30, 80)},
    ),
    "輕鬆（每週 2 天、四門）": dict(
        female=True, height=1.60, lean=(40.5, 41.5), weekdays=[1, 5],
        moves={"squat": (0.4, 0.8), "hipThrust": (0.6, 1.1), "row": (0.25, 0.5), "plank": (20, 65)},
    ),
    "勤（每週 4 天、九門）": dict(
        female=False, height=1.78, lean=(63.0, 66.0), weekdays=[0, 1, 3, 4],
        moves={"squat": (0.9, 1.6), "hipThrust": (0.9, 1.6), "bench": (0.7, 1.15), "ohp": (0.45, 0.7), "dead": (1.1, 1.9),
               "row": (0.7, 1.1), "curl": (0.3, 0.52), "plank": (45, 110), "pushUp": (1 + 15 / 30, 1 + 45 / 30)},
    ),
}


def person_on_day(profile, day, train_days):
    """那天結束時的修為三份、各排帶上陣那一招的等級、宗門階。"""
    month = day / 30.4
    female = profile["female"]
    levels = {}
    if train_days > 0:
        for name, (start, end) in profile["moves"].items():
            group, male_t, female_t = MOVES[name]
            ratio = curve(start, end, month)
            level = sum(1 for t in (female_t if female else male_t) if ratio >= t)
            levels[name] = level
    move_points = sum(MOVE_LEVEL_POINTS[v] for v in levels.values())
    # 體魄：每月量一次，取最近三次去脂體重平均，歷來最高（去脂體重只增不減，所以就是現在的平均）。
    measured = [curve(profile["lean"][0], profile["lean"][1], m) for m in range(0, int(month) + 1)][-3:]
    lean = sum(measured) / len(measured)
    ffmi = lean / profile["height"] ** 2 + 6.3 * (1.8 - profile["height"])
    physique = physique_points(ffmi, female)
    day_points = train_days * POINTS_PER_TRAIN_DAY
    total = day_points + move_points + physique
    best_by_group = {g: max([lv for n, lv in levels.items() if MOVES[n][0] == g], default=0) for g in GROUPS}
    realm = stage_rank(total) // 3
    rank = max(i for i, (d, r) in enumerate(RANKS) if train_days >= d and realm >= r)
    return dict(day_points=day_points, move=move_points, physique=physique, total=total, best=best_by_group, rank=rank)


def simulate(profile, visit="訓練日", base_hours=None, days=365):
    """回傳每天的狀態。visit：'訓練日' 只在練的那天開 app；'每天' 每天開一次。"""
    zone, floor, killed_in_floor, damage = 0, 0, 0, 0.0
    stones = kills = 0
    last_open = 0.0  # 小時
    train_days = 0
    log, zone_events = [], {}
    for day in range(days):
        trained = day % 7 in profile["weekdays"]
        if trained:
            train_days += 1
        me = person_on_day(profile, day, train_days)
        if trained or visit == "每天":
            now = day * 24 + 21
            cap = seclusion_cap_hours(train_days, base_hours)
            seconds = min(now - last_open, cap) * 3600 if day > 0 else 0
            last_open = now
            attack = max(me["total"], PARAMS["min_attack"])
            sect = 1 + PARAMS["sect_bonus_per_rank"] * me["rank"]
            while seconds > 0:
                if zone >= PARAMS["zones"]:
                    zone = PARAMS["zones"] - 1
                    floor = PARAMS["floors"]
                at_boss = floor >= PARAMS["floors"]
                if at_boss and zone not in zone_events.get("cleared", {}):
                    zone_events.setdefault("cleared", {})[zone] = (day, attack)
                if at_boss and me["total"] >= THRESHOLDS[zone + 1] and zone not in zone_events.get("boss", {}):
                    need = (boss_hp(zone) - damage) / (attack * sect)
                    if need > seconds:
                        damage += seconds * attack * sect
                        break
                    seconds -= need
                    stones += PARAMS["stones_per_kill"][zone] * PARAMS["boss_stone_kills"]
                    zone_events.setdefault("boss", {})[zone] = day
                    damage = 0.0
                    if zone + 1 < PARAMS["zones"]:
                        zone, floor, killed_in_floor = zone + 1, 0, 0
                        zone_events.setdefault("enter", {})[zone] = (day, attack)
                    continue
                # 小怪：清層或歷練（歷練重打這一區的樓層，照樣輪三種）
                weak = ZONE_WEAK[zone][(floor if not at_boss else kills) % 3]
                # 歷練的妖怪跟著你變強：攻擊照這一區的入場門檻算，只有帶對招與同門助戰會變快。
                # 不這樣的話修為越高歷練越快，靈石一年差到七倍（第一版跑出來 14 萬到 96 萬）。
                base = min(attack, zone_entry_attack(zone)) if at_boss else attack
                speed = base * sect * (1 + PARAMS["counter_bonus_per_level"] * me["best"][weak])
                need = (monster_hp(zone) - damage) / speed
                if need > seconds:
                    damage += seconds * speed
                    break
                seconds -= need
                damage = 0.0
                kills += 1
                stones += PARAMS["stones_per_kill"][zone]
                if not at_boss:
                    killed_in_floor += 1
                    if killed_in_floor >= PARAMS["monsters_per_floor"]:
                        floor, killed_in_floor = floor + 1, 0
        log.append(dict(n=day, zone=zone, floor=floor, stones=stones, kills=kills, train_days=train_days, **me))
    return log, zone_events


def fmt_day(day):
    return f"第 {day // 7 + 1} 週" if day < 56 else f"第 {day / 30.4:.1f} 月"


def report():
    checkpoints = [(6, "第 1 週"), (29, "第 1 個月"), (90, "第 3 個月"), (181, "第 6 個月"), (272, "第 9 個月"), (364, "第 12 個月")]
    for name, profile in PROFILES.items():
        print(f"\n===== {name} =====")
        log, events = simulate(profile, "訓練日")
        daily_log, daily_events = simulate(profile, "每天")
        print("時間 | 道行 | 功法 | 體魄 | 修為 | 境界 | 閉關上限 | 打到（只在訓練日開） | 靈石累計（訓練日開／每天開）")
        for day, label in checkpoints:
            row, drow = log[day], daily_log[day]
            where = f"第 {row['zone'] + 1} 區" + ("關主前" if row["floor"] >= 10 else f"第 {row['floor'] + 1} 層")
            print(f"{label} | {row['day_points']} | {row['move']} | {row['physique']} | {row['total']} | {STAGE_NAMES[stage_rank(row['total'])]}"
                  f" | {seclusion_cap_hours(row['train_days'])} 小時 | {where} | {row['stones']}／{drow['stones']}")
        print("區 | 進這區 | 進區時攻擊 | 清一層（分，不帶招／帶招） | 清完十層 | 等關主幾天 | 過關主")
        for zone in range(PARAMS["zones"]):
            enter_day, enter_attack = events.get("enter", {}).get(zone, (0, log[0]["total"]))
            cleared = events.get("cleared", {}).get(zone)
            boss = events.get("boss", {}).get(zone)
            me = person_on_day(profile, enter_day, log[enter_day]["train_days"])
            base_min = monster_hp(zone) * PARAMS["monsters_per_floor"] / max(enter_attack, 10) / 60
            sect = 1 + PARAMS["sect_bonus_per_rank"] * me["rank"]
            avg_counter = sum(1 + PARAMS["counter_bonus_per_level"] * me["best"][w] for w in ZONE_WEAK[zone]) / 3
            fast_min = base_min / sect / avg_counter
            wait = f"{boss - cleared[0]} 天" if boss is not None and cleared else "—"
            print(f"第 {zone + 1} 區 | {fmt_day(enter_day)} | {enter_attack} | {base_min:.0f}／{fast_min:.0f}"
                  f" | {fmt_day(cleared[0]) if cleared else '一年內沒清完'} | {wait} | {fmt_day(boss) if boss is not None else '一年內沒過'}")
    print("\n===== 十件外觀幾時買得起（照價格由低到高一件一件買）=====")
    for name, profile in PROFILES.items():
        for visit in ("訓練日", "每天"):
            log, _ = simulate(profile, visit)
            total, when = 0, []
            for price in COSMETIC_PRICES:
                total += price
                day = next((r["n"] for r in log if r["stones"] >= total), None)
                when.append(fmt_day(day) if day is not None else "一年後")
            print(f"{name}・{visit}開：" + "、".join(when))
    print("\n===== 閉關上限起點比一比（普通那個人，只在訓練日開 app）=====")
    for base in (4, 8, 12):
        log, events = simulate(PROFILES["普通（每週 3 天、六門、每月量一次）"], "訓練日", base_hours=base)
        boss = events.get("boss", {})
        cleared = events.get("cleared", {})
        text = "、".join(f"{z + 1} 區 {fmt_day(cleared[z][0])}清完" for z in sorted(cleared))
        print(f"起點 {base} 小時：{text}；一年靈石 {log[-1]['stones']}")


if __name__ == "__main__":
    report()
