# Moonlight iOS/iPadOS (Remote Desktop & Magic Keyboard Enhanced)

基于 [moonlight-ios](https://github.com/moonlight-stream/moonlight-ios) 的增强定制版，针对 **iPad 妙控键盘连接 Mac (Sunshine) 远程办公** 进行了专项优化：

- **触控板 / 鼠标灵敏度滑块**（`0.5x ~ 5.0x`，默认 `2.0x`）与**双指滚动速度滑块**（`0.2x ~ 3.0x`）
- **外接指针模式切换**：支持「相对移动」与「远程桌面原生」（使用 iPadOS 原生光标与加速曲线）
- **暗色毛玻璃卡片 UI 美化**与**完整简体中文汉化**
- **GitHub Actions 自动打包未签名 `.ipa`**（可直接导入 LiveContainer / 侧载工具安装）

---

# Moonlight iOS/tvOS

[![CI](https://github.com/moonlight-stream/moonlight-ios/actions/workflows/ci.yml/badge.svg)](https://github.com/moonlight-stream/moonlight-ios/actions/workflows/ci.yml)

[Moonlight for iOS/tvOS](https://moonlight-stream.org) is an open source client for [Sunshine](https://github.com/LizardByte/Sunshine) and NVIDIA GameStream. Moonlight for iOS/tvOS allows you to stream your full collection of games and apps from your powerful desktop computer to your iOS device or Apple TV.

Moonlight also has a [PC client](https://github.com/moonlight-stream/moonlight-qt) and [Android client](https://github.com/moonlight-stream/moonlight-android).

Check out [the Moonlight wiki](https://github.com/moonlight-stream/moonlight-docs/wiki) for more detailed project information, setup guide, or troubleshooting steps.

[![Moonlight for iOS and tvOS](https://moonlight-stream.org/images/App_Store_Badge_135x40.svg)](https://apps.apple.com/us/app/moonlight-game-streaming/id1000551566)

## Building
* Install Xcode from the [App Store page](https://apps.apple.com/us/app/xcode/id497799835)
* Run `git clone --recursive https://github.com/moonlight-stream/moonlight-ios.git`
  *  If you've already clone the repo without `--recursive`, run `git submodule update --init --recursive`
* Run `python3 setup-deps.py` from within `moonlight-ios/` to download prebuilt dependencies
  * Perform `git submodule update --init --recursive` and `python3 setup-deps.py` each time you pull new changes from the Git repository
* Open Moonlight.xcodeproj in Xcode
* To run on a real device, you will need to locally modify the signing options:
    * Click on "Moonlight" at the top of the left sidebar
    * Click on the "Signing & Capabilities" tab
    * Under "Targets", select "Moonlight" (for iOS/iPadOS) or "Moonlight TV" (for tvOS)
    * In the "Team" dropdown, select your name. If your name doesn't appear, you may need to sign into Xcode with your Apple account.
    * Change the "Bundle Identifier" to something different. You can add your name or some random letters to make it unique.
    * Now you can select your Apple device in the top bar as a target and click the Play button to run.
