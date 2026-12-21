"""把六境背面動畫的去背逐格圖改成 app 認得的檔名（2026-12-22）。

用法：python .vibe/tools/tower_hero_frames.py <背面動畫資料夾> <輸出資料夾>
每境要剛好 29 張 768 見方、有透明的 PNG：照檔名排，前 20 張攻擊、後 9 張待機。有一境不對就整批不寫。
"""
import shutil
import sys
from pathlib import Path

from PIL import Image

REALMS = ["築基", "金丹", "元嬰", "化神", "渡劫", "飛升"]
ATTACK, IDLE, SIDE = 20, 9, 768


def frames(source: Path, realm: str) -> list[Path]:
    files = sorted((source / realm / "去背逐格").glob("*.png"))
    if len(files) != ATTACK + IDLE:
        sys.exit(f"{realm}：要 {ATTACK + IDLE} 張，現在 {len(files)} 張")
    for file in files:
        with Image.open(file) as image:
            if image.size != (SIDE, SIDE) or image.mode != "RGBA":
                sys.exit(f"{realm} {file.name}：{image.size} {image.mode}，要 {SIDE} 見方 RGBA")
    return files


def main() -> None:
    source, target = Path(sys.argv[1]), Path(sys.argv[2])
    found = [frames(source, realm) for realm in REALMS]
    target.mkdir(parents=True, exist_ok=True)
    for index, files in enumerate(found):
        for number, file in enumerate(files):
            action, order = ("attack", number) if number < ATTACK else ("idle", number - ATTACK)
            shutil.copyfile(file, target / f"hero-r{index}-{action}-{order:02d}.png")
    total = sum(file.stat().st_size for file in target.glob("hero-r*.png"))
    print(f"{len(REALMS)} 境共 {sum(map(len, found))} 張，{total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
