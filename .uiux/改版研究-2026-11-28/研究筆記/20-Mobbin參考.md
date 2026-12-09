# 人蔘修煉改版：Mobbin 參考整理

2026-11-28｜平台 iOS｜來源：research/mobbin-S1-hero.md 到 mobbin-S6-identity.md 六份筆記，六份都在。

對照用的現況問題：research/10-現況分析.md 在整理這份時還不存在，第 3 節的問題清單改用六份筆記各自寫的現況問題，加上 00-進度.md 裡「我自己看截圖的初步觀察」。10-現況分析.md 出來之後，第 3 節要再對一次它的「問題總表」與「給 Mobbin 研究的題目」。

六個範圍共 48 筆參考。同一張畫面在兩個範圍都被選到的合併成一列（Finch 首頁、Grab Driver 等級頁）；Opal 首頁在 S1、S6 是兩個不同連結的同一個畫面，也併成一列、兩個連結都留，最後是 45 列。動畫、震動、轉場在靜態圖上看不到，各筆記凡講到動態的地方都標了「靜態圖推測」，這裡沿用。「驗證」欄先填「待抽查」，抽查員看過圖再改。

方向標籤：一個參考只放在最主要的方向，「另見」寫它也對得上的其他方向。範圍代號：S1 主視覺與進度、S2 記錄動作、S3 分析頁圖表、S4 等級階梯與空狀態、S5 iOS 骨架、S6 辨識度。

## 1. 參考案例目錄

### 可讀性

| App | 參考畫面或流程 | 值得借鑒的細節 | 為什麼適合人蔘修煉 | Mobbin 連結 | 驗證 |
|---|---|---|---|---|---|
| Nike Run Club | 活動頁「Run Level」等級卡（S1）。另見：視覺美感 | 卡片底色就是等級色，大數字「49.5」，細進度條正下方一行「43.04 mi to 1st milestone」，等級規則收進卡外「View Run Levels」 | 把「還差 1.1 公斤肌肉升金丹後期」和三段條收進立繪卡底部，膠囊就蓋不到；卡色等於等級色，跟七境各一色的深色碑一致。卡上最大的字要換成境界名 | [看畫面](https://mobbin.com/screens/6d298284-0016-475e-b33e-2d67e78515fe?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 未能重找到 |
| Nike Run Club | 「Run Levels」等級頁（S4）。另見：易用性、視覺美感 | 頂部大徽章、一句「53.80 mi to 1st milestone」、下面全部等級清單；已到的全彩黑字，沒到的淡灰字、徽章變淡，沒有鎖頭 | 天梯七境表可照排：每境一個小色塊，未到的淡色。範圍改寫成依身高換算的公斤數或不列，FFMI 數值不上畫面 | [看畫面](https://mobbin.com/screens/2ae2fa41-fa1a-42c3-9329-27e3bf4f1eb7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Honest Greens | 會員頁「YOU'RE A STARTER.」（S1）。另見：易用性 | 「Get 20 more stamps for Champ!」一句寫完數量、單位、下一級；四節點條，目前那點實心；規則收進「Know +」小鈕 | 句型直接搬成「再長 1.1 公斤肌肉，升金丹後期」；初中後三段改成三個有名字的節點；公式收進小鈕 | [看畫面](https://mobbin.com/screens/329b84ac-47bd-4b3e-b878-1e5ed9935651?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| Gentler Streak | 首頁第一屏：吉祥物、一句大字狀態、三段色條（S1）。另見：視覺美感、獨特性 | 第一屏順序是角色、一句狀態、色條；浮動三格分頁列只壓到更下面的卡 | 跟「立繪、境界名、初中後三段」同構，示範把進度往上提到第一屏中段 | [看畫面](https://mobbin.com/screens/f9bf6004-fa31-4dbe-818a-6acbd51f0cae?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Credit Karma | 信用分數頁 Build 分頁（S3）。另見：細節體驗 | 第一行完整句子「Your credit score is Excellent」，第二行大數字，圖只標兩個 y 值；點少時一條虛線撐滿圖寬，只有最後一段實線；圖下三格之一是「+ 72 pts to max score」 | 宗門卡與 FFMI 走勢照這個順序排：「你現在是築基中期」、一個數字、圖；三格改成累積肌肉、還差多少、量過幾次；沒變化的月份寫一句「跟上次差不多」 | [看畫面](https://mobbin.com/screens/dfcabcd8-a9aa-4771-9e56-0ce6aed1872e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| One | 信用分數頁：Score history 與各項因素等級（S3）。另見：易用性 | 歷史圖只有一根柱，後面月份先寫「-」；五項因素一列一項，右邊等級字，實際數字降成灰色副標 | 12 軸雷達換成一列一門功法，右邊寫入門到化境；FFMI 走勢的未來月份先留位置 | [看畫面](https://mobbin.com/screens/2fdcc0ed-6e23-4371-adc9-2cc3dffbd0c7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Tonal | 力量分數頁 Strength Score（S3）。另見：細節體驗 | 資料不夠時圖框和刻度照留，中央一句「Complete more workouts to see…」；總分下按 Upper、Core 分列，右邊向下箭頭 | 只有一個點時圖中央寫「再量一次，這裡就會畫出走勢」；雷達的另一種替代是腿、推、拉三列，展開才看到四門功法 | [看畫面](https://mobbin.com/screens/741cb509-3190-42a9-825f-3f1a38b35c18?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Hevy | 動作詳情頁 Strength Level 區塊（S3）。另見：易用性 | 左右兩欄「Best 1RM」「Level」，下面四段條（Beginner／Intermediate／Advanced／Elite），規則收進標題旁圓形「?」。重找到的同一區塊是沒資料的版本：兩欄是「-」、四段條全空；另一版要先填性別、年齡、體重（0/3）才顯示。「目前那段只填一小截」這次沒親眼看到 | 單一功法頁改成三件式：最重 1RM、等級、五段條，條下一句「再加 5 公斤到大成」；百分位那句不搬 | [看畫面](https://mobbin.com/screens/69d88520-1cf0-45b3-82a1-d801ed57a610?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已更正 |
| Grab Driver | 「Tiers and Progress」等級頁（S3、S4 都選到）。另見：細節體驗 | 「Since 12 July 2024 ｜ Next tier: Sapphire」一行寫起始日與下一級；條件寫「現值/門檻」加進度條；一行小字「Calculated on 15 Aug 2024 for the last 45 days.」 | 境界卡可寫「築基中期・10/03 起｜下一期：築基後期」；算法壓成一行「依 11/28 前 90 天內最近三次量測」，不提公式 | [看畫面](https://mobbin.com/screens/1dee9e8a-d1ef-4090-b160-8b6f84e3cfba?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Tripadvisor | 成就頁里程碑卡（S4）。另見：易用性、細節體驗 | 分段條正下方印門檻刻度「0 1 2 3 5 10 20 50 100+」，下一句「Write 1 more review to reach Newbie.」，卡內一顆動作鈕 | 宗門晉升與功法五級都能用「再 X 就到 Y」；空狀態那張卡內放「記一筆修煉」，少一次換頁 | [看畫面](https://mobbin.com/screens/0ab004d9-af72-4e6d-ac39-3d7643ddde90?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Tonal | 首頁成就列到成就頁（流程，S4）。另見：細節體驗、視覺美感 | 圓中間大字寫下一個門檻，圓外小字寫目前數字，外圈彩色弧畫進度；每類只有最近那一個上色 | 功法卡可寫大字「小成 60 公斤」、小字「目前 52.5 公斤」加進度；頁內橫向捲動要改直向 | [看流程](https://mobbin.com/flows/d9ef3d7b-d8b7-4a73-848b-05c992d3fc86?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Speechify | 統計頁「Words Listened」卡（S5）。另見：易用性 | 分段控制放在卡片標題正下方，看的人知道它只管這張卡 | 分析頁若只有一張圖要切範圍，把分段收進那張卡，頁首少一條控制；選項改成半年、一年、全部 | [看畫面](https://mobbin.com/screens/5bca0432-82c0-4923-ad02-75c6e7eba2e1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |

### 易用性

| App | 參考畫面或流程 | 值得借鑒的細節 | 為什麼適合人蔘修煉 | Mobbin 連結 | 驗證 |
|---|---|---|---|---|---|
| Finch | 首頁：角色房間插圖，下緣的「10th Adventure 3 / 20」進度卡（S1、S6 都選到）。另見：可讀性、獨特性、視覺美感 | 角色區整塊不放數字；進度卡貼在插圖下緣，數字寫在條的正中間，清單排在它下面 | 「還差多少」做成貼在境界碑下緣的卡或收進碑底，碑上只放小人蔘、境界名、「境」印；場景背景不借 | [看畫面](https://mobbin.com/screens/b5d29fad-9c88-43e0-9aa0-05b7602ab48d?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Future Pro | 體重輸入卡 WEIGHT ENTRY（S2）。另見：細節體驗、iOS 原生 | 大數字兩側圓形 −／＋，數字本身可點，點了出系統數字鍵盤；大跳用打字、小調用圓鈕 | 第一次記某門功法直接打 100，不用從 20 按 32 下；−／＋留著做 2.5 公斤微調，要用 decimalPad | [看畫面](https://mobbin.com/screens/46c1d1fc-9404-4e6a-9ea4-71d1fc03a42f?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| Fitbod | 動作頁：次數與重量預先填好，一顆「LOG SET」（S2）。另見：細節體驗 | 打開時數字已填好，最底一行小字交代數字從哪來；改重量時「LOG SET」浮在鍵盤正上方 | 把這門功法上次的重量、次數、組數帶進來當起點，沒紀錄給空槓 20 公斤；小字只寫「上次記的」，不寫成建議重量 | [看畫面](https://mobbin.com/screens/95917d9d-901a-474c-b86c-ef7994cb5181?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Me+ | 加喝水面板（S2）。另見：細節體驗、視覺美感 | 大數字和鍵盤之間一排常用份量快捷鈕，按一下就換掉數字；送出鍵跟輸入同一區 | 放最多三顆快捷鈕，數字從使用者紀錄算（上次、上次＋2.5、最重），沒紀錄給 20、40、60 | [看畫面](https://mobbin.com/screens/93696285-63a9-4685-a678-487dd66b2b70?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Hevy | 加動作頁，先列「Popular Exercises」（S2）。另見：可讀性、iOS 原生 | 常用的排最前面，每列主標動作名、副標肌群 | 表單打開停在上次記的那段、那門；2×2 每格加一行小字「上次 100 公斤」。搜尋和篩選不搬 | [看畫面](https://mobbin.com/screens/bf8fb5d8-dc37-448c-baa8-a57ac13f00d2?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| GoPay | 手動記支出（S2）。另見：可讀性、細節體驗 | 日期縮成標題下一行「Thu, 13 Mar 2025 ⌄」，預設今天；由上而下是多少、哪一類、打數字、送出 | 日期列縮成標題下「今天 ⌄」，表單少一整列；送出鈕寫動作本身 | [看畫面](https://mobbin.com/screens/115a5791-ab25-44ff-8cc1-78289f83acf5?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| MacroFactor | 記體重與體脂面板（S2，「Adding weight」流程第 5 步）。另見：iOS 原生、細節體驗 | 面板約三分之二高，後面頁面露一截；正在輸入的欄位黑框；「Save」夾在欄位和鍵盤中間，鍵盤打開也不會被蓋 | 「記下」鍵盤打開時貼在鍵盤正上方；面板不蓋滿，使用者知道自己還在境界頁。欄位黑框也可對照「體組成輸入框底色跟卡片同色」 | [看畫面](https://mobbin.com/screens/477f4b43-f19a-419e-899c-1852f846caaf?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| MacroFactor | 記體重 sheet，Weight 與 Body Fat 兩格並排（S5）。另見：細節體驗、iOS 原生 | 日期在標題區可點、預設今天；兩格並排；主按鈕在欄位下方、鍵盤上方 | 「量一次體組成」正好也是體重、體脂兩個數；標題保留動作名稱，日期放副標 | [看畫面](https://mobbin.com/screens/feac92dc-4a49-43a4-97fa-60b5c685e096?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Quizlet | 成就頁「Your achievements」（S3）。另見：視覺美感 | 每組固定 2×2 四格，照門檻由低到高排：拿到的是彩色徽章加日期，沒拿到的是同形狀淡灰、沒有鎖頭，其餘收進「View all」。這張「Rounds studied」剛好前兩格拿到、後兩格淡灰；同一頁的 Study 組，沒拿到的那格夾在兩個拿到的中間，所以它不是「已達成排前面」，是門檻低的先拿到 | 十二門功法分腿、推、拉三組，有紀錄的在前，未入門只露一兩張淡色卡，不放空條和 0（「有紀錄的在前」是我們要自己排的，Quizlet 沒這樣排） | [看畫面](https://mobbin.com/screens/17a519b3-1926-4d5a-b12e-f1b0c31b4983?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已更正 |
| stoic. | 趨勢頁空狀態（S4）。另見：細節體驗、可讀性 | 圖表軸照留，浮卡寫「We need data from 2 more days…」，三個圓，量過的打勾 | 「再量 2 次，就畫得出你的境界變化」配圓圈；軸用月份，免得以為要天天量；圓圈數照系統真正需要的筆數 | [看畫面](https://mobbin.com/screens/fb30bde8-58a1-4d2a-b249-04498cc06cfb?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| Monarch | 儀表板卡內空狀態（S4）。另見：可讀性 | 卡片標題留著，下面粗體一句、說明一句、一顆按鈕，原地就能去做 | 分析頁空狀態從「回境界頁輸入」改成卡內按鈕「輸入體組成」，直接打開同一張表；每段各自處理空狀態 | [看畫面](https://mobbin.com/screens/0af4ad84-9be7-4708-a0bf-2f3695ecf1da?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Gentler Streak | 首次設定，一頁問性別與出生年（S4）。另見：可讀性、細節體驗 | 頂部一句為什麼要問；上區三顆等寬按鈕、下區滾輪；兩題都選完才能按下一步 | 第一次打開只問身高與性別，可以放同一頁：上區性別、下區身高滾輪，答完進境界頁 | [看畫面](https://mobbin.com/screens/1dae2da1-9735-4105-b029-1eb20c864276?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |

### 視覺美感

| App | 參考畫面或流程 | 值得借鑒的細節 | 為什麼適合人蔘修煉 | Mobbin 連結 | 驗證 |
|---|---|---|---|---|---|
| Opal | 首頁第一屏：寶石主視覺、「Score 81」、三顆小分數膠囊（S1、S6）。另見：可讀性、獨特性 | 層級只有三層：主物件、一個大數字、三個用括號線掛在下面的小數字，字級差很大；其他介面很素 | 立繪卡那行「FFMI 20.33・根基穩固・體脂 14.2%」三樣一樣大，可分主次：大字只留一個，其他縮成小膠囊或移去分析頁。它的「2 allowed」膠囊壓到卡片，是跟我們同樣毛病的反例 | [看畫面（S1）](https://mobbin.com/screens/a485beb8-1774-428a-94b3-66be0b72539e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)、[看畫面（S6）](https://mobbin.com/screens/1b3deee1-a193-4e36-93b0-7e89740f9c5c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Craft | 首頁底部：浮動分頁膠囊旁並排一顆圓形＋（S2）。另見：獨特性、易用性 | ＋和分頁列同一排、同高、底線對齊，畫面上只有一層浮動元素 | 現在是分頁列上面再浮一顆膠囊，兩層壓住境界頁下半；這是不動三格分頁的另一種排法。只剩＋會失去「記一筆修煉」幾個字，要先找人測 | [看畫面](https://mobbin.com/screens/cf3931f4-9dea-4da2-a94a-b520196c7c91?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Life Reset | 像素角色資料頁（S6）。另見：獨特性 | 像素只在頭像裡，標題、數字、標籤全是系統字；名字放在頭像框下緣當名牌；「Level 5」旁小字「197 XP to Lvl 6」 | 這次唯一拿像素角色當主角的成長類 app，可對照像素立繪配一般字的字級：境界名大、距離小、單位寫清楚。整頁太擠，其他都不借 | [看畫面](https://mobbin.com/screens/28db14a2-e6a1-4f49-a304-a048fa1880b4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |

### 獨特性

| App | 參考畫面或流程 | 值得借鑒的細節 | 為什麼適合人蔘修煉 | Mobbin 連結 | 驗證 |
|---|---|---|---|---|---|
| Yahoo News | 升級頁「You moved up to Seeker」（S1）。另見：細節體驗、視覺美感 | 深色卡裡的像素圖，等級名在左下、品牌記號在右下；標題下一行「15 more reads until you reach Explorer」；主次兩顆鈕 | 跟突破慶祝幾乎同構（像素圖、深色卡、境界名、紅色「境」印）。突破頁可以是：立繪卡、「突破至 金丹 中期」、一行下一期還差多少、「好」和分享兩顆鈕 | [看畫面](https://mobbin.com/screens/39200ee8-5742-4e3c-878a-f17067e441d1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| Cleo AI | 分數時間軸「Your score timeline」（S3）。另見：可讀性 | y 軸不寫數字，直接寫等級名；x 軸先排好 12 個月；資料不夠時一句「It's just too soon to tell」 | FFMI 走勢的 y 軸改寫境界名，FFMI 只在點旁的小標籤；只量過一兩次寫「才量兩次，再量一次就看得出方向」。21 期全寫會擠，只標七境或目前上下幾格 | [看畫面](https://mobbin.com/screens/d4e54146-98e2-40f2-be84-cb77fdb09f5d?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Gentler Streak | Streak 分頁首頁不放頁標題（S5）。另見：視覺美感、iOS 原生 | 角色插圖頂到最上，右上只浮一顆圓鈕；同 app 的資料頁用左上大標 | 境界頁拿掉頂端置中小字，讓碑上的境界名當標題，分享改右上圓形浮鈕；規則講清楚，三頁兩種樣式就不算不一致 | [看畫面](https://mobbin.com/screens/89addee0-a199-4220-bf7c-5fc6b916e1da?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| Finch | 角色資料頁的身分證卡與郵戳（S6）。另見：細節體驗、可讀性 | 郵戳貼在右上角、被卡邊切掉一角、不壓字；資料列是小標籤加粗體值 | 給「境」印定規則：不壓立繪和字、大小固定、七境同一位置。境界詳情的體重、體脂率、去脂體重可以一行一個值。夾片、活頁環不加 | [看畫面](https://mobbin.com/screens/26ba0928-afec-4c66-ad46-de121fe68874?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Minna Bank | 錢包首頁：黑白單線插畫、餘額大字、可展開的「Money Talk」（S6）。另見：可讀性、易用性 | 全 app 只用一種畫風；數字永遠最大；解釋收進一列「〇〇って？」問句，點了才展開 | 境界頁放一列「境界怎麼算？」預設收起，FFMI 與換算只在展開後出現；不要再加第二幅大插畫 | [看畫面](https://mobbin.com/screens/a6a9bea6-2b3d-4ac2-a205-2da530b2330e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Co–Star | 每日頁：一句襯線大標、一張灰階甲蟲圖（S6）。另見：可讀性、視覺美感 | 特色字只給每天那一句，其他全是普通字和細線；圖可以小、不置中、不加框 | 霞鶩文楷只給境界名、功法名、頁標題，一頁最多一兩處，數字與說明用系統字 | [看畫面](https://mobbin.com/screens/4573e250-44d9-483e-a487-4e4904812528?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| AllTrails | 國家公園印章頁（S6）。另見：細節體驗、可讀性 | 一座公園一枚印，外形不同、名稱刻在印裡；未取得全灰、沒有鎖頭 | 七境總覽或十二門功法若要小圖示，可做「一境一印」；外形要跟「境」印的方正感一致，不放「0/7」計數。屬於加元素，碑先夠安靜再考慮 | [看畫面](https://mobbin.com/screens/35d79dc8-cb05-48a9-92a9-5ab1c4b6a0a1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |

### 細節體驗

| App | 參考畫面或流程 | 值得借鑒的細節 | 為什麼適合人蔘修煉 | Mobbin 連結 | 驗證 |
|---|---|---|---|---|---|
| Duolingo | 分享成就流程兩步（S1）。另見：易用性 | 達成畫面主鈕是寬的「CONTINUE」，分享只是旁邊的小方鈕；點了先浮出預覽圖卡，再出分享選項 | 突破後主鈕「好」、旁邊小分享鈕，點了才生成「立繪＋境界名＋日期＋印章」圖卡，直接用系統分享表單（ShareLink）。體重、體脂、FFMI 預設不上圖卡 | [看流程](https://mobbin.com/flows/3f0795fd-8c9a-4887-acbb-cdd1ffa81b3d?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| Cal AI | 徽章頁「First Drop」（S1）。另見：易用性 | 左上 X 讓人自己關；名稱下一行白話寫怎麼達成；最底一行「Not enjoying badge celebrations?」 | 突破慶祝現在 4.5 秒自動關、沒有出口：加關閉鈕、一行「這個月多長了 0.8 公斤肌肉」（例句，數字用實際紀錄），給不想看的人「之後不要顯示」 | [看畫面](https://mobbin.com/screens/a4916474-2ab6-4e3c-8ccb-adf81735c3b7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 未能重找到 |
| Todoist | 完成任務後的「Undo／Completed」小卡（S2）。另見：易用性、獨特性 | 小卡在分頁列正上方，跟＋同一排、互不遮擋；頂端恭喜膠囊和彩帶只出現在少見的時刻 | 記下後面板收起，出一張「記下了・坐馬樁 100 公斤 × 5 下」配「復原」，記錯當場收回；彩帶只留給升境界、功法升級 | [看畫面](https://mobbin.com/screens/09f39b7b-c17a-4f87-97e5-4a1af75c3938?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 未能重找到 |
| Jomo | 設定頁底部：刪資料單獨一組、版本號頁尾（S5）。另見：可讀性 | 會刪資料的動作獨立成最後一組，按鈕下寫後果，最下面才是版本號頁尾 | 清除全部紀錄單獨放最底一組，一句「刪掉就找不回來」，再往下是 logo 與版本號；標題用「刪除資料」，不直譯「Danger Zone」 | [看畫面](https://mobbin.com/screens/5939e6bb-b9cc-4191-9ea0-7121e0ca2aab?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Tolan | 升級流程（共 6 張，預覽看到 3 張，S6）。另見：獨特性、可讀性 | 一張卡、一行大襯線字「Level 2!」、一顆 Done；升級那張換底色，一眼看出是升級 | 突破畫面只留一個焦點：新境界的碑在正中，碑下霞鶩文楷大字寫新境界名，底色換成新境界色，一顆「收下」；不拆成多張 | [看流程](https://mobbin.com/flows/0500b23b-c4a2-4362-b03d-68811dec1348?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |

### iOS 原生

| App | 參考畫面或流程 | 值得借鑒的細節 | 為什麼適合人蔘修煉 | Mobbin 連結 | 驗證 |
|---|---|---|---|---|---|
| Apple Fitness | 摘要頁捲到底、推入「All Categories」頁（流程，S5）。另見：可讀性、細節體驗 | 總覽與清單頁用左上大標，捲動後縮成置中小字，下面還能掛一行日期；捲動內容底部留了分頁列高度，最後兩顆鈕完整停在分頁列上方 | 分析、設定的標題規則可照這套；設定頁最後幾列被分頁列蓋住，要補這段底部留白（SwiftUI 的 safeAreaInset 或 contentMargins，沒有實測） | [看流程](https://mobbin.com/flows/bb8ae14b-a18f-4239-8ad0-e3031de8df24?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 已抽查 |
| Gentler Streak | 設定頁（S5）。另見：可讀性、細節體驗 | 小節標是小號灰字；選值的列把目前值寫在右邊；角色樣式「Character：Thematic」放在 APPEARANCE；開關的影響寫在群組下方 | 「立繪造型」放外觀群組、右邊寫目前造型名；健康 app、提醒的影響寫在群組下方灰字；值用次要灰字 | [看畫面](https://mobbin.com/screens/9f6b266b-6638-49fd-a675-c1c9081cfbc6?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| The Outsiders | 「Workouts」統計分頁（S5）。另見：易用性、可讀性 | 左上大標，同一行右側放動作鈕；管整頁的 Week／Month／Year 分段緊貼大標下方；浮動三格分頁列選中格用膠囊底 | 分析頁「左上大標＋右上分享」照這個位置；分段管整頁就放大標下面；三格分頁列可比選中態對比。配色不跟 | [看畫面](https://mobbin.com/screens/5f945b6c-9fde-4063-82b6-cf96c8da36a4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Apple Maps | 「New Guide」建立型 sheet 頂列（S5）。另見：細節體驗 | 左取消、置中標題、右確認，沒有底部按鈕；欄位旁直接寫「Tap to edit title」 | sheet 分兩種：改道號、改身高這類欄位少的用右上「完成」（文字鈕，不用玻璃圓鈕）；記一筆、量體組成保留大按鈕 | [看畫面](https://mobbin.com/screens/67dbcf59-e53f-4283-8482-51e0c46fb722?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Apple Health | 摘要頁 Summary（S3）。另見：可讀性 | 只有一層段落標；每張卡位置固定（類別左上、日期右上、答案左下、小圖右下）；沒資料的卡照樣出現，寫「No Data」 | 分析頁的宗門卡、FFMI 走勢、突破紀錄、最近修煉統一成一種卡；段落標只用「境界」「功法」「紀錄」一層；沒紀錄的區塊寫「還沒有紀錄」 | [看畫面](https://mobbin.com/screens/e60672f4-262f-478f-9326-6a6a2262f43f?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |
| Apple Fitness | 獎章頁：Go For It 卡到「快拿到的獎章」（流程，S4）。另見：易用性、視覺美感 | 不把沒拿到的排成一大片：分類卡只放一個代表圖加一句怎麼拿，另外整理「快拿到的」；沒拿到的是同形狀灰色線稿，沒有鎖頭 | 功法段頂部「快到了」列 2 到 3 門離下一級最近的；腿、推、拉各一張代表卡寫「記一筆深蹲，坐馬樁就入門」；全表收進「全部功法」 | [看流程](https://mobbin.com/flows/3faf0e10-7f96-47f7-8f44-dd3af67fef08?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 待抽查 |

## 2. 成熟 app 的共同做法

1. 等級和「還差多少」放在同一張卡，剩餘量寫在進度條正下方，句型是數字、單位、下一級名稱一句講完。Nike Run Club「43.04 mi to 1st milestone」、Honest Greens「Get 20 more stamps for Champ!」、Yahoo News「15 more reads until you reach Explorer」、Tripadvisor「Write 1 more review to reach Newbie.」、Life Reset「197 XP to Lvl 6」、Grab Driver「Next tier: Sapphire」都這樣做，很少另開一張卡放到更下面。

2. 規則和公式不上主畫面，收進一顆小鈕或一列可展開的問句，主畫面最多一行小字交代「哪天算的、看多久的資料」。Honest Greens 的「Know +」、Hevy 的「?」、Nike Run Club 的「View Run Levels」、Minna Bank 的「Money Talk」、Grab Driver 的「Calculated on … for the last 45 days.」。

3. 有角色或主物件的首頁，主角獨佔一塊不放數字的區域，下面只接一句狀態或一個大數字，再接進度；浮動元件只壓到更下面的內容。Finch、Gentler Streak、Opal、Minna Bank。

4. 招牌元素只用一兩個，特色字型只給一行最重要的字，其餘回到系統字、白卡、細線。Opal 一顆寶石，Co–Star 一種襯線字加一張灰階圖，Minna Bank 一種黑線畫風，Finch 一枚郵戳，Life Reset 的像素只在頭像裡，Tolan 的襯線字只給「Level 2!」。

5. 分數類畫面由上往下是結論句或等級字、數字、圖；資料點少時圖框照留，用虛線、先排好的未來月份或圖中央一句話撐住。Credit Karma、Cleo AI、One、Tonal、stoic.。多項能力的等級，這次看到的都用「一列一項加等級字」或分段條（One、Tonal、Hevy），沒看到多軸雷達。

6. 很多項目還沒達成時，已達成的放前面、有顏色和日期，沒達成的用同形狀淡色版本、只露下一兩個，其餘收進「看全部」；很少用鎖頭。Quizlet、Apple Fitness、Nike Run Club 等級清單、AllTrails、Tonal 成就列。

7. 記數字的輸入：大數字可以直接打字，−／＋只做微調；上一次的數字帶進來當起點；日期預設今天、縮成一行；送出鈕跟輸入同一塊，鍵盤打開時貼在鍵盤正上方。Future Pro、Fitbod、Me+、GoPay、MacroFactor。記完在底部出一條寫明剛剛做了什麼的提示加「Undo」（Todoist），慶祝只留給升級（Todoist、Tolan、Cal AI）。

8. iOS 骨架按頁面性質定樣式：角色主頁可以不放標題，資料頁、清單頁、設定頁用左上大標，單筆詳細頁用置中小標加右上分享；設定頁選值的列右邊寫目前值，刪資料放最後一組，再往下是版本號頁尾；捲動內容最後一個元件完整停在浮動分頁列上方。Apple Fitness、Gentler Streak、The Outsiders、Jomo。

## 3. 對照我們的問題

問題來源：S1 到 S6 筆記開頭寫的現況問題，加 00-進度.md 的截圖觀察。10-現況分析.md 出來後要再對一次。

### 境界頁

| 現況問題 | 建議參考 | 借什麼 | 不借什麼 |
|---|---|---|---|
| 核心動作卡後半句「還差多少肌肉升下一期」第一屏看不清楚，下一期卡被「＋ 記一筆修煉」膠囊蓋住一半 | Nike Run Club 等級卡、Finch 首頁、Honest Greens、Gentler Streak 首頁；反例 Opal「2 allowed」、Runna | 把下一期資訊收進立繪卡底部或貼在碑下緣；一句「再長 1.1 公斤肌肉，升金丹後期」；三段條改成三個有名字的節點 | Finch 的場景背景、Nike 把累計數字當最大字、Honest Greens 的點數過期提示 |
| 宗門身分同一頁出現兩次（頂部小卡、三格數字第三格），分析頁又一次 | 沒有找到專門的參考；Yahoo News 個人頁身分只出現一次 | S1 筆記的建議：拿掉頂部宗門小卡、留三格數字那一處，立繪卡整張往上移，「還差多少」就進得了第一屏。另一個選法是留小卡、拿掉第三格，兩個都好改回來 | 這題沒有可照抄的畫面，靠我們自己決定 |
| 立繪卡那行「FFMI・根基穩固・體脂」三樣一樣大 | Opal 首頁、Withings Health Improvement Score（S1 補充）、Life Reset | 大字只留一個（境界名或還差公斤），其他縮成小膠囊或移去分析頁；變化寫成一句白話 | Opal 的合成總分、3D 寶石、連續天數計數 |
| 頁標題樣式跟分析、設定不一樣（置中小標加右上分享） | Gentler Streak 首頁（S5）、Apple Fitness 流程、The Outsiders | 推薦 S5 的 A：境界頁拿掉頂端小字，碑上境界名當標題，分享改右上圓形浮鈕；分析、設定用左上大標。備選 B 是維持現狀，當成單筆詳細頁的樣式 | 「Hi Alex,」招呼語、狀態標語、液態玻璃材質 |
| 「境」印、霞鶩文楷、裝飾灑太多會變模板感 | Finch 身分證卡、Co–Star、Minna Bank、AllTrails | 印章固定角落、大小、七境同一位置；楷體一頁最多一兩處；只用一種招牌材質 | 紙紋、卷軸、夾片、活頁環、重複圖案底 |
| 境界頁空狀態 | stoic.、Monarch | 寫出之後這裡會出現什麼、還要幾筆，卡內放「輸入體組成」 | 畫空軸寫 0、Linktree 那種範例資料 |

### 突破慶祝

| 現況問題 | 建議參考 | 借什麼 | 不借什麼 |
|---|---|---|---|
| 全螢幕黑底、4.5 秒自動關，沒有下一步，也不能分享 | Yahoo News 升級頁、Cal AI、Duolingo 分享流程、Tolan、Any Distance（S1 補充） | 一張碑、一行新境界名、一行「下一期還差多少」；主鈕「好」、小分享鈕；關閉交給使用者，若保留自動關，點分享時要停住；「之後不要顯示」的出口；分享先看圖卡再開系統分享表單 | 用獎勵換分享（SHARE +20 GEMS）、彩帶連跳多張、圖卡放體組成數字、粉紫漸層與漸層金框 |

### 記一筆修煉

| 現況問題 | 建議參考 | 借什麼 | 不借什麼 |
|---|---|---|---|
| 第一次記某門功法要從 20 公斤一路按 −／＋（到 100 要 32 下） | Future Pro、Me+、Fitbod | 大數字可點打字（decimalPad），−／＋留做 2.5 公斤微調；最多三顆快捷鈕，數字從紀錄算；帶入上次當起點 | 自畫 7-8-9 在上的鍵盤、寫死的份量、Fitbod 的「建議重量」語氣與說明卡 |
| 「記下」在面板最底，加了打字會被鍵盤蓋住；面板太高 | MacroFactor（S2、S5）、KOHO（S2 補充） | 鍵盤打開時「記下」貼在鍵盤上方；面板約三分之二高、後面露一截；按鈕可寫要存的數字「記下 100 公斤 × 5 下」 | MacroFactor 的垃圾桶、美式日期 |
| 日期列占一整列 | GoPay、MacroFactor、Evernote（S2 補充） | 縮成標題下一行「今天 ⌄」，或「今天」「昨天」兩顆膠囊 | GoPay 的四則運算鍵和「000」 |
| 挑功法要先找段、再找門 | Hevy 加動作頁 | 打開停在上次記的那段那門，每格加「上次 100 公斤」；選中狀態看得出、可改，按「記下」才存 | 搜尋、器材與肌群篩選、藍色膠囊篩選鈕 |
| 記錯要去分析頁找那筆按住刪除 | Todoist | 底部小卡「記下了・…」加「復原」，VoiceOver 念得到、停留夠久；按復原不另外震 | 每記一筆都撒彩帶、連續天數字樣 |
| 入口是兩層浮動（分頁列上面再一顆膠囊） | Craft；對照 CapCut、Wispr Flow（S2 補充） | 維持有字的置中膠囊；嫌擠再實機測把＋併到分頁列旁 | 分頁列正中間塞＋（會變四格，跟定案衝突） |
| 體組成輸入框底色跟卡片幾乎同色（00-進度.md 觀察） | MacroFactor（S2） | 正在輸入的欄位加明顯外框 | 黑色主按鈕，換成金棕 |

### 分析頁

| 現況問題 | 建議參考 | 借什麼 | 不借什麼 |
|---|---|---|---|
| FFMI 走勢常只有兩三個點，第一行沒講答案 | Credit Karma、Cleo AI、One、Tonal 力量分數頁；補充 Noom 門檻水平線 | 第一行一句「你現在是築基中期」；y 軸只標兩個值或寫境界名；點少用虛線撐圖寬、未來月份先留位置；只有一點時圖中央一句話 | 倒數「Next update in 7 days」、粉紅待辦數字、1W 到 1Y 時間範圍切換 |
| 12 軸雷達大多是零、只有三四根線 | One、Tonal 力量分數頁 | 一列一門功法加等級字，或腿、推、拉三列可展開 | 為了套版型發明「功法總分」 |
| 十二門功法卡八張是「未入門」空條 | Quizlet、Apple Fitness 獎章流程、Tonal 成就流程、Nike Run Levels | 有紀錄的在前，未入門只露一兩張淡色卡；頂部「快到了」2 到 3 門；其餘收進「全部功法」 | 整頁鎖頭或模糊格（WHOOP、Withings）、頁內橫向捲動 |
| 功法卡塞了徽章、五段條、1RM、倍體重、小走勢、再加幾公斤六樣 | Hevy Strength Level、Tonal 成就列、Tripadvisor | 單一功法頁三件式（最重 1RM、等級、五段條）加一句「再加 5 公斤到大成」；門檻刻度直接寫公斤 | 百分位比較「stronger than 48%」、排行榜與動作教學分頁 |
| 天梯七境表與「境界怎麼算」露出 FFMI 公式 | Grab Driver、Nike Run Levels、Minna Bank、Honest Greens | 下一級名稱與一行算法小字；七境清單未到的淡色；公式收進可展開的「境界怎麼算？」 | 維持條件、期限、等級好處、七境做成橫向分頁 |
| 長捲動頁層級亂、段落標多層 | Apple Health 摘要頁、Credit Karma | 一層段落標，同一格式的卡；沒資料的卡照樣出現 | 「Pinned／Edit」自訂釘選、彩色漸層頁首 |
| 分析空狀態只有一段字，要人「回境界頁輸入」 | Monarch、stoic. | 卡內粗體一句、說明一句、一顆「輸入體組成」直接開表單；「再量 2 次就畫得出」配圓圈 | 空軸寫 $0.00 那種看起來像壞掉的圖 |
| 分段控制放哪、選項怎麼定 | The Outsiders、Speechify | 管整頁放大標正下方，只管一張圖就收進卡裡；選項改半年、一年、全部 | 週、月固定四段 |

### 設定與首次設定

| 現況問題 | 建議參考 | 借什麼 | 不借什麼 |
|---|---|---|---|
| 設定頁最後幾列被浮動分頁列蓋住 | Apple Fitness 流程、Opal 帳號頁（S5 補充） | 捲動內容底部留分頁列高度，最後一列完整露出 | 液態玻璃分頁列 |
| 設定分組、說明字、刪資料位置 | Gentler Streak 設定頁、Jomo、Meetup（S5 補充） | 選值列右邊寫目前值（立繪造型寫造型名）；開關影響寫群組下方；清除資料單獨最後一組，再往下版本號頁尾 | 「Danger Zone」直譯、兩顆並排的刪除鈕、User ID |
| sheet 頂列左取消、底部大按鈕，各種 sheet 都一樣 | Apple Maps、MacroFactor（S5） | 欄位少的設定類 sheet 用右上「完成」；主動作 sheet 保留大按鈕、放欄位下方 | 同一張 sheet 同時有右上確認和底部大按鈕；玻璃圓鈕 |
| 第一次打開只問身高與性別 | Gentler Streak 首次設定；補充 Yazio、Fitbit、Ladder（S4 備選） | 兩題放同一頁，頂部一句「用來算你的境界」；兩題都動過才能按下一步 | 「Sweet!」驚嘆開頭、提 FFMI；「其他」選項要先確認門檻怎麼算 |

## 4. 看到但不適合我們的做法

| 做法 | 在哪看到 | 為什麼不適合 |
|---|---|---|
| 倒數與限時 | Finch「back in 7:59:48」、Life Reset「NEXT MONSTER 29 h 47 m」「Season 7 ends in 24 days」、Credit Karma「Next update in 7 days」、Noom「7 days until new report」、Wolt「Order one more time by 31/10/2026」 | 用時間催人，屬於禁用手法；我們一個月才量一次體組成，倒數只會變壓力 |
| 連續天數與保護道具 | Finch「1 day streak」「Streak Repair」、Ladder Streak Freeze、Sweatcoin、Apple Fitness「Longest Move Streak」、Tonal「Week Streak」、Opal 右上計數 | 斷掉會失去東西；重訓不是天天練，宗門晉升若用天數也只能是累計天數 |
| 會過期、會降級、有期限的等級 | Honest Greens「will expire」、American Airlines「by Feb 28, 2027」、Shopee、Shell、ASOS「Your tier renews」、Grab Driver 的維持條件 | 境界已定案升上去不降，畫面上不能出現會失去的數字或期限 |
| 排名、百分位、社群比較 | Duolingo 聯賽、Life Reset Top 5% 分階、Opal「Top 17% WORLDWIDE」「Owned by 23%」、Hevy「stronger than 48% of male lifters」、Tonal 與 Mimo 排行榜 | 排行榜社群在不做清單上；百分位需要可靠母體資料，分數低的人看了洩氣 |
| 用獎勵換分享、推薦、付費推銷 | Duolingo「SHARE +20 GEMS」、Monarch「Give 50%, Get $50」、Gentler Streak「Go Premium」、The Outsiders「Unlock Full Access」、Ladder「Upgrade Now」、Crypto.com「Upgrade Benefits」 | 我們沒有貨幣、不做推薦、首頁不推銷；境界綁好處會有付費誘導的味道 |
| 一次連跳多張慶祝、彩帶到處撒 | Finch「Completing a goal」13 張、Duolingo 套裝流程插試用廣告與寶箱、Todoist 第一次完成就撒彩帶、Gymshark 畫面中間跳大勾方塊 | 跟懶人化相反；彩帶與震動只留給升境界、功法升級與記下一筆 |
| 鎖頭牆、模糊格、整排 0 | WHOOP Levels 十二格鎖頭、Withings「Unlocked 1/11」、Hevy 肌群組數表、Gymshark 單點全寬圖、Yazio 點擠在右邊、Monarch 空軸「$0.00」 | 就是我們功法段一堆空卡放大後的樣子；空軸看起來像壞掉 |
| 時間範圍切換 1W 到 1Y、固定四段 | MacroFactor、Alma、Peloton、WHOOP、Speechify、Me+ | 每月量一次的資料切到短範圍只剩一個點或空白 |
| 每組逐筆的表格、肌群熱度圖、累計總重量 | Hevy、Gymshark、Ladder、Bevel、WHOOP、Equinox+、Tonal lbs 成就 | 我們只記最重那一組，每組逐筆在不做清單上 |
| 滑尺、錶盤輸入重量 | Noom、Cal AI、Ladder、Flo、BitePal | 重訓重量 20 到 200 公斤、每格 2.5，尺太長停不準，VoiceOver 也要另外處理（手感是靜態圖推測） |
| 分頁列中間塞大＋、做成四到五格 | MacroFactor、Vivino、Opera、Speechify、Superlist | 跟三格分頁加境界頁浮動膠囊的定案衝突 |
| 液態玻璃分頁列與圓形玻璃按鈕 | Apple Fitness、Apple Health、Apple Maps | 已定案用系統半透明材質、分頁列自己畫，只借排法與留白 |
| 滿版場景、照片底、重複圖案底、裝備欄與商店 | Finch 房間與商店、Opal 岩洞、Tolan 紫底小圖案、Centr 教練照片、Life Reset 裝備欄、BitePal 金幣換背景 | 會蓋過七境的純色碑，頁面變擠，也是不做的東西 |
| 教學彈窗與沒出處的說法 | Fitbod「Reps and Weight」說明卡、Noom「lose 2x more weight」、MacroFactor 教學卡、Hevy 與 WHOOP 動作教學 | 我們不做課表與動作教學；沒附出處的數字不放 |
| 責備語氣與縮寫英文 | Cleo「You're using a lot of your credit」配往下箭頭、Hevy「1RM」、Fitbod「REPS / POUNDS」、Jomo「Danger Zone」 | 名詞要一般人一看就懂，「預估 1RM」也要換成白話 |
| 自訂釘選與高密度屬性面板 | Apple Health「Pinned／Edit」、Life Reset 五項屬性加三段時間切換 | 多一件設定工作，也跟資訊密度低相反 |

## 5. 重點參考清單

改版原型最可能直接用到的 14 個，下一步會被抽查。

| # | App | 畫面 | 要借的細節 | Mobbin 連結 |
|---|---|---|---|---|
| 1 | Nike Run Club | 活動頁「Run Level」等級卡 | 等級色整張卡，進度條正下方一行寫離下一個門檻還差多少，下一期資訊收進立繪卡底部 | [看畫面](https://mobbin.com/screens/6d298284-0016-475e-b33e-2d67e78515fe?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 2 | Honest Greens | 會員頁「YOU'RE A STARTER.」 | 「再 N 個，升 X」一句寫完，加有名字的節點條，規則收進「Know +」 | [看畫面](https://mobbin.com/screens/329b84ac-47bd-4b3e-b878-1e5ed9935651?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 3 | Yahoo News | 升級頁「You moved up to Seeker」 | 深色像素卡加等級名，標題下一行寫下一級還差多少，主次兩顆鈕 | [看畫面](https://mobbin.com/screens/39200ee8-5742-4e3c-878a-f17067e441d1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 4 | Duolingo | 分享成就流程兩步 | 分享做成主鈕旁的小鈕，點了先看預覽圖卡再選管道 | [看流程](https://mobbin.com/flows/3f0795fd-8c9a-4887-acbb-cdd1ffa81b3d?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 5 | Cal AI | 徽章頁「First Drop」 | 左上 X 自己關、名稱下一行白話寫怎麼達成、最底給不想看慶祝的人一個出口 | [看畫面](https://mobbin.com/screens/a4916474-2ab6-4e3c-8ccb-adf81735c3b7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 6 | Future Pro | 體重輸入卡 WEIGHT ENTRY | 大數字可點來打字，兩側 −／＋留做微調 | [看畫面](https://mobbin.com/screens/46c1d1fc-9404-4e6a-9ea4-71d1fc03a42f?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 7 | MacroFactor | 記體重與體脂面板 | 送出鈕夾在欄位和鍵盤中間，面板約三分之二高、後面頁面露一截 | [看畫面](https://mobbin.com/screens/477f4b43-f19a-419e-899c-1852f846caaf?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 8 | Todoist | 完成任務後的 Undo 小卡 | 記下後在分頁列上方出一張寫明剛記了什麼的小卡加「復原」 | [看畫面](https://mobbin.com/screens/09f39b7b-c17a-4f87-97e5-4a1af75c3938?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 9 | Credit Karma | 信用分數頁 Build 分頁 | 第一行一句結論、第二行數字、第三層圖，點少時虛線撐滿圖寬，圖下一格寫還差多少 | [看畫面](https://mobbin.com/screens/dfcabcd8-a9aa-4771-9e56-0ce6aed1872e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 10 | Hevy | 動作詳情頁 Strength Level 區塊 | 最佳 1RM、等級名兩欄並排，下面四段等級條，規則收進「?」（重找到的是沒資料的版本，條全空；部分填滿的樣子沒親眼看到） | [看畫面](https://mobbin.com/screens/69d88520-1cf0-45b3-82a1-d801ed57a610?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 11 | Quizlet | 成就頁「Your achievements」 | 每組固定四格、照門檻由低到高排，已達成彩色加日期、未達成同形狀淡灰，其餘收進「View all」；不是把已達成排前面 | [看畫面](https://mobbin.com/screens/17a519b3-1926-4d5a-b12e-f1b0c31b4983?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 12 | stoic. | 趨勢頁空狀態 | 圖表軸照留，浮卡寫還要幾筆才有圖，圓圈打勾表示已有幾筆 | [看畫面](https://mobbin.com/screens/fb30bde8-58a1-4d2a-b249-04498cc06cfb?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 13 | Gentler Streak | Streak 分頁首頁 | 角色主頁不放頁標題，角色頂到最上，右上只浮一顆圓鈕 | [看畫面](https://mobbin.com/screens/89addee0-a199-4220-bf7c-5fc6b916e1da?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| 14 | Apple Fitness | 摘要頁捲到底、推入 All Categories | 捲動內容底部留分頁列高度，最後一個元件完整停在浮動分頁列上方；資料頁左上大標 | [看流程](https://mobbin.com/flows/bb8ae14b-a18f-4239-8ad0-e3031de8df24?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |

## 6. Mobbin 使用聲明

---

**Your Mobbin AI usage is high this month**

Usage is unlimited during beta. If your usage stays at this level, you may need to purchase more credits once limits take effect. [View usage and plan options](https://mobbin.com/settings/billing-and-usage?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)

