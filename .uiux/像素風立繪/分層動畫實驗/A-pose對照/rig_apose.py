"""A-pose 版的 Rigby2D 骨架與待機動畫（路 A、路 B 共用同一套，才比得出拆法的差別）。

用法：python rig_apose.py <工作資料夾> <設定.json>

跟原圖版 rig_build.py 的差別：角色是 A 字站姿（手往斜下張開），動畫一開始就先用骨頭把手擺回自然的樣子：
- 左手（畫面左）整隻從肩膀往身體收 rest_L 度，垂在身旁。原本想擺回扠腰，但手太短，要轉 130 度左右，像素會爛掉。
- 右手（畫面右）整隻從肩膀往身體收 rest_R 度，提著木桶；木桶掛在手上，轉回直立。
其他動作照原圖版：起風吹葉子、5.6 秒掂水桶（手往袖子裡收）、木桶盪、眨眼。身體、衣服、頭、根鬚不動。

設定.json 的 rig 欄位（圖上座標）：
  leaf：莖插進頭頂的地方
  shoulder_L、cuff_L、shoulder_R、cuff_R：肩膀轉軸、袖口
  grip：右手握桶的地方（木桶的轉軸）
  rest_L、rest_R：手要往身體收幾度（正數）
座標：圖上 (px, py) → Rigby (px - W/2, H - py)，原點在畫布底部中央、y 往上；角度逆時針為正。
"""
import json
import math
import os
import sys

LOOP = 9.6
# (骨頭, 父骨頭)
BONES = [('leaf', 'root'), ('arm_L', 'root'), ('arm_R', 'root'), ('hand_R', 'arm_R'), ('bucket', 'hand_R')]
SLOT_BONE = {'leaves': 'leaf', 'sleeve_L': 'arm_L', 'hand_L': 'arm_L', 'sleeve_R': 'arm_R', 'hand_R': 'hand_R', 'objects': 'bucket'}

# 動作的時間點、幅度都照原圖版（rig_build.py），兩版放在一起看才公平
LEAF = [(0, 0), (2.0, 0), (2.5, -13), (3.3, 8), (4.0, -5), (4.6, 2.5), (5.2, 0), (LOOP, 0)]
ARM_LIFT = [(0, 0), (5.6, 0), (5.85, -8), (6.15, 36), (6.5, 36), (6.75, -6), (7.0, 0), (LOOP, 0)]
BUCKET = [(0, 0), (2.5, 0), (3.0, -4), (3.7, 3), (4.3, -1.5), (4.9, 0),
          (5.85, 0), (6.15, -3), (6.5, 2), (6.75, 8), (7.15, -6), (7.55, 3.5), (7.95, -1.5), (8.35, 0), (LOOP, 0)]
BLINK = [(0, True), (1.2, False), (1.35, True), (8.7, False), (8.85, True), (9.15, False), (9.3, True)]


def main(work, config_path):
    cfg = json.load(open(config_path, encoding='utf-8'))
    W, H = cfg['width'], cfg['height']
    rig = cfg['rig']

    def P(name):
        x, y = rig[name]
        return (x - W / 2, H - y)

    def angle(a, b):
        (ax, ay), (bx, by) = P(a), P(b)
        return math.degrees(math.atan2(by - ay, bx - ax))

    # 每根骨頭在世界座標的位置與方向；手臂骨頭沿著手臂指向袖口，平移 x 就是沿著手臂伸縮
    world = {
        'root': ((0.0, 0.0), 0.0),
        'leaf': (P('leaf'), 90.0),
        'arm_L': (P('shoulder_L'), angle('shoulder_L', 'cuff_L')),
        'arm_R': (P('shoulder_R'), angle('shoulder_R', 'cuff_R')),
        'hand_R': (P('cuff_R'), angle('shoulder_R', 'cuff_R')),
        'bucket': (P('grip'), 90.0),
    }
    bones = []
    for name, parent in BONES:
        (x, y), r = world[name]
        (px, py), pr = world[parent]
        c, s = math.cos(math.radians(-pr)), math.sin(math.radians(-pr))
        dx, dy = x - px, y - py
        bones.append({"op": "add_bone", "name": name, "parent": parent,
                      "x": c * dx - s * dy, "y": s * dx + c * dy, "rotation": r - pr, "length": 40})

    def dump(name, obj):
        with open(os.path.join(work, name), 'w', encoding='utf-8') as f:
            json.dump(obj, f, ensure_ascii=False, indent=1)

    dump('bones.json', {"path": "lianqi.rigby", "output": "lianqi_b.rigby", "overwrite": True, "operations": bones})
    dump('patch.json', {"reparent": SLOT_BONE, "top": {"textureFilter": "nearest"}})

    rest_L, rest_R = rig['rest_L'], -rig['rest_R']   # 左手往身體收是逆時針（正），右手是順時針（負）

    def rot(bone, seq, offset=0.0):
        return [{"op": "set_bone_key", "animation": "idle", "bone": bone, "channel": "rotate",
                 "time": round(t, 3), "value": v + offset, "curve": "easeInOut"} for t, v in seq]

    ops = [{"op": "add_animation", "name": "idle"}]
    ops += rot('leaf', LEAF)
    ops += rot('arm_L', [(0, 0), (LOOP, 0)], rest_L)
    ops += rot('arm_R', [(0, 0), (LOOP, 0)], rest_R)
    # 手沿著手臂往袖子裡收：骨頭指向袖口外，所以收進去是負 x
    ops += [{"op": "set_bone_key", "animation": "idle", "bone": "hand_R", "channel": "translate",
             "time": round(t, 3), "x": -v, "y": 0, "curve": "easeInOut"} for t, v in ARM_LIFT]
    ops += rot('bucket', BUCKET, -rest_R)            # 手轉了多少，桶就反轉回來，保持直直掛著
    for t, hide in BLINK:
        k = {"op": "set_attachment_key", "animation": "idle", "slot": "eyes_closed", "time": t}
        k.update({"hide": True} if hide else {"attachment": "eyes_closed"})
        ops.append(k)
    dump('anim.json', {"path": "lianqi_c.rigby", "output": "lianqi_d.rigby", "overwrite": True, "operations": ops})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
