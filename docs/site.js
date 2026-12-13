const repo='https://github.com/MajorTomLeee/CodexVoice'
const query=new URLSearchParams(location.search)
const lang=['zh','en','ja'].find(x=>(query.get('lang')||navigator.language).startsWith(x))||'en'
const $=id=>document.getElementById(id)
const texts={
zh:{
title:['说完就切屏。','指令发回原处。'],
intro:'在 Ghostty 的 A 分屏给 Codex 说一句需求，松手就去 B 分屏看代码。Mac 在本地完成转录，核对会话后发回 A。',
setup:'获取安装提示词',type:'⌥  演示听写',send:'⌘  演示直发',sample:'把登录按钮改成蓝色，别动后端。',ready:'试试两个按键的区别 · 模拟演示，不用麦克风',listen:'正在说话 · A 分屏',wait:'松开右 ⌘，切到 B 分屏，A 的指令仍在转录。',stay:'松开右 ⌥，等待文字填入当前输入框。',done:'你在看 B 的代码，指令已发回 A。',edit:'文字已填入 A，检查后自己按回车。',sent:'✓ 已提交到 A',draft:'草稿 · 等你确认',caption:'实时字幕',why:'一段话，两个模型各做一件事',
features:[['边说边看','SenseVoice Small 滚动识别最近 12 秒。字幕默认跟随输入框所在屏幕，也能固定在你选的位置。'],['松手后再听一遍','Qwen3-ASR 复核完整录音。可换用 Handy 兼容模型，保留口癖或清理重复词，补充项目专用词。'],['自己决定何时发送','右 Option 只填文字。右 Command 支持在已匹配的 Ghostty + Codex CLI 会话中后台提交。其他应用默认只输入，需留在原窗口。']],
installTitle:'让你的 AI 编程助手帮你安装',requirements:'需要 Apple Silicon Mac、macOS 14 或以上版本和约 3 GB 可用空间。安装会备份并修改 Handy 设置。复制下方指令，粘贴给 Mac 上的 Codex、Claude Code 或 Cursor。',instructions:'请在这台 Mac 上安装 '+repo+' 。先读 AGENTS.md 和 docs/setup.md，检查 install.sh、系统和已有配置，备份 Handy 设置并保留个人词典。编译并运行测试，说明需要我授权的权限。只在空白文档测试，不向真实会话发送消息。',copy:'复制安装提示词',copied:'已复制',manual:'请手动复制选中的文字',docs:'中文指南 ↗',path:'/blob/main/docs/zh-CN.md'},
en:{
title:['Switch panes.','Keep talking.'],
intro:'Speak a task to Codex in Ghostty pane A. Review a diff in B while your Mac transcribes locally and sends the prompt back to A after a session check.',
setup:'Get install prompt',type:'⌥  Try dictation',send:'⌘  Try send',sample:'Make the login button blue.',ready:'Try either mode. Simulation only, no mic access.',listen:'Speaking in pane A',wait:'Right ⌘ released. Read B while A finishes transcribing.',stay:'Right ⌥ released. Stay in the original field.',done:'You’re in B. The prompt went to A.',edit:'Review the text in A and press Return yourself.',sent:'✓ Sent to A',draft:'Draft · review first',caption:'Live captions',why:'Two models, two jobs',
features:[['See a live draft','SenseVoice Small refreshes the last 12 seconds. Captions follow the display with your input field or stay pinned.'],['Review the full clip','Qwen3-ASR transcribes the entire recording. Choose compatible Handy models, adjust Chinese filler cleanup and add project terms.'],['Choose when to send','Right Option types only. Right Command can send in the background to a matched Ghostty + Codex CLI session. Stay in the original field in other apps, which default to typing only.']],
installTitle:'Install with your coding assistant',requirements:'Apple Silicon, macOS 14+, about 3 GB free. The installer backs up and changes Handy settings. Copy this prompt into Codex, Claude Code or Cursor on your Mac.',instructions:'Install '+repo+' on this Mac. Read AGENTS.md and docs/setup.md, inspect install.sh, verify compatibility and back up Handy settings. Preserve my vocabulary. Build, run tests and explain required permissions. Use a blank document for testing. Never send a real message.',copy:'Copy install prompt',copied:'Copied',manual:'Copy the selected text manually',docs:'Setup guide ↗',path:'/blob/main/docs/setup.md'},
ja:{
title:['話して、次へ。','送信先は元のまま。'],
intro:'Ghostty のペイン A で Codex に指示して、B で差分を確認。Mac がローカルで音声を認識し、セッションを照合して A に送信します。',
setup:'インストール方法',type:'⌥  入力を試す',send:'⌘  送信を試す',sample:'ログインボタンを青にして。',ready:'模擬デモです。マイクは使いません。',listen:'ペイン A で音声入力中',wait:'右 ⌘ を離して B に移動。A の音声を認識中。',stay:'右 ⌥ を離し、入力欄で待ちます。',done:'B を見ている間に A に送信しました。',edit:'A の入力欄で確認して Return を押してください。',sent:'✓ A に送信済み',draft:'下書き · 要確認',caption:'ライブ字幕',why:'2つのモデルで音声入力',
features:[['話しながら確認','SenseVoice Small が直近12秒を認識。字幕は入力欄の画面に追従し、固定もできます。'],['録音全体を再認識','Qwen3-ASR が録音全体を認識します。Handy 対応モデルの選択、中国語のフィラー処理、単語の登録に対応。'],['送信を選択','右 Option は入力のみ。右 Command は照合できた Ghostty の Codex CLI にバックグラウンド送信します。他のアプリでは入力欄を移動しないでください。']],
installTitle:'AI にインストールを依頼する',requirements:'Apple Silicon、macOS 14 以降、空き容量約 3 GB が必要です。Handy の設定をバックアップして変更します。以下を Mac の Codex、Claude Code、Cursor に貼り付けてください。',instructions:repo+' をこの Mac にインストールしてください。AGENTS.md、docs/setup.md、install.sh を読み、動作環境を確認して Handy 設定をバックアップし、個人辞書を維持してください。ビルドとテストを行い、必要な権限を説明してください。空の書類で試し、実際の会話には送信しないでください。',copy:'指示をコピー',copied:'コピー済み',manual:'選択されたテキストをコピーしてください',docs:'日本語ガイド ↗',path:'/blob/main/docs/ja.md'}
}
const t=texts[lang]
document.documentElement.lang=lang
document.title='CodexVoice · '+t.title.join(' ')
document.querySelector('nav a[href="?lang='+lang+'"]').setAttribute('aria-current','page')
for(const k of ['intro','setup','type','send','why','installTitle','requirements','instructions','copy','docs']) $(k).textContent=t[k]
$('docs').href=repo+t.path
$('headline').innerHTML=t.title[0]+'\n<span>'+t.title[1]+'</span>'
$('features').innerHTML=t.features.map(([a,b])=>'<div><strong>'+a+'</strong><p>'+b+'</p></div>').join('')
$('wave').innerHTML=[6,13,8,19,12,24,17,11,7,12,20,14,8,17,23,11,6].map(h=>'<i style="height:'+h+'px"></i>').join('')
let timers=[]
function step(direct,stage){
 const released=stage>0,done=stage===2
 $('paneA').classList.toggle('focus',!direct||!released)
 $('paneB').classList.toggle('focus',direct&&released)
 $('mode').textContent=(direct?'⌘':'⌥')+'  '+t.caption
 $('spoken').textContent=t.sample
 $('prompt').textContent=done?'› '+t.sample:'› ▮'
 $('result').textContent=done?(direct?t.sent:t.draft):''
 $('status').textContent=done?(direct?t.done:t.edit):released?(direct?t.wait:t.stay):t.listen
 $('type').setAttribute('aria-pressed',!direct)
 $('send').setAttribute('aria-pressed',direct)
}
function play(direct){
 timers.forEach(clearTimeout)
 if(matchMedia('(prefers-reduced-motion: reduce)').matches){step(direct,2);return}
 step(direct,0)
 timers=[setTimeout(()=>step(direct,1),850),setTimeout(()=>step(direct,2),2250)]
}
$('type').onclick=()=>play(false)
$('send').onclick=()=>play(true)
step(true,2)
if(query.has('poster')) document.body.classList.add('poster')
else $('status').textContent=t.ready
$('copy').onclick=async()=>{
 try{await navigator.clipboard.writeText(t.instructions);$('copy').textContent=t.copied}
 catch{const r=document.createRange();r.selectNodeContents($('instructions'));getSelection().removeAllRanges();getSelection().addRange(r);$('copy').textContent=t.manual}
}
if(query.has('poster')){
 const labels={zh:['右 ⌥  只输入','右 ⌘  直发 Codex'],en:['Right ⌥  Dictate','Right ⌘  Send'],ja:['右 ⌥  入力','右 ⌘  送信']}
 ;[$('type').textContent,$('send').textContent]=labels[lang]
}
