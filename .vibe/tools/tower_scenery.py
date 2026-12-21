# 妖怪廚房六區的戰場背景與四招特效的形狀（2026-12-22）。沒有正式圖之前用這份畫的頂著。
# 跑法：python .vibe/tools/tower_scenery.py，寫出 ios/Rencan/Resources/TowerScenery.json。
# 座標照介面稿：寬 390，地板線在 y=560；路徑只用 M L H V C Q Z 的絕對座標，app 的 TowerPath 只認這幾個。
# 顏色寫顏色集的名字，色碼在 .vibe/tools/domy_colors.mjs。
import io
import json
import os

n=lambda v:('%.1f'%v).rstrip('0').rstrip('.')
def ell(cx,cy,rx,ry=None):
    ry=ry or rx;k=.5523
    p=lambda *a:' '.join(n(v) for v in a)
    return (f"M{p(cx-rx,cy)}C{p(cx-rx,cy-ry*k,cx-rx*k,cy-ry,cx,cy-ry)}C{p(cx+rx*k,cy-ry,cx+rx,cy-ry*k,cx+rx,cy)}"
            f"C{p(cx+rx,cy+ry*k,cx+rx*k,cy+ry,cx,cy+ry)}C{p(cx-rx*k,cy+ry,cx-rx,cy+ry*k,cx-rx,cy)}Z")
def rect(x,y,w,h): return f"M{n(x)} {n(y)}H{n(x+w)}V{n(y+h)}H{n(x)}Z"
def jar(x,y,k):
    P=lambda a,b:f"{n(x+a*k)} {n(y+b*k)}"
    return f"M{P(-16,-44)}L{P(16,-44)}L{P(16,-37)}C{P(30,-31)} {P(36,-21)} {P(36,-11)}C{P(36,-3)} {P(30,0)} {P(24,0)}L{P(-24,0)}C{P(-30,0)} {P(-36,-3)} {P(-36,-11)}C{P(-36,-21)} {P(-30,-31)} {P(-16,-37)}Z"
def bowl(x,y,w,d): return f"M{n(x)} {n(y)}H{n(x+w)}C{n(x+w)} {n(y+d*1.3)} {n(x)} {n(y+d*1.3)} {n(x)} {n(y)}Z"
flame=lambda x:f"M{x} 530C{x-6} 504 {x+12} 500 {x+14} 476C{x+28} 490 {x+24} 500 {x+32} 504C{x+34} 496 {x+38} 494 {x+38} 488C{x+52} 506 {x+52} 520 {x+46} 530Z"
beam=rect(-200,-600,790,696)
def tiles(ys,xs,t=3): return ''.join(rect(-200,y,790,t) for y in ys)+''.join(rect(x,96,t,464) for x in xs)
S=[]
# 1 柴房
logs=lambda pts,r:''.join(ell(x,y,r) for x,y in pts)
L=[(-2,534),(44,534),(-20,494),(22,494),(64,494),(0,454),(44,454),(-22,414),(22,414)]
R=[(346,534),(392,534),(326,494),(368,494),(410,494),(348,454),(390,454),(370,414),(412,414)]
S.append([('beam',1,beam+rect(-200,250,790,8)),('beam',.45,''.join(rect(x,96,4,464) for x in(-60,14,88,162,236,310,384,458))),
 ('glow',.55,rect(148,128,94,96)),('propDark',1,rect(138,118,114,10)+rect(138,224,114,10)+rect(138,118,10,116)+rect(242,118,10,116)+rect(191,118,8,116)),
 ('propDark',1,logs(L+R,23)),('prop',1,logs(L+R,17)),('propDark',.7,logs(L+R,9)),('prop',1,logs(L+R,5)),
 ('floorLine',1,"M300 552L318 330L328 331L312 553Z"),('beam',1,"M296 344C296 318 312 304 336 306C330 322 334 342 344 356C326 360 308 356 296 344Z")])
# 2 洗菜池
S.append([('beam',1,beam),('steam',.35,tiles((150,206,262,318,374,430,486),(-46,10,66,122,178,234,290,346,402))),
 ('propDark',1,"M30 372V300C30 262 84 262 84 300V318H70V302C70 282 46 282 46 302V372Z"+rect(20,330,38,10)),
 ('propDark',1,"M360 372V300C360 262 306 262 306 300V318H320V302C320 282 344 282 344 302V372Z"+rect(332,330,38,10)),
 ('prop',1,rect(-80,384,184,176)+rect(286,384,184,176)),('steam',.7,rect(-86,370,196,16)+rect(280,370,196,16)),
 ('propDark',1,"M-20 408H78V452C78 466 70 474 56 474H2C-12 474 -20 466 -20 452Z"+"M312 408H410V452C410 466 402 474 388 474H334C320 474 312 466 312 452Z"),
 ('steam',.6,''.join(ell(*c) for c in((22,402,13),(44,398,17),(64,404,11),(336,402,12),(356,397,16),(378,403,13),(72,352,8),(92,322,6),(300,344,7),(290,312,5))))])
# 3 砧板台
kn=lambda x,y,h:f"M{x} {y}H{x+30}V{y+h}C{x+18} {y+h} {x+6} {y+h-10} {x} {y+h-26}Z"
S.append([('beam',1,beam),('glow',.4,ell(195,420,300,230)),('beam',1,rect(-200,236,790,12)),
 ('propDark',1,rect(34,222,10,40)+rect(84,222,10,34)+rect(296,222,10,36)+rect(346,222,10,42)),
 ('steam',.75,kn(24,262,84)+kn(74,256,62)+kn(286,258,70)+kn(336,264,88)),
 ('prop',1,rect(-80,420,176,140)+rect(294,420,176,140)),('propDark',1,rect(-86,406,190,16)+rect(286,406,190,16)),
 ('wallTop',1,"M-6 406V348C-6 338 0 332 10 332H60C70 332 76 338 76 348V406Z"),('beam',1,ell(35,350,6)),
 ('beam',1,"M318 406L326 356H378L370 406Z"),('outline',.8,rect(334,336,8,22)+rect(348,330,8,28)+rect(362,338,8,20)),
 ('beam',.5,rect(-80,470,176,5)+rect(294,470,176,5)+rect(-80,514,176,5)+rect(294,514,176,5))])
# 4 灶台
S.append([('glow',.6,ell(195,420,330,250)),('beam',1,"M-200 -600H590V96Q195 142 -200 96Z"),('propDark',1,rect(-200,180,790,13)+''.join(rect(x,193,5,h) for x,h in((38,58),(90,44),(302,66),(348,40)))),
 ('beam',1,bowl(18,250,44,24)+bowl(74,236,36,18)+bowl(278,258,52,26)+bowl(334,232,32,18)),
 ('prop',1,rect(-80,372,170,188)+rect(300,372,170,188)),('beam',1,rect(-80,360,184,16)+rect(286,360,184,16)+jar(28,360,1)+jar(352,360,1.1)),('propDark',1,jar(80,360,.7)),
 ('outline',1,"M8 470C8 420 76 420 76 470V530H8ZM314 470C314 420 382 420 382 470V530H314Z"),
 ('fire',1,flame(18)+flame(324))])
# 5 蒸籠間
S.append([('beam',1,"M-200 -600H590V90Q195 130 -200 90Z"),
 ('prop',1,rect(-30,300,110,44)+rect(-24,348,100,44)+rect(-30,396,110,44)+rect(-24,444,100,116)+rect(312,260,110,44)+rect(318,308,100,44)+rect(312,356,110,44)+rect(318,404,100,156)),
 ('propDark',1,rect(-36,290,122,12)+rect(306,250,122,12)+rect(-36,388,122,10)+rect(306,348,122,10)+rect(-24,480,100,5)+rect(318,440,100,5)+rect(318,484,100,5)+rect(-24,522,100,5)+rect(318,526,100,5)),
 ('steam',.45,ell(40,240,38)+ell(80,206,28)+ell(352,204,42)+ell(312,170,26)+ell(195,520,260,50))])
# 6 醬缸窖
S.append([('glow',.35,ell(195,330,230,210)),('beam',1,"M-200 -600H590V560H470V380C470 150 320 110 195 110C70 110 -80 150 -80 380V560H-200Z"),
 ('beam',.35,rect(-80,300,550,4)+rect(-80,372,550,4)+rect(-80,444,550,4)+rect(60,304,4,68)+rect(330,304,4,68)+rect(120,376,4,68)+rect(270,376,4,68)),
 ('outline',.8,rect(193,110,4,60)),('propDark',1,rect(172,168,46,8)+rect(172,214,46,8)),('glow',.95,rect(176,176,38,38)),
 ('propDark',1,jar(40,560,2.5)+jar(360,560,2.7)),('prop',1,jar(-14,560,1.9)+jar(100,560,1.0)+jar(410,560,1.8)+jar(296,560,1.05)),
 ('glow',.8,rect(22,496,36,36)+rect(340,494,38,38)),('beam',1,rect(-8,442,96,10)+rect(308,433,104,10)),
 ('prop',1,jar(40,442,1.35)+jar(360,433,1.4)),('floorLine',1,rect(10,380,60,8)+rect(329,369,62,8))])

# 四招的特效，各自的框：地刺 300x70、手掌 110x120、弧線 160x160（只描線）、星星 60x60；靈石 24x24
rr = lambda x, y, w, h, r: (
    f"M{x} {y+r}C{x} {y} {x+w} {y} {x+w} {y+r}V{y+h-r}C{x+w} {y+h} {x} {y+h} {x} {y+h-r}Z")
EFFECTS = {
    "spike": "M0 70L26 20L50 54L84 2L114 52L150 8L184 52L216 2L248 54L274 20L300 70Z",
    "palm": rr(22, 20, 18, 60, 9) + rr(40, 6, 18, 70, 9) + rr(58, 4, 18, 70, 9) + rr(76, 14, 18, 64, 9)
    + "M22 58H94V78C94 104 80 116 58 116C40 116 30 106 20 90L4 68C-2 58 10 48 18 58L26 68Z",
    "wave": "M20 130C50 20 120 20 140 60",
    "star": "M30 2L38 19L57 16L46 31L57 46L38 43L30 58L22 43L3 46L14 31L3 16L22 19Z",
    "stone": "M12 0L24 12L12 24L0 12Z",
}
FLOOR = ["M195 560V850", "M110 560L20 850", "M280 560L370 850", "M30 560L-150 850", "M360 560L540 850",
    "M-200 604H590", "M-200 676H590"]
SHARED = {"outline": "TowerOutline", "glow": "TowerGlow", "fire": "TowerFire", "steam": "TowerSteam"}


def color(zone, tone):
    return SHARED.get(tone) or f"TowerZone{zone + 1}{tone[0].upper()}{tone[1:]}"


zones = [
    [{"color": color(index, tone), "opacity": opacity, "path": path} for tone, opacity, path in shapes]
    for index, shapes in enumerate(S)
]
root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
target = os.path.join(root, "ios", "Rencan", "Resources", "TowerScenery.json")
with io.open(target, "w", encoding="utf-8", newline="\n") as handle:
    json.dump({"floorLines": "".join(FLOOR), "zones": zones, "effects": EFFECTS}, handle, indent=1)
    handle.write("\n")
print("寫好", len(zones), "區")
