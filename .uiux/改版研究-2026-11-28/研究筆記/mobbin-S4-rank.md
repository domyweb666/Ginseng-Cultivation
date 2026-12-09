# Mobbin 參考 S4：等級階梯、收藏格與空狀態

範圍：境界天梯、宗門六階、十二門功法五級刻度、突破紀錄；分析頁與境界頁的空狀態；第一次打開的設定（身高、性別）。

搜尋 11 次（search_screens 9 次、search_flows 2 次），每次都看過回傳的圖。挑了 8 個參考，其中 4 個來自健身以外的領域（叫車司機、旅遊、心情日記、記帳）。動畫、震動、轉場在靜態圖上看不到，凡是提到的都標「靜態圖推測」；只有 search_flows 的多張圖能看出步驟。

搜尋紀錄：

- search_screens：league tiers screen showing current league, next league and promotion threshold
- search_screens：rank progression screen listing all ranks from lowest to highest with the user's current rank highlighted
- search_screens：achievements badges grid with earned and locked badges in a fitness app
- search_screens：empty state for a progress chart with no data yet, explaining what to do first
- search_screens：onboarding screen asking a single question: your height, with a picker or ruler input
- search_flows：fitness app onboarding that asks only sex and height before showing the home screen
- search_screens：Apple Fitness awards collection screen
- search_screens：list of skills each showing its mastery level out of five levels
- search_screens：Duolingo leagues screen
- search_flows：reaching a new level in a fitness app, celebration then progress toward the next level
- search_screens：onboarding screen asking biological sex with two large tappable options and a short reason why it is needed

---

## 參考 1：Nike Run Club「Run Levels」跑步等級頁

- 連結：https://mobbin.com/screens/2ae2fa41-fa1a-42c3-9329-27e3bf4f1eb7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單張畫面（健身，同類）
- 方向：可讀性、易用性、視覺美感

看得到的做法：上半是「目前等級」：置中一枚大盾牌徽章（橘色 RUN，約螢幕寬三分之一），下面一條細進度條，左端一小段橘色填色、中段一道白色分隔、右端放下一級的綠色小盾牌圖示；進度條下一行置中寫「53.80 mi to 1st milestone」。分隔線以下是全部等級清單，由低到高往下排，每列左邊是該級顏色的盾牌，右邊兩行字：等級名（粗體）和範圍（灰字，例如「31.06 - 155.2 Miles」）。已達到的 Yellow、Orange 是黑字、徽章全彩；還沒到的 Green、Blue 名稱和範圍都是淡灰字，徽章也變淡，沒有鎖頭。

對應我們：境界天梯（七境＋FFMI 範圍＋目前位置）。這頁一次交代三件事：我在哪一級（頂部大徽章）、離下一步多遠（一句話＋進度條）、整條階梯長怎樣（清單）。我們七境各有一種深色純色，可以照「每級一個顏色徽章」的方式排，未到的境界用淡色版本，看起來像一條還沒走到的路。進度條中段那道分隔，可以借來表示境界內的初期、中期、後期。

不能照抄：NRC 的範圍用英里，誰都看得懂；FFMI 範圍對一般人是術語，照抄「FFMI 18.5–20」會違反「規則與公式藏起來」。建議範圍改成依使用者身高換算好的去脂體重公斤數，或清單不列範圍，只在目前境界寫「再長 1.2 公斤肌肉升中期」這種句子，範圍收進點開後的說明。NRC 由低到高往下排；我們如果想讓渡劫在最上面，要反過來排，並確認目前位置在第一屏看得到。境界碑是深色純色大卡，天梯清單每列只用小色塊，七張大深色卡疊在一起會太重。

圖上實際看到：標題「Run Levels」；橘色 RUN 大盾牌；進度條左端橘色短填色、中段白色分隔、右端綠色小盾牌；「53.80 mi to 1st milestone」；清單四列：Yellow「0 - 31.05 Miles」、Orange「31.06 - 155.2 Miles」黑字，Green「155.3 - 621.2 Miles」、Blue「621.3 - 1,552 Miles」淡灰字、徽章淡色。

---

## 參考 2：Grab Driver「Tiers and Progress」司機等級頁

- 連結：https://mobbin.com/screens/1dee9e8a-d1ef-4090-b160-8b6f84e3cfba?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單張畫面（叫車司機，不同領域）
- 方向：可讀性、細節體驗

看得到的做法：「MY PROGRESS」區頂部置中一顆紅寶石徽章，右上疊一個綠色勾；下面等級名「Ruby」，再下一行小灰字「Since 12 July 2024 | Next tier: Sapphire」，把「哪天開始是這一級」和「下一級叫什麼」放同一行、用直線隔開。下面兩條指標各一行：左邊名稱、右邊「目前／門檻」（5/4.60、293.60/1200），名稱下一條綠色進度條。指標下面一行小灰字「Calculated on 15 Aug 2024 for the last 45 days.」交代計算日期與資料區間。往下「CRITERIA AND BENEFITS」用一排文字分頁 Emerald｜Ruby｜Sapphire｜Diamond 切換各級條件，目前那級加底線；最下方整寬綠色按鈕「View All Ruby Benefits」。

對應我們：境界看「90 天內近三次去脂體重平均、升上去不降」，這條規則使用者不必懂，但要讓人知道數字有依據、不會亂跳。Grab 用一行小灰字寫「哪天算的、看多久的資料」，完全不提公式，我們可以寫成「依 11/28 前 90 天內最近三次量測」。「Since 日期｜Next tier」這行可以直接借到境界卡或天梯頂部：「築基中期・10/03 起｜下一期：築基後期」，日期也可以當突破紀錄的入口。

不能照抄：分頁列不要照做，七個境界放成分頁會擠爆（Grab 這排第四個字已經被切掉）。Tier Booster 開關、Benefits 按鈕都跟獎勵綁在一起，我們的境界沒有附帶好處。Grab 有兩個門檻條件才放兩條指標；我們只有去脂體重一個數字，一條就夠。

圖上實際看到：深藍頂列「Tiers and Progress」；區塊標「MY PROGRESS」；紅寶石徽章帶綠勾；「Ruby」；「Since 12 July 2024 | Next tier: Sapphire」；「Driver Rating 5/4.60」綠色滿條；「XP Points 293.60/1200」約四分之一綠條；「Calculated on 15 Aug 2024 for the last 45 days.」；「Tier Booster Breakdown」與開關、「Learn More」；「CRITERIA AND BENEFITS」分頁 Emerald、Ruby（底線）、Sapphire、Diamond (Mobility（被切）；底部綠鈕「View All Ruby Benefits」。

---

## 參考 3：Tripadvisor「Your Achievements」里程碑卡

- 連結：https://mobbin.com/screens/0ab004d9-af72-4e6d-ac39-3d7643ddde90?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單張畫面（旅遊，不同領域）
- 方向：可讀性、易用性、細節體驗

看得到的做法：「Your milestones」下每個項目一張白色圓角卡。左上一個圓形插圖，右邊兩行字：小字類別「Reviews」、粗體目前階名「First-timer」。卡中段一條分段進度條，條的正下方直接印門檻刻度「0 1 2 3 5 10 20 50 100+」（刻度間距一樣、數字不是等差），目前只填了第一段深綠。刻度下一句「Write 1 more review to reach Newbie.」同時寫出還差多少和下一階叫什麼。卡片最下方一顆深綠膠囊按鈕「Write a review」。下一張「Photos／Beginner」同樣結構，已填好幾段。

對應我們：宗門六階的晉升天數、十二門功法的五級刻度。門檻直接印在條上，不用點開就知道每一階要多少；「再 X 就到 Y」這句是「還差多少升下一期」最直接的寫法，例如「再修煉 5 天晉升內門」「臥推再多 2.5 公斤到小成」。按鈕放在卡內，空狀態時可以接「記一筆修煉」，少一次「回境界頁」的繞路。

不能照抄：Tripadvisor 每張卡都有按鈕；我們十二門功法若每張都放按鈕會很吵，按鈕只留給還沒記錄的那張或空狀態。頂部「Reviews／Photos／Views」計數是社群數據，跟我們無關。宗門晉升天數如果是累計天數就照用，不要改成連續天數（斷掉歸零是懲罰設計）。功法門檻如果是依體重換算，刻度直接寫系統算好的公斤數，不讓人看到倍數。

圖上實際看到：標題「Your Achievements」；三欄「1 Reviews」「4 Photos」「0 Views」；「Your milestones」；Reviews 卡：圓形插圖、「Reviews」「First-timer」、分段條第一段深綠、刻度「0 1 2 3 5 10 20 50 100+」、「Write 1 more review to reach Newbie.」、深綠按鈕「Write a review」；下方 Photos 卡「Beginner」，條已填數段；底部分頁 Explore／Nearby／Trips／Review／Account。

---

## 參考 4：Apple Fitness「Awards → Go For It」獎章流程

- 連結：https://mobbin.com/flows/3faf0e10-7f96-47f7-8f44-dd3af67fef08?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：流程（2 張；健身，iOS 內建 app）
- 方向：iOS 原生、易用性、視覺美感

看得到的做法：第 1 張「Awards」頁最上方一張橫卡「Go For It」：左邊一枚線稿獎章，中間「100 Move Goals」「0 of 100」，右上疊三枚小線稿獎章，右下綠字「Show All」。下面是分類大卡「Close Your Rings」：卡片中央一枚很大的線稿獎章，下面只有一句灰字「Close your rings or complete a perfect week.」，這一類的其他獎章沒有排出來。第 2 張「Go For It」頁副標「Awards you're close to earning or ones you can complete now.」，三欄格子只列 5 個獎章，每格：線稿圖、名稱、「0 of 300 Calories」這種「目前 of 門檻」、一條細進度條（起點一小點亮綠）。沒拿到的獎章都畫成同形狀的灰色線稿，沒有鎖頭、沒有模糊。

對應我們：分析頁功法段「全是未入門空卡」。Apple 的做法是不把沒拿到的東西排成一大片：分類卡每類只放一個代表圖加一句怎麼拿，另外整理一區「快拿到的」。我們功法段可以改成：頂部「快到了」只列 2 到 3 門離下一級最近的功法，各一條細進度條；腿、推、拉三類各一張代表卡，寫一句「記一筆深蹲，坐馬樁就入門」；十二門全表收進「全部功法」。沒入門的功法用同形狀的淡色線稿，不用鎖頭。

不能照抄：Apple 是黑底、亮綠進度條；米色底上的淡色線稿要確認對比。功法如果沒有每門一個圖案，可以用功法名（霞鶩文楷）加淡色框代替線稿，不必為了這個做法新畫十二張圖。清單裡有「Longest Move Streak」這種連續天數獎章，我們不做。從第 1 張到第 2 張是點卡片還是點「Show All」、轉場長怎樣，都是靜態圖推測。

圖上實際看到：第 1 張大標「Awards」；「Go For It」卡（線稿 100 獎章、「100 Move Goals」「0 of 100」、右上三枚小獎章、「Show All」綠字）；「Close Your Rings」卡內大線稿獎章與「Close your rings or complete a perfect week.」；下方露出「Workouts」卡。第 2 張大標「Go For It」、副標如上；五格：100 Move Goals 0 of 100、New Move Goal 0 of 300 Calories、Move Goal 200% 0 of 600 Calories、Longest Move Streak 0 of 8 days、7-Workout Week 0 of 7 workouts，各有細進度條。

補充：同 app 另一張「Awards」空頁（https://mobbin.com/screens/eb8d00f1-bbea-4139-bece-dfbb6a275581?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）只有兩張分類卡，頁尾一句「New categories of awards will appear here when they're available to you.」，用一句話預告之後會多東西，沒有先擺出空格。

---

## 參考 5：Tonal「Achievements」成就流程

- 連結：https://mobbin.com/flows/d9ef3d7b-d8b7-4a73-848b-05c992d3fc86?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：流程（4 張；重訓，同類）
- 方向：可讀性、細節體驗、視覺美感

看得到的做法：第 1 張是首頁（淺灰底白卡）。「3 TOTAL ACHIEVEMENTS」卡裡一排圓圈：圓中間大字是下一個門檻（10、50K、5），大字下一個小符號區分類別（勾、加號、火焰、靶心），圓外下方小字是現在的數字（8 WORKOUTS、9,199 LBS、2 WEEKS），圓周用彩色弧線畫進度（綠色接近滿圈、藍色一小段、橘色約四成）。流程裡的「Achievements」頁是黑底，標題下「0 MILESTONES」，每一列一類（Workouts、lbs、Week Streak、Weekly Target），由小到大排：每列第一個圓（下一個要達成的）數字是白色粗字，圖上綠、藍、橘、紅四列的第一個圓帶彩色進度弧（Weekly Target 那列第一個圓沒有弧）；後面的圓只有深灰外框和灰字。兩張 Achievements 圖的欄位左右錯開，看得出格子可以橫向捲動（捲動手感是靜態圖推測）。

對應我們：十二門功法五級刻度。「大字寫下一級門檻、小字寫我現在多少、外圈畫進度」把「還差多少」縮成一個圓，比五格刻度省地方；每一類只有離自己最近的那一個上色，後面只畫外框，不會變成一片空格。功法卡可以寫成：大字「小成 60kg」、小字「目前 52.5kg」、外圈或底線畫進度。首頁那排「最近的幾個」也可以搬到分析頁功法段頂端。

不能照抄：Tonal 的成就格橫向捲動，我們整個 app 是左右滑換頁，頁內再放橫向捲動會跟換頁搶手勢，要改成直向排。黑底大圓圈不合米色底白卡，取首頁那張淺色卡的做法就好。Week Streak 是連續週數，我們不做。累計總重量（lbs）跟我們「只記最重那一組」不同，不要多加總量統計。

圖上實際看到：首頁「543 STRENGTH SCORE」「551 UPPER」「509 CORE」「569 LOWER」；「Muscle Readiness」綠色人體圖、「SEE YOURS」；「3 TOTAL ACHIEVEMENTS」下圓圈「10 ✓／8 WORKOUTS」綠弧、「50K +／9,199 LBS」藍弧、「5 火焰／2 WEEKS」橘弧、第四個「1」被切。Achievements 頁：黑底、「0 MILESTONES」，列「10 Workouts／25 Workouts／50 Workouts／100 Workouts」「50,000 lbs／100,000 lbs／500,000 lbs／1 Million lbs」「5 Week Streak／10／25／1 Year Streak」「First Weekly Target Hit／5／10／25」，各列第一個圓數字白色、其餘灰色，前三列與第五列的第一個圓帶綠、藍、橘、紅弧，第四列第一個圓沒有弧；另一張同頁圖整片往左錯開、第一欄被切。

---

## 參考 6：stoic.「trends」趨勢頁空狀態

- 連結：https://mobbin.com/screens/fb30bde8-58a1-4d2a-b249-04498cc06cfb?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單張畫面（心情日記，不同領域）
- 方向：易用性、細節體驗、可讀性

看得到的做法：標題「trends.」下兩行灰字：第一行說這裡之後會出現什麼（Here you will see how your mood changes during the week），第二行較淡，說現在還沒資料（But there is no data yet to show）。圖表區保留著：S M T W T F S 的軸、左邊一小段藍線、右邊被蓋住的平均線標籤都還在，上面浮一張白色圓角卡「We need data from 2 more days to display your insights」，卡內三個圓：第一個黑底白勾，後兩個空心。往下「GENERAL INSIGHTS」區照常顯示。

對應我們：分析頁境界段只有一張卡一段字，以及趨勢圖還畫不出來的狀態。stoic 把「還要幾筆才有圖」講成具體數字，再用圓圈讓人看到已經有幾筆、還差幾筆；圖表的軸留在後面，人知道這裡之後會長出什麼。我們可以寫「再量 2 次，就畫得出你的境界變化」，下面三個圓、量過的打勾；一筆都沒有時圓全空，下面接一顆「輸入體組成」按鈕。

不能照抄：stoic 每天記心情，軸是星期幾；我們每月量一次，軸要用月份，免得讓人以為要天天量。圓圈數量要跟系統真正需要的筆數一致，不要為了好看寫死三個。全小寫英文的品牌口吻不適用。

圖上實際看到：右上「Weeks」下拉；標題「trends.」；灰字兩行如上；白卡「We need data from 2 more days to display your insights」與三個圓（第一個黑底白勾）；軸標「S M T W T F S」（W 粗體）；左邊一小段藍線、右邊露出「…rage」；下方「GENERAL INSIGHTS」「Your top activities this week」；週選擇「Sep 13 - Sep 19 This week」；底部分頁 Home／Quotes／Explore／History／Trends。

---

## 參考 7：Monarch「Dashboard」卡片內空狀態

- 連結：https://mobbin.com/screens/0af4ad84-9be7-4708-a0bf-2f3695ecf1da?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單張畫面（記帳理財，不同領域）
- 方向：易用性、可讀性

看得到的做法：儀表板每張卡都保留自己的標題列（粗體「Transactions」、下一行灰字「Most recent >」、右上「…」）。沒資料的 Transactions 卡在標題列下一條細分隔線，接著置中三層：粗體一句「No transactions」、兩行說明「Link an account to see the most recent transactions here.」、一顆白底灰框的次要按鈕「Link account」。下一張「Spending」卡照樣畫出圖表：$0 到 $1 的縱軸、底部一小段橘線標「$0.00」、圖例「This month／Last month」。

對應我們：分析頁空狀態目前寫「回境界頁輸入」。Monarch 的空卡在原地給動作：先說這張卡之後會顯示什麼，再放一顆按鈕直接去做。境界段可以寫成：粗體「還沒有體組成紀錄」、一句「量一次，這裡就會出現你的境界變化」、按鈕「輸入體組成」直接打開同一張輸入表，不用叫人換頁。每段各自處理空狀態，功法段有資料、境界段沒資料時也不會整頁空掉。

不能照抄：Spending 卡那種「沒資料也畫空軸、寫 $0.00」不要學，空軸看起來像壞掉，改用參考 6 的「再幾筆才有圖」或先把圖表收起來。我們分析頁同一時間只會有一個空狀態主要動作，可以用金棕實心按鈕，但外型要跟境界頁浮動的「＋ 記一筆修煉」膠囊分開，免得被當成同一顆。

圖上實際看到：頂列「Dashboard」、左邊漢堡選單與鈴鐺、右邊格子圖示；Transactions 卡：「Most recent >」「…」「No transactions」「Link an account to see the most recent transactions here.」、按鈕「Link account」；Spending 卡：「This month vs. last month >」、縱軸 $1 到 $0、橘色短線「$0.00」、圖例「This month」「Last month」；底部露出「Budget」；分頁 Dashboard／Accounts／Transactions／Cash Flow／Budget。

---

## 參考 8：Gentler Streak 一頁問性別與出生年

- 連結：https://mobbin.com/screens/1dae2da1-9735-4105-b029-1eb20c864276?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單張畫面（活動量與健康，相近領域）
- 方向：易用性、可讀性、細節體驗

看得到的做法：一個畫面問兩題。頂部粗體「Sweet!」接一句說明「Now, share your sex and the year you were born. They help us create the right guidance for you.」交代為什麼要問。中段用細分隔線切成上下兩區：上區標「Sex」，一排三顆等寬白色圓角按鈕 Female｜Male｜Other，三顆都沒有預先選好；下區標「Year of Birth」，下面一個滾輪，2001 在中間白色高亮列。最下方一顆整寬淺藍膠囊按鈕，只有一個「→」，顏色很淡（看起來是還沒選完時的停用狀態，靜態圖推測）。

對應我們：第一次打開只問身高與性別。兩題可以照這個版型放在同一頁：上區「性別」兩顆等寬按鈕、下區「身高」滾輪（公分），頂部一句「用來算你的境界」，答完就進境界頁。比兩頁各問一題少一次換頁，也用不到進度條。

不能照抄：能不能提供「其他」要先確認境界門檻怎麼算；只能二選一的話，可比照 Yazio 在下方放一行「不確定選哪個？」說明（見備選）。「Sweet!」這種驚嘆開頭不合我們的語氣，原因那句也不要寫公式、不提 FFMI。淡藍箭頭鈕對比偏低，我們的停用狀態要看得出能不能按。滾輪沒動就按下一步，會把起始值當成身高，所以「下一步」要等兩題都動過才能按。

圖上實際看到：淺藍底；粗體「Sweet!」；說明句如上；「Sex」與三顆白色按鈕「Female」「Male」「Other」；分隔線；「Year of Birth」滾輪 1999／2000／2001（高亮）／2002／2003；底部淡藍寬膠囊鈕內「→」。

---

## 備選（看過、沒排進前 8）

- Life Reset 階級表（https://mobbin.com/screens/fab234c3-8ed3-47d7-b1c2-c23377829910?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：八階由高到低一條條色帶（Legend 在最上、Bronze 在最下），目前那階右邊橘色膠囊「You're here」。可借「你在這裡」標籤與由高到低的排法；不借漸層色帶（我們定案純色）和依排名百分比分階（Top 5% 到 Top 80%）。
- Duolingo 聯賽頂部獎盃列（https://mobbin.com/screens/aea875c3-ba2c-4a72-928c-1cef67817142?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：前一階彩色、目前那階放大置中、後面的灰色帶鑰匙孔，左右兩端被切掉，看得出還有更多階。升級畫面（https://mobbin.com/screens/790f98ad-76bd-4145-91ba-9c8173dc99d4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）用同一排獎盃把新的那階放中間，配一句「You moved up to the Silver League!」和「CONTINUE」，可借給突破慶祝：慶祝畫面直接畫天梯上的位置。光芒與動畫是靜態圖推測。
- Alan 等級路徑（流程，https://mobbin.com/flows/0071f9ed-8b0a-44a5-b916-d7b75827f72c?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：縱向路徑，頂部「You are at level 4」，路上節點旁寫日期（Gratitude pause, Apr 20, 2026），下一級「Level 5」是虛線圓。可借給突破紀錄：把每次突破的日期掛在天梯節點旁，不另開一張清單。
- Noom「Upcoming Levels」（https://mobbin.com/screens/73b33d00-94c7-4948-9f42-f29064d64655?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：「Level 1 out of 6」，進度條兩端各一個頭像、中間標「3/5」；下面只有下一級多寫一句到了能做什麼，其他級只寫名稱和門檻，頭像角落一個小鎖。
- Ahead 技能卡（https://mobbin.com/screens/ec7ff4d8-ecff-4305-b6d2-3fbc5d082ef9?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：三張卡各一條五節點軌道；0 XP 那張在卡內軌道下寫「Do activities to collect XP!」。可借給功法卡零筆時的卡內提示。
- Klarna 影子圖（https://mobbin.com/screens/1b5919b4-9b02-43db-8e30-540ea5f01fce?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：淡灰長條往下漸淡，當「之後會長這樣」的影子，下面小卡「No transactions found」加一句說明和望遠鏡圖示。
- Visible 報告預覽（https://mobbin.com/screens/ce214cc3-6a6b-4850-8085-6da95ff9f293?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：先放報告縮圖，再寫「Complete 30 days of tracking to create your health report.」，讓人先看到會拿到什麼。
- Fitbit 首次設定（流程，https://mobbin.com/flows/83080a39-a578-4767-b12e-f799ef73ce72?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：「Add Fitbit profile info」一頁三列 Weight／Height／Sex，各寫「Select」；Sex 下方一行說明為什麼要問；圖上「Save & continue」是灰色。
- Yazio 問性別（https://mobbin.com/screens/b73b6423-d2d3-4f42-b405-caed63635ec7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：兩顆大方卡 Female｜Male，標題下寫為什麼計算需要性別，底部一行「Which sex should I select?」說明連結。
- Ladder 問身高（https://mobbin.com/screens/f7d3d67a-0141-42fb-a4be-15cf0ae6e345?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：標題下一句寫用途，句尾「never shared, always private」。
- Fitbit 徽章（https://mobbin.com/screens/ba698d97-e42d-46b1-9e98-628021e131e4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：「Collection」分頁下每類一列（Daily steps、Lifetime distance、Daily climb），右上「See all」；每列先放已拿到的彩色徽章（寫「Earned 11 times」），旁邊是下一個的灰色線稿，名稱和門檻照寫（Sneakers，10000 steps in a day）。
- Runna 獎盃（https://mobbin.com/screens/93b58dd0-6e47-425c-b6e6-afda4c52ffe4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：已拿到的實色、頂上「New」標籤、下面寫日期；沒拿到的是同一圖案的淡色版，日期位置寫「-」。
- Cal AI 徽章（https://mobbin.com/screens/a67ac8fb-bd7b-49c5-ba86-29d70fc21024?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）：沒拿到的是灰色浮雕版，名稱加一行條件（First Drop，Lose 1 pound）；拿到的才上色。

---

## 這個範圍裡成熟 app 的共同做法

目前那一階放最大、放最上面，旁邊一句話寫「還差多少到哪一階」，單位用使用者本來就懂的（英里、次數、天），這句通常比進度條先被讀到（Nike Run Club、Tripadvisor、Grab Driver）。

整條階梯用一張清單一次列完，每階一個顏色或徽章，已到的全彩、還沒到的變淡，很少用鎖頭；門檻直接寫在每一階旁邊或印在進度條刻度上（Nike Run Club、Tripadvisor、Life Reset）。

收藏格很少把沒拿到的東西全排出來：只挑「快拿到的」幾個加進度，或每一類只放一個代表圖加一句怎麼拿，其他收進「全部」（Apple Fitness、Tonal、Fitbit）。

還沒拿到的項目畫成同形狀的淡色線稿或淡色版本，名稱和門檻照常顯示，人知道它長什麼樣、要做到什麼（Apple Fitness、Runna、Cal AI）。

空狀態留在原位：標題和圖表軸留著，寫出「之後這裡會出現什麼」和「還要幾筆」，卡片裡放一顆直接去做的按鈕（stoic.、Monarch、Klarna、Visible）。

首次設定把要問的壓在一兩個畫面，每題上面一句「為什麼要問」，選完才能按下一步（Gentler Streak、Fitbit、Yazio、Ladder）。

## 看到但不適合我們的做法

用排名分階的聯賽（Duolingo、Life Reset 的 Top 5% 到 Top 80%）以及倒數與施壓文案：Duolingo 的「1 DAY」和「The top 8 move up to the next league. Will you make it?」（https://mobbin.com/screens/5966689f-bae2-476e-8afd-57402080775b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）、Life Reset 的「Season 7 ends in 24 days」（https://mobbin.com/screens/ba9bcc35-dc05-4f69-b3d6-f82e3149aa59?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp），屬於排行榜和倒數，我們不做。

會員制度的期限與續等：Shopee「before 31.12.2025」（https://mobbin.com/screens/d9be55ce-b373-4bea-8c07-9b96f34de029?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）、American Airlines「by Feb 28, 2027」（https://mobbin.com/screens/2b1345e3-e957-41bc-94e8-0032c1276a39?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）、Shell「by 06/30/2026」（https://mobbin.com/screens/d4c103d6-157f-4766-b9bd-f5663478e5fe?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）、ASOS「Your tier renews」（https://mobbin.com/screens/68243c94-5817-48ab-8318-cdd441c145f7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）都暗示沒做到會降級；我們境界升上去不降，畫面上不能出現期限。

整頁鎖頭或模糊格：WHOOP Levels 十二格鎖頭（https://mobbin.com/screens/6fe807ad-d87b-44ee-a924-3414682bd15a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）、Withings 步數徽章「Unlocked 1/11」十格模糊（流程 https://mobbin.com/flows/c94a12da-19e7-4abb-bd82-fb56c5ecd14b?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp），就是我們功法段「一堆未入門空卡」放大後的樣子。

階級綁好處與付費升級：Crypto.com 在下一階卡片上放「Upgrade Benefits」按鈕（https://mobbin.com/screens/07440204-140d-43b0-822b-1dfb63ebf89b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp），Grab、Airtasker 列各級好處；我們的境界不附帶好處，加了反而有付費誘導的味道。

Tonal 成就格、Fitbit 徽章列（右側被切，看起來可橫向捲動，靜態圖推測）這類頁內橫向捲動，跟我們左右滑換頁會搶手勢；Apple Fitness、Tonal 成就頁的黑底大圓圈也不合米色底白卡。

Linktree 的「Show sample data」（https://mobbin.com/screens/b3e98a9b-dcb3-4543-b17a-adfb13d94118?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp）放在境界這種「我現在是誰」的數字上，容易被當成自己的結果；Monarch 空軸寫「$0.00」看起來像壞掉。

---

---

**Your Mobbin AI usage is high this month**

Usage is unlimited during beta. If your usage stays at this level, you may need to purchase more credits once limits take effect. [View usage and plan options](https://mobbin.com/settings/billing-and-usage?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
