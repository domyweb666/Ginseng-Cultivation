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
