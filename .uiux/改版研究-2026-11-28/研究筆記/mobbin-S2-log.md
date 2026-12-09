# 記錄動作（S2）Mobbin 參考筆記

- 日期：2026-11-28
- 範圍：記一筆修煉表單、境界頁「＋ 記一筆修煉」入口、記完的回饋
- 搜尋：13 次（search_screens 11 次、search_flows 2 次）。每次都用 platform ios、output_destination design_tool、output_tool Claude Design、同一句 task_intent；screens 用 deep、limit 10～12，flows 用 limit 4。
- 主要參考 8 個，其中 4 個不是健身 app（Me+ 自我照顧、GoPay 支付、Todoist 待辦、Craft 筆記）。
- 動畫、震動、轉場、按住連發的手感，靜態圖都看不到；文中寫「靜態圖推測」的地方都是猜的。

## 先講結論

1. 重量輸入保留現在的「大數字＋左右圓形 −／＋」，再讓大數字可以點來直接打字（參考 1 Future Pro）。第一次記某門功法直接打 100，不用從 20 按 32 下，−／＋留著做 2.5 公斤微調。
2. 大數字和鍵盤之間放一排最多三顆快捷鈕，數字從使用者自己的紀錄算：上次、上次＋2.5、最重。沒紀錄的功法給 20、40、60 這種整數起點（參考 3 Me+）。
3. 鍵盤打開時，「記下」貼在鍵盤正上方（參考 6 MacroFactor），不要留在面板最底被鍵盤蓋住。按鈕字可以直接寫要存的數字，例如「記下 100 公斤 × 5 下」（Noom 的「Update 65.2 kg」就是這樣寫）。
4. 日期列縮成標題下面一行「今天 ⌄」（參考 5 GoPay、參考 6 MacroFactor），表單少一整列。
5. 打開表單時停在上次記的那一段、那一門，2×2 格子多一行小字「上次 100 公斤」（參考 4 Hevy 把常用動作排最前面）。哪一格被選中要看得出來、可以改，按「記下」前什麼都不存。
6. 記完面板收起，在膠囊那一排出一張小卡「記下了・坐馬樁 100 公斤 × 5 下」配「復原」（參考 7 Todoist）。彩帶、頂端恭喜膠囊只留給升境界、功法升級。
7. 入口維持現在置中、有字的膠囊。搜「浮動新增鈕」回來的 12 張圖，新增鈕只有 CapCut 帶字，其他都只有＋或單一圖示，我們的使用者不一定猜得到＋是記什麼。如果覺得膠囊加分頁列兩層太擠，可以實機測參考 8 Craft 那種把＋併到分頁列旁邊。

## 搜尋紀錄

| # | 工具 | query | 回傳裡用得上的 |
|---|---|---|---|
| 1 | screens | workout logging screen entering weight and reps for a set | Future Pro（Adjust Reps）、Bevel 鍵盤、Hevy Log Workout、Centr Logbook、WHOOP、Tonal |
| 2 | screens | exercise picker list with recent exercises, muscle group filter and search | Hevy Add Exercise、Gymshark（Recent 分頁）、Google Health（Suggested）、Lifesum |
| 3 | screens | floating add button placed just above the tab bar | Craft、Wispr Flow、CapCut、Medium、Google Drive（上傳完成提示） |
| 4 | screens | health app add data entry sheet with a large numeric value, date and time row, and add button | MacroFactor、Future Pro（WEIGHT ENTRY）、Me+、BitePal、Garmin、The Outsiders、Noom |
| 5 | flows | logging a strength exercise set with weight and reps in a workout tracker | Centr「Adding a log」、Gymshark「Adding an exercise (weight + reps)」、Peloton「Adding reps」、Ladder「Logging an exercise」 |
| 6 | screens | confirmation toast with undo button after saving a new entry | Todoist、CHOPT、eBay、Quo、Google Photos、CVS Health |
| 7 | screens | expense tracker add transaction sheet with big amount, category grid and save button | GoPay、Buddy、KOHO、YNAB、Vipps |
| 8 | screens | weight input with horizontal scrolling ruler picker | Noom、Cal AI、MacroFactor、Ladder、Me+ |
| 9 | screens | new personal record badge shown right after logging a set in a strength training app | Strava、Hevy 月報、Garmin、Cal AI |
| 10 | screens | to-do app quick add task sheet docked above the keyboard with submit button | Todoist、Evernote（Due today／Due tomorrow 膠囊）、Tiimo |
| 11 | screens | Fitbod exercise screen editing set weight and reps | Fitbod（預填、LOG SET、說明卡） |
| 12 | flows | logging body weight and body fat from the dashboard | MacroFactor「Adding weight」「Adding metrics」、Hevy「Logging measurements」 |
| 13 | screens | Apple Health add data screen for a single measurement | Apple Health Steps、Blood Pressure |

## 主要參考

### 1. Future Pro：體重輸入卡，大數字兩側圓形 −／＋，點數字就出鍵盤

- 連結：https://mobbin.com/screens/46c1d1fc-9404-4e6a-9ea4-71d1fc03a42f?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單一畫面｜方向：易用性、細節體驗、iOS 原生｜領域：健身（線上教練）
- 看到的做法：白卡浮在畫面上半部，頂端小字大寫「WEIGHT ENTRY」、右上 X，下一行灰字「Add your latest measurement.」。中間一列左邊藍色圓形 −，中間大字「156」帶輸入游標和小字單位「lb」，右邊藍色圓形＋。下面一條滿版黑色「SAVE」。卡片下方同時開著系統數字鍵盤（左下有小數點），鍵盤上方右側一顆「Done」。−／＋和打字並存，大跳用鍵盤，小調用圓鈕。同一個 app 調次數也是這套（Adjust Reps：https://mobbin.com/screens/87674950-48c0-471d-ae93-7eba02d4da06?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp ，「20 reps」兩側 −／＋，下面黑色「Update」）。
- 對應我們：第一次記某門功法要從 20 公斤一路加。現在只能按 −／＋（一下 2.5 公斤），到 100 公斤要按 32 下或等按住連發。照這張，大數字本身可以點，點了出數字鍵盤直接打 100，−／＋留著做 2.5 公斤微調。我們的大數字加兩顆圓鈕幾乎不用改，只多一個「點數字可以打字」的狀態。
- 不能照抄：這張是置中卡片，鍵盤一出來會蓋住我們的次數、組數步進器和底部「記下」。要嘛只在點數字時出鍵盤、按完成就收，要嘛把「記下」搬到鍵盤上緣（參考 6）。要用 decimalPad 才打得出 2.5。藍色換金棕，英文大寫換中文。−／＋要給 VoiceOver 念「減 2.5 公斤」「加 2.5 公斤」。按住連發是我們自己的功能，圖上看不出 Future Pro 有沒有。
- 圖上實際看到：灰色遮罩下是「Weight」頁（左上返回、右上＋）；白卡上「WEIGHT ENTRY」、「Add your latest measurement.」、藍色 − 圓鈕、「156」加游標和「lb」、藍色＋圓鈕、黑色「SAVE」；卡片下露出「Target Weight 161 lb」列與「Date／Weight」表頭；最下面系統數字鍵盤，左下「.」，鍵盤上方右側「Done」。

### 2. Fitbod：次數與重量預先填好，一顆「LOG SET」記下這組

- 連結：https://mobbin.com/screens/95917d9d-901a-474c-b86c-ef7994cb5181?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單一畫面｜方向：易用性、細節體驗｜領域：重訓
- 看到的做法：每組一列，左邊六角形組號（第 1 組白色，第 2、3 組灰色），中間超大斜體「10 REPS / 65 POUNDS」，數字打開時就填好了。組列下方紅字「⊕ Add Set」。底部置中紅色膠囊「LOG SET」，右邊一顆灰色圓形次要鈕。最底一行小字「The reps & weight for this exercise are typical for your health profile and…」交代預填的數字從哪來。改重量時（https://mobbin.com/screens/60ae48f6-35ce-41b4-9cd2-44bb67653a20?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp ）「LOG SET」浮在數字鍵盤正上方。
- 對應我們：練完三十秒記一筆，以及第一次要從 20 公斤加。表單打開時數字已經在，多數時候確認一下就按。我們可以把這門功法上次的重量、次數、組數整組帶進來當起點；沒紀錄的功法給一個起點（例如空槓 20 公斤），旁邊一行小字講數字從哪來。現在的「上次：今天・100 公斤 × 5 下 × 3 組」就是這個位置。
- 不能照抄：Fitbod 的預填是演算法依體能檔案推的，那行小字是在說這組數字合乎使用者的體能（typical for your health profile）。我們不做課表與動作教學，起點只能寫「上次記的」或「空槓」，不能寫成建議重量；而且只是起點，按「記下」才存，不會自動存。暗色影片頭圖、超大斜體英文、六角形組號跟米色卡片和楷體不搭。它解釋預填的說明卡（Reps and Weight，有 Learn More／Got it：https://mobbin.com/screens/385f0888-5f84-48bb-9e98-83c730d5dc7b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp ）屬於教學彈窗，不做。
- 圖上實際看到：上半是有人坐在腹部機器上的影片截圖，左上紅字「Video」（前面一個播放三角），白色粗斜體「Ab Crunch Machine」；中間「3 SETS」、右邊碼錶圖示加「OFF」；三列「10 REPS / 65 POUNDS」，第一列白、後兩列灰，各有六角形 1、2、3；紅色「Add Set」；底部紅色膠囊「LOG SET」與右邊灰色圓鈕；最下方小字「The reps & weight for this exercise are typical for your health profile and…」。

### 3. Me+：加喝水面板，大數字下方一排常用份量快捷鈕，再接數字鍵與 ✓

- 連結：https://mobbin.com/screens/93696285-63a9-4685-a678-487dd66b2b70?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單一畫面｜方向：易用性、細節體驗、視覺美感｜領域：自我照顧（喝水紀錄），不同領域
- 看到的做法：白色卡片頂端左「Cancel」、中「Add Water」；下面粗體大字「500 ml」；接著一整塊淺藍底，先一排五顆白色圓形快捷鈕（杯子、玻璃杯、馬克杯、兩種瓶子圖示，下標 150ml／300ml／500ml／800ml／1L），再下面是自畫的大圓角數字鍵，7-8-9 在最上面，左下刪除鍵，右下黑底白勾當送出。快捷鈕、鍵盤、送出全在同一塊淺藍區。
- 對應我們：常用重量快捷，以及第一次要從 20 公斤一路加。在大數字和鍵盤之間放一排快捷鈕，按一下就把數字換掉。套到我們，快捷鈕的數字從使用者自己的紀錄算（上次 100、上次＋2.5、最重 105），沒紀錄的功法給 20、40、60 這種整數起點。送出鍵跟輸入在同一區，也對應「記下」放哪的問題。
- 不能照抄：喝水是固定份量才適合寫死的快捷鈕，重量因人而異，數字一定要從紀錄算。快捷鈕最多三顆，五顆會讓表單變擠（多米要資訊密度低）。它的鍵盤 7-8-9 在上，跟 iOS 系統數字鍵盤（1-2-3 在上）相反，如果用系統鍵盤就別再自己畫一套反過來的。圖上五顆鈕看不出哪顆是選中，選中狀態要另外做（例如填金棕）。
- 圖上實際看到：底層是藍天白雲的「Today」頁（左上 X）；白卡上「Cancel」「Add Water」、粗體「500 ml」；淺藍區五顆圓形圖示鈕與「150ml」「300ml」「500ml」「800ml」「1L」；下面 7 8 9／4 5 6／1 2 3／⌫ 0 ✓ 鍵盤，✓ 是黑底白勾。

### 4. Hevy：加動作頁先列「Popular Exercises」，每列動作名＋肌群兩行

- 連結：https://mobbin.com/screens/bf8fb5d8-dc37-448c-baa8-a57ac13f00d2?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單一畫面｜方向：易用性、可讀性、iOS 原生｜領域：重訓
- 看到的做法：導覽列左「Cancel」、右「Create」（藍字），中間「Add Exercise」。搜尋框下兩顆篩選鈕「Barbell」（藍底，已選）與「All Muscles」（灰底），再一顆灰色清除鈕。先一段灰字小標「Popular Exercises」列出四個最常見的槓鈴動作，每列左邊人形插圖（練到的部位塗橘紅），主標「Bench Press (Barbell)」、副標「Chest」，右邊一顆圓形折線圖示。常用的列完才是「All Exercises」完整清單。
- 對應我們：動作挑選的「最近常用」。我們只有 12 門功法、每段 2×2，不需要搜尋，可以學它「常用的排最前面」和「主標＋副標兩行」：表單打開時直接停在上次記的那一段、那一門；每格維持「功法名＋動作名」，再加一行小字「上次 100 公斤」，選之前就看得到上次的數字，選了數字就跟著帶入。
- 不能照抄：Hevy 有上百個動作，搜尋、器材篩選、肌群篩選對它是必要的，我們搬過來只會變擠。藍色膠囊篩選鈕跟我們自己畫、高 44 的分段控制衝突。右邊折線圖示推測是看歷史，分析頁已經有，不必放進挑選。預設停在上次那門只是方便，哪一格被選中要看得出來、可以改，按「記下」前什麼都不存。這個預設不碰錢、不碰同意，使用者看得到也改得掉。
- 圖上實際看到：「Cancel」「Add Exercise」「Create」；「Search exercise」搜尋框；藍底「Barbell」、灰底「All Muscles」、灰色 ⊗；灰字「Popular Exercises」下四列 Bench Press (Barbell)／Chest、Bent Over Row (Barbell)／Upper Back、Deadlift (Barbell)／Glutes、Squat (Barbell)／Quadriceps，每列右邊圓形折線圖示；再往下灰字「All Exercises」和「21s Bicep Curl／Biceps」等。

### 5. GoPay：手動記支出，日期縮在標題下一行、金額最大、四顆分類圓鈕、數字鍵、底部送出

- 連結：https://mobbin.com/screens/115a5791-ab25-44ff-8cc1-78289f83acf5?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單一畫面｜方向：易用性、可讀性、細節體驗｜領域：支付記帳，不同領域
- 看到的做法：左上 X，標題「Add expense manually」，標題正下方一行小字「Thu, 13 Mar 2025 ⌄」（前面有月曆圖示）就是日期選擇，不另外占一列。第一張白卡裡灰底大字「Rp350.000」，下面一條選填「Add more details if you'd like」。第二張白卡一排四顆圓形分類（Food & drink、Shopping、Transport、More）。再下面自畫數字鍵（右欄 ÷ × − ＋、左下「000」）。最底滿版綠色「Add expense」，按鈕寫的是動作本身。由上而下是多少、哪一類、打數字、送出，一屏放完。
- 對應我們：整張表單的排列和日期列。我們的結構幾乎一樣：腿推拉分段＋2×2 功法（哪一類）、重量（多少）、日期、記下。GoPay 把日期縮成標題下的一行、預設今天，省下一整列；分類和數字在同一屏，送出鈕在最底。我們的日期列可以照這樣縮成標題下「今天 ⌄」，表單變矮。
- 不能照抄：四則運算鍵、「000」鍵是給金額的，記重量用不到。分類那排有「More」，我們每段固定四門，不要「更多」。圖上看不出哪個分類被選中，我們填金棕的選中狀態要留著。綠色換金棕。標題下的日期字小，放大字級時要確認還點得到，VoiceOver 要念得出「日期，今天，可更改」。
- 圖上實際看到：X、「Add expense manually」、下面月曆圖示加「Thu, 13 Mar 2025」與向下箭頭；灰框「Rp350.000」；「Add more details if you'd like」；四顆圓形圖示與「Food & drink」「Shopping」「Transport」「More」；1 2 3 ÷／4 5 6 ×／7 8 9 −／0 000 ⌫ ＋ 鍵盤；底部綠色「Add expense」。

### 6. MacroFactor：記體重與體脂的面板，日期放標題、兩格並排、Save 夾在欄位和鍵盤中間

- 連結：https://mobbin.com/screens/477f4b43-f19a-419e-899c-1852f846caaf?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單一畫面｜方向：易用性、iOS 原生、細節體驗｜領域：飲食與體重
- 看到的做法：從底部升起的面板，頂端有拖拉把手，目測約占螢幕三分之二（含鍵盤），上方露出後面的儀表板。標題列左 X、中間大字日期「6/23/2026 ⌄」配小字「Scale Weight」、右邊灰色垃圾桶。「Weight 170 lbs」「Body Fat 22 %」兩格左右並排，正在輸入的那格黑框、數字反白。欄位正下方一條滿版黑色「Save」，再下面是系統數字鍵盤，Save 一直在鍵盤上緣、不會被蓋。
- 對應我們：記錄面板的高度與送出按鈕位置。我們的「記下」在面板最底，一加打字（參考 1）就會被鍵盤蓋住；MacroFactor 把送出鈕夾在欄位和鍵盤之間，打完直接按。面板沒蓋滿整個螢幕，後面的境界頁還露一截，使用者知道自己在哪。日期併進標題也省一列。
- 不能照抄：這張記的是體重、體脂，屬於「量一次體組成」那邊，這裡只借面板結構。右上垃圾桶不要學，刪除一筆已定案用按住跳選單。6/23/2026 是美式寫法，我們寫「今天」「11 月 27 日」。我們表單內容比它多（分段、2×2、三個數字、上次、預覽），要先刪到放得進三分之二高，不然還是會變全螢幕。
- 圖上實際看到：後面灰掉的「TUESDAY, JUNE 30」「DASHBOARD」「Weekly Nutrition」；面板頂端把手；X、「6/23/2026」加下拉三角、小字「Scale Weight」、灰色垃圾桶；「Weight」欄「170 lbs」、「Body Fat」欄「22 %」黑框、22 反白；黑色「Save」；系統數字鍵盤（左下小數點）。這張是 MacroFactor「Adding weight」流程的第 5 步：https://mobbin.com/flows/6b363846-db67-4a6d-b541-d19aab82d6bc?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

### 7. Todoist：完成後左下「Undo／Completed」小卡和右下紅色＋同一排，頂端一顆恭喜膠囊

- 連結：https://mobbin.com/screens/09f39b7b-c17a-4f87-97e5-4a1af75c3938?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單一畫面｜方向：細節體驗、易用性、獨特性｜領域：待辦清單，不同領域
- 看到的做法：分頁列是浮動膠囊（Inbox、Today、Upcoming、Browse，Inbox 選中淺紅底）。分頁列正上方一排：左邊白色圓角卡片，紅色復原箭頭、紅字「Undo」、灰字「Completed」；右邊紅色圓形＋。小卡和＋並排，互不遮擋。螢幕頂端另一顆白色膠囊「Congrats Alex, 1st task completed!」（字前面一個拉炮圖示），四周有彩色碎片。彩帶會不會動、小卡幾秒後消失，都是靜態圖推測。
- 對應我們：記完的回饋（提示、復原）和主要動作入口。記下後面板收起，在「＋ 記一筆修煉」那一排出一張小卡「記下了・坐馬樁 100 公斤 × 5 下」配「復原」，記錯當場收回，不用去分析頁找那一筆按住刪除。小卡和浮動按鈕同一排、在分頁列上面，不擋分頁。頂端那顆膠囊可以留給「推山掌升到小成」這種少見時刻。
- 不能照抄：我們的膠囊在分頁列上方置中，Todoist 的＋在右邊所以小卡能放左邊。我們要嘛讓小卡暫時蓋住膠囊（剛記完幾秒內不會再按），要嘛放在膠囊上方，兩種都要實機看會不會擋到境界碑。彩帶只給升級，每記一筆都撒會變吵；震動照定案只在慶祝與記下一筆，按復原不另外震。小卡要讓 VoiceOver 念到，停留時間要夠長。不要出現連續天數之類的字。
- 圖上實際看到：頂部白色膠囊「Congrats Alex, 1st task completed!」與彩色碎片；大標「Inbox」、未完成任務「Pay utility bills／Friday」；下方左邊白卡（紅色迴轉箭頭、紅字「Undo」、灰字「Completed」）、右邊紅色圓形＋；最底浮動膠囊分頁列，Inbox 選中。

### 8. Craft：浮動分頁膠囊旁邊並排一顆獨立的圓形＋

- 連結：https://mobbin.com/screens/cf3931f4-9dea-4da2-a94a-b520196c7c91?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：單一畫面｜方向：視覺美感、獨特性、易用性｜領域：筆記，不同領域
- 看到的做法：底部同一排，左邊白色浮動膠囊分頁列（四個圖示，首頁選中有淺灰圓角底、圖示變藍，其餘是勾選框、行事曆、一張圓形圖片），右邊緊貼一顆同高的白色圓形＋，兩者底線對齊、間距很小，看起來是一組。畫面上沒有第二層浮動元素。右上的鈴鐺與 ⋯ 也收在一顆白色膠囊裡。
- 對應我們：主要動作入口放哪。我們現在是兩層浮動，分頁列一層，上面再浮「＋ 記一筆修煉」膠囊，境界頁下半部被壓兩層。Craft 把＋併進分頁列那一排，只剩一層，境界碑和立繪下方能多露一截。分頁列正中的＋要把三格改成四格，跟定案衝突；併在旁邊不用動三格分頁列，是現行做法以外比較可行的另一種排法。
- 不能照抄：＋放到分頁列旁邊後，左右滑三頁時它要不要一直在？在設定頁按「記一筆」不合理，只在境界、分析頁出現又會一下有一下沒有（實際效果靜態圖看不出來）。只剩＋會失去「記一筆修煉」這幾個字，第一次用的人不一定懂＋是記什麼，要先找人測。圖上分頁列是淺色膠囊加陰影，材質是不是液態玻璃看不出來；我們照定案用系統半透明材質。
- 圖上實際看到：頂部「Home」，右上白色膠囊內有藍點鈴鐺與 ⋯；清單 Shared with Me、Starred／Design Showcase、Tags／# design、Folders／Unsorted 2、Design 4、How to use Craft 3、Recently Deleted 2、灰色「Customize Home」；最底一排左邊四個圖示的白色膠囊（首頁圖示有淺灰圓角底、藍色），右邊一顆獨立白色圓形＋。

## 其他看到、沒列進主要參考的

- Noom「Weigh in」：日期列「‹ Today ›」，在今天時右箭頭變灰（不能記未來的日子）；大按鈕字是「Update 65.2 kg」，把要存的數字寫在按鈕上；下面還有「Delete」外框鈕。沒列進主要參考，因為中間「Why weigh-in?」卡寫「Weighing in daily is proven to help you lose 2x more weight」，畫面上沒附出處，而且這頁記的是體重。https://mobbin.com/screens/27e45de9-5d23-4c5c-9bd4-46da778d7365?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Apple Health「Steps」新增資料：iOS 原生寫法，圖示加大標「Steps」，一張分組卡「Date（膠囊 Sep 23, 2025）／Time（膠囊 8:42 PM）／Steps 1700」，系統數字鍵盤直接打開；送出是右上藍色圓形 ✓，左上圓形 X。可以當原生基準，但 ✓ 在右上、跟鍵盤離很遠，我們表單長，照搬不划算。https://mobbin.com/screens/e770296d-ec11-41f6-943b-eec32f86c744?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Bevel 課表組數表：自畫鍵盤把 −、＋ 做成鍵盤上的鍵，右下黑色「→」跳下一格，還有一顆剪貼簿鍵。打字和微調在同一個鍵盤，代價是要自己畫整套鍵盤。https://mobbin.com/screens/738acdef-5cd7-4339-a7c2-2f63dbe36278?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Hevy「Log Workout」：每組一列「SET／PREVIOUS／KG／REPS／✓」，這張是沒紀錄的狀態，深蹲那幾組的 PREVIOUS 都是「-」、KG 和 REPS 是灰色 0。可以參考「第一次記、沒有上次」時怎麼顯示。https://mobbin.com/screens/3c0f68f3-69ee-4892-bce4-3939fcce734e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- The Outsiders「Perceived Exertion」：送出鈕「Save」下面多一行小字「Effort Above Your Usual Range」，把這筆記下去代表什麼寫在按鈕上。我們可以考慮把等級預覽併進「記下」按鈕的副標（例如「記下・推山掌會到小成」），表單少一塊。https://mobbin.com/screens/a0b78763-2176-4b6b-8421-9d3b43e77697?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Strava 個人紀錄卡：地圖上浮一張底部卡片「1/2 mile personal record!」，三欄 Time／Pace／vs. previous PR（綠字 0:35），一顆「Compare efforts」，右上 X。功法升級時可以用這種「跟上次比差多少」的小卡，不用整頁。https://mobbin.com/screens/c7214e38-9958-4220-8a65-f2c79863c8e0?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Centr「Adding a log」流程：動作卡上兩格「[100 lb] × [10 Reps]」中間一個 ×，接著 Logbook 頁「Today」下列出兩筆「100 lb 10 reps」，每筆一支鉛筆，底下「ADD LOG」。「重量 × 次數」的寫法跟我們「100 公斤 × 5 下」一樣。https://mobbin.com/flows/91d9a275-24f7-4dea-b152-c96d31c7cedd?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Buddy「NEW TRANSACTION」：日期列「Today」右邊一對 ‹ ›，往前一天不用開月曆；大金額置中、下面 EXPENSE／INCOME／TRANSFER 三個選項（選中的 EXPENSE 有灰底膠囊）、最底黑色「SAVE」。https://mobbin.com/screens/90061c57-d0ea-461b-91ab-5742792fb0b3?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Evernote 快速新增：任務名稱那一列右邊是送出箭頭，名稱下面一排虛線膠囊「Due today」「Due tomorrow」「Repeat」，日期用兩顆膠囊解決，不開月曆。我們可以做成「今天」「昨天」兩顆。https://mobbin.com/screens/ca35a681-ecf0-451e-8c15-806698697153?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- KOHO「Manual expense」：大字「$50」、Name、Type，紫色「Add expense」貼在數字鍵盤正上方，跟 MacroFactor 同一招。https://mobbin.com/screens/fd46ec3e-0322-4006-9057-235c6ea690a9?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- BitePal「Casual walk」：一排時間膠囊「15 min／30 min／60 min／Custom」，選 Custom 才出輸入格，下面黑色「✓ Log workout」，右上一顆時間膠囊「08:51 ⌄」。https://mobbin.com/screens/6bebfa32-21b4-49ce-bca9-c2986f3cd024?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Garmin Connect「Add Details」：「How many drinks did you have today?」下面「− [2] ＋」，數字有框，框下小字「Enter 1-25.」寫出可填範圍。次數、組數步進器可以參考。https://mobbin.com/screens/a0b51973-8624-4a3e-92ec-48e2989be644?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Wispr Flow：浮動分頁膠囊（五格有字）右上方一顆深色圓形＋，跟我們現在「分頁列上面再浮一個按鈕」同一型。https://mobbin.com/screens/6c71cfb0-d860-4dc7-9298-5223a2c0f574?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- CapCut：分頁列上方右側一顆青色膠囊「Create」（圖示加字），是那次搜尋 12 張圖裡唯一有字的新增鈕。https://mobbin.com/screens/f750d71b-8b70-4eba-937f-139cbdc91369?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Peloton「Adding reps」流程：還沒填的數字顯示成「＋ Reps」圓鈕，點了從底部升起數字鍵盤面板（「Reps per side」「3」，底部一條 ✓），填完圓鈕位置變成「3 Reps」。https://mobbin.com/flows/e53c2fea-d116-40f6-b472-ed22b7aa7a48?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Cal AI 徽章頁：最底一行灰字「Not enjoying badge celebrations?」，讓不想看慶祝的人自己關。https://mobbin.com/screens/a4916474-2ab6-4e3c-8ccb-adf81735c3b7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Gymshark「Adding an exercise (weight + reps)」流程：選完動作，畫面中間跳出灰色方塊「Exercise added」加大勾；挑動作頁有「Alphabetical／Body Part／Recent」三個分頁。https://mobbin.com/flows/aebf16eb-af1f-49ac-a3b9-916902b928a7?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- MacroFactor「Adding weight」流程：流程第一張就是儀表板上升起的「Shortcuts」面板（Search、Barcode、AI、Weight 四顆圓鈕，下面 Recipes、Quick Add、Photos、Metrics 清單），儀表板分頁列正中間有一顆黑色圓形＋，推測是從那裡打開；中間有一步月曆選日期（Go Back／Go to Today），第 5 步才是參考 6 的輸入面板。從＋到開始打數字要點兩三下。連結同參考 6。

## 這個範圍裡成熟 app 的共同做法

- 數字輸入：大數字可以直接點來打字，−／＋只做微調。Future Pro、MacroFactor、KOHO、Apple Health、Fitbod 一點就出數字鍵盤；−／＋多用在小範圍的數字（Garmin 的杯數、Tonal 的次數）。
- 送出位置：送出鈕跟輸入放在同一塊。MacroFactor、KOHO、Fitbod 貼在鍵盤正上方，Me+ 直接做成鍵盤右下的 ✓，GoPay 在鍵盤正下方。Apple Health 自己的新增資料頁是例外，✓ 在右上角。
- 帶入上次：上一次的數字會帶進表單或擺在輸入格旁邊，使用者只改差異（Hevy 的 PREVIOUS 欄、Fitbod 預填、Centr 的 Logbook）。
- 日期：預設今天，縮成標題下一行（GoPay、MacroFactor）、一顆小膠囊（Apple Health、BitePal）、「‹ Today ›」（Noom、Buddy）或「Due today／Due tomorrow」兩顆膠囊（Evernote），要改才點。
- 面板高度：有鍵盤的記錄面板目測多在螢幕三分之二到四分之三，上緣露出後面的頁面（MacroFactor 約三分之二、Me+ 約四分之三）；GoPay、Apple Health 接近全螢幕。
- 記完回饋：畫面底部一條提示，寫明剛剛做了什麼並附「Undo」（Todoist、CHOPT 的「Miss Vickie's Chips - Salt & Vinegar added to cart」、eBay、Google Photos 的「1 item added」）；個人紀錄才用大一點的卡片（Strava 底部卡、Garmin 頂端橫幅）。提示幾秒後自己消失是靜態圖推測。
- 入口：浮動新增鈕多在右下、分頁列上方（Todoist、Wispr Flow、Medium、X、Attio、BFF、Weverse、Glassdoor）；Craft 併在分頁列旁；MacroFactor、Vivino、Opera 做在分頁列正中。那次搜尋的 12 張圖裡，只有 CapCut 的新增鈕帶字「Create」。

## 看到但不適合我們的做法

- 每組一列的表格：Hevy、Gymshark、Ladder、Bevel、WHOOP 的組號、休息計時、暖身組，是給每組都記的人用的。我們只記最重那組，每組逐筆也在不做清單上。
- 分頁列正中間的＋：MacroFactor、Vivino、Opera 這樣做，會讓分頁列變四到五格，跟已定案的三格分頁衝突。
- 解釋卡與教學彈窗：Fitbod 那張說明預填數字「typical for your health profile and experience level」的卡片像在開課表；Noom 的「Weighing in daily is proven to help you lose 2x more weight」畫面上沒附出處。兩種都不放進表單。
- 彩帶與連續天數：Todoist 第一次完成就撒彩帶，Hevy 月報、Apple Fitness、Open 拿連續天數當獎章。我們一個月才量一次體組成、重訓也不是天天練，連續天數只會變壓力；彩帶只留給升境界或功法升級。
- 縮寫與英文：Hevy 月報直接寫「1RM」，Fitbod 全是英文大寫「REPS / POUNDS」。我們表單裡的「預估 1RM」也要換成白話，例如「推算最多舉得動約 120 公斤」。
- 滑尺：Noom、Cal AI、MacroFactor 註冊頁、Ladder 的半圓錶盤，適合體重這種每次只差一點的值。重訓重量從 20 到 200 公斤、每格 2.5，尺會很長、停不準（手感是靜態圖推測），VoiceOver 也要另外處理。
- 金額專用鍵：GoPay 的 ÷ × − ＋ 與「000」、Vipps 的算式列，記重量用不到；Me+ 那種 7-8-9 在上的計算機排法，跟系統數字鍵盤相反。
- 畫面中間跳方塊：Gymshark 的「Exercise added」大勾方塊擋住內容，也沒有復原，不如底部提示條。

## Mobbin 工具附的使用量提示（原文照貼）

---

**Your Mobbin AI usage is high this month**

Usage is unlimited during beta. If your usage stays at this level, you may need to purchase more credits once limits take effect. [View usage and plan options](https://mobbin.com/settings/billing-and-usage?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
