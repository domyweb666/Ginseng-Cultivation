# Mobbin 參考筆記 S1：主視覺與進度（境界頁第一屏、突破慶祝）

2026-11-28｜平台 iOS｜搜尋 11 次（畫面 9 次、流程 2 次），每次都看過回傳的圖。
正式參考 8 個，其中 4 個來自健身以外的領域（餐飲會員、新聞、語言學習、螢幕時間管理）。

現況問題（這一份只處理這三件）：

- 核心動作卡的後半句「還差多少肌肉升下一期」第一屏看不清楚：下一期卡排在立繪卡下面，又被浮動「＋ 記一筆修煉」膠囊蓋住一半。
- 宗門身分在同一頁出現兩次（頂部宗門小卡、下方三格數字的第三格）。
- 突破慶祝是全螢幕黑底、4.5 秒自動關，畫面上沒有下一步，也不能分享。

## 先講結論

1. 把「下一期 金丹後期｜還差 1.1 公斤肌肉」收進深色立繪卡底部，不要再單獨一張卡。Nike Run Club 的等級卡就是這樣排：等級色整張卡、一個大數字、細進度條，條下一行「43.04 mi to 1st milestone」。收進去之後，浮動膠囊就蓋不到它。
2. 剩多少用一句話寫：數字＋單位＋下一期名稱，例如「再長 1.1 公斤肌肉，升金丹後期」（Honest Greens 的「Get 20 more stamps for Champ!」同一個句型）。初中後三段改成三個節點，目前那段實心，段名寫在節點下面。
3. 突破慶祝加兩樣東西：一行「下一期還差多少」（Yahoo News 的「15 more reads until you reach Explorer」），和一顆小分享鈕，點了先看到要分享的圖卡再選管道（Duolingo 的分享流程）。關閉交給使用者，Cal AI 有左上 X，底下還有一行「Not enjoying badge celebrations?」給不想看慶祝的人。
4. 宗門身分只留一處。我推薦拿掉頂部宗門小卡，宗門身分留在下方三格數字；理由是核心動作卡沒有提到宗門，頂部那張卡拿掉後，立繪卡整張往上移，「還差多少」就進得了第一屏。另一個選法是保留頂部小卡、拿掉第三格，兩者都好改回來。

## 搜尋紀錄

| # | 工具 | query | 這次挑出來的 |
|---|---|---|---|
| 1 | search_screens（deep, 12） | fitness app home screen with level progress toward next level | Nike Run Club 等級卡、Runna（反例） |
| 2 | search_screens（deep, 12） | habit tracker home screen with pet character as the main visual | Finch 首頁 |
| 3 | search_screens（deep, 12） | level up celebration screen | Yahoo News 升級頁 |
| 4 | search_screens（deep, 12） | loyalty rewards app tier status card showing points needed to reach the next tier | Honest Greens、American Airlines |
| 5 | search_flows（4） | reaching a new level celebration followed by sharing the achievement | Duolingo 分享流程、Yahoo News 等級流程 |
| 6 | search_screens（deep, 12） | health app home summary with one large key score as the hero metric | Opal、Lifesum、Withings、Oura |
| 7 | search_screens（deep, 12） | profile header with current level badge and experience points bar showing how much is left to the next level | Garmin、adidas Running |
| 8 | search_screens（deep, 10） | Gentler Streak home screen with character and activity status | Gentler Streak 首頁 |
| 9 | search_screens（deep, 10） | RPG style habit app home with avatar, health bar and experience bar | Life Reset（反例）、Opal 個人頁（反例） |
| 10 | search_screens（deep, 12） | workout app new personal record or milestone achieved full screen celebration with share option | Cal AI、Any Distance、Withings 徽章 |
| 11 | search_flows（3） | Finch completing goals until the pet's adventure progress fills up and a celebration appears | Finch 完成目標流程 |

---

## 參考 1：Finch 首頁，角色正下方就是「離下一次冒險還差幾格」

- 連結：https://mobbin.com/screens/b5d29fad-9c88-43e0-9aa0-05b7602ab48d?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：畫面｜方向：易用性、可讀性、獨特性｜領域：自我照顧、習慣
- 看得到的做法：螢幕上方約四成是角色所在的房間插圖，角色站在正中，插圖上沒有疊任何數字。插圖下緣緊接一張半透明深綠圓角卡：左邊閃電圖示，標題「10th Adventure」，下面一條粗的黃色進度條，「3 / 20」直接寫在條的正中間。再往下才是「10 goals left for today!」和待辦清單。底部是一般的六格分頁列，沒有浮動按鈕壓在進度卡上。
- 對應我們的問題：「還差多少」看不清楚。Finch 把離下一個門檻多遠放在角色正下方、清單之上，數字寫在條裡，看一眼就懂。我們可以把下一期資訊移到立繪卡正下方，或收進立繪卡底部，讓它落在膠囊上方。
- 不能照抄的地方：房間是彩色場景，我們的境界卡已定案為深色純色，不加場景背景。Finch 的單位是能量格，我們是公斤肌肉，條要能表示 1.1 公斤這種小數。Finch 首頁其他狀態有「back in 7:59:48」倒數，那部分不學。
- 圖上實際看到：灰髮小鳥穿紫色衣服站在房間中間、左邊鳥巢、右邊門；深綠卡上「10th Adventure」與黃色條內「3 / 20」；「10 goals left for today!」；清單第一項「Drink water」下方一行「Almost there, Alex!」；分頁列 Home / Quests / Shop / Friends / Bag / Lee。

## 參考 2：Nike Run Club「Run Level」等級卡，等級色整張卡＋大數字＋離里程碑還差多少

- 連結：https://mobbin.com/screens/6d298284-0016-475e-b33e-2d67e78515fe?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：畫面｜方向：可讀性、視覺美感｜領域：跑步
- 看得到的做法：卡片底色就是目前等級的顏色（橘色等級，整張橘卡）。左上小字寫等級名「Orange」，右上是盾牌形等級徽章。中間是超大粗斜體數字「49.5」，下面一行「Total Miles」。再下面一條細進度條（深色填滿約前 15%，中段有一個小標記點），條正下方寫「43.04 mi to 1st milestone」。卡外另有一顆「View Run Levels」外框按鈕，等級規則都在那裡面。
- 對應我們的問題：這張卡把「現在是什麼等級」和「離下一個門檻還差多少」放在同一張卡。我們現在拆成立繪卡與下一期卡兩張，下一期卡就被膠囊蓋到。照它的排法，把「還差 1.1 公斤肌肉到金丹後期」和三段條收進立繪卡底部，立繪卡自己就把核心動作卡那句話講完。「卡片顏色＝等級顏色」也跟七境各一種深色純色卡的定案一致。
- 不能照抄的地方：Nike 的大數字是累計里程，我們卡上最大的字應該是境界名，FFMI、還差公斤用系統字、比境界名小。橘色亮底配黑字是 Nike 的品牌風，我們是深色底，條和小字要改淺色並檢查對比。這張卡在活動頁要往下捲才看得到，位置不要照抄。
- 圖上實際看到：「Run Level」區塊標題、橘卡左上「Orange」、右上「RUN」盾牌、「49.5」、「Total Miles」、細進度條、「43.04 mi to 1st milestone」、卡下「View Run Levels」；上方還有 Bronze、Silver 兩列獎章和「View All」。

## 參考 3：Honest Greens 會員頁「YOU'RE A STARTER.」，一句話寫還差多少＋四階節點條

- 連結：https://mobbin.com/screens/329b84ac-47bd-4b3e-b878-1e5ed9935651?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：畫面｜方向：可讀性、易用性｜領域：餐飲會員（不同領域）
- 看得到的做法：粗體標題「YOU'RE A STARTER.」直接講目前階級，右邊一顆黑底小鈕「Know +」收規則說明。下面兩行灰字「You have 0 green stamps.」「Get 20 more stamps for Champ!」，數字加粗。再下面一條橫線串四個節點（Starter、Champ、Star、Legend），目前那一個是實心綠點，其餘灰圈，節點名稱下用小字寫範圍（0 - 20、20 - 50、50 - 100、100+）。
- 對應我們的問題：下一期門檻的寫法。「再 N 個，升 X」把數量、單位、下一級名稱寫進同一句，我們可以寫「再長 1.1 公斤肌肉，升金丹後期」。節點條直接對應初期、中期、後期，比現在的三段條多了段名。FFMI 公式和各期門檻照「Know +」的做法收進一顆小鈕，符合規則藏起來。
- 不能照抄的地方：圖上有「0 green stamps will expire on 01/01/2026」，點數會過期是讓人怕失去的做法，不做。它四個節點排得下，我們七境乘三期有 21 段，只排這一境的三期加下一境名稱。範圍小字放到我們這邊會變成 FFMI 數值，一般人看不懂，第一屏不放。另外它的「Starter」在頭像旁標籤和下方標題各出現一次，兩處挨在一起；我們的宗門身分是分在頁首和頁中兩處，情況不同。
- 圖上實際看到：頭像旁「Starter」標籤、「ALEX SMITH」、「YOU'RE A STARTER.」、黑色「Know +」、兩行灰字、四節點 Starter 0 - 20／Champ 20 - 50／Star 50 - 100／Legend 100+、過期提示、下方「REWARDS.」和邀請好友卡。

## 參考 4：Yahoo News 升級頁「You moved up to Seeker」，像素圖等級卡＋下一級還差幾篇＋分享

- 連結：https://mobbin.com/screens/39200ee8-5742-4e3c-878a-f17067e441d1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：畫面｜方向：獨特性、細節體驗、視覺美感｜領域：新聞（不同領域）
- 看得到的做法：以面板方式疊在原頁上，頂端露出一點底下的頁面，左上 X 關閉。上半是一張深色圓角卡，卡內是淺藍底的像素格子圖，散著幾個彩色方塊和一團黑色像素形狀。卡的左下角寫等級名「Seeker」（灰色大字）和「10+ READS」小字，右下角是「y!」標誌。卡下大標題「You moved up to Seeker」，副標一行「15 more reads until you reach Explorer」。兩顆鈕：紫色實心「Share」在上，外框「View levels」在下。
- 對應我們的問題：這張跟我們的突破慶祝幾乎同構：像素圖放在深色卡上，等級名在左下，品牌記號在右下（對應我們的境界名與紅印章「境」）。它在慶祝當下就說了下一級還差多少，我們現在只有境界名大字，4.5 秒就關。照它的結構，突破頁可以是：立繪卡、「突破至 金丹 中期」、一行「下一期 金丹後期 還差 X 公斤肌肉」、兩顆鈕（好、分享）。
- 不能照抄的地方：它用的是面板，我們是全螢幕黑底，兩種都行；慶祝頁的金框若保留，記得定案「境界碑不要漸層外框」，金框做成純色。它的分享是最顯眼的紫色實心鈕，我們沒有社群功能，主鈕留給「好」，分享放次要。這張像素圖看起來是靜止的（靜態圖推測），我們的立繪會呼吸，這是我們多出來的。
- 圖上實際看到：左上 X、深色圓角卡與淺藍像素格子圖、左下「Seeker」「10+ READS」、右下「y!」、標題「You moved up to Seeker」、副標「15 more reads until you reach Explorer」、紫色「Share」、外框「View levels」。

## 參考 5：Duolingo 分享成就流程（2 步），達成畫面旁的小分享鈕，點了先看圖卡再選管道

- 連結：https://mobbin.com/flows/3f0795fd-8c9a-4887-acbb-cdd1ffa81b3d?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：流程｜方向：細節體驗、易用性｜領域：語言學習（不同領域）
- 看得到的做法：第 1 步白底，吉祥物站在綠色台座上，下面法國國旗加大數字「5」，標題「You unlocked your Duolingo French Score!」。底部一排：左邊一顆小方形分享圖示鈕，右邊一顆很寬的藍色「CONTINUE」，主鈕是繼續，分享只是旁邊的小鈕。第 2 步背景變暗，中間浮出預覽圖卡（淺綠底、左上日期「DECEMBER 19, 2024」、國旗加「5」、「My Duolingo French Score is 5!」、右邊吉祥物、左下 duolingo 字標），下方白色面板標題「SHARE FRENCH SCORE」，四個圓形選項 Messages、Instagram、Save image、More，左上 X 可取消。
- 對應我們的問題：突破之後的分享。先讓人看到要分享出去的圖長什麼樣，再選管道；分享鈕做小、放在繼續旁邊，不想分享的人一鍵就走。我們可以照這個比例：主鈕「好」、旁邊小分享鈕，點了才生成「立繪＋境界名＋日期＋印章」的圖卡。
- 不能照抄的地方：圖卡上只放境界名和日期，預設不放體重、體脂、FFMI，體組成是私人數字。Duolingo 另一個分享流程有「SHARE +20 GEMS」（分享送寶石），用獎勵換分享不做。它的分享面板是自己畫的，我們直接用系統分享表單（SwiftUI 的 ShareLink）就好，少一個要維護的畫面。
- 圖上實際看到：兩張都看到。第 1 張吉祥物、國旗＋「5」、標題、左下小分享鈕＋「CONTINUE」；第 2 張變暗背景上的預覽卡（日期、國旗＋5、句子、吉祥物、字標）與底部「SHARE FRENCH SCORE」面板、Messages / Instagram / Save image / More。

## 參考 6：Opal 首頁第一屏，主視覺下方一個大分數＋三顆小分數

- 連結：https://mobbin.com/screens/a485beb8-1774-428a-94b3-66be0b72539e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：畫面｜方向：視覺美感、可讀性、獨特性｜領域：螢幕時間管理（不同領域）
- 看得到的做法：深色岩洞背景，正中一顆彩色 3D 寶石立在石台上，約占上方四成。寶石下面小字「Score」，接著大數字「81」加一個向上小三角。數字下方用一條括號狀細線連到三顆膠囊「53 Sleep」「90 Focus」「100 Rest」，每顆膠囊外圈帶一段環形進度。再往下才是建議卡（Trouble winding down?）。底部三格浮動分頁列（Home / My Apps / Timer），上面疊一顆「2 allowed」小膠囊，壓到建議卡下緣。
- 對應我們的問題：一個主要數字當主角。它的層級分三層：主視覺、一個大數字、三個小數字，字級差很多，第一屏就這些。我們立繪卡那行「FFMI 20.33・根基穩固・體脂 14.2%」三樣東西一樣大擠在一行，可以照它分主次：大的只留一個（境界名，或還差公斤），其他縮成兩三顆小膠囊，或移去分析頁。它也是三格浮動分頁列，可以拿來比對間距。
- 不能照抄的地方：「2 allowed」膠囊壓到卡片內容，跟我們膠囊蓋住下一期卡是同一個毛病，這點是反例。右上火焰「5」是連續天數，不放。3D 寶石加寫實光影跟我們的像素立繪、米色底差很遠，參考它的字級層次就好。若加小膠囊，要先把重複的宗門身分拿掉，免得第一屏數字變多。
- 圖上實際看到：左上「Opal」字標、右上火焰「5」與頭像鈕、寶石、「Score」「81 ▲」、括號線連到三顆膠囊、「Sleep / Last Pickup」卡與「Meditate and Sleep」鈕、「2 allowed >」、浮動分頁列。

## 參考 7：Gentler Streak 首頁第一屏，角色＋一句大字狀態＋三段色條

- 連結：https://mobbin.com/screens/f9bf6004-fa31-4dbe-818a-6acbd51f0cae?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：畫面｜方向：可讀性、視覺美感、獨特性｜領域：健身
- 看得到的做法：上方約三成是吉祥物坐在雲上的插圖，右上一顆頭像鈕。插圖下「Hi Alex,」小字，接著一行粗體大字狀態「Day to Rest and Recover」，下面四行說明。說明下方一條橫向三段色條（左灰短段、中間綠色長段、右邊紅段，紅段尾端有紅圈驚嘆號）。再往下是「Today's Recommendations」兩顆膠囊（Rest、Active Recovery）和「Monthly Recap」卡。底部三格浮動分頁列（Streak / Activities / Insights）浮在 Monthly Recap 卡上。
- 對應我們的問題：它的第一屏順序是「角色、現在的狀態（一句大字）、在哪一段（色條）」，跟我們「立繪、境界名、初中後三段」同構，色條在第一屏中段，浮動分頁列只壓到更下面的卡。這是「把下一期資訊往上提」的實例，分頁列也是三格浮動，間距可以直接比。
- 不能照抄的地方：四行說明太長，我們狀態下面最多一行。它的紅段配警示圖示，意思是練過頭；我們的初中後沒有好壞，不需要警示段。靜態圖看不出使用者目前在條上的哪一點，我們的條要明確標出目前位置。招呼語「Hi Alex,」不需要。
- 圖上實際看到：雲上的愛心形吉祥物、右上頭像鈕、「Hi Alex,」、「Day to Rest and Recover」、四行說明、灰綠紅三段條與紅圈驚嘆號、「Today's Recommendations」「Rest」「Active Recovery」、「Monthly Recap」與「NEW」橘卡、浮動分頁列。

## 參考 8：Cal AI 徽章頁「First Drop」，一行講怎麼達成＋分享＋給不想看慶祝的人一個出口

- 連結：https://mobbin.com/screens/a4916474-2ab6-4e3c-8ccb-adf81735c3b7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：畫面｜方向：細節體驗、易用性｜領域：飲食與體重紀錄
- 看得到的做法：全螢幕粉紫漸層底，左上一顆圓形 X。正中一枚大徽章（金屬環、「1 lb」、小蘋果）。下面三行：灰色小字「Badge Unlocked」、粗體大字「First Drop」、灰色小字「Lose 1 pound」。底部兩顆鈕：黑色實心「Share Your Badge」（帶分享圖示）、外框「View All Badges」。最下面一行灰字「Not enjoying badge celebrations?」，點下去之後是什麼畫面看不到（靜態圖推測是關掉慶祝的入口）。
- 對應我們的問題：突破慶祝的三個細節。關閉交給使用者（X），我們現在 4.5 秒自動關，想分享或想多看一眼的人會來不及，要保留自動關的話，至少點分享時要停住。名稱下一行白話講怎麼做到的，例如「這個月多長了 0.8 公斤肌肉」（例句，數字要用實際紀錄）。給不想看慶祝的人一個出口，符合懶人化。
- 不能照抄的地方：粉紫漸層底和金屬漸層環跟「深色純色、不要漸層外框」衝突，這張只看版面。「Lose 1 pound」是減重框架，我們重點是長肌肉，文案不要往減重寫。關掉慶祝的連結用中性說法，例如「之後不要顯示」，不要寫成讓人有罪惡感的句子。
- 圖上實際看到：左上圓形 X、粉紫漸層底、「1 lb」徽章與蘋果圖示、「Badge Unlocked」「First Drop」「Lose 1 pound」、「Share Your Badge」、「View All Badges」、底部灰字「Not enjoying badge celebrations?」。

---

## 補充連結（看過，沒列進正式參考）

- Yahoo News 等級流程（4 張看得到 3 張）：個人頁名字下只放一個「Seeker」標籤；升級頁按「View levels」後是等級列表，目前那一列反白並寫「15 reads to Explorer」，列表上方一行「10 reads over the last 30 days」就把規則講完。可對照我們七境列表的寫法。
  https://mobbin.com/flows/78014fc8-682a-4d4a-8250-d4a4cd456dd8?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Finch 完成目標流程：能量條先到 MAX，下一張才出現文字與獎勵（靜態圖推測是分段動畫）；孵蛋那張寫「4 goal completions until hatch!」，慶祝當下也寫離下一個里程碑還差多少。同一流程裡有「Streak Repair」，那部分不學。
  https://mobbin.com/flows/2d8a4c8a-20d1-4239-b528-c4fbd26742a7?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Garmin Connect 徽章頁頭：頭像右下標目前等級「2」，橫條右端是下一級「3」的徽章，條下小字「18 pts to next level」。兩端都標等級，中間寫剩多少。
  https://mobbin.com/screens/1d97bcd5-ddae-4dee-9501-9b018e65d476?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- adidas Running 個人頁會員卡：「adiclub LEVEL 1」、條下「936 points to reach Level 2」。
  https://mobbin.com/screens/3d72bd96-85f0-4476-a775-3787b1490a2e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- American Airlines 會員狀態：「Earn 40,000 more Loyalty Points by Feb 28, 2027 to achieve AAdvantage Gold status」加三節點條，目前與下一級都畫出來。日期期限那半句我們不需要。
  https://mobbin.com/screens/2b1345e3-e957-41bc-94e8-0032c1276a39?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Lifesum 每週分數：弧形條上直接寫五段名稱（DESCARRILADO 到 EXCELENTE），目前那段「BIEN」在弧頂。對應把「初期／中期／後期」直接寫在條上。
  https://mobbin.com/screens/c6f3a3a1-1027-4b6e-b106-f4dba5cebfa7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Any Distance 成就頁：深色底、右上「Done」、「YOU ARE SUPER」大字、「Wear Your Medal」與「Share」兩鈕，跟我們黑底慶祝最接近的一張。
  https://mobbin.com/screens/57b3e10b-d54d-4d63-9bb3-785c4f34cd41?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Withings Health Mate「Weigh-in Enthusiast」：體脂秤品牌的徽章頁，徽章裡是彩色方格背景，只有一顆「Share」。
  https://mobbin.com/screens/e8a4c0b3-6923-431c-8130-61038da8fc92?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Withings「Health Improvement Score」：大字「61 out of 100」，上方一句「Congrats! Your score increased by 1 point this week.」，把變化翻成一句白話，下面三張小卡（Activity +2 points、Body Stable、Heart 1 of 9）。
  https://mobbin.com/screens/3defe666-ccc4-4f4c-b7c8-9f648bb736c3?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 主要按鈕和浮動分頁列的位置：Oura 把「＋」圓鈕放在浮動分頁列右邊同一列，沒有另疊一層；Runna 把「Record workout」疊在分頁列上方，剛好壓到「Let's keep your progress going」卡，跟我們膠囊蓋到下一期卡同一種情況。
  Oura：https://mobbin.com/screens/03958157-6ab8-4046-9a49-ebf639baa348?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
  Runna：https://mobbin.com/screens/48d9e879-8ad7-4c03-8483-8b064eb3a4f1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

## 現況問題對照

| 現況問題 | 可以看的參考 |
|---|---|
| 「還差多少」第一屏看不清楚、被膠囊蓋住 | Nike Run Club（收進等級卡）、Finch（角色正下方）、Gentler Streak（第一屏中段）、Honest Greens（句型與節點條）、Runna（反例） |
| 宗門身分出現兩次 | 沒有找到專門處理重複的參考；Yahoo 個人頁身分只出現一次（名字下的標籤），Honest Greens 出現兩次但挨在同一區塊 |
| 突破慶祝 4.5 秒自動關、沒有下一步、不能分享 | Yahoo News（下一級還差多少＋分享）、Cal AI（X、規則一行、關掉慶祝的出口）、Duolingo 分享流程（先看圖卡再選管道）、Any Distance（深色版） |
| 立繪卡那行三個數字一樣大 | Opal（一個大數字、三個小數字）、Withings（變化寫成一句白話） |

## 這個範圍裡成熟 app 的共同做法

- 等級卡本身就寫離下一級還差多少，剩餘量放在同一張卡的進度條正下方（Nike Run Club「43.04 mi to 1st milestone」、Garmin「18 pts to next level」、adidas「936 points to reach Level 2」），很少另開一張卡放在更下面。
- 剩餘量的句型幾乎都是「數字＋單位＋下一級名稱」一句寫完（Honest Greens「Get 20 more stamps for Champ!」、Yahoo「15 more reads until you reach Explorer」），規則說明收進「Know +」「View levels」或資訊鈕，第一屏不放公式。
- 有角色或主視覺的首頁，第一屏多半是「主視覺、一句狀態或一個大數字、進度」三層（Finch、Gentler Streak、Opal），清單與明細排在後面，浮動元件只壓到更下面的內容。
- 升級或達成畫面的骨架很一致：大圖、一行標題、一行白話（怎麼達成，或下一級還差多少）、一顆主鈕加一顆次鈕，角落有關閉鈕；畫面上都看得到手動關閉，有沒有自動消失靜態圖看不出來。
- 分享多半先產生一張預覽圖卡（日期、成績、角色、字標），再給 Messages、Instagram、存圖、更多這幾個選項，分享鈕常是次要鈕或小鈕。
- 整條等級路線用節點條或列表呈現，目前那一格實心或反白，其他灰色，必要時節點下用小字標範圍（Honest Greens、American Airlines、Yahoo 等級列表）。

## 看到但不適合我們的做法

- 倒數與限時：Finch 的「back in 7:59:48」與季節活動「29d 9h」、Life Reset 的「NEXT MONSTER 29 h 47 m」，都是倒數，屬於禁用手法。
  Life Reset：https://mobbin.com/screens/f09ee87b-f39a-4104-a2ee-cde344e4fa00?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
  Finch 首頁流程：https://mobbin.com/flows/3d7419f7-170f-4d1a-ba39-4c921ea3a019?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 連續天數與保護道具：Ladder 的 Streak Freeze、Finch 的 Streak Repair、Sweatcoin 的「Make it a 2-day streak to form a healthy habit」，都是斷掉會失去東西的設計，Sweatcoin 那句還帶「幾天養成習慣」的說法。
  Ladder：https://mobbin.com/screens/b7167e07-c883-4e49-8648-9717878c1a22?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
  Sweatcoin：https://mobbin.com/screens/d50b4868-0442-4588-932d-1141e4218133?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 會過期的點數：Honest Greens 的「green stamps will expire」。我們的境界升上去不降，畫面上也不該出現會失去的數字。
- 用獎勵換分享或推薦：Duolingo 的「SHARE +20 GEMS」、Monarch 慶祝頁上的「Give 50%, Get $50」。我們沒有貨幣，也不做推薦。
  Duolingo：https://mobbin.com/flows/e3fc2983-0802-408d-bcae-fe6c521159f5?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
  Monarch：https://mobbin.com/screens/d2558f7e-d394-44c2-8e53-26e61cf3f0ea?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 排名與比較：Opal 個人頁的「Top 17% WORLDWIDE」、Tonal 的排行榜，屬於排行榜社群，不做。
  Opal 個人頁：https://mobbin.com/screens/a4301fe8-32d4-4b09-8054-bf68100ced03?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
  Tonal：https://mobbin.com/screens/c648e34b-15c8-44d1-abb8-1a957d7d5150?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 高密度屬性面板與首頁推銷：Life Reset 的五項屬性分數加「125 XP to Lvl 2」加「See potential rating」，資訊太多，也跟規則藏起來相反；The Outsiders 的「Unlock Full Access」、Gentler Streak 的「Go Premium」把付費推銷放在首頁，也不採用。
  Life Reset 評分頁：https://mobbin.com/screens/b6c7ffa2-d70c-414d-8467-47519f1d163d?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
  The Outsiders：https://mobbin.com/screens/9917344e-3eeb-48b4-9756-b87f3aec3da9?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
  Gentler Streak（Go Premium）：https://mobbin.com/screens/597f67c9-a016-40a8-b3fd-2e0c6cd70bf9?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 真人照片滿版的慶祝：Centr 用教練照片當整頁背景，我們用像素立繪，不放照片。
  https://mobbin.com/screens/4b426134-f377-41f6-acc4-056a9e95092d?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

## 備註

- 動畫、震動、轉場都看不到；上面凡是提到動態的地方都標了「靜態圖推測」。
- 沒有用 query 寫我們 app 的名字或個人資料。

---

**Your Mobbin AI usage is high this month**

Usage is unlimited during beta. If your usage stays at this level, you may need to purchase more credits once limits take effect. [View usage and plan options](https://mobbin.com/settings/billing-and-usage?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
