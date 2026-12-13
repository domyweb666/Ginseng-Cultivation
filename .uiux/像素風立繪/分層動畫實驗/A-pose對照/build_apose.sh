#!/usr/bin/env bash
# 統一後的十二層 → PSD → Rigby2D 綁骨與動畫 → 渲染 → 合成（沿用原圖版的 make_psd.mjs、patch_rigby.py、compose.py、fx.py）
# 用法：bash build_apose.sh <統一圖層資料夾（prep_layers.py 的輸出）> <背景.png> <工作資料夾> <Rigby2D 原始碼資料夾> <設定.json> <輸出資料夾> <檔名前綴>
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; UP="$HERE/.."
LAYERS="$(cd "$1" && pwd)"; BG="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"; WORK="$3"; RIGBY="$4"; CFG="$(cd "$(dirname "$5")" && pwd)/$(basename "$5")"; OUT="$6"; NAME="$7"
W=1008; H=1260
R="node $RIGBY/bin/rigby.js"
mkdir -p "$WORK/raw" && cd "$WORK"

python - "$LAYERS" raw <<'PY'
import json, sys
import numpy as np
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
# 由下到上：頭在上衣底下（衣領蓋住下巴）；桶在右手底下（手握住提把）；袖子蓋在手上（手才像收進袖子）
order = ['roots_L', 'roots_R', 'legwear', 'head', 'eyes_closed', 'topwear', 'leaves',
         'hand_L', 'sleeve_L', 'objects', 'hand_R', 'sleeve_R']
man = []
for n in order:
    a = np.asarray(Image.open(f'{src}/{n}.png').convert('RGBA')).copy()
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0); a[a[..., 3] == 0] = 0
    ys, xs = np.nonzero(a[..., 3])
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    open(f'{out}/{n}.bin', 'wb').write(np.ascontiguousarray(a[y0:y1, x0:x1]).tobytes())
    man.append(dict(name=n, left=int(x0), top=int(y0), right=int(x1), bottom=int(y1)))
json.dump(dict(width=a.shape[1], height=a.shape[0], layers=man), open(f'{out}/manifest.json', 'w'))
PY
node "$UP/make_psd.mjs" "$RIGBY" raw lianqi.psd
$R import-psd lianqi.psd -f
python "$HERE/rig_apose.py" . "$CFG"
$R call batch_edit --args-file bones.json
python -I "$UP/patch_rigby.py" lianqi_b.rigby lianqi_c.rigby patch.json
$R call batch_edit --args-file anim.json
$R call set_output --path lianqi_d.rigby --fps 20 --width $W --height $H --background transparent \
  --framing fixed --frame_x 0 --frame_y $((H / 2)) --frame_scale 1
rm -rf out
$R render lianqi_d.rigby -a idle --out out/ --format png --engine chromium -f
FX_CFG="$LAYERS/fx.json" python "$UP/compose.py" "$BG" out "$OUT" "$NAME"
