# 境界頁立繪改貼邊整張（排法 C，2026-12-24，work/ui-rework-1223）

- 改了什麼：立繪整張 4:5 貼齊螢幕左右邊、上緣伸到狀態列底下，字那一塊接在圖下面（下面兩角圓角 28），分享鍵變成浮在立繪右上角的圓鈕。橫幅那套（bannerRatio、bannerFocus）刪了，下面寫到橫幅與 `allowsHitTesting(false)` 的幾行已經過時。
- 提交 5b60a53（畫面）、f31d6cb（深色截圖的測試）。檢查線 run 51494124398 全綠：swift-format、SwiftLint、UI 測試 66 條 0 紅。截圖在 main 資料夾的 `.uiux/境界頁調整/立繪滿版-2026-12-24/CI截圖/`。
- 做法：三頁的 TabView 伸到狀態列底下（`PagesView.pages`），分析、設定、境界空狀態由 `tabPage(topInset:)` 各自讓出狀態列。
- 還沒真機看過：左右滑換頁時上緣會不會跳、往下拉回彈時立繪上面露出的底色、立繪影片播起來的樣子、狀態列底色淡入那一小段的手感；深色模式的白色狀態列字、渡劫那張的深色字壓在圖上比較淡。
- 狀態列底色已加（25941e1）：立繪捲過狀態列後，狀態列底下墊一條頁面底色（`RealmView.statusBacking`），立繪下緣離狀態列下緣 24 點內淡入，字不再跟時鐘疊在一起。最低 iOS 17，用 `onGeometryChange` 在 `SteleView` 量立繪下緣。檢查線 run 51510767061 全綠（UI 測試 67 條 0 紅）。一般字級整頁捲到底立繪還蓋著狀態列，那條不會出來，只有最大字級看得到（`rework-realm-today-xxxl`、新加的 `-today-dark-xxxl`，d909222）；小螢幕測試框沒有狀態列，看不到。
- 測試說明已改（6cfd0e6）：`ios.yml` 的 TESTFLIGHT_NOTES 第五點寫成現況。出版用 `gh workflow run ios.yml --ref work/ui-rework-1223`，build 號是 ios.yml 的執行次數，下一次是 60。沒出版、沒併 main。

---
# Handoff：介面重排做進 app，TestFlight 1.2（59）已出、等真機，沒併 main（work/ui-rework-1223，2026-12-24）

- 分支 `work/ui-rework-1223`（從 work/garden-1223 的 5ce67b2 開），已推，沒併 main。
- TestFlight 1.2（59）：多米 2026-12-24 說出，ios.yml run 51458823506 從這條分支出，Apple 狀態 VALID，測試說明已填。沒送 App Store 審核。
- 檢查線 run 51397821645（arm64）全綠：編譯、swift-format、SwiftLint 0 條、UI 測試 65 條 0 紅。
- 規格：`.uiux/介面重排-2026-12-23/規劃.md`（在 main 那個資料夾，沒提交）。截圖十組在同資料夾的 `CI截圖/`，七組傳給多米了。
- 做了什麼：
  - 分頁列改成 境界｜園子｜＋｜分析｜設定，打開落在境界。
  - 園子是真的一頁，分頁列留著；「打關主」固定在底下，沒大招寫「練一組就有一發大招」；園子裡的「記修煉」拿掉。戰場、圖鑑、換土照舊往上蓋。
  - 境界頁：頂列拿掉，宗門收進境界碑；境界碑縮成橫幅、跟「下一期」進度併一張；體組成列右邊「量體組成」；新增「今天」卡；週報入口留著；分享鍵留在右上（多米說要留）。
  - 分析頁：第一層四張結論卡（功法、境界、修煉天數、成就），點進去是第二層；成就入口與紅點從設定搬來。
  - 設定頁：成就卡、園子開關拿掉。舊存檔關著園子的人更新後園子照常出現。

## 下一步從哪繼續

1. 等多米真機看 1.2（59）的回饋。再出版（下一個 build 60）、推 main、併 main 都要先問他。
2. 併的時候注意：這條分支疊在 work/garden-1223 上，園子也還沒併 main。
3. 還沒測：找沒看過 app 的人問四題（題目在規劃檔）。深色模式這次沒另外截圖。

## 自己決定的，多米可能想改

- 境界碑裡宗門一行、根基一行，排成兩行（畫布是一行）。併成一行的話「再 N 天升內門」沒地方放。
- 境界碑的立繪只露一條橫幅（2.4:1），六境各自對齊臉的位置（`SteleView.Metrics.bannerFocus`）。整張立繪會把「今天」卡擠出第一屏。
- 成就的單位寫「張」（畫布寫「個」）。
- 功法第二層照原本內容搬過去，沒有重排。
- 「今天練了幾門」點了彈出當天清單；分析第二層靠左上「‹ 分析」或再點一次分頁列回第一層。
- 園子頁不顯示狀態列；沒大招也進得了戰場。
- 分頁列的字不跟著最大字級放大（上限 xLarge），不然圖示會爆框。
- 檢查線 `ios-check.yml` 預設還是 arm64 的 macos-26，上限拉到 180 分鐘；手動觸發可以選 `runner=macos-26-intel`。

## 坑

- SwiftUI 的 `.clipShape`／`.clipped` 只裁畫面不裁點擊。境界碑橫幅被裁掉的上半段曾蓋住分享鍵，現在整塊 `allowsHitTesting(false)`。
- Intel 機器跑 UI 測試不能當準：同一份程式（1d73d9c）arm64 的 run 51397821645 全綠，Intel 的 run 51397823849 紅 13 條，都是 app 開不起來、找不到視窗這類。arm64 約 45 分鐘，但有時要排一小時。
- 推新提交會擠掉同分支正在跑的那輪。只改文件就在訊息加 `[skip ci]`。
- 出版 `ios.yml` 手動觸發也能選機器（預設 macos-26）。Intel 機器沒拿來出過版，模擬器版會是 x86，要用之前先想 Limrun 那份吃不吃。
- `-rencanTower off` 現在只是測試用的「記完不進戰場」，不再是關園子。
- 最大字級的功法雷達字會疊，是原本就有的，這次沒動。
- 留著沒刪的沒人用程式：`AchievementText.shortLine`、`seeAll`、`AchievementReport.highlights(limit:)`、`TodayListView.emptyText`。

---

# 支援對話（分支 support-chat）：TestFlight 1.2（53）已上傳，等多米真機

> 2026-12-20。分支從 work/weekly-1215 開，沒併 main。下面從「Handoff：TestFlight 1.1（50）」開始是舊的交接，原樣留著。

- 做了什麼：設定頁「支援」第一列多了「支援對話」，寫意見、附一張截圖給多米，回覆出現在同一頁。程式在 `ios/SupportChat/`（幾款 app 共用，跟豆鍵同一份，不要單獨改），接線在 `ios/Rencan/App/SupportChatSetup.swift`。
- 版號 1.2，建置 53，run 50554427206，Apple 處理狀態 VALID。1.1 在 2026-12-13 送審，之後的結果沒有紀錄，所以避開那個版號。
- 機器驗過：ios-check run 50549205279 全綠（送 TestFlight 前的程式，之後只改版號和測試說明）；淺色、深色、最大字級的截圖看過。

## 真機要測

- [ ] 送一則文字，看到「已送出」，多米的後台收得到，app 顯示人蔘修煉
- [ ] 附一張截圖送出，點縮圖能放大
- [ ] 多米在後台回覆後，對話頁開著時自己出現；關掉 app 再打開，設定頁那一列寫「1 則新回覆」
- [ ] 讀完回到設定頁，新回覆的字消失
- [ ] 開飛航模式送一則，出現「沒送出去，點一下重試」；關掉飛航再點，只送出一則
- [ ] 同時回報兩個問題，清單分成兩列，各自的對話沒有混在一起
- [ ] 打字時輸入框和傳送鈕在鍵盤上面，中文選字時也是

## 送審 1.2 之前要改（現在都還沒改）

app 現在會連 domyweb.org，下面這些「不連網」「不蒐集資料」的說法已經不對：

- [ ] `docs/上架文稿.md`：英文審核備註的「The app makes no network requests」（254 行）、中文對照（278 行）、隱私結論「選不蒐集資料」（365 行）、勾選清單（389、394 行）；審核備註要寫支援對話在哪裡、送出什麼
- [ ] `docs/上架隱私填寫清單.md`：結論、問卷答案、審核備註草稿
- [ ] App Store Connect 的 App 隱私權問卷，照 `ios/Rencan/PrivacyInfo.xcprivacy` 已經申報的四項填
- [ ] `docs/隱私政策.md` 和 domyweb.org 上的隱私政策、支援頁、產品頁
- [ ] `ios/ci/asc_listing.json` 的 versionString 還是 1.1，送 1.2 時要改

---

# Handoff：TestFlight 1.1（50）已上傳（功法雷達分四排＋成就＋天梯描述），等多米真機

> 產出時間：2026-12-13 晚。這個資料夾在 main（已推到 0864b5c，跟 origin 同步）。程式改在暫存 clone：`C:\Users\fcharlie\AppData\Local\Temp\claude\s\783232638808\scratchpad\home-clone`（分支 work/home-1212）。上一份備份在 `handoff/archive/HANDOFF-2026-12-13-成就與天梯前.md`。

## ✅ 這次做完的（都在 work/home-1212）
- 成就畫面照 E:\豆鍵 改：深棕底、大貼紙、沒拿到是剪影加金色進度環、詳情可拖著轉加反光（decfe81 起）。
- 分析頁不寫修為：修為來源三格拿掉、突破紀錄右邊寫當天 FFMI、天梯改白話描述（Realm.plainNote：築基「還是小菜雞」…飛升「練到天花板了」；summary 留給慶祝畫面）。多米選的：境界照舊用修為算。
- B 槓鈴圖示 cherry-pick 進來（5dc57ef）。TestFlight 1.1（48）已上傳（5b49a89，run 49044769519）。
- 功法雷達十九門太擠：設計畫布 https://claude.ai/artifact/7KXfUrjzmXfNuZUwwDKq3d 三個方向，多米選 A（上面四顆按鈕腿／推／拉／居家，一次畫一排，下面小表列四排最高等級，點列切換）。
- 本機 main 推到 0864b5c：妖怪鍋各版程式與說明（輕量版，試做圖 1.4 GB 留本機、mp4 照 .git/info/exclude 不進 git、fx.py 照舊不提交）。

## 🔄 下一步
0. 2026-12-13 晚已完成：功法雷達分四排 8134600 CI 綠，TestFlight 1.1（50）已上傳（run 49097867805，頭 5553485）。下面 1、2 已做完，只剩等多米真機回饋；沒併 main。

1. 有一個子代理正在 clone 裡做「功法雷達分四排」，推上 work/home-1212 後等 ios-check。新會話先看 `gh run list --branch work/home-1212 --limit 3`，以及 clone 的 `git log -3`，確認雷達那顆提交在不在、CI 綠沒綠。紅了就照錯誤修（坑：多行陣列 swift-format 要尾逗號、SwiftLint 不准，一律寫一行；Python 改檔要保持 LF）。
2. **多米已經說：檢查通過後出 TestFlight。** 綠了就改 `.github/workflows/ios.yml` 的 TESTFLIGHT_NOTES（這版多了：功法雷達分四排，一次看一排），提交帶 [skip ci] 推上，再 `gh workflow run ios.yml --ref work/home-1212`，等完回報版號（下一個應該是 49）。
3. 拿 CI 截圖（`gh run download <id> -n rencan-ui-screenshots`）的功法段給多米看。
4. 都沒併 main；多米真機試過再說。

## 限制
動 app 程式前先讀 `.vibe/規矩檔.md`；改程式用暫存 clone，不切這裡的分支；repo 是公開的。`gh run watch` 一律 `--interval 120`。
