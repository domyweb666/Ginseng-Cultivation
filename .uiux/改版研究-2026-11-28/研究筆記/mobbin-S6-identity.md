# Mobbin 參考 S6：跨領域的辨識度（插畫、像素、東方美學、遊戲世界觀）

日期：2026-11-28　平台：iOS（Mobbin）

要找的是：角色搶眼、介面安靜，只靠一兩個招牌元素（印章、字體、畫風、紙感）撐起辨識度，字仍然好讀的 app。對照我們的品牌要素：米色底、白卡、金棕、霞鶩文楷、像素小人蔘（會呼吸）、七境各一色的深色純色碑、紅色「境」印、修仙詞彙。風險是裝飾灑太多，變成模板感或難讀。

結論先講：挑出的 8 個參考裡，辨識度都來自「一個主角加一種招牌元素」，其餘介面用系統字、白卡、細線。我們手上已經有小人蔘和「境」印兩個招牌，改版要做的是收斂：主角區不放數字、霞鶩文楷只給一行字、印章固定位置與大小，其他裝飾不要再加。

## 搜尋紀錄

共 12 次（screens 11 次、flows 1 次）。另一個 query「app with traditional japanese or chinese aesthetic, calligraphy typography and stamp seal」連續兩次被限流沒跑成，改用第 5 次的短 query。用名字搜 Pokémon Sleep 與 Habitica，Mobbin 都沒有回傳這兩個 app（回傳的是其他睡眠 app 與角色頁），Stardew、Sky、Alto 沒有另外搜。

| # | 類型 | query | 看到的有用結果 |
|---|---|---|---|
| 1 | screens | RPG game character stats screen with character illustration and level | Life Reset 角色頁、Finch 身分證卡、Azar 等級頁、Ahead 技能頁 |
| 2 | screens | pixel art style app home screen | Life Reset 首頁像素場景、one year 點陣日記 |
| 3 | screens | meditation app home screen with full illustration | Opal 首頁、Waking Up 首頁、Bears Gratitude |
| 4 | screens | Finch self-care pet app home screen | Finch 首頁 12 種狀態（房間、森林、夜晚、慶祝） |
| 5 | screens | japanese aesthetic app home screen | Minna Bank 黑線插畫系列 |
| 6 | screens | collectible creature collection book screen with locked and unlocked entries | Duolingo 月徽章、Opal 寶石頁、stoic. 徽章、QUITTR 成就 |
| 7 | screens | Pokémon Sleep home screen | Finch 自我照顧領域頁、Stardust |
| 8 | flows | level up celebration with character in gamified habit app | Tolan 升級、Finch 里程碑、Duolingo 套裝、Finch 完成目標 |
| 9 | screens | Co-Star astrology app daily screen with black and white line art | Co–Star 每日頁、(Not Boring) Weather 月亮頁、Bears Gratitude 日記卡 |
| 10 | screens | Habitica pixel art avatar with health and experience bars | Finch 個性雷達、BitePal 換裝 |
| 11 | screens | passport stamp collection screen in travel app | AllTrails 國家公園印章、Swarm 收藏、Withings 徽章 |
| 12 | screens | zen app with ink brush painting and paper texture background | Liven 梅枝角落裝飾、Lifesum 快速記錄選單、DailyArt 浮世繪 |

8 個參考裡，同類（遊戲化的習慣、自我照顧 app）3 個：Finch 兩個、Life Reset 一個；跨領域 5 個：Opal（螢幕時間）、Minna Bank（銀行）、Co–Star（占星）、AllTrails（登山）、Tolan（AI 陪伴）。

動態說明：下面所有關於動畫、轉場、震動的描述，除了 Tolan 流程看得到前後畫面，其他一律是靜態圖推測。

---

## 1. Finch｜首頁角色房間＋疊在交界的冒險進度卡（同類）

- Mobbin：https://mobbin.com/screens/b5d29fad-9c88-43e0-9aa0-05b7602ab48d?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：screen
- 方向：獨特性、視覺美感、可讀性

看得到的做法：畫面上方約四成是一整幅房間插畫（圓窗掛三角旗、吊燈、左邊稻草窩、右邊橘色拱門），角色站在地板正中。插畫區只留左上選單鈕和右上一顆藍色加號鈕，沒有任何數字。插畫下緣疊一張半透明青綠色卡：左邊橘色閃電圖示，標題「10th Adventure」，下面一條進度條寫「3 / 20」。卡片下方才是「10 goals left for today!」和白色圓角任務卡（左邊圖示、中間名稱、右邊點數與綠色勾勾鈕）。最底是六格彩色圖示分頁列。

對應我們：境界頁也是角色在上、數字在下。Finch 把角色區整塊留給插畫，數字全部集中到交界那張卡，剛好對應「看見自己是什麼境界、還差多少肌肉升下一期」這句：碑上放小人蔘、境界名和「境」印，「還差多少」做成一張貼在碑下緣的卡，數字不進碑。立繪區沒有字，呼吸動畫才看得出來。

不能照抄：Finch 用滿版場景（房間、森林、夜晚會換），我們已定案七境各一色的深色純色碑，只借「角色區不放數字、進度卡貼在交界」的分層，不借場景。六格彩色分頁列、點數貨幣、朋友打氣列「Almost there, Alex!」都不做。半透明卡疊在深色純色碑下緣時，字的對比要另外量。

圖上實際看到：房間插畫與站在中間的角色；插畫下緣半透明卡「10th Adventure」「3 / 20」；「10 goals left for today!」；任務卡 Drink water、Get out of bed、Wash my face；底部 Home、Quests、Shop、Friends、Bag、Lee 六格分頁。

## 2. Finch｜角色身分證卡右上角的郵戳（同類）

- Mobbin：https://mobbin.com/screens/26ba0928-afec-4c66-ad46-de121fe68874?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：screen
- 方向：獨特性、細節體驗、可讀性

看得到的做法：米色底上一張白色大圓角卡，卡頂正中一塊咖啡色皮革夾片壓在卡緣，像別在板夾上的證件。卡片右上角一枚郵戳（同心圓加波浪線），用比底色深一點的米色細線畫，右緣被卡片邊切掉，位置在名字「Baby Lee」右邊的空白處，沒有壓到字。左邊是圓角方框裡的角色頭像，右邊名字粗體、代名詞灰色。下半部是灰色小字大寫標籤配粗體值的資料列：AGE 1 day、FRIENDSHIP Pals 加愛心、HUMAN Sam Lee、FRIEND CODE（金色字加複製圖示），最下面 ABOUT／PERSONALITY 兩段切換。卡片下方是「1 day streak」卡，再下面收藏區的卡頂有一排五個咖啡色活頁環。

對應我們：紅色「境」印是我們的品牌記號，風險是它跟境界名、數字搶視線。Finch 的郵戳把印章當成蓋在紙上的痕跡：貼邊、被切一角、不壓字，看得出是證件，也不會被誤認成按鈕。境界碑可以照這幾條檢查「境」印：放在不壓立繪、不壓字的角落，大小固定，七境都在同一位置。資料列的「小標籤加粗體值」也適合境界詳情（體重、體脂率、去脂體重），一行一個值，FFMI 公式不出現。

不能照抄：Finch 一頁用了三種實體材質（夾片、郵戳、活頁環），我們只能挑一種，「境」印已經是那一種，卷軸、紙紋、膠帶都不要再加。我們的印是紅色實心，放在深色碑上本來就醒目，照抄 Finch 的淺色低對比會讓印章消失，能借的只有位置與大小規則。「1 day streak / Longest self-care streak ever!」是連續天數，我們不做。

圖上實際看到：卡頂咖啡色夾片；卡片右上角淡米色郵戳線條，右緣被切掉；AGE、FRIENDSHIP、HUMAN、FRIEND CODE 四列；ABOUT 被選取；下方「1 day streak」卡與「Lee's collection」的活頁環。

## 3. Opal｜首頁：一顆寶石、一個分數、三個分項（跨領域：螢幕時間）

- Mobbin：https://mobbin.com/screens/1b3deee1-a193-4e36-93b0-7e89740f9c5c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：screen
- 方向：獨特性、視覺美感、可讀性

看得到的做法：滿版深色岩石背景（像岩洞），正中一顆七彩寶石放在石台上，約佔畫面上方三分之一。寶石下方小字「Score」，下面大字「81」配一個小三角。分數下方用一條細括號線分出三個外框膠囊：月亮 53、沙漏 90、樹 100，標籤 Sleep、Focus、Rest 寫在膠囊下面。再往下一張半透明深色卡：「Sleep / Last Pickup」、「Trouble winding down?」、一顆「Meditate and Sleep」按鈕。最底是浮動膠囊分頁列 Home／My Apps／Timer，選中那格墊一塊亮底。左上只有 Opal 字標，右上一個橘色小圖示配數字 5，和頭像鈕。

對應我們：辨識度幾乎全部來自那顆寶石，其他東西都很素，跟我們「小人蔘是唯一主角」的處境一樣。版面順序「主物件、一個大字、三個小數字、一張建議卡」可以直接對照境界頁：小人蔘碑、境界名（霞鶩文楷）、體重／體脂率／去脂體重三個小數字、一張「還差多少」或「上次量是哪天」的卡。括號線把三個分項掛在主數字下面，比三張並排的卡安靜。底部浮動膠囊分頁列跟我們自己畫的三格分頁列是同一種形式，可以對照選中狀態（選中那格墊亮底）。

不能照抄：照片級 3D 寶石加深色岩洞，跟米色底與像素圖不合，材質與暗色都不借。「Score 81」是把三個分項合成一個分數，我們的境界本身就是合成結果，不要再發明一個總分。右上的「5」看起來是連續天數一類的計數（靜態圖無法確認），我們不做。卡片的玻璃感也不借，維持已定案的系統半透明材質與白卡。

圖上實際看到：石台上的寶石；「Score」「81」與三角；三個膠囊 53 Sleep、90 Focus、100 Rest 用括號線連到分數；「Trouble winding down?」卡與「Meditate and Sleep」按鈕；「2 allowed」小膠囊；底部 Home、My Apps、Timer 浮動分頁。

## 4. Minna Bank｜錢包首頁：一幅黑線插畫、一個大數字、收起來的小知識（跨領域：日本銀行）

- Mobbin：https://mobbin.com/screens/a6a9bea6-2b3d-4ac2-a205-2da530b2330e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：screen
- 方向：獨特性、可讀性、易用性

看得到的做法：白底，左上粗黑大標「Wallet」，右上鈴鐺（紅點）與頭像兩個線條圖示。標題下一整幅黑白單線插畫：一個人騎單車喝咖啡，背景是東京鐵塔和彩虹橋，沒有外框，寬度貼齊左右邊距，約佔畫面四成。插畫下小字「普通預金」，接著很大的粗體「¥1,100」，再下一行眼睛斜線圖示加「残高を隠す」（隱藏餘額）。最下面一列「Money Talk：アンカリングって？」右邊向下箭頭，點了才展開。底部黑色分頁列，五個白色線條圖示，選中那格下方一個黃綠色小點。

對應我們：整個 app 只靠一種畫風（黑色單線）撐起辨識度，字是一般粗體無襯線，數字永遠最大，是「一兩個招牌元素就夠」的例子。「Money Talk：〇〇って？」用一列可展開的問句收起解釋，對應多米的「規則與公式藏起來」：境界頁可以放一列「境界怎麼算？」預設收起，FFMI 與換算只在展開後出現。同一 app 的 Banking 頁把同一種線條小圖裁進每張卡的右下角（見下方其他候選），十二門功法卡可以用同樣的方式放像素小圖。

不能照抄：插畫是佔四成畫面的靜態大圖，我們的主圖已經是會呼吸的小人蔘，不要再加第二幅大插畫。黑白高對比是它的品牌色，跟米色金棕不同，要借的是「整個 app 只用一種畫風」的紀律，顏色不借。「残高を隠す」是隱藏金額的開關，體重要不要有類似設計屬於產品決定，這裡只記錄。

圖上實際看到：「Wallet」大標；騎單車喝咖啡的人、東京鐵塔、彩虹橋的線條插畫；「普通預金」「¥1,100」「残高を隠す」；「Money Talk：アンカリングって？」與向下箭頭；黑色分頁列與選中格下方的黃綠小點。

## 5. Co–Star｜每日頁：一種襯線字給一句大標，加一張灰階物件圖（跨領域：占星）

- Mobbin：https://mobbin.com/screens/4573e250-44d9-483e-a487-4e4904812528?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：screen
- 方向：獨特性、可讀性、視覺美感

看得到的做法：米白底。頂部左邊圓形灰階頭像，右邊襯線字「You」和灰色帳號，下一行是等寬字的星座符號列。四個分頁 Updates／Chart（紅點）／Saved／Settings，選中的有底線。日期列五格 MON 13、TUE 14、TODAY 15（黑色實心圓）、THU 16、FRI 17，全用等寬小字。主體第一句是大號襯線字整句「From now on, every moment with a friend is sacred.」，下面兩列小圖示配短句，再來是一張去背的灰階甲蟲照片，放在右側、約四分之一寬、沒有框，之後是一般無襯線內文。底部分頁列只有等寬大寫小字 HOME FRIENDS VOID SHOP YOU，沒有圖示。

對應我們：這頁只用兩樣東西做出辨識度：一種襯線字只給每天那一句，一張灰階物件圖。其他字全是普通字、黑白、細線。對應霞鶩文楷的用法：只給境界名、功法名、頁標題，一頁裡最多出現一兩處，數字與說明全用系統字。它也示範了圖可以小、可以不置中、可以沒框。

不能照抄：內容是長段落的占星文字，閱讀量大；我們的數字是量測結果，說明要平實，不學它下斷語的口吻。分頁列只有文字，我們已定案自己畫的三格分頁列，不換。灰階照片與像素圖畫法不同，只借「一張圖、不加框、位置固定」。

圖上實際看到：「You」與星座符號列；Updates、Chart、Saved、Settings；TODAY 15 黑底圓；襯線大標整句；「Power in…」「Pressure in…」兩列；右側灰階甲蟲；底部 HOME FRIENDS VOID SHOP YOU。

## 6. Life Reset｜像素角色資料頁：頭像框加名牌、等級加距離下一級（同類：習慣 RPG）

- Mobbin：https://mobbin.com/screens/28db14a2-e6a1-4f49-a304-a048fa1880b4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：screen
- 方向：獨特性、視覺美感

看得到的做法：深色底，頁標題「Character Profile」置中。左半是像素風角色頭像（棕髮、綠衣，身後是像素木製背景），外面一圈灰色細框，名字「Sam Lee」放在同一個框的下緣當名牌。右半一張屬性卡，上方三段切換 Current／Day 1／Day 66，下面五列 Wisdom、Confidence、Strength、Discipline、Focus，每列左邊彩色小圖示、右邊綠色三角加數字。下面一張橫向卡：左邊星形圖示，「Level 5」粗體，旁邊小字「197 XP to Lvl 6」，下面一條分格進度條，右邊「828 XP earned」。介面上的字全是一般無襯線字，像素只出現在頭像裡。

對應我們：這次搜尋裡唯一拿像素角色當主角的成長類 app，可以看「像素圖配一般字」怎麼共處：像素只在圖裡，標題、數字、標籤都用清楚的系統字，沒有用像素字型。「Level 5 / 197 XP to Lvl 6」把目前等級和距離下一級放在同一行，跟我們「築基中期，還差 X 公斤升後期」是同一種句型，可以對照字級層次：等級名大、距離小、單位寫清楚。頭像框下緣直接當名牌，也可以對照境界名在碑上的位置。

不能照抄：這頁很擠（五項屬性、三個時間切換、六格裝備欄、全部物品、任務紀錄），跟我們「資訊密度低」相反，只借頭像框加名牌、等級加距離那一行。整頁深色加彩色漸層屬性列，跟米色底白卡不合。Day 66 是它的 66 天課程設定，我們不做天數挑戰。同一 app 首頁有「NEXT MONSTER 29 h 47 m」倒數，屬於倒數催促，不採用。

圖上實際看到：像素頭像與「Sam Lee」名牌；Current、Day 1、Day 66 切換；Wisdom 65、Confidence 62、Strength 65、Discipline 63、Focus 60；「Level 5」「197 XP to Lvl 6」「828 XP earned」；「Your Equipped Items」六格 Weapon、Helmet、Earring、Armor、Shield、Shoes。

## 7. AllTrails｜國家公園印章頁：一座公園一枚印，外形各不相同（跨領域：登山）

- Mobbin：https://mobbin.com/screens/35d79dc8-cb05-48a9-92a9-5ab1c4b6a0a1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：screen
- 方向：獨特性、細節體驗、可讀性

看得到的做法：白底，左上圓形返回鈕，粗體大標「National park stamps」，下面小字「0/63 parks visited」。主體是三欄格狀印章，每一枚外形都不一樣（盾形、五角、拱形、波浪圓等），印裡有該公園的線條圖（樹、拱門、波浪、仙人掌、岩柱）和公園名稱，名稱直接排在印章裡。這張是零座造訪的狀態，全部印章都是灰色調，沒有鎖頭圖示。

對應我們：「境」印和修仙世界觀可以延伸到七境總覽或十二門功法清單：如果那裡需要小圖示，可以做成「一境一印」或「一門一印」，外形有差異、名稱刻在印裡、同一種畫法。AllTrails 示範了印章只靠外形和一個名稱就分得出來，不用另外寫說明。未取得用灰階、不加鎖頭，畫面安靜，也沒有被擋住的感覺。我們七境、十二門的數量少，一頁放得下。

不能照抄：這張看不到「已取得」上色後的樣子，效果無法從這張確認。63 枚的收集牆會帶來「集滿」壓力，我們不要放「0/7」「0/12」這種計數。外形要跟紅色「境」印的方正感一致，不要做成七種花俏外形；印裡用霞鶩文楷時，小尺寸筆畫容易糊，要實測最小字級。這屬於加元素，做之前先確認境界碑本身已經夠安靜。

圖上實際看到：「National park stamps」「0/63 parks visited」；Acadia、Arches、Badlands、Big Bend、Biscayne、Black Canyon、Bryce Canyon、Canyonlands、Capitol Reef、Carlsbad Caverns、Channel Islands、Congaree、Crater Lake、Cuyahoga Valley、Death Valley 等灰色印章，三欄排列，外形各不相同。

## 8. Tolan｜升級流程：置中一張卡、卡下一行大字、最後一顆 Done（跨領域：AI 陪伴，flow）

- Mobbin：https://mobbin.com/flows/0500b23b-c4a2-4362-b03d-68811dec1348?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- 類型：flow（共 6 張，預覽看到其中 3 張）
- 方向：細節體驗、獨特性、可讀性

看得到的做法：第一張：紫色底布滿淡淡的小圖案，正中一張像收藏卡的卡片，左上角標籤「Wonder」，卡裡是蘑菇插畫，插畫下緣壓一枚圓形樹圖示徽章，下面一句襯線字說明；卡片下方是字距拉開的「LEVEL 1」和一個圓環進度。第二張：底色換成芥末黃，卡片標籤「Profile level up」，卡裡是營火，卡片下方很大的襯線字「Level 2!」。第三張：回到紫色底，上方黃色緞帶「Saved to inventory!」，三張小卡並排（含剛才的 Wonder 卡與營火卡），底部一顆深色膠囊按鈕「Done」。

對應我們：突破（升一期或升一境）是少數該慶祝的時刻，Tolan 的做法很收斂：一張卡、一行大字、一顆按鈕，畫面只有一個焦點。升級那一張的底色從紫換成芥末黃，跟前後畫面不同，一眼就知道這張是升級。換到我們：新境界的碑放正中，碑下用霞鶩文楷大字寫新境界名，底色直接換成新境界的顏色，下面一顆「收下」；震動放在這一刻，符合「只在慶祝與記下一筆」。

不能照抄：翻卡、出場動畫、震動在靜態圖看不到，都是靜態圖推測。背景鋪滿重複小圖案，我們的碑已定案純色，不加圖案。「Saved to inventory」是收進背包的收藏機制，我們不做物品欄；整段也不要拆成三張，一張就夠。預覽只看到 6 張裡的 3 張，中間步驟沒看到。

圖上實際看到：「Wonder」標籤卡與「LEVEL 1」圓環；「Profile level up」營火卡與「Level 2!」；黃色緞帶「Saved to inventory!」、三張小卡、「Done」按鈕。

---

## 其他看過、沒有列入的候選

- Minna Bank Banking 頁：粗黑框卡片，左上小標籤加粗體金額（Saving ¥1,100），同一畫風的線條小圖裁進卡片右下角（撲滿、口紅），還沒建的格子是虛線框「＋ Box作成」。https://mobbin.com/screens/dc091562-a970-46f8-83f1-e438582fa747?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Duolingo 月徽章：三欄圓形角色徽章，上色與灰階兩種狀態並排，灰階那幾個月的月份名也變灰（推測上色是已取得）。https://mobbin.com/screens/021cfe8b-04e2-456b-821e-fe8a8ffb72ea?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Azar 等級頁：頂部一枚等級幣「Newbie」，下面「9,954 HP needed to tier up」和進度條；獎勵區剛好七枚材質顏色各不同的獎章（Rookie、Bronze、Silver、Gold、Platinum、Diamond、Blue）。可對照七境各一色。https://mobbin.com/screens/9a44db30-6098-45fe-ab98-ce4c78986bc2?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Waking Up 首頁：只有課程名「INTRODUCTORY COURSE」用很粗的窄體大字，其他全是一般字。特色字只給一行的另一個例子。https://mobbin.com/screens/e1a8a9dd-ca53-4276-8909-bf56da5e8331?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Bears Gratitude 日記卡：粗金框卡片，角色小徽章「Grateful Ghost」壓在卡片上緣正中，左右露出相鄰的卡。徽章壓卡緣的另一種放法，但框太粗、裝飾多。https://mobbin.com/screens/3df7830e-6f09-4b55-a6e5-c716db819ee9?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Finch 自我照顧領域頁：上方角色澆花插畫配對話泡「Nourish what matters to you, cheep!」，每個領域右邊一排約七個小圓點表示進度。七點的極簡進度可以對照七境。https://mobbin.com/screens/5f000df3-2d83-4b1b-94cd-de0de6439aa0?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Finch「Chat with her!」：角色腳下出現一顆白色對話泡按鈕，佔掉原本進度卡的位置，角色用說話的方式提示下一步。https://mobbin.com/screens/6e24c2f2-42f4-42da-9450-5c021b7d3678?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Finch 個性頁：同一張身分證卡切到 PERSONALITY，裡面是六角雷達圖，頂點放表情圖示，郵戳一樣在右上角。https://mobbin.com/screens/1ed28d2d-6239-4d88-b6ed-7261f2b41405?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Liven：右上角一枝深藍梅枝（粉紅花）當唯一裝飾，文字區全留白。是引導頁，我們不做引導頁，但「一個角落一枝東方圖樣」的手法可以參考。https://mobbin.com/screens/c99bb7bc-dded-4998-b058-8eae5c99c4d0?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Lifesum 快速記錄選單：背景模糊，跳出一群白色圓形按鈕，每顆是水彩小插畫（體重計、水杯、啞鈴、餐點），文字在圓下方，關閉鈕在底部中間。可對照「＋ 記一筆修煉」展開後的樣子，但飲食項目我們不做。https://mobbin.com/screens/167ac79d-8ebd-4aed-842b-6eb8fd84857e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Stardust：深色星空底，頁中只有一句襯線大標「Steady Sleep, Steady Progress」，標籤和時間用等寬字。https://mobbin.com/screens/65e7c29f-e441-4ed9-8cec-5a22754ad55c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- Finch 里程碑流程：「Weekly Milestones」進度線上三個星星節點，達成時出現綠色「Milestone Reached!」按鈕，按下後整頁「A Shiny Star for You!」加彩帶。https://mobbin.com/flows/06c82412-8f84-4bda-acda-e9bb065ca508?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

## 這個範圍裡成熟 app 的共同做法

角色或主物件獨佔一塊不放字的區域，Finch 的房間、Opal 的寶石、Minna Bank 的插畫、Life Reset 的頭像框都是這樣，數字與按鈕放在那塊區域外面或下緣。

招牌元素只有一兩個：Opal 一顆寶石，Co–Star 一種襯線字加一張灰階圖，Minna Bank 一種黑線畫風，Finch 一種實體材質（郵戳、夾片）。其餘介面是系統字、白卡、細線，很安靜。

特色字型只給一行最重要的字，例如 Co–Star 的每日大標、Tolan 的「Level 2!」、Waking Up 的課程名；標籤、數字、內文回到一般字。像素風也一樣，Life Reset 只把像素用在頭像裡。

「目前等級加距離下一級」寫成一行短句或一條進度條：Life Reset「197 XP to Lvl 6」、Finch「3 / 20」、Azar「9,954 HP needed to tier up」。公式和換算不出現在主畫面，Minna Bank 用一列可展開的問句放解釋。

還沒拿到的東西用同一外形的灰階呈現（AllTrails 印章、Duolingo 月徽章），不用鎖頭擋；慶祝畫面只有一張卡、一行大字和一顆按鈕（Tolan）。

## 看到但不適合我們的做法

倒數與期限：Life Reset 首頁的「NEXT MONSTER 29 h 47 m」、Finch 冒險中的「back in 6:00:31」、Wolt 的「Order one more time by 31/10/2026 to level up」，都是用時間催人。
- https://mobbin.com/screens/f09ee87b-f39a-4104-a2ee-cde344e4fa00?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- https://mobbin.com/screens/7c5b20e8-19e5-42c2-a800-65f3bef5b958?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- https://mobbin.com/screens/08bb18ff-6ff5-47cd-8c5d-5f1e78cf1e2a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

連續天數：Finch 的「1 day streak」和完成目標流程最後的「You earned a free Streak Repair!」、Opal 右上的計數，跟我們每月量一次的節奏衝突，斷掉時還會變成壓力。

社群比較與排行：Opal 寶石頁的「Owned by 23%」、Finch 的朋友打氣列、Mimo 個人頁的 Leaderboard 分頁與 Wooden League，都不在我們的範圍。
- https://mobbin.com/screens/b71b0e4d-5c08-415f-8342-2ce95edc86ce?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- https://mobbin.com/screens/2cb93321-7a3b-4673-9791-64b9708996e5?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

完成一次連跳多張慶祝：Finch「Completing a goal」流程共 13 張（彩帶、MAX 能量、彩虹石、蛋、Streak Repair）；Duolingo 套裝流程中間插了 7 天免費試用廣告（TRY FOR $0.00）和寶箱「1 chance left!」。跟懶人化相反，後者還帶廣告與機會倒數。
- https://mobbin.com/flows/2d8a4c8a-20d1-4239-b528-c4fbd26742a7?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp
- https://mobbin.com/flows/c37d3e49-5729-4d1c-9a11-f531e09ddd49?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

滿版場景、深色照片底、重複圖案底（Finch 房間、Opal 岩洞、Tolan 紫底小圖案）會蓋過七境的純色碑；裝備欄、商店、貨幣（Life Reset 裝備欄、Finch 能量與商店、BitePal 用金幣換背景）會讓頁面變擠，也是我們不做的東西。
- https://mobbin.com/screens/49941afc-fdc0-4d6e-a12d-fef622bc92e4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp

## Mobbin 工具回傳的使用量提醒（原文）

---

**Your Mobbin AI usage is high this month**

Usage is unlimited during beta. If your usage stays at this level, you may need to purchase more credits once limits take effect. [View usage and plan options](https://mobbin.com/settings/billing-and-usage?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)
