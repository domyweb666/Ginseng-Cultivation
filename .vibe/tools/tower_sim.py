# 妖怪廚房（練幾組就有幾發大招，2026-12-22 改版）一年數值模擬。跑法：python .vibe/tools/tower_sim.py
# 修為照 RencanCore 現在的規則算（Tables.swift、Cultivation.swift），這裡只是照抄一份來跑假資料；
# 打怪的參數是這支調出來的，要改先改這裡重跑，再改 RencanCore 的 TowerTables。
#
# 調靈石的目標：普通人第一週換到兩件擺設，一年換到九件左右。
# 往上走全靠大招（練了幾組），靈石全靠小怪（離開多久、戰力多少），兩邊互不影響。
# 沒算進去：點妖怪多打的那一下、忘了開 app 的日子。
import io
import math
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

# ---- RencanCore 現有規則（不准改，只是照抄）----
POINTS_PER_TRAIN_DAY = 10
MOVE_LEVEL_POINTS = [0, 50, 150, 300, 500, 750]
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


# ---- 打怪參數（這支要定的，跟 TowerTables.swift 同名）----
BEAT = 0.1
SWING_BEATS = 12  # 揮一劍幾拍；換下一隻的 5 拍落在收劍裡，所以一隻就是整數劍
FLOORS_PER_ZONE, ZONE_COUNT, KILLS_PER_FLOOR = 10, 6, 10
FIRST_ROUND = FLOORS_PER_ZONE * ZONE_COUNT
BOSS_CELLS, WEAKNESS_CELLS, DAILY_CHARGES = 20, 2, 12
BOSS_WEAKNESS = ["拉", "腿", "推", "居家"]
BOSS_ENTRANCE_BEATS, THROW_BEATS = 15, 3  # 關主登場；連按時兩發隔幾拍（畫面的規矩）
MIN_ATTACK = 10
# 小怪血量的底：每一區第一層的數字，同一區裡等比例往上，最後一格是第二輪的起點
ZONE_ENTRY_DAMAGE = [10, 250, 650, 1250, 2200, 3500, 4800]
NEXT_ROUND_GROWTH = 1.02
MONSTER_SECONDS = 6.5
MONSTER_MAXIMUM_SECONDS = 12  # 小怪最多撐這麼久，戰力低的人才不會卡住
# 越後面一隻打越久，給的要多得夠，往上走每小時的靈石才不會變少
STONES_PER_KILL = [1, 3, 6, 12, 14, 16]
STONES_PER_ROUND = 16
BOSS_STONE_KILLS = 10
SECLUSION = dict(base=8, days_per_hour=10, most=24)
DECOR_PRICES = [10_000, 30_000, 120_000, 240_000, 500_000, 1_000_000, 1_800_000, 2_500_000, 3_500_000, 6_000_000]
ONLINE_SECONDS = 300  # 假設每次打開看五分鐘


def required_damage(floor):
    """第 floor 層（從 0 起一路數下去，60 是第二輪第一層）小怪血量的底。"""
    if floor >= FIRST_ROUND:
        return ZONE_ENTRY_DAMAGE[-1] * NEXT_ROUND_GROWTH ** (floor - FIRST_ROUND)
    zone, step = divmod(floor, FLOORS_PER_ZONE)
    low, high = ZONE_ENTRY_DAMAGE[zone], ZONE_ENTRY_DAMAGE[zone + 1]
    return low * (high / low) ** (step / FLOORS_PER_ZONE)


def kill_seconds(floor, attack):
    health = min(required_damage(floor) * MONSTER_SECONDS, attack * MONSTER_MAXIMUM_SECONDS)
    return max(1, math.ceil(health / (attack * SWING_BEATS * BEAT) - 1e-9)) * SWING_BEATS * BEAT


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
    "普通": dict(
        female=False, height=1.75, lean=(57.4, 59.4),
        moves={"squat": (0.6, 1.25), "bench": (0.45, 0.9), "dead": (0.8, 1.5), "ohp": (0.3, 0.55), "row": (0.45, 0.85), "plank": (30, 80)},
    ),
    "輕鬆": dict(
        female=True, height=1.60, lean=(40.5, 41.5),
        moves={"squat": (0.4, 0.8), "hipThrust": (0.6, 1.1), "row": (0.25, 0.5), "plank": (20, 65)},
    ),
    "勤": dict(
        female=False, height=1.78, lean=(63.0, 66.0),
        moves={"squat": (0.9, 1.6), "hipThrust": (0.9, 1.6), "bench": (0.7, 1.15), "ohp": (0.45, 0.7), "dead": (1.1, 1.9),
               "row": (0.7, 1.1), "curl": (0.3, 0.52), "plank": (45, 110), "pushUp": (1 + 15 / 30, 1 + 45 / 30)},
    ),
    "居家": dict(
        female=False, height=1.72, lean=(54.0, 55.5),
        moves={"plank": (25, 80), "pushUp": (1 + 8 / 30, 1 + 35 / 30)},
    ),
}
WEEKDAYS = {1: [2], 2: [1, 5], 3: [0, 2, 4], 5: [0, 1, 2, 4, 5]}
# 一天練哪幾排：全身四排輪流各練幾組，分部位照推、拉、腿一天一排，居家只有居家
STYLES = {"全身": [["腿", "推", "拉", "居家"]], "分部位": [["推"], ["拉"], ["腿"]], "居家": [["居家"]]}
CASES = [  # (一週幾次, 一次幾組, 練法, 哪一種人)
    (1, 6, "全身", "輕鬆"), (1, 12, "全身", "輕鬆"), (2, 8, "全身", "輕鬆"), (2, 12, "分部位", "輕鬆"),
    (3, 6, "全身", "普通"), (3, 10, "分部位", "普通"), (3, 12, "全身", "普通"), (3, 8, "居家", "居家"),
    (5, 6, "居家", "居家"), (5, 12, "全身", "勤"), (5, 15, "分部位", "勤"),
]


def attack_on_day(profile, day, train_days):
    """那天結束時的戰力，也就是修為三份加起來。"""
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
    return max(total, MIN_ATTACK)


class Tower:
    def __init__(self):
        self.floor = self.kills_in_floor = self.stones = self.kills = self.decor = 0
        self.cells = BOSS_CELLS
        self.charges = []
        self.beaten = []  # 每一隻關主是第幾次修煉打倒的

    def grind(self, seconds, attack, until_boss=False):
        """打小怪，回傳剩下幾秒。until_boss：滿十隻就停，換關主。"""
        each = kill_seconds(self.floor, attack)
        count = int(seconds / each)
        if until_boss:
            count = min(count, KILLS_PER_FLOOR - self.kills_in_floor)
        self.kills += count
        self.stones += count * stones_per_kill(self.floor)
        self.kills_in_floor = min(KILLS_PER_FLOOR, self.kills_in_floor + count)
        return seconds - count * each if until_boss else 0

    def watch(self, seconds, attack, session):
        """開著看：滿十隻又有招就丟，丟完接著打小怪。"""
        while self.charges:
            seconds = self.grind(seconds, attack, until_boss=True)
            if self.kills_in_floor < KILLS_PER_FLOOR:
                return
            seconds -= BOSS_ENTRANCE_BEATS * BEAT
            while self.charges and self.cells > 0:
                weak = self.pick() == BOSS_WEAKNESS[self.floor % len(BOSS_WEAKNESS)]
                self.cells -= WEAKNESS_CELLS if weak else 1
                seconds -= THROW_BEATS * BEAT
            if self.cells <= 0:
                self.stones += BOSS_STONE_KILLS * stones_per_kill(self.floor)
                self.floor, self.kills_in_floor, self.cells = self.floor + 1, 0, BOSS_CELLS
                self.beaten.append(session)
            seconds = max(0, seconds)
        self.grind(seconds, attack)

    def pick(self):
        """有弱點那一排就先丟，沒有就丟最早拿到的。"""
        weakness = BOSS_WEAKNESS[self.floor % len(BOSS_WEAKNESS)]
        return self.charges.pop(self.charges.index(weakness) if weakness in self.charges else 0)

    def shop(self):
        while self.decor < len(DECOR_PRICES) and self.stones >= DECOR_PRICES[self.decor]:
            self.stones -= DECOR_PRICES[self.decor]
            self.decor += 1


def simulate(case, every_day, days=365):
    """每次打開：先算離開的時間 → 有練就拿大招 → 看五分鐘 → 換擺設。every_day：沒練的日子也開。"""
    times, sets, style, person = case
    tower, session, last_open, decor_by_day = Tower(), 0, None, []
    attack = MIN_ATTACK
    for day in range(days):
        trained = day % 7 in WEEKDAYS[times]
        if trained or every_day:
            if last_open is not None:
                hours = min((day - last_open) * 24, seclusion_cap_hours(session))
                tower.grind(hours * 3600, attack)
            if trained:
                rows = STYLES[style][session % len(STYLES[style])]
                session += 1
                tower.charges += [rows[i * len(rows) // sets] for i in range(sets)][:DAILY_CHARGES]
            attack = attack_on_day(PROFILES[person], day, session)
            tower.watch(ONLINE_SECONDS, attack, session)
            tower.shop()
            last_open = day
        decor_by_day.append(tower.decor)
    return tower, session, decor_by_day


def report():
    print("一週幾次 | 一次幾組 | 練法 | 幾次修煉一隻關主（最久） | 一年幾層 | 剩幾發沒丟 | 擺設：第一週／一年（只在練的那天開） | 擺設：每天開 | 一隻小怪幾秒（年底）")
    for case in CASES:
        lazy, session, decor = simulate(case, every_day=False)
        _, _, daily = simulate(case, every_day=True)
        gaps = [b - a for a, b in zip([0] + lazy.beaten, lazy.beaten)]
        attack = attack_on_day(PROFILES[case[3]], 364, session)
        print(f"{case[0]} | {case[1]} | {case[2]} | {session / max(1, len(lazy.beaten)):.1f}（{max(gaps, default=0)}） | {lazy.floor}"
              f" | {len(lazy.charges)} | {decor[6]}／{decor[-1]} | {daily[6]}／{daily[-1]} | {kill_seconds(lazy.floor, attack):.1f}"
              f" | 靈石 {sum(DECOR_PRICES[:lazy.decor]) + lazy.stones}")


if __name__ == "__main__":
    report()
