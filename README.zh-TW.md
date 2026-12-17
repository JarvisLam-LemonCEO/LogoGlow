<p align="center">
  <img src="docs/app-icon.png" width="120" alt="LogoGlow 應用程式圖示">
</p>
<h1 align="center">LogoGlow</h1>
<p align="center"><strong>讓 MacBook Pro 的發光 Apple 標誌展現更多可能。</strong></p>
<p align="center">原生 macOS 選單列燈光控制工具，提供可自訂的燈光效果、音訊感應及手動亮度控制。</p>
<p align="center"><a href="README.md">English</a> · <strong>繁體中文</strong> · <a href="README.zh-CN.md">简体中文</a></p>
<p align="center"><a href="https://github.com/JarvisLam-LemonCEO/LogoGlow/releases/latest">下載</a> · <a href="#functions">功能</a> · <a href="#gallery">畫面截圖</a> · <a href="#personalize">個人化</a> · <a href="#updates">更新</a> · <a href="#troubleshooting">疑難排解</a></p>
<p align="center"><strong>v2.3.1</strong> · macOS 14.2+ · Apple Silicon／相容的發光標誌硬體 · 免費，無訂閱</p>

> **候選發行版本：** LogoGlow 使用未公開的 CoreBrightness 與上蓋控制介面。截圖為實際 v2.3.0 介面，並不代表所有實體燈光模式都能在每部 Mac 上運作。音樂權限、LED 行為、無外接螢幕的合蓋操作及 DMG 安裝仍需硬體驗證。LogoGlow 為獨立專案，與 Apple 或 Backglow 無隸屬關係。

## v2.3.1 修正

- 新增合蓋與睡眠的暫時硬體關燈保護。兩項合蓋燈光功能均關閉時，背景喚醒不會授權亮燈。
- 移除合蓋清理時的增亮指令，保留已選模式，確認開蓋及內建螢幕喚醒後才恢復。
- 新增上蓋及睡眠診斷與回歸測試；一般燈光模式不會新增保持喚醒的要求。仍須於實體 Mac 驗證。

## v2.3.0 新功能

新增 12 種動畫圖樣：極光（Aurora）、螢火蟲（Firefly）、彗星（Comet）、海浪（Ocean）、三重脈衝（Triple Beat）、禪意（Zen）、階梯（Staircase）、餘暉（Afterglow）、雨滴（Raindrop）、餘燼（Ember）、鐘擺（Pendulum）及瀑流（Cascade）。共有 25 種動畫圖樣，適用時另有恆亮選項。

| 圖樣 | 效果 |
| --- | --- |
| Aurora | 極光：柔和交疊的波浪 |
| Firefly | 螢火蟲：短促的亮光 |
| Comet | 彗星：明亮脈衝與漸弱尾光 |
| Ocean | 海浪：有節奏的起伏 |
| Triple Beat | 三重脈衝：三次脈衝後停頓 |
| Zen | 禪意：緩慢柔和的呼吸 |
| Staircase | 階梯：逐級增加亮度 |
| Afterglow | 餘暉：快速亮起後緩慢淡出 |
| Raindrop | 雨滴：重複柔和脈衝 |
| Ember | 餘燼：細微閃爍光芒 |
| Pendulum | 鐘擺：對稱三角波週期 |
| Cascade | 瀑流：逐次減弱的脈衝 |

| 功能 | 新設定 |
| --- | --- |
| Music 5.0 | 512 點 FFT、16 頻帶即時頻譜、以頻譜變化輔助節拍偵測。 |
| 麥克風 2.0 | 噪音閘限、靈敏度及反應時間。 |
| 心跳 2.0 | BPM、脈衝強度、單／雙／三重節奏。 |
| 呼吸 2.0 | 吸氣、屏息、呼氣時間。 |
| 電池 2.0 | 自訂電量 0%、50%、100% 的亮度及插值曲線。 |
| 充電 2.0 | 充電中與充電完成的不同圖樣，暫停充電時恆亮。 |
| 睡眠燈 2.0 | 自訂亮度及呼吸週期，維持既有安全限制。 |
| 專注 2.0 | 單次計時或番茄鐘專注、短休息及長休息時段。 |
| 倒數計時 2.0 | 暫停、繼續、重新開始及具名計時器預設。 |
| 迎賓燈 2.0 | 分別設定啟動、解鎖及開蓋圖樣，共用持續時間。 |

使用主選單的滑桿圖示開啟設定。新設定會自動儲存並包含於偏好備份。新版本仍須在 Mac 上驗證實體 LED 反應及音訊權限。下方截圖展示 v2.3.0 的實際介面。


## 安裝

### 使用 DMG 安裝

1. 前往 [**Releases 發行頁面**](https://github.com/JarvisLam-LemonCEO/LogoGlow/releases)，如已發佈，下載 `LogoGlow-2.3.1-arm64.dmg`。
2. 先結束舊版 LogoGlow，再開啟磁碟映像檔，將 LogoGlow 拖曳至「應用程式」資料夾。
3. 啟動 LogoGlow，點選選單列中的實心燈泡圖示。
4. 開啟主電源開關並選擇燈光模式。按 **?** 開啟內建模式指南。

本機建置採用臨時簽署（ad-hoc），未經 Apple 公證。請勿停用 Gatekeeper 或 SIP，只安裝來自可信來源的軟體。如果發行版本沒有 DMG，請參考[從原始碼建置](#build)。

<a id="functions"></a>

## 應用程式功能

LogoGlow 提供一個主電源開關、獨立亮度滑桿，以及簡潔的互斥效果開關。關閉效果後回到恆亮模式。可調整的功能旁有滑桿圖示，可開啟專屬設定頁。主電源開關僅顯示於主選單。以滑鼠右鍵點選選單列圖示可使用電源及暫停操作。

| 分類 | 功能 | 說明 |
| --- | --- | --- |
| 基本 | **恆亮／關閉（Steady / Off）** | 保持固定亮度或持續關閉標誌燈光。 |
| 基本 | **跟隨螢幕亮度** | 同步內建螢幕亮度，包括 F1/F2 亮度鍵；關閉後恢復手動控制。 |
| 基本 | **電池** | 自訂三點電量與亮度曲線。 |
| 基本 | **充電** | 充電中及充電完成圖樣可分別設定；暫停充電恆亮，拔除電源時變暗。 |
| 合蓋燈光 | **合蓋亮燈** | Mac 合蓋且維持喚醒時保持恆亮，支援電源或電池，受安全限制。實驗性功能。 |
| 合蓋燈光 | **睡眠燈** | 合蓋但仍喚醒時柔和呼吸。實驗性功能，並非真正睡眠中的燈光。 |
| 效果 | **呼吸** | 可調吸氣、屏息及呼氣時間。 |
| 效果 | **心跳** | 自訂 BPM、強度及節奏。 |
| 效果 | **音樂** | 隨系統音訊、節拍、漸強及高潮反應；五種回應風格、頻段增益、估算 BPM、延遲、靜音行為及音訊預設。 |
| 效果 | **麥克風** | 依環境聲音反應，需麥克風權限。 |
| 效果 | **圖樣** | 25 種動畫波形、時間與亮度設定、具名預設和 JSON 匯入／匯出。 |
| 摩斯密碼 | **摩斯密碼播放器** | 輸入訊息，按播放／停止，或選擇重複播放；可從滑桿圖示調整時間。 |
| 燈光選項 | **夜間模式** | 依時段限制最高亮度，保留目前效果。 |
| 燈光選項 | **迎賓燈** | 啟動、解鎖或開蓋時播放短暫可自訂動畫。 |
| 燈光選項 | **鎖定燈** | 鎖定且喚醒時播放可自訂效果，不阻止睡眠。 |
| 活動 | **倒數計時** | 小時、分鐘、秒鐘及可選完成動畫。 |
| 活動 | **效能** | 反映 CPU 使用率。 |
| 活動 | **專注** | 專注計時期間逐漸變暗，完成時脈衝提示。 |
| 活動 | **進度** | 顯示可信的本機腳本或捷徑所回報的進度。 |
| 活動 | **會議** | 本機整合回報會議進行中時亮燈。 |
| 活動 | **通知** | 為本機通知訊號自訂燈光風格、時間及亮度，包含測試燈光按鈕。 |

**其他控制：** 登入時啟動、可自訂 Option–Command 快捷鍵、選單列圖示、跟隨系統淺色／深色外觀、英文／繁體中文／簡體中文、燈光設定檔、偏好設定匯入／匯出、暫停、可搜尋的模式指南及硬體診斷。音訊分析在本機執行，不錄音或傳輸。進度、會議及通知功能需要明確的本機訊號，不會自動監控其他應用程式或通知中心。

<a id="gallery"></a>

## 畫面截圖

以下 23 張不重複的原始截圖展示 LogoGlow **v2.3.0** 在 macOS 深色外觀下的介面。點選縮圖可開啟原始 844 × 1544 PNG 圖片。完整選單以三個捲動位置呈現。各語言版本共用英文介面截圖，並附上本地化說明。截圖僅供介面參考，不代表實體 LED 效果或硬體相容性測試。

### 主選單 — 完整模式

| 亮度與合蓋燈光 | 燈光選項與效果 | 摩斯密碼與活動 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/full-essentials.png"><img src="docs/screenshots/v2.3.0/full-essentials.png" width="230" alt="LogoGlow v2.3.0 — 亮度與合蓋燈光"></a> | <a href="docs/screenshots/v2.3.0/full-effects.png"><img src="docs/screenshots/v2.3.0/full-effects.png" width="230" alt="LogoGlow v2.3.0 — 燈光選項與效果"></a> | <a href="docs/screenshots/v2.3.0/full-activity.png"><img src="docs/screenshots/v2.3.0/full-activity.png" width="230" alt="LogoGlow v2.3.0 — 摩斯密碼與活動"></a> |

### 精簡選單與個人化

| 精簡模式 | 自訂精簡選單 | 應用程式設定 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/compact-menu.png"><img src="docs/screenshots/v2.3.0/compact-menu.png" width="230" alt="LogoGlow v2.3.0 — 精簡模式"></a> | <a href="docs/screenshots/v2.3.0/customize-compact-menu.png"><img src="docs/screenshots/v2.3.0/customize-compact-menu.png" width="230" alt="LogoGlow v2.3.0 — 自訂精簡選單"></a> | <a href="docs/screenshots/v2.3.0/app-settings.png"><img src="docs/screenshots/v2.3.0/app-settings.png" width="230" alt="LogoGlow v2.3.0 — 應用程式設定"></a> |

### 電源與合蓋燈光

| 電池 2.0 — 亮度曲線 | 充電 2.0 — 獨立效果 | 睡眠燈 2.0 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/battery.png"><img src="docs/screenshots/v2.3.0/battery.png" width="230" alt="LogoGlow v2.3.0 — 電池 2.0 — 亮度曲線"></a> | <a href="docs/screenshots/v2.3.0/charging.png"><img src="docs/screenshots/v2.3.0/charging.png" width="230" alt="LogoGlow v2.3.0 — 充電 2.0 — 獨立效果"></a> | <a href="docs/screenshots/v2.3.0/sleep-light.png"><img src="docs/screenshots/v2.3.0/sleep-light.png" width="230" alt="LogoGlow v2.3.0 — 睡眠燈 2.0"></a> |

### 排程與事件燈光

| 夜間模式 | 迎賓燈 2.0 | 鎖定燈 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/night-mode.png"><img src="docs/screenshots/v2.3.0/night-mode.png" width="230" alt="LogoGlow v2.3.0 — 夜間模式"></a> | <a href="docs/screenshots/v2.3.0/welcome-light.png"><img src="docs/screenshots/v2.3.0/welcome-light.png" width="230" alt="LogoGlow v2.3.0 — 迎賓燈 2.0"></a> | <a href="docs/screenshots/v2.3.0/lock-light.png"><img src="docs/screenshots/v2.3.0/lock-light.png" width="230" alt="LogoGlow v2.3.0 — 鎖定燈"></a> |

### 呼吸與音訊效果

| 呼吸 2.0 | 心跳 2.0 | Music 5.0 — FFT 頻譜 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/breathe.png"><img src="docs/screenshots/v2.3.0/breathe.png" width="230" alt="LogoGlow v2.3.0 — 呼吸 2.0"></a> | <a href="docs/screenshots/v2.3.0/heartbeat.png"><img src="docs/screenshots/v2.3.0/heartbeat.png" width="230" alt="LogoGlow v2.3.0 — 心跳 2.0"></a> | <a href="docs/screenshots/v2.3.0/music.png"><img src="docs/screenshots/v2.3.0/music.png" width="230" alt="LogoGlow v2.3.0 — Music 5.0 — FFT 頻譜"></a> |

### 麥克風、圖樣與摩斯密碼

| 麥克風 2.0 | 圖樣 — 波形編輯器 | 摩斯密碼 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/mic.png"><img src="docs/screenshots/v2.3.0/mic.png" width="230" alt="LogoGlow v2.3.0 — 麥克風 2.0"></a> | <a href="docs/screenshots/v2.3.0/pattern.png"><img src="docs/screenshots/v2.3.0/pattern.png" width="230" alt="LogoGlow v2.3.0 — 圖樣 — 波形編輯器"></a> | <a href="docs/screenshots/v2.3.0/morse-code.png"><img src="docs/screenshots/v2.3.0/morse-code.png" width="230" alt="LogoGlow v2.3.0 — 摩斯密碼"></a> |

### 計時器與通知

| 專注 2.0 — 番茄鐘選項 | 倒數計時 2.0 — 計時器預設 | 通知（維持原有功能） |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/focus.png"><img src="docs/screenshots/v2.3.0/focus.png" width="230" alt="LogoGlow v2.3.0 — 專注 2.0 — 番茄鐘選項"></a> | <a href="docs/screenshots/v2.3.0/countdown.png"><img src="docs/screenshots/v2.3.0/countdown.png" width="230" alt="LogoGlow v2.3.0 — 倒數計時 2.0 — 計時器預設"></a> | <a href="docs/screenshots/v2.3.0/notifications.png"><img src="docs/screenshots/v2.3.0/notifications.png" width="230" alt="LogoGlow v2.3.0 — 通知（維持原有功能）"></a> |

### 更新與模式指南

| 手動更新 | 可搜尋的模式指南 |
| :---: | :---: |
| <a href="docs/screenshots/v2.3.0/updates.png"><img src="docs/screenshots/v2.3.0/updates.png" width="230" alt="LogoGlow v2.3.0 — 手動更新"></a> | <a href="docs/screenshots/v2.3.0/mode-guide.png"><img src="docs/screenshots/v2.3.0/mode-guide.png" width="230" alt="LogoGlow v2.3.0 — 可搜尋的模式指南"></a> |

舊版截圖保留於 `docs/screenshots/` 及 [`docs/screenshots/v2.2.7/`](docs/screenshots/v2.2.7/)，供歷史參考。本次提供的精簡選單自訂截圖有兩張完全相同，因此僅展示一張。下方個人化章節仍說明完整選單自訂方式，但本次未提供該頁面的新版專屬截圖。


<a id="personalize"></a>

## 個人化主選單

| 功能 | 使用方式 |
| --- | --- |
| 完整／精簡（Full / Compact） | 在主標題下方切換。兩者列高、間距、圖示與標誌預覽相同，精簡模式最多顯示六項自選燈光功能。 |
| 自訂完整選單 | 齒輪 → 自訂主選單。拖曳握把或名稱移動功能，勾選方塊控制顯示或隱藏。 |
| 自訂精簡選單 | 齒輪 → 自訂精簡選單，或精簡主畫面的按鈕。最多選六項；先取消一項才能加入另一項，可拖曳排序。 |
| 動畫排序 | 按住握把或名稱並垂直移動，卡片隨游標移動，其餘列以動畫重新排列，放開滑鼠儲存。支援減少動態效果。 |
| 即時預覽 | 顯示目前標誌回饋；圖樣及通知另有獨立畫面模擬。 |
| 模式指南 | 按 **?**，以英文或所選中文搜尋功能名稱或說明，點選整列展開內容。 |

完整與精簡配置分開儲存。隱藏功能不會停用其燈光。切換完整模式可操作精簡模式中未顯示但仍啟用的功能。主電源、亮度滑桿及全域控制不計入六項限制。

<a id="updates"></a>

## 檢查更新

開啟 **齒輪 → 更新 → 立即檢查（Check now）**。如有較新的穩定版本，LogoGlow 顯示更新提示、發行說明及更新按鈕，按下即可在瀏覽器開啟對應的 GitHub 發行頁面。請手動下載並安裝 DMG。不需要背景檢查、預覽版本、自動安裝或 GitHub 存取權杖。

更新程式優先讀取小型[發行資訊檔](https://github.com/JarvisLam-LemonCEO/LogoGlow/releases/latest/download/LogoGlow-update.json)，必要時才使用 GitHub REST API。若 API 暫時受到限制，使用「開啟發行頁面」直接前往下載頁。僅支援 API 的舊版本可能需要先手動升級一次。

### 發佈版本（維護者）

在相容 Mac 建置及測試，執行 `bash package.sh && open dist`，將以下**三個檔案**附加到同一個 GitHub Release：

- `LogoGlow-2.3.1-arm64.dmg` — Apple Silicon 安裝檔。
- `LogoGlow-2.3.1-arm64.dmg.sha256` — 校驗碼。
- `LogoGlow-update.json` — 版本、安裝檔資訊及應用程式內發行說明；不可更改檔名。

打包前編輯 `release-notes.md`。使用相符標籤 `v2.3.1`，完成測試後才以正式版本發佈，並選擇 **Set as latest release**。資訊檔描述預定的安裝檔，並非加密簽章或已上傳的獨立證明。預設建置已包含儲存庫位址，無需 GitHub CLI。

## 詳細文件及版本沿革

以下保留現行功能、建置、隱私與安全說明；歷史版本內容以摘要呈現，完整逐項歷史紀錄請參閱 [英文 README](README.md)。較新版本的行為優先於早期版本。

| 版本 | 主要變更 |
| --- | --- |
| 2.2.7 | 移除所有設定滑桿的原生刻度點，保留範圍、增量、數值及輔助使用標籤。主亮度滑桿維持連續且無刻度。 |
| 2.2.6 | 兩個選單編輯器改用原生 AppKit 滑鼠追蹤。拖曳時預覽排序，放開才儲存，切換頁面取消未完成預覽。嘗試邊緣捲動；若無法自動捲動，可用滾輪或觸控式軌跡板。 |
| 2.2.5 | 精簡與完整模式統一圖示、列高、間距、預覽及面板高度。拖曳時列移動動畫、藍色外框和方向箭頭；此版移動時即儲存，2.2.6 改為放開時儲存。減少動態效果設定保留排序及方向提示。 |
| 2.2.4 | 新增獨立精簡選單配置，最多六項，預設跟隨螢幕亮度、電池、充電、呼吸、音樂、圖樣。兩種配置各自儲存，包含於備份。主開關等不計入限制。 |
| 2.2.3 | 完整／精簡切換移至主畫面，設定及指南不受影響。整列可點選，六點握把、圓角卡片及可見性勾選方塊。 |
| 2.2.2 | 優先使用公開 JSON 發行資訊檔，不消耗 REST API 配額；HTTP 403/429 依回應標頭設定持久重試期限。仍可手動查資訊檔或開啟發行頁。 |
| 2.2.1 | 初版精簡介面、拖放排序、可搜尋的模式指南及雙中文翻譯；後續已統一介面大小。 |
| 2.2.0 | 自訂主選單、即時動畫預覽、啟動時恢復上次模式、擴充雙中文翻譯、應用程式內發行說明。 |
| 2.1.5 | 專屬更新頁與提示點，移除自動檢查及預覽版本選項，僅有實際設定的功能顯示滑桿圖示。 |
| 2.1.4 | 主亮度滑桿移除刻度點。 |
| 2.1.3 | 內嵌預設 GitHub 儲存庫，檢查最多 100 個公開發行版本，顯示版本、檢查時間及網路錯誤。現行版本只接受有 DMG 的穩定發行。 |
| 2.1.2 | 模式指南僅提供說明；獨立模式設定頁，倒數支援 HH:MM:SS，舊分鐘設定相容。 |
| 2.1.x | 夜間模式、迎賓燈、鎖定燈、倒數、Music 4.0、新圖樣、個人化及捷徑整合。 |
| 2.0.0 | 移除 Smart、Automatic 及其規則；舊模式遷移至恆亮，保留內部原生復原。手動更新、CI 建置及選用簽署公證流程。 |
| 1.1.5 | 安裝至應用程式後首次啟動嘗試註冊登入項目一次；保留現有註冊及使用者停用選擇。 |
| 1.1.4 | 登入項目實際狀態、待批准及錯誤提示；可開啟系統登入項目。 |
| 1.1.3 | 主電源僅在主畫面顯示。 |
| 1.1.2 | 實心燈泡選單列圖示。 |
| 1.1.1 | 黑色 MacBook 發光標誌圖示，保留 PNG 及 ICNS 資源。 |
| 1.1.0 | 跟隨螢幕亮度，保留獨立滑桿；整合先前的圖樣、通知、摩斯密碼及音訊權限修正。 |
| 1.0.8 | 改用僅音訊的 Core Audio taps，顯示輸入音量與狀態。 |

## 進階燈光功能

- **夜間模式：** 指定時段（含跨午夜）的獨立亮度上限；起訖小時相同時停用排程。由主選單開啟並使用滑桿圖示設定。
- **迎賓燈：** 啟動、解鎖或開蓋時播放可設定短圖樣，結束後恢復所選效果。
- **鎖定燈：** 鎖定且系統與顯示器仍喚醒時運作，不建立防止睡眠的 assertion。一般睡眠、手動關閉、螢幕全暗與安全限制優先。
- **倒數計時：** 可設定 1 秒至 23 小時 59 分 59 秒；零值可編輯但不能啟動。時間經過時變暗，完成播放 12 秒動畫，然後進入微亮閒置。切換模式本身不啟動計時器，切換頁面不停止計時。
- 不提供 Network Activity、Thermal Light、Camera Light、Disk Activity、Smart 或 Automatic 使用者模式；保留 CPU 效能及合蓋溫度防護。

### Music 5.0

音樂編輯器包含 Adaptive、Bass、Rhythm、Ambient、Drop 五種回應風格，全頻／低頻／中頻／高頻選擇，靈敏度及獨立頻段增益（0–2×）、估算 BPM、節拍同步開關、正向延遲補償（0–500 ms）、三頻段即時音量及具名音訊預設。三頻段讀數為近似包絡；Music 5.0 另有 512 點 FFT 與 16 頻帶即時圖表。節拍以啟發式方法估算；延遲只能增加等待時間，無法預測未來音訊。靜音時可選恆亮、變暗或接近關閉（最低支援 PWM，非硬體斷電，以便繼續擷取）。音訊在本機分析，不錄音。Core Audio 權限及 LED 反應需裝置測試。

### 燈光圖樣

原有十三種圖樣（另加上述 12 種新圖樣）：Breathe（呼吸）、Heartbeat（心跳）、Wave（波浪）、Double pulse（雙脈衝）、Single pulse（單脈衝）、Slow rise（緩升）、Beacon（信標）、Lighthouse（燈塔）、Echo（回聲）、Candlelight（燭光）、Ripple（漣漪）、Slow Fade（慢速淡出）、Twin Wave（雙波浪）。

| 新圖樣 | 效果 |
| --- | --- |
| Lighthouse | 一次較長的平滑掃亮 |
| Echo | 逐漸減弱的脈衝 |
| Candlelight | 可重複循環中的柔和不規則變化 |
| Ripple | 漸強波浪 |
| Slow Fade | 由亮至暗，然後開始新循環 |
| Twin Wave | 兩個不同亮度的波浪 |

原有圖樣仍可用於圖樣、通知、迎賓燈、鎖定燈及倒數。v2.3.0 新增的十二種圖樣可用於圖樣、充電、迎賓燈、鎖定燈及倒數；通知維持原有選項（含恆亮）。

### 個人化及偏好設定

開啟 **應用程式設定 → 個人化 → 外觀與語言**，選擇英文、繁體中文、簡體中文或系統語言。應用程式選單、編輯器、指南、教學、輔助使用標籤、偏好設定對話框及已知狀態訊息均已本地化。系統錯誤與發行說明保留原語言，原生對話框跟隨 macOS。選單列可選實心燈泡、LED、Apple、太陽或月亮圖示。全域切換鍵可選 Option–Command + L/G/B/P/K；快捷鍵衝突可能導致註冊失敗。設定檔儲存目前模式、亮度、螢幕同步、圖樣、摩斯密碼與音樂；不會開啟涉及權限的整合，也不會改變合蓋、鎖定、夜間安全政策。

匯入／匯出經驗證且具版本的 JSON 偏好設定。匯入及重設須確認並結束程式，重新開啟生效。備份含設定檔及調整值，不會自動恢復系統權限或登入註冊；合蓋保持喚醒與本機腳本控制須重新確認。重設不改變系統權限或登入項目。首次啟動教學會顯示至關閉為止。右鍵或 Control 點選選單列圖示可開關、暫停 15／30 分鐘、恢復及結束。暫停使用暫時硬體關閉並可恢復，不阻止睡眠。預覽畫面更新與硬體控制分離（早期版本約每秒八次畫面更新）；未測量實際節能效果。

### macOS 捷徑

先開啟 **應用程式設定 → 本機整合**。在捷徑 App 建立「開啟 URL」動作，可使用以下網址（無需 Python）：

- `logoglow://toggle`
- `logoglow://brightness?value=50`
- `logoglow://mode?value=Pattern`
- `logoglow://pause?value=15`
- `logoglow://resume`

必須明確允許本機整合；URL 不選擇音訊擷取或摩斯密碼。允許後，任何本機應用程式均可呼叫。CLI 亦可使用。

**原生 App Intents（實驗性替代建置）：** 安裝完整 Xcode 及 XcodeGen 後，執行 `LOGOGLOW_NATIVE_SHORTCUTS=1 bash package.sh` 產生 Xcode target、建置 Toggle 與 Brightness 動作、檢查 App Intents 中繼資料及打包。請於安裝後在捷徑測試。Linux 驗證環境未編譯此建置。

<a id="build"></a>

## 在 Mac 上建置及安裝

1. 結束舊版 LogoGlow 及其他標誌控制工具。如果舊應用程式仍控制淡入淡出，可先使用其 Automatic 模式。避免同時運行兩個控制器。
2. 解壓縮 ZIP，在終端機輸入 `cd `，把 `LogoGlow-v2.3.1` 資料夾拖進終端機，再按 Return。
3. 如未安裝 Apple 命令列工具，執行 `xcode-select --install`。
4. 建置並開啟：

```sh
bash build.sh && open build/LogoGlow.app
```

如需 DMG：

```sh
bash package.sh
open dist/LogoGlow-2.3.1-$(uname -m).dmg
```

結束舊版後拖曳至應用程式資料夾取代。依 Mac 架構原生建置，採用本機 ad-hoc 簽署，非 Developer ID 簽署或公證。ZIP 不包含實際 macOS 執行檔或 DMG。請勿停用 Gatekeeper 或 SIP。最低部署版本為 macOS 14.2，實體效果需要相容硬體與私有 API。如編譯失敗，保留完整終端機輸出。

### 設定更新來源

預設儲存庫為 `JarvisLam-LemonCEO/LogoGlow`，即使 ZIP 沒有 Git 資料也適用。一般建置執行 `bash package.sh`。明確環境變數或 CI 儲存庫優先。選用覆寫：

```bash
LOGOGLOW_GITHUB_REPOSITORY=YOUR_USERNAME/LogoGlow bash package.sh
```

請用有效 `owner/repository` 取代預留字串；無效位址會停止建置。GitHub Actions 自動設定。JSON 使用指定最新正式版；無有效資訊檔時 API 會比較最近 100 個發行版本，選擇具有上傳 DMG 的最高合格數字版本。排除草稿及預覽版本；標籤使用 `vMAJOR.MINOR.PATCH`。使用 GitHub 網頁上傳 DMG、校驗碼、資訊檔並在適當時設定最新版本。手動下載安裝，不需 Git 指令。不得僅為讓更新程式找到版本而將未測試建置標為穩定版。

### Developer ID 發佈（選用）

依 Apple 指引取得 Developer ID Application 憑證，安裝至鑰匙圈並設定 `notarytool` 鑰匙圈設定檔：

```bash
export LOGOGLOW_GITHUB_REPOSITORY=YOUR_USERNAME/LogoGlow
export LOGOGLOW_SIGN_IDENTITY='Developer ID Application: YOUR NAME (TEAMID)'
export LOGOGLOW_NOTARY_PROFILE='YOUR_KEYCHAIN_PROFILE'
bash notarize.sh
```

腳本簽署輔助程式、App、DMG，提交公證、附加及驗證票證、檢查 Gatekeeper 並重建校驗碼。不會內嵌機密；不要提交簽署憑證。請在自己的 Mac 測試簽署版本，強化執行環境可能限制私有框架。一般 `bash package.sh` 仍可作本機臨時簽署測試。GitHub Actions 只建置及上傳測試 artifacts，不自動發佈公開版本，以免跳過硬體驗收。

## 主選單與模式設定（現行行為）

主標題包含 LogoGlow 主開關及 **? 模式指南**。主選單有單列互斥效果開關、精簡摩斯密碼播放器、不顯示百分比的標誌預覽、亮度滑桿、登入時啟動及結束按鈕。活動區預設收合，舊 Advanced 區已移除。切換模式不會顯示額外說明或展開控制。合蓋狀態圖示及必要錯誤訊息保留作安全與疑難排解。

按 **?** 開啟唯讀模式指南，每個模式皆可展開說明，並自動展開目前模式。滑桿按鈕開啟專屬編輯器，齒輪開啟全域偏好及更新。返回箭頭回到主選單。應用程式跟隨系統淺色／深色外觀。關閉效果回到恆亮；無法控制硬體時，內部復原模式恢復 macOS 原生燈光，不強行覆寫。手動關閉及上次燈光模式會保留；Music 僅在先前成功擷取時恢復，Mic 僅在已有權限時恢復，否則手動重試。專注及倒數不會重新啟動計時器，單次摩斯密碼不會重播，重複訊息則可能恢復播放。舊 Agents、Smart、Automatic 選擇和預設遷移至恆亮。

| 模式 | 詳細行為 |
| --- | --- |
| 恆亮 | 使用獨立映射與淡入淡出係數調整亮度，可同步內建顯示器。 |
| 關閉 | 持續手動關閉，結束程式後仍保持關閉。 |
| 呼吸 | 可調吸氣、屏息及呼氣時間，最低亮度非零。 |
| 電池 | 亮度隨剩餘電量。 |
| 麥克風 | 環境聲音包絡，需麥克風權限。 |
| 音樂 | 系統音訊五種回應風格，可調強度及亮度上限。 |
| 摩斯密碼 | 可編輯文字轉為點與劃，可調點長、重複或單次播放。 |
| 充電 | 充電時呼吸，接上電源但未充電時恆亮，拔除電源時變暗。 |
| 效能 | 由 Mach 計數器取得整體 CPU 使用率，不是 GPU。 |
| 心跳 | 柔和雙脈衝曲線。 |
| 圖樣 | 25 種動畫圖樣；設定週期、最低亮度佔峰值比例、峰值佔主亮度上限比例。 |
| 專注 | 1–120 分鐘，時間經過時變暗，完成時短暫柔和脈衝。 |
| 進度 | 明確的本機整合回報 0–1 進度，等待時微亮。 |
| 會議 | 明確的本機整合回報會議狀態，等待時微亮。 |
| 通知 | 25 種動畫圖樣加恆亮，2–20 秒提醒時間；不監控通知中心。 |
| 倒數 | 1 秒至 23 小時 59 分 59 秒，倒數時變暗，完成播放指定效果。 |

所有動畫都是硬體淡入淡出的近似效果。即時預覽反映淡入淡出係數，而非校準的實體亮度。環境安全限制、受保護系統狀態、螢幕零亮度或真正睡眠可覆寫標誌亮度。沒有 RGB 硬體控制；快速節拍可能因硬體延遲落後，不含快速頻閃。

### 模式指南與專屬設定

- **登入時啟動：** 使用 Apple `SMAppService`。安裝至應用程式資料夾後，若需批准，前往系統設定 → 一般 → 登入項目。首次安裝啟動嘗試註冊一次；停用後不會自動重新註冊。DMG 或建置資料夾啟動不消耗首次嘗試。若註冊失敗，可手動重試；開關反映真實註冊狀態。待批准的項目需系統允許才會啟動。
- **恆亮／全域快捷鍵：** 選用 Option–Command–L（或 G/B/P/K），在本次工作階段於關閉及上次模式間切換。快捷鍵可能衝突；不監控輸入或要求輔助使用權限。
- **外觀：** 自動跟隨 macOS 系統外觀，沒有獨立外觀選擇器。
- **圖樣／預設：** 最多 50 組具名圖樣／亮度設定，可套用、刪除及 JSON 匯入／匯出；匯入資料驗證範圍。舊有效預設（包含摩斯密碼）仍可載入，不含腳本權限或登入項目。音樂回應風格為獨立偏好。
- **合蓋亮燈／睡眠燈：** 主選單分開的選用開關，合蓋就緒狀態、睡眠燈預覽編輯器及指南說明；限制見下方。
- **診斷：** 複製硬體映射、淡入淡出狀態、所選模式及狀態資訊以排解問題。

## 獨立亮度及復原

控制器讀取原始 `LEPWMBrightnessNitsMapping`，將其儲存於應用程式偏好、安裝平坦映射，再要求 DisplayServices 以原本的內建螢幕亮度寫入，使 CoreBrightness 重新整理映射。目標 LED 亮度由硬體淡入淡出係數設定，不會刻意變更螢幕亮度。會檢查映射回饋（`PWMNitsPreRestriction`）；若無法安裝或確認映射，內部退回原生 macOS 燈光，而非宣稱可獨立控制。暫停、關閉、進入原生復原或結束時恢復原始映射。如已有未知平坦映射但無備份，不會猜測出廠校準。請先結束其他 LED 控制器並重新開機。

若亮度仍跟隨螢幕，使用應用程式設定中的「複製診斷」。測試時保持環境光不變。可使用 `ioreg -r -n bklb-backlight@0 -w0`（唯讀）檢查實體 LED 資訊。如當機或強制結束後卡住，重新開啟 LogoGlow、正常結束，必要時重新開機。Apple 公開的手動指令為 `sudo defaults delete com.apple.CoreBrightness LEBacklightMode`（恢復預設）及 `sudo defaults write com.apple.CoreBrightness LEBacklightMode -int 0`（關閉）。這些會影響所有帳號，LogoGlow 不會執行。僅在必要時依 Apple 指引使用。

## 合蓋亮燈及睡眠燈

- **合蓋亮燈：** 維持選定恆亮亮度。開蓋時開啟，程式在電源或電池下自動準備，不需額外電源開關或啟動工作階段按鈕。
- **睡眠燈：** 可調呼吸週期及亮度（最高 45%）；兩者皆開啟時優先使用睡眠燈，採相同電源政策。
- **首次升級：** 舊合蓋偏好會重設為關閉一次，因早期版本不會自動覆寫合蓋睡眠。重新開啟所需開關；新偏好會儲存，之後符合條件時可自動準備。
- **外接顯示器：** 若 macOS 已在合蓋顯示模式維持喚醒，不需要特殊輔助程式。接受兩種電源來源，仍受正常顯示及睡眠限制。
- **無外接螢幕（實驗性）：** 選擇恆亮或效果，開啟合蓋開關，在上蓋開啟時等待 **Ready（就緒）**。如有需要手動鎖定，再於桌面合蓋。重新開蓋後，如仍啟用且符合條件，輔助程式為下一次合蓋自動準備。關閉兩個合蓋開關或主電源即結束輔助程式。僅接上／拔除充電器不會結束。需已知電源來源、至少 20% 電量及安全溫度狀態。每次工作階段自準備起最多 30 分鐘（不是自合蓋起）。逾時或開蓋時失敗，須關閉再開啟合蓋燈光重試；不會無限續期。維持喚醒會消耗更多電量。

獨立的 `LogoGlowLidGuard` 執行檔使用兩個 IOPM assertions 及未公開的 root-domain clamshell sleep switch，參考 [LogoLight](https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md) 與 [Apple XNU](https://github.com/apple-oss-distributions/xnu/blob/main/iokit/Kernel/RootDomainUserClient.cpp) 的逆向工程文件。這是暫時的全系統合蓋睡眠覆寫，並非真正睡眠燈光。不需 sudo、持久 `pmset` 變更、特權輔助程式或 SIP 變更。Guard 需要 App 心跳訊號；管道 EOF、心跳遺失、逾時、未知電源、低／未知電量、嚴重熱壓力或接上顯示器時嘗試清理。正常結束、真正睡眠、主電源關閉、重新開蓋也結束暫時工作階段。輔助程式異常退出時，App 嘗試緊急清理，清理失敗會阻止再次準備。外接顯示器上線時 Guard 避免清除共用睡眠位元，使正常合蓋顯示模式可繼續。不要同時執行其他合蓋睡眠工具。如兩個程序都被強制終止，或清理失敗，搬運前重新開機。**合蓋燈光開啟時絕不可將 Mac 合蓋放入袋中。** 必要時手動鎖定螢幕；覆寫睡眠可能改變正常鎖定行為。

控制器在合蓋時保留已套用的亮度映射，符合條件時重新套用標誌專用合蓋覆寫，並保持鍵盤背光關閉。兩模式取決於私有 CoreBrightness 介面、電源管理及 LED 硬體限制。真正睡眠時 LED 關閉。實際 Mac 編譯及測試仍待完成；自動準備並不代表先前的實體 LED 問題已修復。燈光失敗時開蓋、停用兩個開關、複製診斷，再正常結束。若睡眠行為異常，重新開機。可在開蓋時於睡眠燈編輯器預覽十秒呼吸效果。

## 音訊隱私及權限

Mic 使用 AVAudioEngine，需麥克風權限。Music 使用 Core Audio process taps（macOS 14.2 或以上），只需系統音訊錄製權限，不擷取螢幕。音訊保留於記憶體，不錄製或傳輸。切換模式、鎖定螢幕或進入正常睡眠會停止擷取。回應風格採啟發式：Bass 隨低頻能量、Rhythm 估算重複起音、Ambient 隨整體能量、Drop 在漸強後強調大起音、Adaptive 結合特徵。受保護媒體或不可存取音訊路徑可能無法擷取。同步受硬體淡入淡出影響，可增加正向延遲，未實作自動延遲校準。如被拒絕，在系統設定 → 隱私權與安全性授權，必要時重開。

<a id="troubleshooting"></a>

## 音樂權限疑難排解

1. 結束所有舊版 LogoGlow。將新版安裝至 `/Applications` 並固定從該處啟動。
2. 開啟 Music，在 macOS 詢問時允許系統音訊錄製。Core Audio 自行要求權限，不使用螢幕擷取預檢。
3. 播放歌曲，開啟音樂編輯器。輸入音量與狀態區分無回呼、靜音及正在接收音訊；僅靜音無法確定權限被拒絕。
4. 檢查系統設定 → 隱私權與安全性 → 螢幕與系統音訊錄製，包括僅系統音訊區（若有）。依 macOS 提示結束並重開、重新選擇 Music 或按 Retry audio。請勿停用系統安全性或授予不相關的麥克風權限。
5. 若聽到音樂但輸入音量沒有反應，複製診斷並記下輸出裝置及 macOS 版本。若音量有反應而標誌不亮，測試恆亮與獨立映射狀態。更換 ad-hoc 建置後可能需要重新授權。

Apple 參考：https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps

## 圖樣及通知編輯器

點選圖樣或通知旁的滑桿圖示（通知位於活動區）。選擇波形，設定週期（2–15 秒）、最低亮度佔峰值百分比及峰值佔主滑桿百分比。硬體淡入淡出下限約 2%；亮度並非校準實體亮度。圖表展示一個正規化週期，標誌預覽顯示即時淡入淡出係數。按 Play pattern 啟用設定圖樣，選中時調整即時生效。以預設儲存及載入圖樣。

通知有獨立設定，另有恆亮風格及 2–20 秒提醒時間。Test light 選擇通知並開始本機預覽，Stop test 停止。提醒完成後回到微亮等待狀態。真實訊號依其到期時間與所選提醒時間較早者停止。自動儲存設定；測試不會允許本機腳本或讀取其他應用程式。實際訊號須明確開啟本機整合。

## 摩斯密碼

1. 在主選單效果區下方找到摩斯密碼專區（自訂排序可能不同）；不需要獨立開關或編輯器。
2. 輸入最多 80 個正規化字元。小寫轉大寫，空白正規化。支援 A–Z、0–9、空格、`. , ? ! / - ( ) @ '`。編輯器顯示即時點劃預覽。
3. 可用旁邊滑桿設定點長（0.60–1.50 秒，預設 0.75）。劃長為三倍，字內間隔一單位、字母間三單位、單字間七單位、重複暫停七單位。
4. 按 **Play** 或 Return 驗證、儲存並立即播放當前文字。無效文字顯示錯誤，不會取代上次有效播放。Stop 停止並返回恆亮。點選圓形 Repeat 按鈕循環（啟用時反白）；否則單次傳送後返回恆亮。新安裝預設單次，舊重複偏好保留。主亮度滑桿設定峰值。

LED 間隔使用接近全暗（2% 淡入淡出係數），而非反覆改變持久電源模式。實體硬體播放近似，實際時間取決於私有介面。鎖定／睡眠中斷一般效果，再次符合條件時從頭播放。合蓋恆亮／呼吸優先。除了實體燈光，不使用音訊、網路或訊息傳輸。避免在光敏感人士附近使用閃爍效果。

## 移除舊代理程式 hooks（選用遷移）

Agents 不再是模式，App 不再安裝或輪詢 hooks，也不自動修改程式碼代理設定。若先前連接過代理，停止代理工作階段並於解壓縮的原始碼資料夾執行相符清理指令：

```sh
/usr/bin/python3 Migration/remove-legacy-agent-hooks.py claude
/usr/bin/python3 Migration/remove-legacy-agent-hooks.py codex
```

遷移僅移除舊 LogoGlow hook 指令，保留不相關設定並建立備份。檢查變更後重啟受影響代理。兩者解除連接後可手動移除舊 `~/Library/Application Support/LogoGlow/Agents` 資料夾。新安裝不需執行。

## 本機 CLI／macOS 捷徑

在應用程式設定 → 本機整合開啟 **Allow local scripts and Shortcuts**。執行 App。指令為本機單指令信箱訊息，30 秒後到期；啟用或啟動時忽略舊指令。指令之間至少間隔 0.5 秒，避免輪詢前覆寫。沒有 localhost 伺服器、網路連接埠或驗證服務。同一使用者帳號下的任何程序均可寫入這些檔案，非必要請保持關閉。

從原始碼資料夾執行：

```sh
/usr/bin/python3 Hooks/logoglowctl.py mode Steady
/usr/bin/python3 Hooks/logoglowctl.py mode "Morse Code"
/usr/bin/python3 Hooks/logoglowctl.py brightness 45
/usr/bin/python3 Hooks/logoglowctl.py toggle
/usr/bin/python3 Hooks/logoglowctl.py focus 25
```

已安裝的 App 請使用 `/usr/bin/python3 /Applications/LogoGlow.app/Contents/Resources/logoglowctl.py` 加上相同參數。在 Apple 捷徑建立「執行 Shell 腳本」動作並使用完整路徑（如需要，在捷徑中允許腳本）。預設建置沒有原生 App Intents 或 AppleScript 字典；參考上述實驗性替代建置。

使用進度、會議及通知模式時，先選對應模式，再由自己信任的腳本或捷徑發送訊號：

```sh
/usr/bin/python3 Hooks/logoglowctl.py signal progress 0.42 --ttl 60
/usr/bin/python3 Hooks/logoglowctl.py signal meeting 1 --ttl 300
/usr/bin/python3 Hooks/logoglowctl.py signal meeting 0 --ttl 1
/usr/bin/python3 Hooks/logoglowctl.py signal notification 1 --ttl 12
```

定期更新進度；會議進行中須於 TTL 到期前更新。通知維持設定的 2–20 秒，若訊號較早到期則提前停止（範例 TTL 12 秒）。不自動偵測 Zoom、FaceTime、Teams、通知中心、下載或匯出；這些都是明確整合點。訊號值 0–1，TTL 1–3600 秒。本機 JSON 位於 `~/Library/Application Support/LogoGlow/Control`。停用腳本控制即忽略所有訊號。

## 模擬及可攜式測試

```sh
bash test.sh
# After building on macOS, quit the regular app before using simulation:
LOGOGLOW_SIMULATE=1 ./build/LogoGlow.app/Contents/MacOS/LogoGlow
```

模擬使用獨立偏好，不載入／寫入 CoreBrightness 或要求音訊擷取；停用 CLI、登入及快捷鍵設定。合成亮度與電源狀態，但不模擬真實合蓋。可攜式測試涵蓋音訊起音／靜音、受限圖樣、舊模式遷移、版本比較、訊號到期、預設編碼及驗證、Python 指令驗證、摩斯密碼編碼與時間、舊 hooks 清理、合蓋電源／顯示條件、獨立電源或電池資格、電量、溫度及逾時防護。Objective-C 輔助程式、核心呼叫、watchdog 清理及真實睡眠轉換不能在 Linux 執行。Swift 語法分析不等於 macOS 型別檢查。在 macOS 執行 `bash build.sh` 測試編譯及 `bash package.sh` 建立 DMG。硬體驗收見 [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md)（完整原始碼包含此檔）。

## 尚待驗證及不包含的功能

- macOS SDK 型別檢查、實體 PROLED 硬體驗證、音訊延遲測量、權限、登入項目、全域快捷鍵，以及 Mac 上的 DMG 驗證。
- Developer ID 簽署及公證需要 Apple Developer 憑證。更新程式可提示但不自動安裝；發行說明及系統錯誤保留原語言。沒有 GPU 計量、自動會議／通知／下載偵測、真正睡眠 LED、預設建置的原生捷徑 intents 或 AppleScript 字典，以及自動音訊延遲校準。
- 候選版本使用私有 CoreBrightness 介面，無法保證未來 macOS 相容性。硬體效果失敗時自動原生復原；請正常結束以恢復儲存的映射。完成驗收清單前不可作為穩定版發佈。

## 參考資料

- Apple Support 標誌控制：https://support.apple.com/en-us/149248
- LogoLight（MIT）逆向工程：https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md
- Apple Core Audio taps：https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps
- Apple SMAppService：https://developer.apple.com/documentation/servicemanagement/smappservice
- Backglow 功能比較：https://backglow.app/
