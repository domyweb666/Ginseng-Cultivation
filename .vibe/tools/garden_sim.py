# 園子（練完種下、隔天收成，2026-12-23）一年模擬。跑法：python .vibe/tools/garden_sim.py
# 一週練幾次，會打倒幾隻關主、第幾週拿到新土、收到幾種小人蔘。資料全是假的。
# 規則照抄 RencanCore 的 Garden.swift、GardenTables.swift、Tower.swift；要改數值先改這裡重跑，再改那邊。
# 骰子也跟 Swift 一模一樣（用日期當種子），GardenTests.swift 裡寫死的答案就是用 preview() 算的。
# 2026-12-23 補了保底：連續 12 隻沒拿到新土就送一種。破紀錄那天一定長金的沒算進來（假資料沒有重量）。
# 假設：練完當天丟光大招，隔天就拔，不自己換土；沒算「好幾天沒開」的情況。
import datetime
import io
import statistics
import sys

GROUPS = ["legs", "push", "pull", "home"]
WEAKNESS = ["pull", "legs", "push", "home"]
SOILS, KINDS, FACES = 7, 3, 4
ZONES, FLOORS, BOSS_CELLS, WEAK_CELLS, DAILY = 6, 10, 20, 2, 12
GOLD, MONSTER, MISSING, FULL = 6, 10, 80, 100
PICKS_BEFORE_MONSTER = 3
DECOR, BOSSES_PER_DECOR = 10, 5
PICKS_PER_GIFT_SOIL = 12
MASK = (1 << 64) - 1
WEEKS, RUNS = 52, 300
# 每一輪的起始日差這麼多天，三百輪的日期才不會重疊
RUN_GAP = 371


class Dice:
    """GardenDice：FNV-1a 折成一個數，再用 SplitMix64 一個一個丟。"""

    def __init__(self, seed):
        self.state = 0xCBF29CE484222325
        for byte in seed.encode():
            self.state = ((self.state ^ byte) * 0x100000001B3) & MASK

    def roll(self, count):
        self.state = (self.state + 0x9E3779B97F4A7C15) & MASK
        mixed = self.state
        mixed = ((mixed ^ (mixed >> 30)) * 0xBF58476D1CE4E5B9) & MASK
        mixed = ((mixed ^ (mixed >> 27)) * 0x94D049BB133111EB) & MASK
        return (mixed ^ (mixed >> 31)) % count


def soil_count(bosses, gifted):
    """每一區打倒第一隻關主多一種；第二輪起七種都有。保底送得比較前面就照保底的。"""
    return max(boss_soil_count(bosses), gifted)


def boss_soil_count(bosses):
    if bosses >= ZONES * FLOORS:
        return SOILS
    return 1 + bosses // FLOORS + (1 if bosses % FLOORS else 0)


def default_soil(found, group, count):
    """這一排還沒收齊的最新那塊，全收齊了用最新的。"""
    unfinished = [s for s in range(count) if len(found.get((s, group), ())) < KINDS]
    return max(unfinished, default=count - 1)


def preview(day, group, soil, picks, found, zones):
    """土裡睡的是哪一隻：（第幾種身形, 臉, 是不是金的, 小怪代號或 None）。"""
    dice = Dice(day)
    is_gold = dice.roll(FULL) < GOLD
    is_sneaky = dice.roll(FULL) < MONSTER
    index = dice.roll(zones * KINDS)
    wants_missing = dice.roll(FULL) < MISSING
    have = found.get((soil, group), ())
    missing = [slot for slot in range(KINDS) if slot not in have]
    choices = missing if wants_missing and missing else list(range(KINDS))
    slot = choices[dice.roll(len(choices))]
    face = dice.roll(FACES)
    is_monster = picks == PICKS_BEFORE_MONSTER or (picks > PICKS_BEFORE_MONSTER and is_sneaky)
    monster = f"m{index // KINDS + 1}{index % KINDS + 1}" if is_monster and not is_gold else None
    return slot, face, is_gold, monster


def year(weekdays, plan, sets, start):
    bosses, cells, picks, turn = 0, BOSS_CELLS, 0, 0
    gifted = picks_at_soil = 0
    found, soil_weeks = {}, []
    kinds = golds = monsters = gap = longest = last_new = 0
    for offset in range(WEEKS * 7):
        if offset % 7 not in weekdays:
            continue
        week = offset // 7 + 1
        group = plan[turn % len(plan)]
        turn += 1
        for _ in range(min(DAILY, sets)):
            cells -= WEAK_CELLS if group == WEAKNESS[bosses % len(WEAKNESS)] else 1
            if cells > 0:
                continue
            before = soil_count(bosses, gifted)
            bosses, cells = bosses + 1, BOSS_CELLS
            if soil_count(bosses, gifted) > before:
                picks_at_soil = picks
                soil_weeks.append(week)
        day = (start + datetime.timedelta(days=offset)).isoformat()
        soil = default_soil(found, group, soil_count(bosses, gifted))
        zones = min(ZONES, bosses // FLOORS + 1)
        slot, _, is_gold, monster = preview(day, group, soil, picks, found, zones)
        picks += 1
        golds += is_gold
        monsters += monster is not None
        have = found.setdefault((soil, group), set())
        if monster is None and slot not in have:
            have.add(slot)
            kinds, gap, last_new = kinds + 1, 0, week
        else:
            gap += 1
            longest = max(longest, gap)
        owned = soil_count(bosses, gifted)
        if owned < SOILS and picks - picks_at_soil >= PICKS_PER_GIFT_SOIL:
            gifted, picks_at_soil = owned + 1, picks
            soil_weeks.append(week)
    decor = min(DECOR, bosses // BOSSES_PER_DECOR)
    return [picks, kinds, bosses, decor, golds, monsters, longest, last_new], soil_weeks


PEOPLE = {
    "一週 2 次、每次 3 組": ([0, 3], ["push", "legs", "pull"], 3),
    "一週 2 次": ([0, 3], ["push", "legs", "pull"], 9),
    "一週 3 次": ([0, 2, 4], ["push", "legs", "pull"], 10),
    "一週 5 次": ([0, 1, 2, 3, 4], ["push", "pull", "legs", "home"], 12),
}
LABELS = ["拔幾隻", "幾種", "關主", "擺設", "金的", "小怪", "最久連續舊的", "最後一種新的在第幾週"]


def main():
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
    first = datetime.date(2026, 1, 5)
    for name, (weekdays, plan, sets) in PEOPLE.items():
        runs = []
        for index in range(RUNS):
            start = first + datetime.timedelta(days=index * RUN_GAP)
            runs.append(year(weekdays, plan, sets, start))
        means = [round(statistics.mean(run[0][i] for run in runs), 1) for i in range(len(LABELS))]
        print(name, dict(zip(LABELS, means)), "新土在第", runs[0][1], "週")


if __name__ == "__main__":
    main()
