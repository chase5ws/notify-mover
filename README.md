# NotifyMover

> **Moved.** This is now part of [Stilldesk](https://github.com/chase5ws/stilldesk): turn it on in the Dock's settings under **Show notifications on**. This repository gets no further updates.

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/brand/logo-dark.png"><img src="assets/brand/logo.png" width="128" alt="NotifyMover logo"></picture></p>

把 macOS 通知移到你指定的螢幕，不用更改主螢幕 · Show macOS notifications on the display you choose, without changing your main display

![Swift](https://img.shields.io/badge/Swift-5%20mode-F05138?logo=swift&logoColor=white) ![macOS](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white) ![API](https://img.shields.io/badge/API-Accessibility%20(AX)-6E56CF) ![Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen) ![Network](https://img.shields.io/badge/network-none-brightgreen) ![License](https://img.shields.io/badge/license-MIT-blue)

介紹簡報 / Slides: https://chase5ws.com/os/slides/notify-mover/ · 作者網站 / Author: https://chase5ws.com

## 1. 概覽 / Overview

**問題**：macOS 的通知橫幅一律出現在主螢幕，系統沒有「通知顯示在哪個螢幕」的設定。多螢幕使用者若想讓通知出現在副螢幕，只能把副螢幕改成主螢幕，連帶改變選單列與 Dock 的位置。

**Problem:** macOS always shows notification banners on the main display and has no setting to choose another one. On a multi-display setup the only built-in way to get notifications elsewhere is to make that display the main one, which also moves the menu bar and Dock.

**解法**：NotifyMover 是一支常駐背景的小程式（Swift，約 160 行），透過公開的輔助使用（Accessibility）API 找到通知中心（`com.apple.notificationcenterui`）的視窗，把它搬到你指定的螢幕。可以固定一個螢幕，也可以用 `active` 模式讓新通知跟著滑鼠所在、沒在睡眠的螢幕。它不連網，也不讀通知內容，只讀視窗位置、大小與通知的識別碼。

**Solution:** NotifyMover is a small background app (Swift, about 160 lines) that uses the public Accessibility API to find Notification Center's (`com.apple.notificationcenterui`) window and move it to the display you pick. You can pin one display, or use `active` mode so new notifications follow the awake display your pointer is on. It makes no network requests and never reads notification text; it reads only window position, size and notification identifiers.

**成果**：版本 1.0.0，一個指令安裝成 LaunchAgent 開機自動執行；21 項單元檢查全部通過。作者說明目前只在 macOS 27.3 測過。專案始於 2026-12-24。

**Result:** Version 1.0.0, installed as a LaunchAgent with one command and started at login; all 21 unit checks pass. The author notes it has been tested on macOS 27.3 only. Started 2026-12-24.

## 2. 功能 / Features

- **指定螢幕 / Pick a display** — 用螢幕名稱指定目標（`--list` 列出名稱），主螢幕會被略過 / Target a display by name (`--list` shows names); the main display is never a target.
- **自動模式 / `auto` (default)** — 預設移到第一個不是主螢幕的螢幕；只有一個螢幕時不動作 / Moves to the first non-main display; does nothing with a single display.
- **跟隨模式 / `active`** — 新通知出現在滑鼠所在的螢幕；睡眠中的螢幕會被略過；已經顯示的通知留在原地方便點擊，等新通知來時才一起搬 / New notifications go to the display the pointer is on, skipping sleeping displays; ones already showing stay put so they can be clicked, and move together when a new one arrives.
- **右上對齊 / Top-right alignment** — 視窗右邊緣對齊目標螢幕右邊緣、頂端對齊螢幕頂端，左側、上下錯位與較窄的螢幕都適用 / The window's right edge and top align with the target display, including displays to the left, offset vertically, or narrower than the window.
- **即時反應 / Event-driven plus polling** — 監聽通知中心的「視窗建立」與「版面改變」事件，另每 0.5 秒檢查一次；通知中心重新啟動時自動重新監聽 / Listens for window-created and layout-changed events, and also checks every 0.5 s; re-attaches when Notification Center restarts.
- **常駐與自動重啟 / Always running** — 以 LaunchAgent（`RunAtLoad`、`KeepAlive`）執行，沒有 Dock 圖示與選單 / Runs as a LaunchAgent with `RunAtLoad` and `KeepAlive`, with no Dock icon or menu.
- **紀錄 / Log** — 每次搬動寫一行到 `~/Library/Logs/notify-mover.log`（只記螢幕名稱與結果） / Each move writes one line (display name and result) to the log.
- **可嵌入 / Embeddable** — `Sources/NotificationMover.swift` 可直接加進已有輔助使用權限的 App / Drop `Sources/NotificationMover.swift` into an app that already has Accessibility permission.

```swift
let mover = NotificationMover(display: "DELL U2723QE")
mover.start()
```

## 3. 系統架構 / System Architecture

```mermaid
flowchart LR
    subgraph MAC["使用者的 Mac / User's Mac"]
        LA["LaunchAgent<br/>io.github.chase5ws.notify-mover"]
        subgraph APP["~/Applications/NotifyMover.app"]
            MAIN["main.swift<br/>CLI flags, log, isDark"]
            NM["NotificationMover.swift<br/>pick, inUse, follow, origin"]
        end
        NC["Notification Center<br/>com.apple.notificationcenterui"]
        AX["Accessibility API<br/>AXUIElement, AXObserver"]
        SCR["NSScreen, CGDisplayBounds<br/>CGDisplayIsAsleep"]
        LOG[("~/Library/Logs/<br/>notify-mover.log")]
    end
    LA -->|"--display name / auto / active"| MAIN
    MAIN --> NM
    NM -->|"read windows, set position"| AX
    AX <--> NC
    NC -.->|"window created, layout changed"| NM
    NM -->|"display list, bounds"| SCR
    MAIN -->|"moved to / could not move"| LOG
```

| 元件 / Component | 職責 / Responsibility | 技術 / Tech |
|---|---|---|
| `Sources/main.swift` | 解析 `--list`、`--check`、`--display`；要求輔助使用權限；寫時間戳紀錄；提供「螢幕是否睡眠」判斷 / Parses flags, requests Accessibility permission, logs with timestamps, supplies the asleep check | AppKit, `AXIsProcessTrustedWithOptions`, `CGDisplayIsAsleep` |
| `Sources/NotificationMover.swift` | 找通知中心視窗、決定目標螢幕、計算位置並搬移 / Finds the Notification Center window, picks a target, computes the origin and moves it | ApplicationServices (AX), `AXObserver`, `Timer` |
| `scripts/install.sh` | 編譯、ad hoc 簽章、產生並載入 LaunchAgent；`status`、`uninstall` / Builds, ad-hoc signs, writes and loads the LaunchAgent | `swiftc`, `codesign`, `plutil`, `launchctl` |
| `Info.plist` | Bundle ID、最低 macOS 14、`LSUIElement`（無 Dock 圖示） / Bundle ID, minimum macOS 14, no Dock icon | Property list |
| `test/` | 純函式單元檢查與編譯檢查 / Unit checks on pure functions plus build checks | `swiftc`, Bash |

## 4. 主要流程 / Workflow

`active` 模式下一則新通知抵達時。 / A new notification arriving in `active` mode.

```mermaid
sequenceDiagram
    autonumber
    participant NC as Notification Center
    participant OB as AXObserver
    participant NM as NotificationMover
    participant AX as Accessibility API
    participant D as Displays
    NC->>OB: kAXWindowCreated or kAXLayoutChanged
    OB->>NM: sweep()
    Note over NM: The 0.5 s timer also calls sweep()
    NM->>D: NSScreen.screens, CGDisplayBounds
    NM->>AX: AXIsProcessTrusted, windows of notificationcenterui
    AX-->>NM: Window with subrole AXSystemDialog, position, size
    NM->>AX: Walk children up to depth 8 for notification identifiers
    AX-->>NM: Identifier set (no text)
    NM->>D: Pointer location, which displays are asleep
    NM->>NM: follow(ids, seen, now, inUse, dark)
    alt All identifiers already seen and window on an awake display
        NM->>NM: Keep the current display
    else New or replaced notification, or window on no awake display
        NM->>NM: Target = awake display under the pointer
        NM->>AX: Set kAXPosition to origin(window, target)
        AX-->>NM: AXError
        NM->>NM: onMove logs moved to or could not move
    end
```

1. 固定螢幕模式（名稱或 `auto`）跳過 `follow`，目標直接由 `pick` 決定。 / In fixed mode (a name or `auto`), `pick` decides the target and `follow` is skipped.
2. 位置差不到 1 點就不動，避免重複設定。 / If the window is already within 1 point of the target, nothing is set.
3. 沒有輔助使用權限、找不到目標螢幕或通知中心沒在執行時，什麼都不做，通知留在主螢幕。 / Without permission, a target display, or a running Notification Center, it does nothing and notifications stay on the main display.
4. 對通知中心的 AX 呼叫逾時設為 1 秒。 / AX calls to Notification Center time out after 1 second.

## 5. 資料模型與介面 / Data Model & Interfaces

沒有伺服器、資料庫或設定檔；介面是命令列參數、LaunchAgent 與 Swift 類別。 / No server, database or config file; the interfaces are command-line flags, the LaunchAgent and one Swift class.

**命令列 / Command line** — `NotifyMover [--display <name>|auto|active] [--list] [--check]`

| 參數 / Flag | 說明 / Description |
|---|---|
| `--display <name>` | 移到這個名稱的螢幕；名稱是主螢幕或不存在時不動作 / Move to the display with this name; does nothing if it is the main display or missing |
| `--display auto` | 預設；第一個不是主螢幕的螢幕 / Default; the first non-main display |
| `--display active` | 新通知跟著滑鼠所在且沒在睡眠的螢幕 / New notifications follow the awake display under the pointer |
| `--list` | 列出螢幕名稱，主螢幕標 `(main)` / Lists display names, main marked `(main)` |
| `--check` | 印出 `trusted` 或 `not_trusted`（輔助使用權限） / Prints Accessibility trust state |

`--display` 後面缺值時印出用法並以 64 結束。 / A missing value after `--display` prints usage and exits with 64.

**安裝腳本 / Install script** — `scripts/install.sh install [display name|auto|active] | uninstall | status`

**LaunchAgent**（`~/Library/LaunchAgents/io.github.chase5ws.notify-mover.plist`）

| 鍵 / Key | 值 / Value |
|---|---|
| `Label` | `io.github.chase5ws.notify-mover` |
| `ProgramArguments` | `~/Applications/NotifyMover.app/Contents/MacOS/NotifyMover --display <value>` |
| `RunAtLoad`, `KeepAlive` | `true` |
| `StandardOutPath`, `StandardErrorPath` | `~/Library/Logs/notify-mover.log` |

**Swift 介面 / Swift API**（`NotificationMover`）

| 成員 / Member | 說明 / Description |
|---|---|
| `init(display: String?, onMove:)` | `display` 為 `nil` 表示關閉；`onMove(displayName, AXError)` 在每次嘗試搬移後呼叫 / `nil` means off; `onMove` is called after each move attempt |
| `isDark: (NSScreen) -> Bool` | 判斷螢幕是否睡眠，預設永遠 `false` / Asleep check, defaults to always `false` |
| `start(interval:)` | 開始計時檢查，預設 0.5 秒 / Starts the timer, default 0.5 s |
| `sweep()` | 執行一次檢查與搬移 / One check-and-move pass |
| `static pick(_:names:)` | 固定模式的目標螢幕索引 / Target index in fixed mode |
| `static inUse(pointer:screens:dark:)` | 滑鼠所在且未睡眠的螢幕，沒有就取第一個未睡眠的 / Awake display under the pointer, else the first awake one |
| `static follow(ids:seen:now:inUse:dark:)` | `active` 模式要留在原地還是移到使用中的螢幕 / Stay or move in `active` mode |
| `static origin(window:target:)` | 視窗右上對齊目標螢幕的左上座標 / Top-left point that aligns the window top-right with the target |

## 6. 技術棧 / Tech Stack

| 層 / Layer | 技術 / Technology | 選用原因 / Why |
|---|---|---|
| 語言 / Language | Swift（`-swift-version 5`） | macOS 原生、可直接呼叫 AX 與 CoreGraphics / Native, direct access to AX and CoreGraphics |
| 系統 API / System APIs | ApplicationServices（Accessibility）、AppKit、CoreGraphics | 公開 API 就能讀寫其他 App 的視窗位置 / Public APIs can read and set another app's window position |
| 建置 / Build | `swiftc` 直接編譯，無 Xcode 專案、無套件管理 | 只需 Command Line Tools / Only the Command Line Tools are needed |
| 簽章 / Signing | `codesign --sign -`（ad hoc） | 不需開發者帳號 / No developer account required |
| 執行 / Runtime | launchd LaunchAgent | 登入自動啟動、當掉自動重啟 / Starts at login, restarts on exit |
| 測試 / Tests | 自製 Swift 檢查程式 + Bash，`npm test` 為入口 | 無第三方測試框架 / No third-party test framework |
| 相依 / Dependencies | 無 / None | 只用系統框架 / System frameworks only |

## 7. 目錄結構 / Directory Layout

```text
.
├── Sources/
│   ├── NotificationMover.swift  # 核心：找視窗、選螢幕、搬移 / core: find window, pick display, move
│   └── main.swift               # 命令列進入點與紀錄 / CLI entry point and log
├── scripts/
│   └── install.sh               # install / uninstall / status（LaunchAgent）
├── test/
│   ├── unit.swift               # 21 項純函式檢查 / 21 pure-function checks
│   └── run.sh                   # 編譯並執行檢查 / build and run checks
├── assets/brand/                # logo.png/svg、logo-dark.png/svg
├── Info.plist                   # Bundle 設定 / bundle settings
├── package.json                 # npm test 入口 / npm test entry
├── LICENSE                      # MIT
└── README.md
```

## 8. 安裝與執行 / Setup & Run

需要 macOS 14 以上與 Command Line Tools（`xcode-select --install`）。

Requires macOS 14 or later and the Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/chase5ws/notify-mover.git
cd notify-mover
scripts/install.sh install
```

接著到「系統設定 → 隱私權與安全性 → 輔助使用」打開 **NotifyMover**（新版 macOS 叫「覆蓋系統與App防護」），不用重開機。

Then allow **NotifyMover** in System Settings › Privacy & Security › Accessibility. No restart needed.

**指定螢幕 / Choose a display**

```bash
~/Applications/NotifyMover.app/Contents/MacOS/NotifyMover --list
scripts/install.sh install "DELL U2723QE"   # 指定名稱 / by name
scripts/install.sh install active           # 跟著滑鼠所在螢幕 / follow the pointer
```

**管理 / Manage**

```bash
scripts/install.sh status      # running / not running，並顯示紀錄最後 3 行 / plus the last 3 log lines
scripts/install.sh uninstall   # 停止並移除 App 與 LaunchAgent / stop and remove the app and LaunchAgent
```

`install` 會把 App 編譯到 `~/Applications/NotifyMover.app`，重新安裝即可換螢幕設定。 / `install` builds the app into `~/Applications/NotifyMover.app`; re-run it to change the display setting.

| 變數 / Variable | 必填 / Required | 說明 / Description |
|---|---|---|
| （無 / none） | — | 不讀環境變數；設定只在 LaunchAgent 的 `--display` 參數 / No environment variables; the only setting is the LaunchAgent's `--display` argument |

## 9. 測試 / Testing

```bash
npm test    # bash test/run.sh
```

`test/run.sh` 依序：

1. 把 `NotificationMover.swift` 與 `test/unit.swift` 編譯成檢查程式並執行，21 項全部通過才算成功。
2. 把正式程式編譯一次，執行 `--check` 確認能啟動。
3. `bash -n` 檢查 `scripts/install.sh` 語法。

`test/run.sh` builds and runs the 21 unit checks, builds the real binary and runs `--check`, then syntax-checks `scripts/install.sh` with `bash -n`.

| 函式 / Function | 檢查數 / Checks | 涵蓋 / Covers |
|---|---|---|
| `origin` | 3 | 右側、左側負座標、較窄螢幕 / right, left with negative coordinates, narrower display |
| `pick` | 7 | `auto`、名稱、主螢幕、不存在、單螢幕、關閉、`active` 不是固定螢幕 / auto, name, main, missing, single display, off, active |
| `inUse` | 3 | 滑鼠所在、略過睡眠、全部睡眠 / pointer display, skip asleep, all asleep |
| `follow` | 8 | 第一次、新通知、被取代、維持、關閉一則、空的、離開睡眠螢幕、不在任何螢幕 / first look, new, replaced, stay, dismiss, empty, leave asleep display, off every display |

實際搬移需要輔助使用權限與多個螢幕，沒有自動化測試，需手動確認。 / Moving a real window needs Accessibility permission and several displays, so it is checked by hand, not by automated tests.

## 10. 部署與 CI/CD / Deployment & CI/CD

```mermaid
flowchart LR
    SRC["git clone"] --> INS["scripts/install.sh install"]
    INS --> BLD["swiftc -O<br/>Sources/*.swift"]
    BLD --> SIGN["codesign --sign -<br/>ad hoc"]
    SIGN --> PL["plutil<br/>write LaunchAgent plist"]
    PL --> BOOT["launchctl bootstrap<br/>gui/UID"]
    BOOT --> PERM["User allows Accessibility"]
```

沒有 CI、沒有 GitHub Actions、沒有預先編譯的發行檔；使用者在自己的 Mac 上從原始碼編譯安裝。版本號 1.0.0 寫在 `Info.plist` 與 `package.json`。

There is no CI, no GitHub Actions workflow and no prebuilt release; users build from source on their own Mac. Version 1.0.0 is set in `Info.plist` and `package.json`.

## 11. 安全與限制 / Security & Limitations

- **不連網 / No network** — 程式沒有任何網路請求 / The code makes no network requests.
- **不讀內容 / Never reads text** — 只讀通知元素的 `AXIdentifier`（沒有時用元素雜湊），不讀標題或內文 / Reads only `AXIdentifier` (or an element hash), never titles or body text.
- **權限 / Permission** — 需要輔助使用權限，這個權限能控制其他 App 的介面；程式只對通知中心視窗設定位置 / Accessibility permission can control other apps' UI; this app only sets the position of Notification Center's window.
- **紀錄 / Log** — 只記時間、螢幕名稱與 AX 結果碼 / Holds only timestamps, display names and AX result codes.
- **ad hoc 簽章 / Ad-hoc signing** — 改過程式再重裝，要重新開一次權限 / After rebuilding, Accessibility permission must be granted again.

限制 / Limitations:

- 點時鐘打開的通知中心也會一起移過去，因為它和通知共用一個視窗。 / Notification Center (the panel behind the clock) moves too, since it shares the window with banners.
- 指定的螢幕沒接上時，通知留在主螢幕。 / If the chosen display is not connected, notifications stay on the main display.
- 通知移過去之前，可能會先在主螢幕出現一下。 / A banner may appear on the main display for a moment before it moves.
- 依賴 macOS 沒有公開說明的通知中心行為（視窗子角色 `AXSystemDialog`），系統更新後可能失效；作者說明只在 macOS 27.3 測過。 / Relies on undocumented Notification Center behavior (window subrole `AXSystemDialog`) that a macOS update may change; the author reports testing on macOS 27.3 only.
- `auto` 依 `NSScreen.screens` 的順序取第二個螢幕，三個以上螢幕時建議用名稱指定。 / `auto` takes the second entry of `NSScreen.screens`; with three or more displays, naming one is more predictable.

## 12. 開發方法與歷程 / Development Method & History

### 開發方法 / Method

- **AI 協作開發 / AI-assisted development** — 兩個 commit 都帶 `Co-Authored-By: Claude` / Both commits carry a Claude co-author.
- **純函式 + 薄外殼 / Pure functions, thin shell** — 選螢幕、跟隨、位置計算寫成不碰系統的 `static` 函式，才能不用權限與多螢幕就做單元檢查 / Display picking, following and positioning are side-effect-free `static` functions so they can be checked without permission or extra displays.
- **無相依 / No dependencies** — 只用系統框架與 `swiftc`，安裝不需要 Xcode 專案或套件管理 / System frameworks and `swiftc` only.

### 時間軸 / Timeline

```mermaid
timeline
    title NotifyMover development
    2026-12-24 : Show notifications on a chosen display (9daccd5)
               : Install script, LaunchAgent, unit checks
               : Add active mode, new notifications follow the display in use (87e1044)
               : README logo and full technical rewrite
```

### 關鍵決策 / Key Decisions

| 日期 / Date | 決策 / Decision | 原因 / Why | 影響 / Impact |
|---|---|---|---|
| 2026-12-24 | 用公開的 Accessibility API 搬通知中心視窗（`9daccd5`） / Move the window via the public Accessibility API | macOS 沒有選擇通知螢幕的設定（README） / macOS has no such setting | 需要輔助使用權限；依賴未公開的視窗行為 / Needs Accessibility; depends on undocumented behavior |
| 2026-12-24 | 主螢幕永遠不是目標，螢幕不存在時不動作（`9daccd5`） / Never target the main display; do nothing when the display is missing | 單元檢查「main display is left alone」等 / Encoded in unit checks | 失敗時退回系統預設行為 / Falls back to the system default |
| 2026-12-24 | 事件監聽加 0.5 秒輪詢（`9daccd5`） / Observer plus 0.5 s polling | Commit 只記錄改動 / Only the change is recorded | 新通知很快就搬，漏掉事件也會補上 / Fast moves, missed events are caught |
| 2026-12-24 | 新增 `active` 模式，已顯示的通知留在原地（`87e1044`） / Add `active` mode; showing notifications stay put | 程式註解：讓已顯示的通知可以被點擊 / Code comment: so they can be clicked | 只有新通知會觸發換螢幕 / Only new notifications switch displays |
| 2026-12-24 | 跟隨時略過睡眠中的螢幕（`87e1044`） / Skip sleeping displays when following | Commit 只記錄改動 / Only the change is recorded | 通知不會跑到看不到的螢幕 / Notifications don't land on a dark display |

## 13. 術語表 / Glossary

| 術語 / Term | 說明 / Meaning |
|---|---|
| 主螢幕 / Main display | 有選單列的螢幕，`NSScreen.screens` 的第一個 / The display with the menu bar, first in `NSScreen.screens` |
| 輔助使用 API / Accessibility API (AX) | macOS 讓授權 App 讀取與操作其他 App 介面的公開 API / Public API that lets a trusted app read and control other apps' UI |
| `AXUIElement` | AX 中代表一個 App、視窗或介面元素的物件 / An app, window or UI element in AX |
| `AXObserver` | 監聽 AX 事件（例如視窗建立）的物件 / Listens for AX notifications such as window creation |
| Subrole | AX 元素的細分類型；通知中心視窗是 `AXSystemDialog` / Finer AX type; Notification Center's window is `AXSystemDialog` |
| LaunchAgent | 使用者登入後由 launchd 啟動的背景程式設定 / A launchd job that runs in the user's session |
| `LSUIElement` | Info.plist 設定，App 不顯示 Dock 圖示與選單列 / Hides the Dock icon and menu bar |
| Ad hoc 簽章 / Ad-hoc signing | 不用憑證的本機簽章（`codesign --sign -`） / Local signing without a certificate |
| `active` 模式 / mode | 新通知跟著滑鼠所在螢幕的模式 / New notifications follow the pointer's display |
| 睡眠螢幕 / Dark display | `CGDisplayIsAsleep` 為真的螢幕 / A display reported asleep by `CGDisplayIsAsleep` |

## 14. 版本、作者與授權 / Versioning, Author & License

目前版本 1.0.0（`Info.plist`、`package.json`）。 / Current version 1.0.0.

- 作者 / Author: Chase Tseng · https://chase5ws.com · GitHub [@chase5ws](https://github.com/chase5ws)
- 專案 / Project: https://github.com/chase5ws/notify-mover
- 問題與回報 / Questions and bug reports: support@chase5ws.com，或開 issue／PR / or open an issue or PR
- 授權 / License: MIT（見 [LICENSE](LICENSE)） / MIT (see [LICENSE](LICENSE))
