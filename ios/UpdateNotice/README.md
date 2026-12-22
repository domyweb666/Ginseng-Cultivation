# 更新提示（UpdateNotice）

App Store 上有新版本時，app 裡跳一張可以關掉的提示卡，按鈕開 App Store 的頁面。更新完第一次打開，跳一張「新功能」卡。設定頁有一個「產品更新」開關，關掉就不查。

這個資料夾自成一包，不用 app 自己的型別。bundle id、國家、顏色、字型、新功能的文字都由外面傳進來，所以可以整個資料夾複製到別款 app。

## 規則

- 查詢：app 啟動後在背景問 `https://itunes.apple.com/lookup?bundleId=…&country=…`，逾時 10 秒，不擋開啟畫面。只帶 bundle id 和國家，沒有使用者的資料。
- 每天最多查一次。記的是使用者所在時區的日曆日，查成功或失敗都算查過。
- 同一個版本只提示一次。卡片一顯示就記下來，按「前往 App Store」「之後再說」或右上角關閉都一樣；之後出了更新的版本才再跳。
- 查不到就算了：沒網路、逾時、回應讀不懂、還沒上架（`resultCount` 是 0），都不顯示任何東西，也不重試，等明天。
- 版本號用「.」切開逐段比數字，缺的段當 0。1.10 大於 1.9，1.2 等於 1.2.0。有一段不是數字就當作比不了，不提示。
- 「新功能」卡：每次啟動比「上次開啟時的版本」和現在的版本。現在比較新、而且這一版有寫文字，才顯示一次。
- 全新安裝不顯示「新功能」。沒有「上次開啟時的版本」紀錄時，由 app 告訴這一包「這支手機上有沒有舊資料」：有就當作剛更新完，沒有就是全新安裝。
- 「產品更新」開關預設開。關掉時不查詢、不跳「有新版本」；「新功能」卡不受影響，它不連網。
- 兩張卡都蓋在畫面最上面，一次只出一張，先出「新功能」。

## 檔案

| 檔案 | 內容 |
|---|---|
| `UpdateNoticeVersion.swift` | 版本號比較 |
| `UpdateNoticeRules.swift` | 今天要不要查、這一版要不要提示、要不要顯示新功能 |
| `UpdateNoticeLookup.swift` | 查詢網址怎麼組、回應怎麼讀 |
| `UpdateNoticeFetch.swift` | 真的去連網的那一下，整包只有這裡連網 |
| `UpdateNoticeConfig.swift` | 設定、樣式、是不是測試版、畫面上的字、版面數字 |
| `UpdateNoticeCenter.swift` | 存在 UserDefaults 的紀錄、要顯示哪一張卡、測試開關的三個動作 |
| `UpdateNoticeViews.swift` | 兩張卡的畫面 |
| `UpdateNoticeDebugSection.swift` | 設定頁最下面的測試開關 |

前三個檔只用 Foundation。人蔘修煉在 `ios/Package.swift` 把它們包成一個只給測試用的套件，檢查線在 Linux 跑 `swift test --package-path ios`，測試在 `ios/UpdateNoticeTests/`。

## 測試開關

`UpdateNoticeDebugSection` 有三顆按鈕：

- 模擬有新版本：假裝 App Store 上有比現在高一版的版本，不管今天查過沒、這一版提示過沒，馬上跳提示卡。
- 模擬剛更新完：馬上跳「新功能」卡。這一版還沒寫文字就用示範句。
- 清除更新提示紀錄：清掉「今天查過了」「這一版提示過了」「上次開啟的版本」。

放不放由 app 決定，用 `UpdateNoticeBuild.isTestBuild` 判斷：Xcode 直接裝的 Debug 版，和收據檔名是 `sandboxReceipt` 的 TestFlight 版才是 true。App Store 下載的正式版是 false。

## 每次發版要改哪裡

1. 版本號照平常升（Xcode 的 `MARKETING_VERSION`）。
2. 在 app 的新功能文字檔加這一版的一段（人蔘修煉是 `ios/Rencan/App/WhatsNewNotes.swift`）。不加就不跳「新功能」卡。

這一包本身不用改。

## 搬到別款 app

1. 把整個 `UpdateNotice/` 資料夾複製到那款 app，只放主 app 的 target。`README.md` 不要放進 target。
2. 在那款 app 寫一個像人蔘修煉 `App/UpdateNoticeSetup.swift` 的檔：
   - `UpdateNoticeConfig`：bundle id、國家（`tw`）、app 名字、存檔 key 的前綴（每款 app 用自己的）、現在的版本（`UpdateNoticeConfig.bundleVersion`）、新功能文字。
   - `UpdateNoticeStyle`：顏色和字型，從那款 app 自己的設計代號接。
3. app 進入點建一個 `UpdateNoticeCenter(config:defaults:)`，最外層的畫面掛 `.modifier(UpdateNoticeOverlay(center:style:))`，啟動時呼叫一次 `await center.start(isExistingUser:)`。
4. 設定頁放一個開關，用 `@AppStorage(UpdateNoticeRecords.enabledKey(keyPrefix:))` 讀寫，預設 true，標題用 `UpdateNoticeText.settingsTitle`。
5. 設定頁最下面，`UpdateNoticeBuild.isTestBuild` 是 true 時放 `UpdateNoticeDebugSection(center:style:storeURL:)`。
6. 那款 app 如果寫過「不連網」，隱私權說明和審核備註要跟著改。這個查詢不帶使用者資料，App Store 隱私標籤不用加項目。
