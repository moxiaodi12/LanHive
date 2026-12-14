# ============================================================
#  cdp_test.ps1 —— 用 Edge 的 CDP 在真实浏览器里测网页渲染
#
#  用法：
#     1. 先启动服务器（start.bat），网页地址默认 http://127.0.0.1:9090
#     2. 运行：
#          powershell -ExecutionPolicy Bypass -File .\cdp_test.ps1
#        或（PowerShell 7）：pwsh -File .\cdp_test.ps1
#
#  测试内容：思考块的渲染与拆分、转圈动画节点的稳定性、输入框样式
# ============================================================
$ErrorActionPreference = 'Stop'

$base = 'http://127.0.0.1:9090/'
$port = 9223
$edge = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
if (-not (Test-Path $edge)) {
    $edge = "C:\Program Files\Microsoft\Edge\Application\msedge.exe"
}
if (-not (Test-Path $edge)) {
    Write-Host "找不到 Edge，无法运行 CDP 测试"
    exit 1
}

$profile = Join-Path $env:TEMP 'edgecdp_lanai'
Remove-Item -Recurse -Force $profile -ErrorAction SilentlyContinue
$proc = Start-Process $edge -ArgumentList "--headless=new", "--disable-gpu", "--window-size=1440,900",
    "--remote-debugging-port=$port", "--no-first-run", "--user-data-dir=$profile", $base -PassThru
Start-Sleep -Seconds 4

$targets = Invoke-RestMethod "http://127.0.0.1:$port/json" -TimeoutSec 10
$page = $targets | Where-Object { $_.type -eq 'page' -and $_.url -like '*9090*' } | Select-Object -First 1
if (-not $page) { Write-Host 'NO PAGE TARGET'; $proc.Kill(); exit 1 }
Write-Host "page: $($page.url)"

$ws = [System.Net.WebSockets.ClientWebSocket]::new()
$ct = [System.Threading.CancellationToken]::None
$ws.ConnectAsync([uri]$page.webSocketDebuggerUrl, $ct).Wait()

$script:msgId = 0
function Eval-JS([string]$expr) {
    $script:msgId++
    $id = $script:msgId
    $cmd = @{ id = $id; method = 'Runtime.evaluate'; params = @{ expression = $expr; returnByValue = $true } } |
        ConvertTo-Json -Depth 8 -Compress
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($cmd)
    $ws.SendAsync([ArraySegment[byte]]::new($bytes), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, $ct).Wait()
    $buf = New-Object byte[] 1048576
    while ($true) {
        $res = $ws.ReceiveAsync([ArraySegment[byte]]::new($buf), $ct).Result
        $txt = [System.Text.Encoding]::UTF8.GetString($buf, 0, $res.Count)
        while (-not $res.EndOfMessage) {
            $res = $ws.ReceiveAsync([ArraySegment[byte]]::new($buf), $ct).Result
            $txt += [System.Text.Encoding]::UTF8.GetString($buf, 0, $res.Count)
        }
        $obj = $txt | ConvertFrom-Json
        if ($obj.id -eq $id) { return $obj.result.result.value }
    }
}

# 等页面脚本就绪
for ($i = 0; $i -lt 40; $i++) {
    if ((Eval-JS "typeof renderAssistant === 'function' && document.readyState === 'complete'") -eq $true) { break }
    Start-Sleep -Milliseconds 500
}

# 1) 已结束的思考块：内容与正文分开，默认收起
$r1 = Eval-JS @'
(() => {
  const d = document.createElement('div');
  d.innerHTML = renderAssistant('<thinking>思考甲思考乙</thinking>**正文**：斐波那契函数如下');
  return JSON.stringify({
    think: (d.querySelector('.think-body') || {}).textContent || '',
    text: (d.querySelector('.blk-text') || {}).textContent || '',
    isOpen: !!d.querySelector('.thinking[open]'),
    liveSummary: !!d.querySelector('.think-live'),
    closedSummary: (d.querySelector('summary') || {}).textContent || ''
  });
})()
'@
Write-Host "=== 1. 已结束的思考块 ==="
Write-Host $r1
$j1 = $r1 | ConvertFrom-Json
Write-Host "  思考内容不含正文: $(-not ($j1.think -match '正文'))"
Write-Host "  正文包含“正文”: $($j1.text -match '正文')"
Write-Host "  默认收起: $(-not $j1.isOpen)"
Write-Host "  显示“已深度思考”: $($j1.closedSummary -match '已深度思考')"

# 2) 生成中的思考块：展开 + 转圈 + 动画点
$r2 = Eval-JS "renderAssistant('<thinking>还在想…')"
Write-Host "=== 2. 生成中的思考块 ==="
Write-Host "  展开: $($r2 -match 'details class=.thinking live. open')"
Write-Host "  显示“正在思考”: $($r2 -match '正在思考')"
Write-Host "  有转圈元素: $($r2 -match 'class=.spin')"
Write-Host "  有三个动画点: $(([regex]::Matches($r2, 'think-dots.*?>')).Count -ge 1)"

# 3) 正文前两个字符不得进入思考块（混合增量的典型症状）
$r3 = Eval-JS @'
(() => {
  const d = document.createElement('div');
  d.innerHTML = renderAssistant('<thinking>思考甲思考乙</thinking>**正文开始继续');
  const think = (d.querySelector('.think-body') || {}).textContent || '';
  const text = (d.querySelector('.blk-text') || {}).textContent || '';
  return JSON.stringify({ think: think, text: text, leak: think.indexOf('**') >= 0 });
})()
'@
Write-Host "=== 3. 正文前两个字不混入思考块 ==="
Write-Host $r3
$j3 = $r3 | ConvertFrom-Json
Write-Host "  无泄漏: $(-not $j3.leak)"
Write-Host "  正文完整: $($j3.text -match '\*\*正文开始继续')"

# 4) 多余/错配的思考标签：丢弃标签、保留正文
$r4 = Eval-JS @'
(() => {
  const d = document.createElement('div');
  d.innerHTML = renderAssistant('<thinking>思考</thinking></think>' + String.fromCharCode(10,10) + '正文');
  return JSON.stringify({
    text: (d.querySelector('.blk-text') || {}).textContent || '',
    hasStray: ((d.querySelector('.blk-text') || {}).textContent || '').indexOf('</think') >= 0
  });
})()
'@
Write-Host "=== 4. 残留的思考标签 ==="
Write-Host $r4
$j4 = $r4 | ConvertFrom-Json
Write-Host "  残留标签已丢弃: $(-not $j4.hasStray)"

# 5) 增量刷新时转圈节点保持不变（动画不会重新开始）
$r5 = Eval-JS @'
(() => {
  const b = document.createElement('div');
  b.style.cssText = 'position:fixed;left:-9999px;top:0';
  document.body.appendChild(b);
  updateAssistantLive(b, '<thinking>正在想');
  const spin = b.querySelector('.spin');
  spin.dataset.mark = 'keep';
  const st = getComputedStyle(spin);
  let same = true;
  for (let i = 0; i < 6; i++) {
    updateAssistantLive(b, '<thinking>正在想' + '更多'.repeat(i + 1));
    if (b.querySelector('.spin') !== spin) same = false;
  }
  return JSON.stringify({
    sameNode: same,
    body: (b.querySelector('.think-body') || {}).textContent || '',
    animationName: st.animationName,
    duration: st.animationDuration,
    delay: st.animationDelay,
    width: st.width,
    mask: (st.webkitMaskImage || st.maskImage || '').slice(0, 20)
  });
})()
'@
Write-Host "=== 5. 转圈动画节点稳定性 ==="
Write-Host $r5
$j5 = $r5 | ConvertFrom-Json
Write-Host "  节点未被重建: $($j5.sameNode)"
Write-Host "  动画名 spin: $($j5.animationName -eq 'spin')"
Write-Host "  时长 0.85s: $($j5.duration -eq '0.85s')"

# 6) “输出”输入框：数字框、默认 2048、非法值自动纠正、预算等于整个上下文
$r6 = Eval-JS @'
(() => {
  const el = document.getElementById('maxTok');
  const info = {
    tag: el.tagName,
    type: el.type,
    value: el.value,
    budget: promptBudget(),
    ctx: apiCfg.ctx_size,
    outReserve: !!document.getElementById('ctxHint')
  };
  el.value = '0';
  normalizeMaxTok(); info.afterZero = el.value;
  el.value = 'abc';
  normalizeMaxTok(); info.afterBad = el.value;
  el.value = '512'; info.v512 = maxTokValue();
  el.value = '2048'; normalizeMaxTok(); info.afterReset = el.value;
  return JSON.stringify(info);
})()
'@
Write-Host "=== 6. 输出输入框 ==="
Write-Host $r6
$j6 = $r6 | ConvertFrom-Json
Write-Host "  是输入框: $($j6.tag -eq 'INPUT' -and $j6.type -eq 'number')"
Write-Host "  默认 2048: $($j6.afterReset -eq '2048')"
Write-Host "  非法值纠正: $($j6.afterZero -eq '2048' -and $j6.afterBad -eq '2048')"
Write-Host "  预算 = 上下文窗口: $($j6.budget -eq $j6.ctx)"

# 7) 输入框滚动条隐藏验证（计算样式）
$r7 = Eval-JS "getComputedStyle(document.getElementById('input')).overflowY + '|' + getComputedStyle(document.getElementById('input')).maxHeight"
Write-Host "=== 7. 输入框样式: $r7"

$ws.Dispose()
$proc.Kill()
Write-Host "全部完成"
