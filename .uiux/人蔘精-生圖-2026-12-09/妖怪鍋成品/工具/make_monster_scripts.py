"""把金丹～飛升五境的 anim 腳本各複製一份「_妖怪鍋.py」，只改三件事：
1. 鍋子那層改讀 妖怪鍋/鍋子圖層/（patch_monster.py 的輸出；可用環境變數 MONSTER_DIR 換）
2. 輸出檔名都加「_妖怪鍋」，檢查格放 檢查格_妖怪鍋/，前後對照改成「加特效版 vs 妖怪鍋版」
3. 其他動作、特效一行都不動
在 人蔘精-生圖-2026-12-09/ 底下跑：python 妖怪鍋成品/工具/make_monster_scripts.py
"""
import os, re, sys
FORCE = "--force" in sys.argv  # 預設不覆蓋已經有的 _妖怪鍋.py（元嬰之後手加了「眼冒金星」）

MD = 'MDIR = os.environ.get("MONSTER_DIR", os.path.join("妖怪鍋", "鍋子圖層"))  # 妖怪鍋：鍋子圖層換這裡的\n'
JOBS = {
    "金丹": ("anim_jindan.py", [("swirl, pot, steam = gem(sdir, 1), gem(sdir, 2), gem(sdir, 5)\n",
                                "swirl, pot, steam = gem(sdir, 1), gem(sdir, 2), gem(sdir, 5)\n" + MD + "pot = gem(MDIR, 2)\n")]),
    "元嬰": ("anim_yuanying.py", []),  # 鍋子資料夾本來就是參數，跑的時候指給 妖怪鍋/鍋子圖層
    "化神": ("anim_huashen.py", [("body, hat, sprout, eyes = gem(cdir, 1), gem(cdir, 2), gem(cdir, 3), gem(cdir, 4)\n",
                                 "body, hat, sprout, eyes = gem(cdir, 1), gem(cdir, 2), gem(cdir, 3), gem(cdir, 4)\n" + MD + "hat = gem(MDIR, 2)\n")]),
    "渡劫": ("anim_dujie.py", []),  # 兩半鍋資料夾本來就是參數
    "飛升": ("anim_feisheng.py", [("halo, ribbon, pot, cloud = gem(1), gem(2), gem(3), gem(4)\n",
                                  "halo, ribbon, pot, cloud = gem(1), gem(2), gem(3), gem(4)\n" + MD + "pot = gem(3, MDIR)\n")]),
}
for realm, (name, reps) in JOBS.items():
    src = os.path.join(f"分圖層試做-{realm}", "工具", name)
    s = open(src, encoding="utf-8").read()
    for a, b in reps:
        assert s.count(a) == 1, (realm, a)
        s = s.replace(a, b)
    n0 = s.count('"檢查格"')
    s = s.replace('"檢查格"', '"檢查格_妖怪鍋"')
    s = s.replace(f"{realm}_待機預覽_特效.mp4", f"{realm}_待機預覽_特效_妖怪鍋.mp4")
    s = s.replace(f"{realm}_待機預覽_特效_336x420.gif", f"{realm}_待機預覽_特效_妖怪鍋_336x420.gif")
    s = s.replace(f'"{realm}_待機預覽_336x420.gif"', f'"{realm}_待機預覽_特效_336x420.gif"')  # 對照的左邊改成加特效版
    s = s.replace(f"{realm}_前後對照_336x420.gif", f"{realm}_前後對照_妖怪鍋_336x420.gif")
    s = '# 妖怪鍋版（2026-12-12，make_monster_scripts.py 產生）：只換鍋子圖層、輸出名加「_妖怪鍋」，其他照原腳本。\n' + s
    dst = src.replace(".py", "_妖怪鍋.py")
    if os.path.exists(dst) and not FORCE:
        print(realm, "已經有", dst, "，跳過（要重產加 --force）")
        continue
    open(dst, "w", encoding="utf-8").write(s)
    left = re.findall(r'"[^"]*_待機預覽[^"]*"', s)
    print(realm, "->", dst, "檢查格", n0, "輸出", left)
