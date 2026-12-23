# 園子（練完種下、隔天收成，2026-12-23）三年模擬。跑法：python .vibe/tools/garden_sim.py
# 一週練幾次，會打倒幾隻關主、第幾週拿到新土、收到幾種小人蔘。資料全是假的。
# 規則照抄 RencanCore 的 Garden.swift、GardenTables.swift、Tower.swift；要改數值先改這裡重跑，再改那邊。
# 骰子也跟 Swift 一模一樣（用日期當種子），GardenTests.swift 裡寫死的答案就是用 preview() 算的。
# 2026-12-23 補了保底：連續 12 隻沒拿到新土就送一種。破紀錄那天一定長金的沒算進來（假資料沒有重量），
# 所以年份是低估的。假設每 28 天量一次體組成。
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
PICK_YEARS, GOLD_YEARS, BOSS_YEARS, MEASURE_YEARS, MEASURE_DAYS, CENTURY = 10, 20, 10, 20, 28, 100
MASK = (1 << 64) - 1
WEEKS, RUNS = 156, 40
# 每一輪的起始日差這麼多天，三百輪的日期才不會重疊
RUN_GAP = 1099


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


def closest_slot(ages, group):
    """這一排最快滿下一個一百年的是第幾種。"""
    return min(range(KINDS), key=lambda slot: CENTURY - ages.get((group, slot), 0) % CENTURY)


def preview(day, group, soil, picks, found, zones, ages):
    """土裡睡的是哪一隻：（第幾種身形, 臉, 是不是金的, 小怪代號或 None）。"""
    dice = Dice(day)
    is_gold = dice.roll(FULL) < GOLD
    is_sneaky = dice.roll(FULL) < MONSTER
    index = dice.roll(zones * KINDS)
    wants_missing = dice.roll(FULL) < MISSING
    have = found.get((soil, group), ())
    missing = [slot for slot in range(KINDS) if slot not in have]
    wanted = missing or [closest_slot(ages, group)]
    choices = wanted if wants_missing else list(range(KINDS))
    slot = choices[dice.roll(len(choices))]
    face = dice.roll(FACES)
    is_monster = picks == PICKS_BEFORE_MONSTER or (picks > PICKS_BEFORE_MONSTER and is_sneaky)
    monster = f"m{index // KINDS + 1}{index % KINDS + 1}" if is_monster and not is_gold else None
    return slot, face, is_gold, monster


def year(weekdays, plan, sets, start):
    bosses, cells, picks, turn = 0, BOSS_CELLS, 0, 0
    gifted = picks_at_soil = pending = 0
    ages, centuries = {}, [0] * 6
    found, soil_weeks = {}, []
    kinds = golds = monsters = gap = longest = last_new = 0
    for offset in range(WEEKS * 7):
        # 每 28 天量一次體組成
        if offset % MEASURE_DAYS == 0:
            pending += MEASURE_YEARS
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
            pending += BOSS_YEARS
            if soil_count(bosses, gifted) > before:
                picks_at_soil = picks
                soil_weeks.append(week)
        day = (start + datetime.timedelta(days=offset)).isoformat()
        soil = default_soil(found, group, soil_count(bosses, gifted))
        zones = min(ZONES, bosses // FLOORS + 1)
        slot, _, is_gold, monster = preview(day, group, soil, picks, found, zones, ages)
        picks += 1
        golds += is_gold
        monsters += monster is not None
        if monster is None:
            before = ages.get((group, slot), 0)
            ages[(group, slot)] = before + PICK_YEARS + GOLD_YEARS * is_gold + pending
            pending = 0
            centuries[offset // 182 if offset < 1092 else 5] += ages[(group, slot)] // CENTURY - before // CENTURY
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
    return [picks, kinds, bosses, decor, golds, monsters, longest, last_new, *centuries], soil_weeks


PEOPLE = {
    "一週 2 次、每次 3 組": ([0, 3], ["push", "legs", "pull"], 3),
    "一週 2 次": ([0, 3], ["push", "legs", "pull"], 9),
    "一週 3 次": ([0, 2, 4], ["push", "legs", "pull"], 10),
    "一週 5 次": ([0, 1, 2, 3, 4], ["push", "pull", "legs", "home"], 12),
}
LABELS = ["拔幾隻", "幾種", "關主", "擺設", "金的", "小怪", "最久連續舊的", "最後一種新的在第幾週"]
LABELS += [f"第{half}個半年滿百年幾次" for half in range(1, 7)]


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
