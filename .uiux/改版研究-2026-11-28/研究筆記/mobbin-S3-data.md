# 分析頁（數據與圖表）Mobbin 參考筆記 S3

研究日期 2026-11-28，平台 iOS，來源 Mobbin。範圍只有分析頁：境界段（宗門卡、FFMI 走勢、突破紀錄、天梯七境表、境界怎麼算）與功法段（三格統計、12 軸雷達、刻度列、十二門功法卡、最近修煉、單一功法頁）。

這次要回答五件事：

1. 資料點很少的趨勢圖，兩三個點怎麼畫才不空，第一行怎麼直接講答案。
2. 雷達圖的替代，多項能力的等級怎麼一眼看懂。
3. 很多項目、大多數還是空的格子或清單怎麼排。
4. 力量等級標準怎麼呈現。
5. 長捲動統計頁的層級與段落標題。

靜態截圖看不到動畫、轉場、震動。下面講到「點了之後會怎樣」的地方，一律標「靜態圖推測」。

## 搜尋紀錄

| # | 類型 | query | 看到什麼 |
|---|---|---|---|
| 1 | screens | workout app exercise detail screen with one rep max progress chart over time | Tonal 單柱 1RM 圖、Hevy 動作摘要、Bevel 小走勢列、Gymshark「No Data Available」空圖、Yazio 四個點擠在右邊 |
| 2 | screens | health app trend screen where a one-sentence summary headline sits above a simple line chart | Noom 起點／現在／變化加目標線、The Outsiders 大數字下一句話、Fitbit 個人範圍帶、Withings 結果加趨勢、stoic. 大字「great mood.」 |
| 3 | screens | brain training app performance screen showing a level for each skill category | Ahead 五節點技能條、Visible 功能分數拆解長條、Alma 圓環格、Tempo 分數區間說明、Vocabulary 百分位曲線 |
| 4 | screens | fitness app strength level scale from beginner to elite showing where the user currently stands | Hevy Strength Level 四段條、Tonal 總分加上肢／軀幹／下肢、Grab Driver 等級與條件、Garmin 體能年齡橫軸 |
| 5 | screens | achievements collection screen where most badges are still locked and only a few are earned | Quizlet、Duolingo、Strava、Withings、Tripadvisor、WHOOP 成就頁裡已拿到與沒拿到的分法 |
| 6 | screens | strength training app statistics page with muscle group breakdown list | Hevy 肌群組數表（很多 0）、Bevel 肌群百分比、WHOOP 一句話摘要加計算說明、Gymshark 單點 PB 圖 |
| 7 | screens | health app summary tab with a highlights section of plain-language insight cards | Apple Health 摘要卡、Withings「Gaining muscle」、Gentler Streak「Calculating Data」、Oura 狀態字 |
| 8 | screens | credit score screen with rating bands from poor to excellent and monthly score history | Credit Karma、One、Cleo AI、Chime、Shopee 的分數、等級帶、歷史圖 |
| 9 | flows | workout tracker app checking progress of one exercise from the statistics overview | Hevy 動作詳情 flow、WHOOP 動作詳情 flow、Future Pro 進度 flow |

九次搜尋都看過回傳的縮圖才判斷。第 2、6、8 次碰到 Mobbin 限流，用同一組參數重送一次就過。

## 選用的 8 個參考

健身、健康領域 3 個：Tonal、Hevy、Apple Health。其他領域 5 個：Credit Karma、One、Cleo AI（信用分數）、Quizlet（學習）、Grab Driver（叫車外送平台的司機端等級）。信用分數 app 用了三個，因為它們的資料形狀跟 FFMI 境界很像：一個月才更新一次的分數、分好的等級帶、離下一級還差多少。三家各借一招，沒有重複。

### 1. Credit Karma｜信用分數頁：第一行一句結論，圖下三格寫「還差多少」

- Mobbin：https://mobbin.com/screens/dfcabcd8-a9aa-4771-9e56-0ce6aed1872e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 方向：可讀性、細節體驗
- 圖上看到：大標「Credit」，下方文字分頁 Build（綠色底線）／Monitor。分頁下第一行「Your credit score is Excellent」，第二行超大數字「638」接小字「/ 710」，第三行灰字「Next update in 7 days」。走勢圖左上標 710、左下標 628，x 軸只有 AUG、SEP、OCT 和幾條直格線；圖裡大部分是一條綠色水平虛線，只有最右邊一小段實線加一個實心圓點。圖下一排三格：「▲ 6 pts since joining」「2 things to do」（2 在粉紅底小方塊裡）「+ 72 pts to max score」。再往下是綠字連結「View my full report」、段落標題「Your latest updates (Last updated 20/10/2024)」和一句「Your credit factors haven't changed. See below what you can do to improve them.」，最後一段「Things you can do」右側橘字「2 factors」。
- 做法拆解：等級字直接寫進第一行句子，數字退到第二行，圖退到第三層。滿分用小字「/ 710」跟在大數字後面，不用另外找刻度。y 軸只標上下兩個值。圖下三格各是一個數字加一行小字，其中一格寫離滿分還差幾分。沒有變化的月份也用一句話交代。
- 對應現況：宗門卡與 FFMI 走勢可以照這個順序重排。第一行寫成一句話「你現在是築基中期」（境界名用霞鶩文楷），第二行一個數字，圖只標兩個 y 值。點少的時候用一條淡色虛線撐滿圖寬，有資料的地方才畫實線和圓點，畫面不會只剩一個孤點。圖下三格可以換成「開始記錄以來 +x 公斤肌肉」「還差 x 公斤升下一期」「量過 n 次」。每月量一次、變化很小的月份，學它寫一句「這個月跟上次差不多」。
- 不能照抄：「Next update in 7 days」是倒數寫法，不搬；要提下次量，只寫日期，或乾脆不寫。「2 things to do」用粉紅底數字，像欠了待辦，不搬。它的虛線代表什麼圖上沒寫，我們借畫法，意思自己定。境界如果升上去不會掉，「since joining」那格只寫累積成果，不要出現往下箭頭。

### 2. Cleo AI｜分數時間軸：y 軸直接寫等級名，資料不夠就老實說

- Mobbin：https://mobbin.com/screens/d4e54146-98e2-40f2-be84-cb77fdb09f5d?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 方向：獨特性、可讀性
- 圖上看到：米白底，白色大圓角卡。標題「Your score timeline」，右上 X。長條圖右側 y 軸不寫數字，由上到下寫 Excellent、Very good、Good、Fair、Poor，每個等級一條淡格線。x 軸排滿 12 個月份縮寫 M J J A S O N D J F M A，只有第一個 M 有一根紫色柱，柱頂一個小標籤「679」。圖下另一張卡分左右兩格：左格大字「Good」、小字「Score category」；右格「-」、小字「No credit history available yet」。再下面段落標題「Here's what happened」，副標「May 2026」，清單每列左邊一個圓形小圖示、右邊一句話，例如「No credit history available yet」「It's just too soon to tell」「We don't know enough」。
- 做法拆解：y 軸用等級名取代數字，看柱子落在哪條線就知道自己的等級，分數只在柱頂出現一次。x 軸先把整年位置排好，只有一根柱的時候，畫面看起來像剛開始記錄。資料不夠時用一句白話承認。
- 對應現況：FFMI 走勢的 y 軸可以改寫境界名，FFMI 數字只出現在點旁的小標籤，符合「規則與公式藏起來」。x 軸先排好接下來幾個月，兩三個點也撐得起圖。只量過一兩次的人，圖下寫一句「才量兩次，再量一次就看得出方向」。
- 不能照抄：七境乘三期是 21 格，全寫在 y 軸會擠成一團；只標七境名，或只標目前境界上下一兩格的期別。它的清單配往下箭頭和「You're using a lot of your credit」這類句子，語氣偏責備，不搬。很久才量一次的人，12 個月空格會顯得很空，月份數要依資料多寡縮短。

### 3. One｜信用分數頁：未來月份先留「-」，各項因素用等級字評分

- Mobbin：https://mobbin.com/screens/2fdcc0ed-6e23-4371-adc9-2cc3dffbd0c7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 方向：可讀性、易用性
- 圖上看到：深色底，上方一段被裁切的漸層半圓。「Score history」卡裡，OCT 有一根藍色柱，下面寫 715；NOV、DEC、JAN 的位置已經排好，數值寫「-」。卡下小字連結「See your full score history」。下一張卡標題「Factors affecting your current score」，五列：Payment history（On-time payments: 100%）Excellent；Credit usage（Credit usage: 0%）Excellent；Credit age（Oldest account: 2 yrs, 3 mos）Below Average；Credit checks（Checks: 2）Good；Available credit（Available credit: $5,891）Average。每列左邊粗體名稱加一行灰色實際數據，右邊等級字（Excellent、Good 綠色，Below Average、Average 白色），最右邊 ›。
- 做法拆解：多個項目各自的等級，用「一列一項，右邊一個等級字」排出來。等級字就是答案，實際數字降成灰色副標。歷史圖把還沒到的月份先寫「-」。
- 對應現況：12 軸雷達大部分軸是零、只有三四根線，可以換成這種列表：左邊功法名（楷體，例如「坐馬樁（深蹲）」）加一行灰字（1RM、倍體重），右邊等級字（入門、小成、大成、圓滿、化境），點進去是單一功法頁（靜態圖推測：› 代表可點進細節）。上半部「未來月份先留 -」可以直接給 FFMI 走勢用。
- 不能照抄：深色主題與配色不搬。它只有五列，我們 12 門全列會很長，要搭配第 6 個參考（已練的放前面、未入門的收起來）。它用綠色代表好、白色代表普通，我們五個等級都是往上走的過程，顏色只用金棕深淺區分，不要帶出「差」的意思。

### 4. Tonal｜力量分數頁：空圖表裡放一句話，總分下面按身體區塊分列

- Mobbin：https://mobbin.com/screens/741cb509-3190-42a9-825f-3f1a38b35c18?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 方向：可讀性、細節體驗
- 圖上看到：白底。左上超大黑字「543」，下方灰色大寫小字「STRENGTH SCORE」，右上分享圖示。分隔線下段落標題「Overview」，下面三個文字分頁 All Time（底線）／Past 6 Months／Past Month。圖表區留著淡灰 y 軸刻度 600、580、560、540，中央一句灰字「Complete more workouts to see your strength score change over time.」。圖下一句「Maximize your score with consistent workouts covering each body region and muscle group.」，接著一列一個身體區塊：「Upper 551 ⌄」「Core 509 ⌄」，數字靠右粗體，右邊一個向下箭頭。
- 做法拆解：資料不夠畫線時，圖框和刻度照樣留著，中央一句話告訴你做什麼之後會出現走勢。總分底下按身體區塊各列一個數字，箭頭暗示可以展開看細項（靜態圖推測，展開後長什麼樣看不到）。
- 對應現況：FFMI 或 1RM 走勢只有一個點時，照這樣在圖中央寫「再量一次，這裡就會畫出走勢」。12 軸雷達的另一個替代：分成腿、推、拉三列，每列右邊寫該組目前最高的功法等級，展開才看到該組四門功法。三列比 12 根軸好讀，零值只會出現在展開之後。
- 不能照抄：Tonal 的分數是自家演算法算出的總分，我們沒有「功法總分」，不要為了套版型發明新分數，名詞會變多。時間範圍三分頁對每月量一次的資料用處小，不搬；分析頁已經有境界／功法分段（自己畫、高 44），再疊一排分頁會亂。

### 5. Hevy｜動作詳情頁的 Strength Level 區塊：一個數字、一個等級名、一條分段條

- Mobbin：https://mobbin.com/screens/69d88520-1cf0-45b3-82a1-d801ed57a610?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 方向：可讀性、易用性
- 圖上看到：導覽列「Deadlift (Barbell)」，分頁 Summary（藍色底線）／History／How to／Leaderboard。一列「Best Session Volume」右邊藍字「2000kg」。灰色小標「Strength Level」，右側一個圓形「?」。下面兩欄，中間一條直線分開：左「Best 1RM / 106.74kg」，右「Level / Intermediate」。再下面一條分成四段的橫條，段與段之間有空隙，下方標 Beginner、Intermediate、Advanced、Elite；第一段整段藍色，第二段只填了前面一小截，後兩段灰色。條下一句灰字「You are stronger than 48% of male lifters your age and bodyweight.」。再下面「Set Records」（右側 ^），兩欄表格 Reps／Personal Best：3 100kg、5 95kg、8 75kg、10 20kg。
- 做法拆解：一個動作的等級用三樣東西講完：最佳 1RM、等級名、分段條。目前那段只填一部分，等於用圖說「離下一級還有多遠」。規則收在「?」裡，不佔版面。Hevy 的 flow（連結在補充）顯示同一個 Summary 分頁的順序：上面是走勢圖與 Heaviest Weight／One Rep Max／Best Set 切換，往下才是 Strength Level 和 Set Records。
- 對應現況：功法卡現在塞了等級徽章、五段條、1RM、倍體重、小走勢、再加幾公斤，一張卡六樣東西。單一功法頁可以改成 Hevy 的三件式：左右兩欄寫「最重 1RM」與「等級：小成」，下面一條五段條（入門、小成、大成、圓滿、化境），條下一句「再加 5 公斤到大成」取代它的百分位句。「功法等級怎麼算」收進「?」。
- 不能照抄：「stronger than 48% of male lifters」要有可靠的母體資料，還分性別年齡；沒有就不寫，用「再加幾公斤到下一級」就夠。Leaderboard 分頁是排行榜，How to 分頁是動作教學，都在不做清單裡。Set Records 按次數列最佳重量，我們只記最重那一組，表格要改成「日期／重量×次數」。

### 6. Quizlet｜成就頁：每組先放拿到的，沒拿到的只露兩個，其餘收進「View all」

- Mobbin：https://mobbin.com/screens/17a519b3-1926-4d5a-b12e-f1b0c31b4983?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 方向：易用性、視覺美感
- 圖上看到：標題「Your achievements」。一張白色大圓角卡裡依主題分組，組名置中小字，例如「Rounds studied」。每組兩欄：拿到的徽章是彩色（藍框、數字 1 和 3，右下藍色勾），下方粗體「Studied first round」「3 rounds studied」與灰字「Earned 5/29/2026」；沒拿到的徽章整個淡灰（數字 5、10），名稱也是淡灰「5 rounds studied」「10 rounds studied」，沒有日期。每組底下一顆灰底膠囊按鈕「View all」。上一組同樣排法：「5 sets studied / Earned 5/29/2026」、淡灰「10 sets studied」、「View all」。
- 做法拆解：每組只露兩列，已拿到的在前、彩色、有日期；下一個目標淡灰、留名字；更後面的全收進「View all」。
- 對應現況：十二門功法卡兩欄、多數是「未入門」空條。改成腿、推、拉三組，各一個組名；組內先放有紀錄的功法卡，未入門的只露一兩張淡色卡，留功法名讓人知道還能練什麼，不放空條和 0；其餘收進「看全部功法」。
- 不能照抄：Quizlet 的徽章只有拿到、沒拿到兩種狀態；我們的功法有五個等級，已練的卡仍要寫等級和還差多少。徽章插畫風格跟像素立繪、楷體不搭，只借排法。「View all」點下去是展開還是進新頁，靜態圖看不出來。

### 7. Grab Driver｜等級與進度頁：目前等級、下一級名稱、條件進度條、一行計算方式

- Mobbin：https://mobbin.com/screens/1dee9e8a-d1ef-4090-b160-8b6f84e3cfba?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 方向：可讀性、細節體驗
- 圖上看到：導覽列「Tiers and Progress」。灰色大寫段落標「MY PROGRESS」。白色區塊置中：紅色寶石圖示（右上綠勾）、粗體「Ruby」、灰字「Since 12 July 2024 | Next tier: Sapphire」。兩條條件：「Driver Rating」右側「5/4.60」，綠色滿條；「XP Points」右側「293.60/1200」，綠條約填四分之一。條下灰色小字「Calculated on 15 Aug 2024 for the last 45 days.」。再下面「Tier Booster Breakdown」配開關與「Learn More」。下一段「CRITERIA AND BENEFITS」，橫向文字分頁 Emerald／Ruby（選中）／Sapphire／Diamond (Mobility)，下面「Criteria」。底部綠色大按鈕「View All Ruby Benefits」。
- 做法拆解：目前等級旁邊直接寫下一級叫什麼。條件用「現值/門檻」加進度條。計算方式壓成一行小字放在條件下面。各等級的條件放進分頁切換，平常不攤開整張表。
- 對應現況：境界段的「天梯七境表」和「境界怎麼算」。宗門卡或走勢下方寫「下一期：築基後期」，配一條「現在去脂體重／門檻」的進度條；算法只留一行小字，例如「依最近幾次量測計算」，完整規則收進說明頁。七境表可以不常駐，改成點境界名才出現。
- 不能照抄：Grab 的等級會因條件不足掉級，所以要顯示維持條件；我們的境界如果升上去就不會掉，就不需要「維持」那一段，也不要寫成考核語氣。Tier Booster、Benefits 屬於獎勵機制，不搬。四個等級名放得進橫向分頁，七境放不下，要改成可左右捲或直的列表。

### 8. Apple Health｜摘要頁：一種卡片格式到底，沒資料的卡照樣出現

- Mobbin：https://mobbin.com/screens/e60672f4-262f-478f-9326-6a6a2262f43f?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 方向：iOS 原生、可讀性
- 圖上看到：左上大標題「Summary」，右上頭像「AS」。段落標「Pinned」，右側藍字「Edit」。每張白色圓角卡同一個格式：左上彩色小圖示加類別名（Steps、Sleep Score、Cycle Tracking、State of Mind），右上灰字日期（Yesterday、Today、Sep 23）加 ›，左下最大的字（「1,552 steps」「No Data」「Acne and Bloating」「A Very Pleasant Day」），Steps 卡右下有幾根細柱，最右一根橘色。Sleep Score 沒資料，卡片照樣出現，大字位置寫「No Data」。最下方一列「Show All Health Data」被浮動分頁列（Summary／Sharing）和搜尋圓鈕蓋住一半。頂部有彩色漸層背景。
- 做法拆解：整頁只有一層段落標，每張卡位置固定：類別在左上、時間在右上、答案在左下、小圖在右下。沒資料不隱藏，用同一個大字位置寫 No Data，版面不跳。
- 對應現況：分析頁的宗門卡、FFMI 走勢、突破紀錄、最近修煉，可以統一成這一種卡：左上段名、右上日期、左下一句答案或一個數字、右下小圖，點卡再進細節（靜態圖推測：› 表示可點）。段落標只用一層，例如「境界」「功法」「紀錄」，頁面捲很長也不亂。沒紀錄的區塊照樣出現，大字寫「還沒有紀錄」。
- 不能照抄：頂部彩色漸層、浮動膠囊分頁列與搜尋鈕看起來是新版 iOS 的液態玻璃樣式，我們已定案分頁列自己畫、不用液態玻璃，不搬。「Pinned／Edit」讓使用者自己挑要釘選什麼，多一件設定工作，違反懶人化，不搬。類別名用很多種顏色，我們只用金棕一個主色。

## 補充：看過、沒選進前 8 但可以參考

- Tonal 個人頁：總分 411 下面一列 433 UPPER、425 CORE、375 LOWER，三個區塊數字排成一排，可對照第 4 個參考的「腿／推／拉三列」。https://mobbin.com/screens/2493c7a2-d321-4d4f-8b2e-81614d8ceacf?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Hevy 動作詳情 flow：同一個 Summary 分頁上面是走勢圖與 Heaviest Weight／One Rep Max／Best Set 切換膠囊，往下是 Strength Level 與 Set Records；預覽只看到 7 張裡的 3 張（記錄訓練、走勢圖、Strength Level），中間幾步沒看到。https://mobbin.com/flows/c2621492-cd68-4948-b2dc-07435ee63203?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- WHOOP 動作詳情 flow：從 Strength Trainer 的 Personal Records 列表（縮圖、動作名、15 reps、›）到 Glute Bridge 詳情，上方 Progress／History／Instructions 切換，Personal Records 每列有金色、銀色獎牌小圖示和日期，右側 ⌄。可借「全部紀錄裡把最重那筆標出來」；Instructions 影片是動作教學，不做。https://mobbin.com/flows/9a75cf19-7ad6-4131-bbbb-716aa627d794?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Noom 體重圖：頂部三格 Start 65.4 kg／Current 64.3 kg／Change ↓1.1 kg，圖上一條水平目標線標「Goal: 57 kg」，最後一點往後拉一條點狀預估線。FFMI 圖可以畫一條「下一期門檻」水平線。https://mobbin.com/screens/085c2b42-c7cb-45ae-808b-3c44a1c0add5?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- The Outsiders 心率頁：大字「64 bpm」和日期，下一行一句「Sleeping heart rate stayed within your normal range.」，再下面才是圖，每個點旁直接標數字。https://mobbin.com/screens/759363a4-d740-46ac-b90e-84020a56990f?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Withings Health Mate 首頁：Body Composition 卡的大字直接寫「Gaining muscle」，下面 Muscle: 87.9% 與 Fat: 7.9% 各配一條小走勢，是體組成領域先講結論的例子。https://mobbin.com/screens/2256510e-ece8-463f-8b68-ae01e69791a8?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Gentler Streak 身體數據：天數不夠時數值用灰字並標「Calculating Data」，右邊只畫一兩個小圓點；完全沒資料的卡寫「No Data」和「No readings in the last 14 days」；頁首一段說明要戴滿 7 天。https://mobbin.com/screens/31e03ecb-b3d2-4151-be6d-028fe6899211?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Bevel「Strength Progression」卡：每列動作名、「Barbell · 6 sessions」、右側階梯狀小走勢線，末端一個發亮圓點；已練功法要做精簡列表時可參考。https://mobbin.com/screens/2bb47d83-d7d3-4ccb-9852-afbdee9dc32e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Duolingo 成就頁：拿到的放在上方「Personal Records」兩張大卡，下方「Awards」三欄全是淡色剪影。https://mobbin.com/screens/3daecc35-91bc-45d7-975b-7d9d24024cfc?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Tripadvisor 徽章頁：沒拿到的徽章下面寫「0/5」和白話條件「Write 5 hotel reviews」，有進度的那顆外圈畫一段弧形進度。https://mobbin.com/screens/4e3f7f91-bf4a-4c57-b970-a9921eacfd41?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Chime 信用分數：「741/850」大字，下面五段色條，目前位置用一個圓點標在第四段。https://mobbin.com/screens/36e69275-861e-4b63-be6d-9ab4117f7ba9?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Shopee 分數說明：五列「區間／意思」表（400-499 Fair 到 800-900 Excellent），下面一行寫每月自動更新與上次更新日期；天梯七境表改成說明頁時可參考。https://mobbin.com/screens/cf857fdf-e3c2-4358-961e-52e2cdc92cb0?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Visible 功能分數：半圓刻度 0.0 到 6.0、指針在 4.4，下面一句跟健康人分數比較的話，再下面「Breakdown」各項一條橫條。https://mobbin.com/screens/0b16a23e-2bd6-4632-a45d-397e04e0a704?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Tempo 分數區間：四列 Primed (81-100)、Ready (61-80)、Fatigued (41-60)、Recovering (0-40)，每列一個色圈加一句白話；下面「What's a good score?」說明分數沒有好壞。https://mobbin.com/screens/adee76e9-7d96-402a-b4a5-19d16056b506?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

## 五個問題各用哪個參考

1. 點很少的趨勢圖：Credit Karma（第一行結論、虛線撐滿圖寬）、Cleo AI（等級名當 y 軸、整年位置先排好）、One（未來月份寫 -）、Tonal（空圖中央一句話）；補充 Noom 的門檻水平線。
2. 雷達圖替代：One 的「一列一項加等級字」、Tonal 的「腿／推／拉三列可展開」。
3. 多數是空的格子：Quizlet（拿到的在前、只露兩個沒拿到的、其餘收進看全部）；補充 Duolingo、Tripadvisor。
4. 力量等級標準：功法看 Hevy 的最佳 1RM、等級名、分段條；境界看 Grab Driver 的下一級名稱、條件進度條、一行算法。
5. 長捲動層級：Apple Health 的單層段落標加同格式卡片；Credit Karma 也示範了「結論、數字、圖、最新變化、可以做的事」這個由上往下的順序。

## 這個範圍裡成熟 app 的共同做法

分數類畫面的第一層幾乎都是一句結論或一個等級字，數字放第二層，圖放第三層，例如 Credit Karma「Your credit score is Excellent」、Cleo「Good / Score category」、Hevy「Level Intermediate」、The Outsiders「stayed within your normal range」。

資料點少的時候，圖框和刻度照樣留著，再用別的東西把畫面撐起來：Tonal 在空圖中央寫一句做什麼之後會有走勢，One 和 Cleo 先把未來月份的位置排好，Credit Karma 用一條虛線撐滿圖寬。

多項能力的等級，這次搜尋看到的畫面都用「一列一項加等級字」或分段條呈現（One、Tonal、Hevy、Visible），沒有看到用多軸雷達的。

等級標準的寫法很一致：目前等級名、下一級名稱、「現值/門檻」進度條，算法縮成一行小字或收進「?」（Grab Driver、Hevy、Shopee）。

很多項目、大多還沒達成時，已達成的放前面、彩色、寫日期，沒達成的淡化、只露下一兩個，其餘收進「View all」（Quizlet、Duolingo、Strava）。

長捲動摘要頁只用一層段落標，每張卡位置固定（類別左上、日期右上、答案左下、小圖右下），沒資料的卡照樣出現並寫 No Data（Apple Health、Gentler Streak）。

## 看到但不適合我們的做法

幾乎每家健身健康 app 的圖上方都有 1W／1M／3M／6M／1Y 這類時間範圍切換（MacroFactor、Alma、Peloton、WHOOP），每月量一次的資料切到短範圍只剩一個點或一片空白，不搬。

百分位與母體比較（Hevy「stronger than 48% of male lifters」、Vocabulary「You outrank 4% of learners」、Binance「Majority Group」）要有可靠的母體資料，分數低的人看了容易洩氣，也接近排行榜，不做。

「Next update in 7 days」（Credit Karma、Lloyds）、「7 days until new report」（Noom）這類倒數提示屬於倒數手法，不搬。

人體肌群熱度圖和逐肌群組數表（Hevy、Equinox+、Strava、Peloton）需要每組逐筆紀錄和動作對肌群的對照，我們只記最重那組，表裡會一整排 0。

每個 PB 各畫一張全寬圖（Gymshark）在只有一個點時就是一大塊空白加「No Data Available」，Yazio 把四個點擠在 30 天 x 軸的最右邊、左邊大半是空的，這兩種是點少時的反例。

連續天數火焰與徽章計數（Cal AI、Mindvalley、CapWords）會讓中斷的人有壓力，Cleo 那種配往下箭頭的負面清單語氣像在責備，兩種都不搬。

## Mobbin 使用提示（工具原文）

---

**Your Mobbin AI usage is high this month**

Usage is unlimited during beta. If your usage stays at this level, you may need to purchase more credits once limits take effect. [View usage and plan options](https://mobbin.com/settings/billing-and-usage?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
