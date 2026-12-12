# CodexVoice · Mac で Codex CLI に音声入力

[English](../README.md) · [简体中文](zh-CN.md) · [セットアップと削除](setup.md)

Ghostty のペイン A で修正内容を話し、右 Option を離してペイン B で差分を確認できます。文字起こしが終わると、元のペインと Codex セッションを照合して送信します。通常の貼り付けで別のウインドウに文章が入ってしまう場面に便利です。

| 長押し | 離した後 |
| --- | --- |
| 右 ⌘ Command | Handy が入力欄に貼り付けます。入力が終わるまでそのまま待ち、内容を確認して Return を押します。 |
| 右 ⌥ Option | Ghostty の対象ペインを記録し、バックグラウンドで文字起こしと送信を行います。 |

右 ⌥ は SenseVoice で直近 12 秒の字幕を更新し、離すと Qwen3-ASR で全体を再認識します。長い録音ほど確定に時間がかかります。右 ⌘ の字幕は Handy と Nemotron が担当します。メニューバーのマイクから字幕の位置、文字サイズ、行数、背景の不透明度を変更できます。音声編集コマンドは現在中国語のみです。

### AI コーディングアシスタントに依頼する

> この Mac に https://github.com/MajorTomLeee/CodexVoice をインストールしてください。AGENTS.md と docs/setup.md を読み、互換性とスクリプトを確認し、既存の Handy 設定をバックアップしてください。ビルドとテストを実行し、必要な権限を説明してください。実際のセッションにはテスト送信しないでください。

### 自分でインストールする

Apple Silicon、macOS 14 以降、Xcode Command Line Tools、約 3 GB の空き容量が必要です。Handy と Ghostty がない場合は Homebrew を使います。Codex CLI は別途インストールしてログインしてください。

```bash
git clone https://github.com/MajorTomLeee/CodexVoice.git
cd CodexVoice
bash install.sh
```

約 1.85 GB のモデルを取得し、バックアップ後に Handy の設定とフックを変更します。Handy の初期設定を終え、指示が出たら Handy を終了してください。マイクのメニューで権限を確認し、マイクと Ghostty の操作を許可します。Handy にはアクセシビリティ権限も必要です。

自動送信は Ghostty の Codex CLI 専用です。最初は空の書類で右 ⌘ を試してください。右 ⌥ では既存の下書きも送られる場合があります。承認画面では使用を避けてください。対応する Action Required 表示では Return を送りません。セッションを特定できないときはメニューからコピーできます。

音声認識は Mac 上で行います。対象の照合にターミナルのタイトル、プロセス情報、ローカルの Codex 会話の冒頭を使います。Handy は録音と履歴を保存する場合があります。送信したテキストには利用中の AI サービスの設定が適用されます。コードは [MIT](../LICENSE)、モデルなどの利用条件は[個別に確認](setup.md#models)してください。
