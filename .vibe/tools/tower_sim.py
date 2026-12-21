# 妖怪廚房（放置打怪，2026-12-22 改版）一年數值模擬。跑法：python .vibe/tools/tower_sim.py
# 修為照 RencanCore 現在的規則算（Tables.swift、Cultivation.swift），這裡只是照抄一份來跑假資料；
# 打怪的參數是這支調出來的，要改先改這裡重跑，再改 RencanCore 的 TowerTables。
#
# 結果與做不到的目標（2026-12-22 定案那一組，表在 report 印出來）：
# - 普通人第 40 到 42 週打完第一輪六區，最長卡 16 天；勤的人第 15 到 16 週；輕鬆的人第 45 到 52 週。
# - 做不到「每次真的練完都多過至少一層」：第一輪只有 60 層，普通人一年練 157 次，只有三成左右的
#   修煉當天多過一層；但幾乎每一次（156／157）每秒傷害都會變多。
# - 輕鬆的人（每週兩天、四門）最長卡 23 到 27 天，超過三週；再放鬆他就會在前半年打完。
# - 點妖怪多打的那一下沒有算進來，會點的人比表上快一點。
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


# ---- 打怪參數（這支要定的，跟 TowerTables.swift 同名）----
BEAT = 0.5  # 一拍幾秒：每拍一次普通攻擊，四招的冷卻都是整數拍
FLOORS_PER_ZONE, ZONE_COUNT, KILLS_PER_FLOOR = 10, 6, 10
BOSS_SECONDS = 30
BOSS_ENTRANCE_BEATS, RESPAWN_BEATS = 3, 1  # 關主登場、換下一隻，這幾拍不打
MIN_ATTACK = 10
# 每一區第一層的關主，要每秒打掉多少血才打得贏；同一區裡一層一層等比例往上，最後一格是第二輪的起點
ZONE_ENTRY_DPS = [10, 250, 650, 1250, 2200, 3500, 4800]
NEXT_ROUND_GROWTH = 1.02  # 第二輪起每一層多 2%
MONSTER_SECONDS = 6.5  # 每秒傷害剛好打得贏這一層關主時，一隻小怪打幾秒（沒打中弱點）
STONES_PER_KILL = [2, 3, 4, 6, 8, 10]
STONES_PER_ROUND = 10
BOSS_STONE_KILLS = 10
UPGRADE_COST = 40  # 升到下一級 = 40 × 現在級數的三次方
LEVELS_PER_STAGE = 10
SECLUSION = dict(base=8, days_per_hour=10, most=24)
DECOR_PRICES = [1000, 5000, 15000, 40000, 80000, 150000, 250000, 400000, 600000, 900000]
ONLINE_SECONDS = 300  # 假設每次打開看五分鐘
ZONE_WEAK = [["腿", "推", "拉"], ["推", "拉", "居家"], ["拉", "居家", "腿"], ["居家", "腿", "推"], ["腿", "拉", "居家"], ["推", "居家", "腿"]]
FIRST_ROUND = FLOORS_PER_ZONE * ZONE_COUNT


def required_dps(floor):
    """第 floor 層（從 0 起一路數下去，60 是第二輪第一層）的關主要每秒打多少才贏。"""
    if floor >= FIRST_ROUND:
        return ZONE_ENTRY_DPS[-1] * NEXT_ROUND_GROWTH ** (floor - FIRST_ROUND)
    zone, step = divmod(floor, FLOORS_PER_ZONE)
    low, high = ZONE_ENTRY_DPS[zone], ZONE_ENTRY_DPS[zone + 1]
    return low * (high / low) ** (step / FLOORS_PER_ZONE)


def boss_hp(floor):
    return required_dps(floor) * BOSS_SECONDS


def monster_hp(floor):
    return required_dps(floor) * MONSTER_SECONDS


def zone_of(floor):
    return floor // FLOORS_PER_ZONE % ZONE_COUNT


def stones_per_kill(floor):
    return STONES_PER_KILL[zone_of(floor)] + STONES_PER_ROUND * (floor // FIRST_ROUND)


def seclusion_cap_hours(train_days):
    return min(SECLUSION["most"], SECLUSION["base"] + train_days // SECLUSION["days_per_hour"])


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


class Tower:
    def __init__(self):
        self.floor = self.stones = self.earned = self.kills = self.decor = 0
        self.bought = {g: 1 for g in GROUPS}
        self.passed = {}  # 第幾層的關主是第幾天打贏的

    def levels(self, me):
        """生效的級數：沒練過是 0，練過至少 1，最多到功法階數 × 10。"""
        return {g: 0 if me["best"][g] is None else min(self.bought[g], self.cap(me, g)) for g in GROUPS}

    @staticmethod
    def cap(me, group):
        stage = me["best"][group]
        return 0 if stage is None else max(1, stage * LEVELS_PER_STAGE)

    def dps(self, me, weak=None):
        levels = self.levels(me)
        return max(me["total"], MIN_ATTACK) * (100 + sum(levels.values()) + (levels[weak] if weak else 0)) / 100

    def kill_seconds(self, me, weak):
        beats = max(1, math.ceil(monster_hp(self.floor) / (self.dps(me, weak) * BEAT) - 1e-9))
        return (beats + RESPAWN_BEATS) * BEAT

    def settle(self, me, seconds, day):
        """整批算：一層一層往上，打不過關主就把剩下的時間全拿來打小怪。"""
        while seconds > 0:
            weaks = ZONE_WEAK[zone_of(self.floor)]
            cycle = [self.kill_seconds(me, w) for w in weaks]
            reward = stones_per_kill(self.floor)
            average = sum(cycle) / len(cycle)
            can_win = self.dps(me) >= required_dps(self.floor) - 1e-9
            clear = average * KILLS_PER_FLOOR
            boss = (math.ceil(boss_hp(self.floor) / (self.dps(me) * BEAT) - 1e-9) + BOSS_ENTRANCE_BEATS + RESPAWN_BEATS) * BEAT
            if can_win and seconds >= clear + boss:
                seconds -= clear + boss
                gained = reward * (KILLS_PER_FLOOR + BOSS_STONE_KILLS)
                self.kills += KILLS_PER_FLOOR
                self.passed[self.floor] = day
                self.floor += 1
            else:
                kills = int(seconds / average)
                gained, seconds = kills * reward, 0
                self.kills += kills
            self.stones += gained
            self.earned += gained

    def shop(self, me):
        """先升最便宜的招式；下一件擺設比下一級便宜、或招式全部到頂，就換擺設。回傳升了幾級。"""
        count = 0
        while True:
            open_rows = [g for g in GROUPS if me["best"][g] is not None and self.bought[g] < self.cap(me, g)]
            group = min(open_rows, key=lambda g: self.bought[g], default=None)
            cost = UPGRADE_COST * self.bought[group] ** 3 if group else math.inf
            price = DECOR_PRICES[self.decor] if self.decor < len(DECOR_PRICES) else math.inf
            if min(cost, price) > self.stones:
                return count
            if price <= cost:
                self.stones -= price
                self.decor += 1
            else:
                self.stones -= cost
                self.bought[group] += 1
                count += 1


def simulate(profile, visit="訓練日", days=365):
    """visit：'訓練日' 只在練的那天開 app；'每天' 每天開一次。
    每次打開：先用上次的戰力算離開的時間 → 有練就記一筆 → 花靈石 → 看五分鐘。"""
    tower, log = Tower(), []
    trained_groups = {MOVES[m][0] for m in profile["moves"]}
    last_open, train_days, before = 0, 0, None
    for day in range(days):
        trained = day % 7 in profile["weekdays"]
        train_days += trained
        me = person_on_day(profile, day, train_days)
        for g in GROUPS:
            if g not in trained_groups or train_days == 0:
                me["best"][g] = None
        floor_before = tower.floor
        bought = 0
        if trained or visit == "每天":
            if before is not None:
                tower.settle(before, min((day - last_open) * 24, seclusion_cap_hours(train_days)) * 3600, day)
            bought = tower.shop(me)
            tower.settle(me, ONLINE_SECONDS, day)
            last_open, before = day, me
        seconds = [tower.kill_seconds(me, w) - RESPAWN_BEATS * BEAT for w in ZONE_WEAK[zone_of(tower.floor)]]
        log.append(dict(n=day, trained=trained, floor=tower.floor, up=tower.floor - floor_before, bought=bought,
                        stones=tower.stones, earned=tower.earned, kills=tower.kills, decor=tower.decor, dps=tower.dps(me),
                        kill=(min(seconds), max(seconds)), levels=tower.levels(me), train_days=train_days, points=me["total"],
                        gap=tower.dps(me) / required_dps(tower.floor)))
    return log, tower


def fmt_day(day):
    return f"第 {day + 1} 天" if day < 14 else f"第 {day // 7 + 1} 週"


def longest_stall(log):
    """最長連續幾天沒有多過任何一層，和從哪天開始。"""
    best, start, since = 0, 0, 0
    for row in log:
        if row["up"] > 0:
            since = row["n"]
        elif row["n"] - since > best:
            best, start = row["n"] - since, since
    return best, start


def where(floor):
    lap = "" if floor < FIRST_ROUND else f"第 {floor // FIRST_ROUND + 1} 輪 "
    return f"{lap}{zone_of(floor) + 1} 區 {floor % FLOORS_PER_ZONE + 1} 層"


def report():
    checkpoints = [0, 1, 6, 29, 60, 90, 120, 181, 240, 272, 330, 364]
    for name, profile in PROFILES.items():
        for visit in ("訓練日", "每天"):
            log, tower = simulate(profile, visit)
            print(f"\n===== {name}・{visit}開 =====")
            print("時間 | 戰力 | 每秒傷害 | 打到 | 一隻幾秒 | 四招級數（腿推拉居） | 手上靈石 | 擺設")
            for day in checkpoints:
                row = log[day]
                kill = f"{row['kill'][0]:.1f}–{row['kill'][1]:.1f}"
                levels = "/".join(str(row["levels"][g]) for g in GROUPS)
                print(f"{fmt_day(day)} | {row['points']} | {row['dps']:.0f} | {where(row['floor'])} | {kill} | {levels} | {row['stones']} | {row['decor']}")
            for zone in range(1, ZONE_COUNT + 1):
                last = zone * FLOORS_PER_ZONE - 1
                done = tower.passed.get(last)
                print(f"過第 {zone} 區：" + (fmt_day(done) if done is not None else "一年內沒過"), end="；")
            stall, start = longest_stall(log)
            sessions = [r for r in log if r["trained"]]
            moved = sum(1 for r in sessions if r["up"] > 0)
            grew = sum(1 for a, b in zip(sessions, sessions[1:]) if b["dps"] > a["dps"])
            nights = [r["bought"] for r in log[1:] if r["bought"]]
            print(f"\n最長卡 {stall} 天（從{fmt_day(start)}）；{len(sessions)} 次修煉裡 {moved} 次當天多過至少一層，{grew} 次每秒傷害有變多"
                  f"；有升級的日子平均升 {sum(nights) / max(1, len(nights)):.1f} 級、最多 {max(nights, default=0)} 級；全年靈石 {tower.earned}")
            print("一隻要打幾秒，全年最短到最長：" + f"{min(r['kill'][0] for r in log):.1f}–{max(r['kill'][1] for r in log):.1f}")


if __name__ == "__main__":
    report()
