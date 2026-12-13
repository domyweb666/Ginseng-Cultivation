<p align="center">
  <img src="docs/readme/icon.png" width="96" alt="人蔘修煉的 app 圖示：拿著槓鈴的人蔘精">
</p>

<h1 align="center">人蔘修煉</h1>

<p align="center">記一筆深蹲、量一次體脂，修為就往上加，從築基一路練到飛升。<br>給有在重訓的人用的 iPhone app，男女都能用，在家徒手練也行。不用註冊，資料只存在你的手機，全部免費。</p>

<p align="center">
  <img src="ios/ci/store/6.9/01-realm.jpg" width="250" alt="境界頁：元嬰初期的境界碑，人蔘精踩在妖怪鍋上，上面寫著練到哪一境、打開就知道">
  <img src="ios/ci/store/6.9/02-celebration.jpg" width="250" alt="全螢幕慶祝畫面：踏入仙途，築基後期，人蔘精被妖怪鍋追著跑">
  <img src="ios/ci/store/6.9/05-home.jpg" width="250" alt="分析頁的功法雷達切在居家那排，下面四排小表列出腿推拉居家各自最高等級">
</p>

---

## 目錄

- [境界怎麼算](#境界怎麼算)
- [突破的時候會放慶祝](#突破的時候會放慶祝)
- [記修煉：十九門功法](#記修煉十九門功法)
- [三十張成就貼紙](#三十張成就貼紙)
- [健康 app、小工具與 Siri](#健康-app小工具與-siri)
- [資料：不用註冊，換手機帶得走](#資料不用註冊換手機帶得走)
- [隱私](#隱私)
- [給開發者](#給開發者)

---

## 境界怎麼算

練了三個月，鏡子裡看不出差別，體脂秤上的數字也說不出什麼，很多人就是這樣停掉的。人蔘修煉把練的天數、力量、體組成三樣加成「修為」，再換成修仙小說的六個境界：

築基、金丹、元嬰、化神、渡劫、飛升，每個境界分初期、中期、後期。

<p align="center">
  <img src="docs/readme/realms.jpg" width="760" alt="六個境界的立繪，左到右：築基被妖怪鍋追著跑、金丹坐在鍋裡、元嬰踩扁鍋子、化神戴鍋蓋當斗笠、渡劫在雷電裡、飛升坐在鍋上飄起來">
</p>

修為從三個地方來：

| 來源 | 怎麼算 |
|---|---|
| 道行 | 有記修煉的日子一天 10 點，同一天記幾筆都算一天 |
| 功法 | 每門功法練到的最高等級換成點數（入門 50 到化境 750） |
| 體魄 | 90 天內最近三次量測的平均 FFMI（用身高校正過的去脂體重指數），換成你贏過多少同性別、有在練的人 |

三樣都只算你練過最好的那次，所以境界只會往上。出差兩個禮拜、感冒一陣子，回來境界還在。只要有一筆紀錄就有境界，修為 0 也是築基初期。

男生女生各一套標準：功法門檻、體脂門檻、體魄參考表都分開算。

體脂在 20% 以上（女生 27%）的那次量測，境界碑標「根基不穩」，那次不算進體魄，旁邊寫還差幾 % 就生效。記重訓的修為照樣加，剛開始練、體脂偏高的人一樣有境界可以爬。

<p align="center">
  <img src="ios/ci/store/6.9/07-ladder.jpg" width="250" alt="分析頁的天梯：六個境界配白話描述，築基還是小菜雞，飛升練到天花板了，元嬰那一格標著你在這裡">
</p>

分析頁的天梯用白話講每一境大概是什麼樣子：築基「還是小菜雞」、金丹「看得出有在練」、元嬰「朋友開始問你怎麼練」、化神「健身房的老面孔」、渡劫「路人會回頭看」、飛升「練到天花板了」。

境界之外還有宗門身分，看的是累計修煉天數加上到過的最高境界：雜役弟子、外門弟子、內門弟子、真傳弟子、長老、太上長老。境界夠但天數不夠的是客卿，天數夠但境界還沒跟上的是執事。

## 突破的時候會放慶祝

第一次記修煉（引氣入體）、第一次量體組成（踏入仙途）、升一期、跨一個大境界、宗門晉升、功法升級、功法精進，都有全螢幕慶祝，手機會震一下。點一下關掉，或 4.5 秒後自己關。隔了 21 天以上回來再記一筆放「出關」。

幾個防刷的規則：

- 補登以前日期的紀錄不放慶祝（早於上次突破那天的都不放）。
- 從檔案匯入的量測不放。
- 只是體重掉了讓比例變好，等級照升，但不放「功法精進」。1RM 真的比以前最高還重才算。
- 系統開了「減少動態效果」，慶祝就不噴粒子。設定裡也可以關震動。

## 記修煉：十九門功法

<p align="center">
  <img src="ios/ci/store/6.9/03-log.jpg" width="250" alt="記一筆修煉表單：上面四個分頁腿推拉居家，坐馬樁選中，100 公斤 5 下 3 組，下面預估 1RM 117 公斤、1.66 倍體重、圓滿">
  <img src="ios/ci/store/6.9/05-home.jpg" width="250" alt="功法雷達居家那排">
</p>

每筆記功法、重量、次數、組數，加一個日期。表單會先帶上次那門功法的數字。

| | 功法 | 動作 |
|---|---|---|
| 腿 | 坐馬樁、抱鼎樁、探海式、架橋式 | 深蹲、前蹲、羅馬尼亞硬舉、臀推 |
| 推 | 推山掌、推月掌、托天式、撐柱式 | 臥推、上斜臥推、肩推、雙槓撐體 |
| 拉 | 拔山式、挽弓式、攀雲梯、捧丹手 | 硬舉、划船、引體向上、槓鈴彎舉 |
| 居家 | 伏虎式、鯉躍式、蹲山樁、弓步樁、拱月橋、鵬展翅、鐵板橋 | 伏地挺身、仰臥起坐、徒手深蹲、弓箭步、臀橋、超人式、棒式 |

app 用你那組的重量和次數估 1RM（Epley 公式：重量 ×（1 + 次數 ÷ 30）），再除以當天體重，對到男女各一套的五階門檻：未入門、入門、小成、大成、圓滿、化境。引體向上、雙槓撐體和居家動作會把體重算進負重，棒式直接看秒數。

分析頁的功法雷達一次畫一排，上面四顆按鈕切腿、推、拉、居家，下面小表列四排各自的最高等級，點一列也能切過去。每門功法另有自己的 1RM 走勢線。

## 三十張成就貼紙

<p align="center">
  <img src="docs/readme/achievements.jpg" width="560" alt="三十張人蔘精成就貼紙排成六乘五：推開山門、抱拳、打坐、舉壺鈴、看書、背鍋、扛槓鈴等">
  <img src="ios/ci/store/6.9/06-achievements.jpg" width="250" alt="成就頁：深棕底，10／30 張，拿到的是大貼紙，沒拿到的是剪影加金色進度環">
</p>

三十張分五類：

| 類別 | 幾張 | 例子 |
|---|---|---|
| 修煉 | 8 | 累計 1、7、30、100、365 天，總重 1 萬與 10 萬公斤，出關 |
| 功法 | 6 | 第一門入門、大成、化境，腿推拉三排都入門，6 門、12 門 |
| 體魄 | 6 | 第一次量、量 10 次、體脂第一次進門檻、FFMI 新高 |
| 境界與宗門 | 7 | 築基中期、金丹、元嬰、飛升、內門、真傳、長老 |
| 秘密 | 3 | 拿到才知道 |

成就頁在設定裡。沒拿到的是剪影加一圈金色進度環，寫還差多少；拿到的點開是大貼紙，可以用手指拖著轉，會反光。拿到的日期都從紀錄重算，補登也算得到。

## 健康 app、小工具與 Siri

<p align="center">
  <img src="ios/ci/store/6.9/04-measure.jpg" width="250" alt="輸入體組成表單：體重 70.4、體脂率 14.2，下面有計算依據與出處、結算後金丹後期">
  <img src="ios/ci/store/6.9/08-widget.jpg" width="250" alt="主畫面的中尺寸小工具：金丹後期，距元嬰初期還差 527 修為，本週 4 天">
</p>

體脂秤的數字有同步到 iPhone 的健康 app 的話，打開人蔘修煉，體重和體脂率已經帶進來了，按一下就結算。沒有體脂秤也可以自己打。

- 讀：體重、體脂率、去脂體重、身高、生理性別。不允許也能用，全部改手打。
- 寫：預設關。在設定打開「量測寫回健康 app」才會問寫入權限，而且只寫你親手輸入的數字。從健康 app 帶進來的、從檔案匯入的、app 算出來的，都不會寫回去。

不開 app 也看得到：

- 主畫面小工具有小、中兩種。小的顯示境界和這週練了幾天，中的多一欄離下一期還差多少修為。這週還沒練就寫累計幾天。
- 鎖定畫面有一個圓形小工具，顯示這週練了幾天。
- 對 Siri 說「用人蔘修煉記一下深蹲」，它會問你幾公斤、幾下，記好不用打開 app。也可以問「人蔘修煉我現在什麼境界」。兩個都在「捷徑」app 裡找得到。
- 每月量測提醒預設是關的，打開之後每月一次（1 到 28 號選一天），早上 8 點由手機自己發，通知上不寫你的數字。

練完也可以做一張修煉卡，存到相簿或分享出去。

## 資料：不用註冊，換手機帶得走

沒有帳號，沒有廣告，沒有內購，沒有分析工具。紀錄只存在這支手機。

換手機的時候，量測從健康 app 重建，修煉紀錄和身高用設定裡的「匯出紀錄」帶走。匯出是一個 JSON 檔，交給 iPhone 的分享選單，你自己決定存到哪。匯入時 app 會先檢查整個檔，告訴你會新增幾筆，你按了才寫進去；檔案裡有任何一筆不對就整份不寫，不會寫一半。

設定裡也可以一次清除所有資料，量測、修煉、成就和設定一起刪。健康 app 裡的資料不受影響。

這個 app 不做 iCloud 同步。App Store 審核規範 5.1.3 不准把健康資料存在 iCloud，所以換手機靠健康 app 加匯出檔。

## 隱私

人蔘修煉不連網。你的體重、體脂率和修煉紀錄只存在你的 iPhone，這個 app 沒有伺服器，做 app 的人看不到你的任何資料，也就沒辦法幫你刪或幫你找回來，換手機前記得先匯出。

健康 app 的資料只用來算 FFMI 和修為，不拿去做廣告，也不交給任何人。匯出的 JSON 檔沒有加密，裡面是你的身體數據，傳給誰、存在哪要自己保管。

這個 app 不量任何東西，也不是醫療工具。數字來自你的體脂秤或你自己輸入，體脂秤本身誤差不小。境界、修為、宗門是遊戲設定，每一項計算用到的公式和出處，在 app 裡的「計算依據與出處」（量測表單欄位下面、分析頁底部、設定都進得去）。

完整的隱私政策在 https://domyweb.org/rencan/privacy ，有問題或要回報錯誤，到支援頁 https://domyweb.org/rencan/support 找聯絡方式。

---

## 給開發者

這一段寫給要讀程式、跑測試或接手開發的人。整個 app 是在 Windows 上寫的，手邊沒有 Mac，編譯、測試、簽章、上傳 TestFlight、填 App Store Connect 全部交給 GitHub Actions。

### 技術組成

| 項目 | 用什麼 |
|---|---|
| 介面 | SwiftUI，最低 iOS 17，只支援 iPhone 直向，用 Xcode 26 編 |
| 資料 | SwiftData，只存本機，不開 CloudKit |
| 健康 app | HealthKit：讀五種、寫三種（寫入預設關） |
| 小工具 | WidgetKit：主畫面小、中，鎖定畫面圓形，跟主 app 用 App Group 共用一份快照 |
| Siri 與捷徑 | App Intents：記修煉、問境界 |
| 圖表 | Swift Charts（FFMI 走勢、1RM 走勢）；功法雷達是自己畫的 |
| 立繪 | 六境各一支循環的靜音 mp4，另有靜態圖備用 |
| 規則引擎 | `RencanCore`，純 Swift 套件，只 import Foundation，Linux 上也能跑測試 |
| 字體 | 霞鶩文楷 TC（LXGW WenKai TC，開源授權，內嵌在 app 裡） |
| 第三方套件 | VeggieKit（自家共用的設定頁元件）以外沒有 |

修為、境界、功法門檻、宗門身分、FFMI、1RM、成就、慶祝判定都在 `RencanCore`。境界頁、分析頁、Siri、小工具全部呼叫它，沒有第二份算法，畫面只負責排版。

### 資料夾結構

```
ios/
  Rencan/                  主 app
    App/                   進入點、三頁左右滑（設定／境界／分析）、主題色與字體、UI 測試用的啟動參數
    Models/                SwiftData 模型：量測、修煉、使用者設定
    Services/              儲存、健康 app、匯入匯出、成就、通知、震動、小工具快照
    Views/                 Realm（境界頁）、Analysis（分析頁）、Gong（功法與雷達）、Log（記一筆與表單）、
                           Achievements（成就）、Share（修煉卡）、Sources（計算依據與出處）、Settings、慶祝畫面
    Intents/               Siri 與捷徑
    Resources/             Assets（圖示、立繪靜態圖、成就貼紙、顏色）、Portraits（六境 mp4）、Fonts
  RencanCore/              規則引擎套件與它的單元測試
  RencanUITests/           UI 測試：模擬器走流程並截圖，只在檢查線跑
  RencanWidget/            小工具 extension
  ci/                      CI 用的腳本與資料（描述檔、TestFlight 說明、上架資料、商品頁截圖與送審錄影）
.github/workflows/         三支工作流，見下一節
docs/                      上架文稿、隱私政策、網站文案、上架經驗、驗收清單
.uiux/                     介面設計過程、人蔘精與妖怪鍋的生圖與拆層試做
.vibe/                     產品定稿、架構藍圖、安全標準、修為制規則等設計文件，tools/ 是本機用的小工具
index.html、img/、manifest.webmanifest
                           最早的網頁版（PWA），已停用；留著它的「匯出 JSON」鈕，讓舊紀錄能匯進 iOS 版
```

### CI：三支 GitHub Actions 工作流

| 工作流 | 什麼時候跑 | 做什麼 | 碰 secrets 嗎 |
|---|---|---|---|
| `ios-check.yml`（檢查線） | 推到 `work/**` 分支自動跑，也可手動 | Linux 跑 `RencanCore` 測試；macOS 跑 swift-format 與 SwiftLint（嚴格）、模擬器編譯、UI 測試並截圖 | 不碰。不簽章、不上傳 |
| `ios.yml`（出 TestFlight） | 推到 `main` 自動跑，也可對分支手動跑 | 測試、lint、archive、手動簽章、上傳 App Store Connect，再等 Apple 處理完填 TestFlight 測試說明 | 用。憑證進暫時鑰匙圈，跑完不管成敗都刪 |
| `asc.yml`（上架資料） | 只能手動按 Run workflow，只准 `main` | `check` 只查；`fill` 填文字、類別、分級、版權、版本號；`media` 傳商品頁截圖與送審錄影；`submit` 送審；`prepare` 被退後只換建置與備註；`iap-delete` 刪掉後台全部內購商品 | 用 API 金鑰 |

`asc.yml` 在工作流裡寫死 `if: github.ref == 'refs/heads/main'`，從別的分支按會整個跳過：分支上沒審過的資料不能碰正式後台。`fill` 的描述和送審備註直接從 `docs/上架文稿.md` 的程式碼區塊抽，副標、關鍵字、宣傳文字在 `ios/ci/asc_listing.json`，兩邊要一起改。

平常的節奏是：在 `work/xxx` 分支上改，推上去讓檢查線跑，綠了再併進 `main`，`ios.yml` 出一版 TestFlight。這樣中途反覆修編譯錯誤時，不會每推一次就多一個 TestFlight 版本。只改文件時，最上面那筆提交帶 `[skip ci]`。

憑證、API 金鑰要放哪幾個 GitHub Secrets、怎麼在 Windows 上用 openssl 做出發佈憑證，寫在 [`ios/ci/README.md`](ios/ci/README.md)。repo 裡永遠不放 `.p12`、`.p8`、`.key` 這類檔案，`.gitignore` 會擋。

### 跑測試

規則引擎（Swift 5.10 以上，Linux 也行）：

```bash
swift test --package-path ios/RencanCore
```

檢查線用的是 `swift:6.0-noble` 容器，本機有 Docker 可以照跑：

```bash
docker run --rm -v "$PWD":/src -w /src swift:6.0-noble swift test --package-path ios/RencanCore
```

UI 測試要 macOS 加 Xcode 26，指令跟檢查線一樣：

```bash
cd ios
xcodebuild test -project Rencan.xcodeproj -scheme Rencan \
  -destination "platform=iOS Simulator,name=<你的模擬器>" \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO
```

UI 測試靠幾個只有 Debug 版才認的啟動參數塞示範資料，例如 `-rencanUITest`、`-rencanSeed demo`（有量測和修煉的畫面）、`-rencanSeed unstable`（根基不穩）、`-rencanSeed female`、`-rencanHoldCelebration`（慶祝畫面不自動關，給截圖用）。TestFlight 和上架版一律不認。

### 沒有 Mac 怎麼開發

1. 在 Windows 寫 Swift。推之前可以先跑 `node .vibe/tools/dev/swift_check.js ios/Rencan` 粗篩行長、括號、常見 lint 紅燈，真正的檢查還是在 GitHub。
2. 推到 `work/xxx` 分支，等檢查線跑完。
3. 到那次執行的 artifact 下載 `rencan-ui-screenshots`（UI 測試每一步的截圖）和 `rencan-ui-log`（編譯與測試紀錄），看畫面對不對。
4. 要親手點一遍的話，下載 `rencan-sim-app`（模擬器版），丟到 Limrun 的雲端 iPhone 模擬器：`node .vibe/tools/limrun_walk.mjs <rencan-sim.zip> <截圖資料夾>`。要先設 `LIM_API_KEY`。Limrun 照分鐘計費，腳本跑完一定會把機器刪掉。
5. 綠了併進 `main`，`ios.yml` 出 TestFlight，裝到手機上驗震動、Siri、真體脂秤這些模擬器驗不到的東西。

### 商品頁截圖與送審錄影

`.vibe/tools/limrun_store.mjs` 在 Limrun 上拍原圖、錄送審影片（錄影照 `docs/上架文稿.md` 第四節送審備註的步驟走），`.vibe/tools/store_shots.py` 把原圖合成 1320×2868 的商品頁圖，放進 `ios/ci/store/6.9/`，`asc.yml` 的 `media` 再傳上去。截圖上不寫免費、付費、價格（1.0 因為 Guideline 2.3.7 被退過一次）。

### 立繪怎麼來的

六境的人蔘精和妖怪鍋先用 AI 生圖定稿，再拆成背景、鍋、角色、特效幾層做循環動畫，輸出成 mp4 放進 `ios/Rencan/Resources/Portraits/`。生圖提示詞、各境的分圖層試做和後製特效的做法在 `.uiux/人蔘精-生圖-2026-12-09/`。成就貼紙三十張在 `ios/Rencan/Resources/Assets.xcassets/Stickers/`，設計過程在 `.uiux/成就-2026-12-10/`。
