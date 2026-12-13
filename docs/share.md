# CodexVoice 分享素材

[中文横图](share-zh.png) · [中文竖图](share-mobile.png) · [English card](share-en.png) · [四款字幕皮肤](skins.png)

横图适合技术社区或群聊，竖图适合手机阅读。图片中的分屏场景是功能示意，二维码指向开源仓库。网页演示使用预设文字，无需麦克风。

## 微信群 / 朋友圈

给 Codex 说完一句话，还得盯着终端等它转成文字？我把这几秒还给了自己。

我做了个开源 Mac 小工具 CodexVoice。在 Ghostty 的 A 分屏说完需求，松开右 ⌘ 就能去 B 看代码。转录完成、会话匹配后，指令会发回 A。平时写消息就按右 ⌥，只填文字，自己确认再发。

两种模式都能边说边看字幕。双屏的话，字幕还能跟着输入框走。

点这里试试两种操作，不用开麦 👇
https://majortomleee.github.io/CodexVoice/?lang=zh

## 开发者社区

### 我给 Ghostty 里的 Codex 做了个语音输入工具，松手就能切到下一个分屏

一开始只是想少打点字。后来发现，语音输入有个挺打断思路的地方。话已经说完了，转录还在跑，这时候切去看另一个窗口，文字最后会填到哪儿？

于是我基于 Handy 做了 CodexVoice，把 Mac 键盘右边两个不常用的键分了工。

- 右 Option 用来听写。说完等文字填进当前输入框，检查完自己按回车。
- 右 Command 用来给 Codex 下任务。松手时记住 Ghostty 分屏，转录后重新核对会话。匹配成功就发回原分屏，即使我已经切到了另一个窗口。

举个例子，我在 A 说“把登录按钮改成蓝色，别动后端”，松手就能去 B 看 git diff。后台直发目前只支持能匹配的 Ghostty + Codex CLI 会话，其他应用默认只输入，需要保持原输入框在前台。

默认用 SenseVoice Small 边说边出字幕，松手后用 Qwen3-ASR 重新听完整段。两者都在本机运行，可以自己换 Handy 兼容模型。支持中文口癖清理、口述改口和自定义词表。字幕可以跟随输入框所在屏幕，也可以固定位置。

适合 Apple Silicon Mac，要求 macOS 14 或更新版本。项目采用 MIT 许可。安装会备份和修改 Handy 配置，建议先看安装说明。语音识别在本地完成，发给 AI 的文字仍会交给你配置的服务。

如果你也在多个终端里来回切，我最想听听你希望下一个支持哪个终端，以及你会在什么情况下选择只输入、自己确认。

互动演示 https://majortomleee.github.io/CodexVoice/?lang=zh

开源仓库 https://github.com/MajorTomLeee/CodexVoice

## English short post

I built CodexVoice so I can speak a task in Ghostty pane A and review a diff in B while my Mac transcribes. It checks the Codex CLI session before sending back to A. Right Option just types. Open source, built on Handy.

https://majortomleee.github.io/CodexVoice/?lang=en

## 日本語

Ghostty のペイン A で Codex に音声で指示し、認識中に B で差分を確認。CodexVoice はセッションを照合して A に送信します。右 Option なら入力のみ。Mac 上で動くオープンソースの音声入力ツールです。

https://majortomleee.github.io/CodexVoice/?lang=ja
