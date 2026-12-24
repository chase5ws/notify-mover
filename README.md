# NotifyMover

Show macOS notifications on the display you choose, without changing your main display.

[繁體中文](#繁體中文)

macOS has no setting for this: banners follow the main display. NotifyMover is a small background tool that moves Notification Center's window to another display through the public Accessibility API. It makes no network requests and does not read notification text.

## Install

Needs macOS 14 or later and the Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/chase5ws/notify-mover.git
cd notify-mover
scripts/install.sh install
```

Then allow **NotifyMover** in System Settings › Privacy & Security › Accessibility. No restart needed.

By default it uses the first display that is not the main one. To pick a display, pass its name:

```bash
~/Applications/NotifyMover.app/Contents/MacOS/NotifyMover --list
scripts/install.sh install "DELL U2723QE"
```

To have new notifications appear on the display your pointer is on, use `active`:

```bash
scripts/install.sh install active
```

Notifications already showing stay where they are until a new one arrives, then all of them move together.

`scripts/install.sh status` shows whether it is running, and `scripts/install.sh uninstall` removes it.

## Good to know

- Notification Center, the panel behind the clock, moves too. It shares one window with the banners.
- If the chosen display is not connected, notifications stay on the main display.
- A banner may appear on the main display for a moment before it moves.
- The app is signed ad hoc, so reinstalling after a code change needs the Accessibility permission again.
- It relies on undocumented Notification Center behavior, which a macOS update may change. Tested on macOS 27.3 only.

## Use it in your own app

Add `Sources/NotificationMover.swift` to an app that already has the Accessibility permission:

```swift
let mover = NotificationMover(display: "DELL U2723QE")
mover.start()
```

## Test

```bash
npm test
```

## 繁體中文

把 macOS 通知移到你指定的螢幕，不用更改主螢幕。

macOS 沒有這個設定，通知會跟著主螢幕。NotifyMover 是常駐小工具，用公開的輔助使用 API 把通知中心的視窗搬到另一個螢幕。它不連網，也不讀通知內容。

### 安裝

需要 macOS 14 以上與 Command Line Tools（`xcode-select --install`）。

```bash
git clone https://github.com/chase5ws/notify-mover.git
cd notify-mover
scripts/install.sh install
```

接著到「系統設定 → 隱私權與安全性 → 輔助使用」打開 **NotifyMover**（新版 macOS 叫「覆蓋系統與App防護」），不用重開機。

預設移到第一個不是主螢幕的螢幕。要指定螢幕，就加上名稱：

```bash
~/Applications/NotifyMover.app/Contents/MacOS/NotifyMover --list
scripts/install.sh install "DELL U2723QE"
```

想讓新通知出現在滑鼠所在的螢幕，用 `active`：

```bash
scripts/install.sh install active
```

已經顯示的通知會留在原地，等新的通知來時才一起搬過去。

`scripts/install.sh status` 看有沒有在執行，`scripts/install.sh uninstall` 移除。

### 注意

- 點時鐘打開的通知中心也會一起移過去，因為它和通知共用一個視窗。
- 指定的螢幕沒接上時，通知留在主螢幕。
- 通知移過去之前，可能會先在主螢幕出現一下。
- 使用 ad hoc 簽章，改過程式再重裝，要重新開一次權限。
- 它依賴 macOS 沒有公開說明的行為，系統更新後可能失效。目前只在 macOS 27.3 測過。

## License

[MIT](LICENSE)
