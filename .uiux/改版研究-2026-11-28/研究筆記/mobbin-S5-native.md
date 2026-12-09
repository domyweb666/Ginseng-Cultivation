# Mobbin 參考 S5：iOS 原生骨架（導覽、頁標題、設定、sheet、分段）

2026-11-28｜Mobbin MCP，平台 iOS｜範圍：分頁列與頁標題、設定頁、表單 sheet、大標收合、統計頁分段控制

## 先講結論

- 三頁標題不一致：成熟 app 照頁面性質分兩種樣式。角色主頁不放標題（Gentler Streak），資料頁、清單頁、設定頁用左上大標，捲動後縮成一行小字（Apple Fitness、The Outsiders）。
  - 推薦 A：境界頁拿掉頂端那行置中小字，讓境界碑上的境界名（霞鶩文楷）當標題，分享鈕改成右上圓形浮鈕；分析、設定維持左上大標。理由：境界名已經寫在碑上，頂端再一行標題是重複，拿掉後角色卡往上移，一打開就是境界。
  - 備選 B：境界頁維持「置中小標＋右上分享」，當成 Apple Fitness 單筆詳細頁那種樣式（見第 1 筆的補充），分析、設定用大標。改動最少，但三頁並排滑動時，差異還是看得出來。
- 設定頁最後幾列被分頁列蓋住：Apple Fitness 摘要頁捲到底，最後兩顆按鈕完整停在浮動分頁列上方，代表捲動內容底部有留出分頁列的高度。我們要補的就是這段留白（SwiftUI 可用 `safeAreaInset(edge: .bottom)` 或 `contentMargins`，沒有實測）。
- 設定頁分組：選值的列右邊寫目前值（立繪造型就寫目前造型名），開關的影響寫在群組下方，清除資料單獨放最後一組、配一句後果，再往下是 logo 與版本號頁尾。
- 記一筆的 sheet：主按鈕放在欄位正下方、鍵盤上方（MacroFactor），日期預設今天、放在標題區可改。欄位少的設定類 sheet（改道號、改身高）可改用右上「完成」（Apple Maps）。
- 分析頁分段控制：管整頁就放大標正下方，只管一張圖就收進那張卡；選項照資料量定，每月量一次的體組成不放「週」。

## 搜尋紀錄

固定參數：platform `ios`、output_destination `design_tool`、output_tool `Claude Design`、task_intent 同一句英文。search_screens 都用 deep 模式。中途有幾次被 Mobbin 限流，重送後才拿到結果，下表只列有回應的呼叫。

| # | 工具 | query | 回傳 | 用到 |
|---|---|---|---|---|
| 1 | search_screens | settings screen with grouped sections, footnote text under groups, and a destructive action at the bottom | 12 | Jomo、Opal、Meetup |
| 2 | search_screens | app home screen with a tab bar of only three tabs | 12 | Pocket、Babbel（補充） |
| 3 | search_screens | form sheet for logging an entry with cancel button at top left, centered title and a large primary button at the bottom | 12 | Apple Maps、ChatGPT（補充） |
| 4 | search_screens | statistics screen with a segmented control to switch between week, month and year | 12 | Speechify、The Outsiders、Fitbit、Fi |
| 5 | search_screens | Apple Health weight chart detail screen with D W M 6M Y time range segmented control | 1 | Apple Health（補充） |
| 6 | search_screens | health tracking app sheet for adding a body weight entry with date and value fields | 12 | MacroFactor、Alma、Cal AI |
| 7 | search_flows | scrolling down a screen where the large page title collapses into a small title in the navigation bar | 4 | 沒用到（幾乎都是原型工具 Play 的設定畫面） |
| 8 | search_flows | Apple Fitness browsing the summary tab and scrolling through activity cards | 3 | Apple Fitness |
| 9 | search_screens | Flighty settings screen | 0 | 沒有結果 |
| 10 | search_screens | fitness app settings tab with grouped list, helper text under sections and app version footer | 12 | Gentler Streak、The Outsiders、Bevel、Peloton Strength+、pushr |
| 11 | search_flows | logging today's body weight from a bottom sheet in a nutrition tracking app | 3 | MacroFactor、BitePal |
| 12 | search_screens | Gentler Streak main screen with page title and tab bar | 10 | Gentler Streak |

八筆裡有三筆來自健身、健康以外的領域（Apple Maps、Jomo、Speechify）。同一個 app 最多兩筆（Gentler Streak 兩筆）。

---

## 1. Apple Fitness｜摘要頁捲動後的小標、推入頁的大標、浮動三格分頁列

- Mobbin：[See all category（流程）](https://mobbin.com/flows/bb8ae14b-a18f-4239-8ad0-e3031de8df24?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
- 類型：flow｜方向：iOS 原生、可讀性、細節體驗

看到的做法：流程第 1 張是摘要頁捲到底的樣子。頂端只剩置中一行粗體小字「Summary」，下面一行更小的灰字日期，Sessions、Awards、Trends 幾張卡從這兩行底下捲過去。頁面最後是兩顆滿版膠囊鈕「Edit Summary」「See All Categories」，整顆停在浮動分頁列上方，沒被蓋到。第 2 張是點「See All Categories」推進去的頁面：左上一顆圓形返回鈕，下一行是左對齊大標「All Categories」，接一張圓角清單卡（圖示、名稱、右箭頭，共 11 列）。兩張底部是同一條浮動膠囊分頁列，三格 Summary／Workout／Sharing，選中那格用一塊淺色膠囊底包住圖示和字。

對應我們：對到兩個現況問題。三頁標題不一致這件事，Apple 自己的三分頁 app 在總覽頁、清單頁都用左上大標，捲動後縮成置中小字，小字下面還能掛一行日期（分析頁可以用這個位置寫「最近一次量測」的日期）。設定頁最後幾列被蓋住這件事，它的捲動內容底部留了分頁列的高度，最後一顆按鈕完整露出。我們的分頁列同樣是浮動三格、選中淺色底，排法可以直接對照。

補充（同 app 另兩個流程）：
- 展開狀態在 [Reordering cards](https://mobbin.com/flows/e2b263dc-ca60-42eb-a2b3-911041b34731?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) 最後一張：左上大標「Summary」、下一行日期、右上圓形頭像。
- [Sessions](https://mobbin.com/flows/6d070b08-f372-474c-b15a-09bba198bf52?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) 流程裡，清單頁「Sessions」是大標，點進單筆運動的詳細頁（Wed, Oct 29）則是置中小標＋右上分享鈕，跟我們境界頁現在的樣子一樣。Apple 的分法看起來是「總覽、清單用大標，單一物件的詳細頁用置中小標」，這就是結論裡的備選 B。

不能照抄：分頁列和按鈕是 iOS 26 的液態玻璃材質加深色底，我們已定案用系統半透明材質、不用液態玻璃，只借排法和底部留白。大標縮成小標是捲動時的動畫，圖上只有縮前、縮後兩個狀態，過程屬靜態圖推測。我們三頁是左右滑的翻頁，系統大標收合要在每頁各自的導覽容器裡才會自動發生，翻頁容器裡還會不會收合，要先實機確認（沒有實測）。

圖上證據：第 1 張頂端「Summary」與「Wednesday, Sep 24」兩行置中小字，下方 Sessions、Awards、Trends 卡片，底部「Edit Summary」「See All Categories」兩顆膠囊鈕在分頁列上方；第 2 張左上圓形「<」、大字「All Categories」、Activity Rings 到 Mindfulness 的清單；分頁列三格，Summary 有淺色膠囊底。

## 2. Gentler Streak｜角色首頁不放頁標題，右上只留一顆圓鈕

- Mobbin：[Streak 分頁首頁](https://mobbin.com/screens/89addee0-a199-4220-bf7c-5fc6b916e1da?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
- 類型：screen｜方向：獨特性、視覺美感、iOS 原生

看到的做法：首頁（Streak 分頁）沒有導覽列標題。上半部是角色插圖（橘色愛心角色坐在雲上，旁邊一顆太陽），右上一顆白底圓形頭像鈕單獨浮在插圖上。插圖下面依序是：一行小字招呼「Hi Alex,」、一行粗黑大字寫今天的狀態「Day to Rest and Recover」、三行說明、灰綠紅三段狀態條（右端紅圈警告圖示）、小節「Today's Recommendations」配兩顆膠囊鈕（Rest、Active Recovery）、小節「Wellness」兩張卡。底部浮動膠囊分頁列三格 Streak／Activities／Insights，選中的 Streak 是淺色膠囊底、橘色圖示和字。

對應我們：對到「境界頁標題置中小字＋右上分享，跟另外兩頁不一樣」。這個 app 也是一頁角色主頁加兩頁資料，它的角色頁乾脆不放標題，讓角色和一行狀態大字擔任標題，右上只留一顆圓鈕；同 app 的 Activities 分頁則是左上大標（連結在文末「其他看過的」）。規則講得清楚，兩種樣式並存就不會被看成不一致。我們的境界碑上已經有境界名，可以拿掉頂端那行置中小字，分享鈕做成右上圓形浮鈕，位置跟分析、設定兩頁的右上分享對齊。

不能照抄：它用一整句英文建議當狀態標題，我們的境界名已經在境界碑上，不要再加標語，也不要學「Hi Alex,」這種招呼。狀態條上的紅色警告在提醒過度訓練，我們沒有這類警告，不要加。同一批截圖裡另一張首頁放了「Go Premium」付費卡，首頁推銷我們不做。分頁列材質接近液態玻璃，照已定案改用系統半透明材質。

圖上證據：頂端只有插圖與右上頭像圓鈕，沒有任何頁標題文字；「Hi Alex,」、「Day to Rest and Recover」、說明段、狀態條、Today's Recommendations 兩顆膠囊、Wellness 卡依序排列；分頁列 Streak 選中。

## 3. Gentler Streak｜設定頁：小節標、右側目前值、角色樣式放在外觀群組

- Mobbin：[Settings](https://mobbin.com/screens/9f6b266b-6638-49fd-a675-c1c9081cfbc6?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
- 類型：screen｜方向：iOS 原生、可讀性、細節體驗

看到的做法：設定用 sheet 開，左上圓形返回鈕、置中「Settings」。小節標是灰色全大寫小字：GENERAL（Units of Measure 右邊寫 Metric、Active Energy 寫 kcal & Emoji、Start Week On 寫 Sunday）、APPEARANCE（Character 寫 Thematic、Wellness、App Icon）、ACTIVITY PATH CALCULATION（Include Steps 開、Sync RPE with Health 關）。目前值用粗體寫在列的右邊，緊貼右箭頭。後面 Notifications、Match Photos With Workouts 各自一張單列卡，最後那張卡下方有一段灰色說明，講這個功能會把運動時拍的照片配到對應的紀錄。

對應我們：對到設定頁的分組和說明字。我們的「立繪造型」對應它的「Character：Thematic」，放在外觀類群組，右邊直接寫目前選的造型名，不用點進去就知道現在是哪個。「健康 app」「提醒」這類開關，學它把影響寫在卡片下方的灰色說明；身高、提醒日期這類「選一個值」的列，右邊寫值。

不能照抄：中文沒有大小寫，全大寫小節標的效果要靠字級和顏色做出來（小一號灰字）。它的值用粗黑字，跟列標題一樣搶眼，我們照 iOS 設定的習慣用次要灰字，比較合資訊密度低的方向。它的設定是 sheet，所以左上有返回鈕；我們的設定是左右滑的一整頁，不需要返回鈕。

圖上證據：GENERAL、APPEARANCE、ACTIVITY PATH CALCULATION 三個灰色大寫小節標；Metric、kcal & Emoji、Sunday、Thematic 粗體值在右；兩個開關一開一關；最下方灰色說明段被畫面底部切到。

## 4. The Outsiders｜統計分頁：左上大標、同一行的動作膠囊、標題正下方的分段

- Mobbin：[Workouts](https://mobbin.com/screens/5f945b6c-9fde-4063-82b6-cf96c8da36a4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
- 類型：screen｜方向：iOS 原生、易用性、可讀性

看到的做法：左上粗體大標「Workouts」，同一行右邊一顆膠囊裝兩個圖示鈕（＋、篩選），最右一顆圓形頭像。大標正下方一條滿版分段控制 Week／Month／Year，選中的 Year 是較亮的底。分段下面是年份切換「2025 ⌄」和一行「vs. 2024」，再下面是累積折線加每月長條。圖表下的小節「Summary」副標寫「JAN 1 – DEC 14」，接四張數字卡（Training Load 那張用亮藍底強調）。底部浮動膠囊分頁列三格 Today／Progress／Workouts，選中的 Workouts 是粉紅色半透明膠囊底。

對應我們：對到分析頁「左上大標＋右上分享」與分段控制放哪。它把整頁的動作收在大標同一行右側，分段控制緊貼大標下面；Summary 的日期範圍（1 月 1 日到 12 月 14 日）和選中的 Year 對得上，推測整頁都跟著分段切換（靜態圖推測）。位置規則是：管整頁的分段放大標正下方。三格浮動分頁列加選中膠囊底，跟我們現況幾乎同構，可以拿來比選中態的對比度。

不能照抄：深色底、霓虹藍和粉紅選中色，跟我們的米色、金棕不搭，配色不要跟。右上放了三樣東西（＋、篩選、頭像），我們分析頁只有一顆分享，不要為了對齊多塞按鈕。它的分段比我們自畫的 44 矮（從低解析度預覽估約 30pt，只供參考），我們已定案 44，不用改。同樣的結構在 Gentler Streak 的 Activities 分頁有淺色版本，捲動後大標縮成左上的小字（兩張靜態截圖對照，收合過程屬推測），連結在文末。

圖上證據：「Workouts」大標、＋與篩選膠囊、右上頭像；Week／Month／Year 分段，Year 選中；2025 vs. 2024 圖表；Summary「JAN 1 – DEC 14」與四張卡；分頁列 Today／Progress／Workouts，Workouts 粉色底。

## 5. MacroFactor｜記體重 sheet：日期當標題、體重與體脂並排、Save 緊貼欄位下方

- Mobbin：[體重與體脂輸入 sheet](https://mobbin.com/screens/feac92dc-4a49-43a4-97fa-60b5c685e096?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
- 類型：screen｜方向：易用性、細節體驗、iOS 原生

看到的做法：從底部拉起的 sheet，頂端有拖曳把手。頂列左邊 ✕；中間兩行，上面是可點的日期「6/30/2026 ▾」，下面小灰字「Scale Weight」；右邊垃圾桶圖示（新增時是灰色停用）。欄位兩格並排：左「Weight」輸入框（游標在裡面、黑框、框內右側單位 lbs），右「Body Fat」（灰底、單位 %）。兩格正下方是一條滿版黑底白字「Save」，按鈕下面直接接系統數字鍵盤。sheet 只拉到內容加鍵盤的高度，後面的 Dashboard 頁從上方露出、變暗。

同 app 的 [Adding weight（流程）](https://mobbin.com/flows/6b363846-db67-4a6d-b541-d19aab82d6bc?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) 看得到步驟：Dashboard 底部中間＋ → Shortcuts sheet（Search、Barcode、AI、Weight 四顆圓鈕）→ 這張體重 sheet → 一張月曆（Go Back／Go to Today）。月曆出現在體重 sheet 之後，推測是點日期標題叫出來的（從流程順序推測）。

對應我們：對到表單 sheet 的「底部大按鈕」和量體組成的輸入。體重、體脂率正好是我們量一次要填的兩個數字，它把兩格並排，主按鈕放在欄位和鍵盤之間，打完數字不用先收鍵盤就按得到。我們現在的大按鈕在 sheet 最底，鍵盤叫出來時要確認有沒有被擋住。日期預設今天、放在標題區，要補記才點開改，每月固定一天量的人多數時候不用碰日期。

不能照抄：新增時右上的垃圾桶是停用狀態，我們刪除已定案用按住跳選單，新增的 sheet 不放刪除鈕。它用日期當主標題，我們的 sheet 有動作名稱當標題（例如「量一次體組成」），日期改放在標題下的副標或第一列，不要把動作名稱拿掉。黑色按鈕換成金棕主色。sheet 高度跟著鍵盤是系統處理還是 app 自己算的，圖上看不出來（靜態圖推測）。

圖上證據：頂列 ✕、「6/30/2026 ▾」「Scale Weight」、灰色垃圾桶；Weight 框有游標與 lbs、Body Fat 框有 %；黑色「Save」在兩格下方、數字鍵盤上方；背景露出變暗的「TUESDAY, JUNE 30」「DASHBOARD」。

## 6. Apple Maps｜建立型 sheet 的頂列：左取消、置中標題、右確認

- Mobbin：[New Guide](https://mobbin.com/screens/67dbcf59-e53f-4283-8482-51e0c46fb722?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
- 類型：screen｜方向：iOS 原生、細節體驗

看到的做法：大尺寸 sheet，四邊內縮、圓角，上緣露出後面的地圖。頂列左邊白色圓形 ✕、中間粗體「New Guide」、右邊藍色實心圓形 ✓。內容只有一列：左邊照片縮圖（上面疊相機圖示），右邊粗體「Menlo Park」，下面灰字「Tap to edit title」。畫面上沒有底部按鈕，確認只在右上。

對應我們：對到 sheet 頂列怎麼排。這是 Apple 自己在新版 iOS 的建立型 sheet：取消在左、確認在右、標題置中。我們現在是「左上取消＋底部大按鈕」。可以把 sheet 分兩種：欄位少、一屏放得下的設定類 sheet（改道號、改身高）用右上「完成」就夠；「記一筆修煉」「量一次體組成」這種主動作保留大按鈕，位置照 MacroFactor 放在欄位下方。欄位旁直接寫操作提示（Tap to edit title）的做法，也合我們懶人化的方向。

不能照抄：圓形 ✕、✓ 看起來是 iOS 26 液態玻璃按鈕，我們不用液態玻璃，改用一般文字鈕「取消／完成」，我們要求名詞一般人一看就懂，文字比圖示少一步猜。藍色是系統強調色，換成金棕。同一張 sheet 不要同時放右上確認和底部大按鈕兩個入口。

圖上證據：左上 ✕ 圓鈕、置中「New Guide」、右上藍色 ✓ 圓鈕；內容一列照片縮圖、「Menlo Park」、「Tap to edit title」；sheet 上緣露出地圖。

## 7. Jomo｜設定頁底部：刪資料單獨一組、按鈕下寫後果、版本號頁尾

- Mobbin：[Settings 底部](https://mobbin.com/screens/5939e6bb-b9cc-4191-9ea0-7121e0ca2aab?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
- 類型：screen｜方向：細節體驗、可讀性

看到的做法：設定用 sheet 開（頂端把手、置中「Settings」）。倒數第二組「Other」四列：Restore purchases、What's new?、Terms of use、Privacy policy，每列左圖示、右箭頭。下面一個灰色大字小節標「Danger Zone」，底下兩顆並排的淺橘底膠囊鈕「Log out」「Delete account」（橘紅字），按鈕下方一段灰色小字說明在某個模式下 app 會擋住登出和刪資料，句尾接「Learn more ↗」。頁尾置中三行：「Made with 💙 by Jomo」、一串 User ID、「App Version: 2.0.2 (2)」。

對應我們：對到設定頁「危險操作的位置」與「頁尾」。會刪資料的動作獨立成最後一組，跟一般設定隔開，按鈕下面直接寫後果，最後才是頁尾。我們的「資料」群組如果有清除全部紀錄，可以照這個順序：匯出等一般操作留在原群組，清除單獨放到最底一組，配一句「刪掉就找不回來」，再往下是頁尾 logo 加版本號（回報問題時用得到）。

不能照抄：兩顆會刪東西的按鈕並排，按錯的代價高；我們只有一個清除動作，用整列紅字就好，按下去再跳系統確認框。「Danger Zone」是工程師用語，不要直譯成「危險區域」，用一般人看得懂的「刪除資料」。頁尾的 User ID 我們沒有帳號，不需要。頁尾下面要留分頁列的高度，不然又被蓋住（見第 1 筆）。

圖上證據：「Other」四列；「Danger Zone」標題；淺橘底「Log out」「Delete account」兩顆並排；按鈕下灰色說明段與「Learn more ↗」；頁尾 Made with、User ID、App Version 三行。

## 8. Speechify｜統計頁：分段控制放在它所控制的那張卡裡

- Mobbin：[Statistics](https://mobbin.com/screens/5bca0432-82c0-4923-ad02-75c6e7eba2e1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
- 類型：screen｜方向：可讀性、易用性

看到的做法：導覽列左返回、置中「Statistics」。第一張白卡左上是卡片標題「Words Listened」，正下方一條灰色軌道的分段控制 Week／Month／6 Months／Year（Week 選中，白色凸起塊）。分段下面兩個大數字並排：「9.938 Daily Average」「69.569 Total」，再下面是橘色長條圖（右側刻度）。卡片外另一區有兩個總計：「4h 36m Total Listened」「69.569 Total Words」，各配小圖示。底部五格分頁列，中間是藍色圓形＋鈕。

對應我們：對到分析頁分段控制的用法。分段放在卡片標題正下方，看的人會把它當成這張卡的開關，管的範圍很清楚。我們分析頁如果只有一張圖需要切範圍（例如體重、體脂走勢），把分段收進那張卡，頁面頂端就少一條控制，比較合資訊密度低。卡外的總計會不會跟著切，圖上看不出來（兩個 69.569 一樣，屬靜態圖推測）。

不能照抄：它用小數點當千分位（9.938），中文介面用逗號。選項 Week／Month／6 Months／Year 長短不一，我們的選項要短、字數一樣。我們的體組成一個月量一次，週、月範圍幾乎只有一個點，選項要依資料量重定（例如「半年／一年／全部」），不照它的四個。五格分頁列和中間＋鈕跟我們的三格不同。

圖上證據：「Words Listened」標題下 Week／Month／6 Months／Year 分段，Week 選中；Daily Average、Total 兩個大數字；長條圖；卡外 Total Listened、Total Words；底部五格分頁列中間藍色＋。

---

## 其他看過的（沒列進八筆，連結照工具結果原樣）

- Gentler Streak [Activities 分頁](https://mobbin.com/screens/14694404-10b6-403b-a01e-6b0afbbd4346?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：第 4 筆的淺色版本，大標「Activities」、＋與篩選膠囊、頭像、Week／Month／Year／All Time 分段。[捲動後](https://mobbin.com/screens/274195a9-507e-4c9e-9a58-9dc235407ada?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)大標縮成左上一行小字，右側按鈕留著（兩張靜態圖對照）。
- The Outsiders [設定](https://mobbin.com/screens/081a7638-61bd-49f8-8be7-d67265210986?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：最後一列「App Settings ↗」跳到 iOS 系統設定，下面說明到那裡可以改通知樣式和照片權限。我們「提醒」「健康 app」被使用者關掉權限時，可以用同樣的列加一句說明。
- Opal [帳號頁](https://mobbin.com/screens/d5e4b0a7-4221-461a-b7b1-3f1ead469c61?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：浮動三格分頁列（Home／My Apps／Timer），清單捲到底，最後的「Delete My Account」完整停在分頁列上方。深色。
- Meetup [設定](https://mobbin.com/screens/1e116a49-ec53-4e44-84fa-f5b2133e9eab?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：登出單獨一張卡、紅字；刪帳號和資料請求放另一張卡；頁尾一行版本、一行版權，置中灰字。
- Bevel [Strength Builder 設定](https://mobbin.com/screens/0bb4aceb-1471-470c-969c-c771d672b177?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：說明字寫在列裡，標題下一行灰字講這個開關做什麼，右邊才是值或開關。跟 Gentler Streak「說明寫在群組下方」是另一種放法。
- Peloton Strength+ [設定](https://mobbin.com/screens/429bdc6e-ce56-4a80-ad02-e924ac809749?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：Apple Health 列右邊寫「Disconnected」、Notifications 列右邊寫「Off」，狀態直接寫在列上。
- pushr [設定](https://mobbin.com/screens/4f74fc4c-589c-40ab-8c39-d93935c8d313?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：健康同步用一句話寫目前狀態，下面一列「open health ↗」。標題用小寫大字「settings」。
- Pocket [Home](https://mobbin.com/screens/85afd882-bce1-4a6c-ba2e-afc3ca4d255f?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：三格分頁 Home／Saves／Settings，設定本身就是一個分頁，首頁左上大標「Home」。
- BitePal [Logging weight（流程）](https://mobbin.com/flows/a077a084-03a9-4367-93ee-ea0fc0b0c2f2?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：體重卡右側＋ → 滾輪 sheet「Log weight」→ 回到首頁卡片數字更新。浮動膠囊分頁列三格只放圖示，標題「Today ▾」用粗圓體品牌字。
- MacroFactor [Adding a weight data（流程）](https://mobbin.com/flows/994b8af2-4628-439f-aed2-8f7035467bbe?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：體重走勢頁的範圍選擇（1 W、1 M、3 M、6 M、1 Y、All）放在圖表下方，3 M、6 M、1 Y 在低解析度預覽裡看起來比較淡，像是資料不夠的範圍先停用（看不清楚，待確認）。同流程有一張「Dismiss Tutorial／Next」的教學卡，我們不做教學。新版 Dashboard 的頁標題用寬體品牌字「DASHBOARD」，上面一行小字日期。
- Alma [Add weight entry](https://mobbin.com/screens/69dc77f5-5494-410a-be7e-7325839d24f8?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：米色底，大數字下一行灰字寫目前體重，深綠「Submit」在數字鍵盤正上方。Cal AI [Weight](https://mobbin.com/screens/ae721844-8b39-4121-8308-9a12db28b326?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：大數字下寫「Last Entry」，日期一列預設「Today」。對應我們表單的「上次」。
- Apple Health [Sleep 詳細頁](https://mobbin.com/screens/53b0d640-629a-4067-94b2-9c9b7747f687?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：分段 D／W／M／6M 緊貼導覽列下方、滿版。分頁列是 iOS 26 的兩格膠囊加一顆獨立搜尋圓鈕。
- Fitbit [In range stats](https://mobbin.com/screens/58477fa9-cea5-4207-a7dd-e044cca7fed9?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：分段正下方一句話說明這些數字怎麼算。Fi [Rest](https://mobbin.com/screens/461b9b43-bede-41bb-bdc5-8b8d5adf4fe6?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：底線分段、月份左右切換、最下面一句白話比較近 28 天和前 28 天。
- timespent [Reading](https://mobbin.com/screens/0c62e0d0-ac45-4418-af1d-717f857bc48e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)：浮動分頁列選中那格展開成黑色膠囊、帶文字，沒選中的只剩圖示。

## 這個範圍裡成熟 app 的共同做法

- 浮動三格分頁列（Apple Fitness、Gentler Streak、The Outsiders、Opal）都用一塊膠囊底標出選中那格，圖示和字一起包進去，沒有另外加底線或色條。
- 頁標題照頁面性質分：總覽頁、清單頁、設定頁用左上大標，捲動後縮成一行小字（Apple Fitness 縮到置中，Gentler Streak 縮在左上）；角色主頁可以完全不放標題（Gentler Streak）；單筆詳細頁用置中小標加右上分享（Apple Fitness 的單筆運動頁）。
- 設定頁的小節標用小號灰字，選值的列把目前值寫在右邊，開關的影響寫在群組下方或列裡的灰字；會刪資料的動作放在最後一組，再往下才是 logo 與版本號頁尾（Gentler Streak、Jomo、Meetup、Quizlet、Believe）。
- 記數字的 sheet 左上是取消或 ✕，主按鈕在右上，或緊貼欄位下方、鍵盤上方（MacroFactor、Alma、Apple Maps、ChatGPT）；多數只拉到內容需要的高度、背景頁面露出變暗（MacroFactor、Flo、Ladder、Cal AI），欄位附近寫上一筆的數字（Alma、Cal AI）。
- 統計頁的分段控制放在它管的範圍上方：管整頁就緊貼大標或導覽列下方（Gentler Streak、The Outsiders、Apple Health），只管一張圖就收進那張卡（Speechify、MacroFactor 的 Consumed／Remaining）。
- 捲動內容的最後一個元件會完整停在浮動分頁列上方（Apple Fitness 的 See All Categories、Opal 的 Delete My Account）。

## 看到但不適合我們的做法

- iOS 26 液態玻璃分頁列和圓形玻璃按鈕（Apple Fitness、Apple Health、Apple Maps、CLEAR）：已定案不用，只借排法和留白。
- 分頁列中間塞一顆大＋鈕或做成五格（Speechify、MacroFactor、Superlist、Navan）：跟「三格分頁＋境界頁浮動『＋ 記一筆修煉』膠囊」的定案衝突。
- 首頁或設定頁頂端的付費推銷（Gentler Streak 的 Go Premium 卡、Ladder 設定頁的 Upgrade Now 橫幅）：我們首頁不推銷、不放廣告。
- 用滾輪或尺規滑桿輸入體重（Flo、BitePal、Ladder、Cal AI）：要轉很多格才到小數點一位，體重、體脂兩個數一起填時，MacroFactor、Alma 那種直接叫數字鍵盤的做法比較合三十秒記一筆。
- 登出旁提醒「會失去連續天數、社群功能」（Opal）、英文「Danger Zone」配兩顆並排的刪除鈕（Jomo）：我們沒有帳號和連續天數，也不用失去東西來留人。
- 週／月／6 個月／年固定四段（Speechify、Me+、Pillow）：每月量一次的體組成，短範圍只會有一兩個點。

---

Mobbin 回傳的使用量提示（原文照錄）：

---

**Your Mobbin AI usage is high this month**

Usage is unlimited during beta. If your usage stays at this level, you may need to purchase more credits once limits take effect. [View usage and plan options](https://mobbin.com/settings/billing-and-usage?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
