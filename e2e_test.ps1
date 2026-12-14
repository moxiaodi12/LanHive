# ============================================================
#  e2e_test.ps1 —— 接口端到端测试（服务器启动后运行）
#
#  用法：
#      powershell -ExecutionPolicy Bypass -File .\e2e_test.ps1
#
#  覆盖：首页、连续两轮对话、状态接口、系统提示词接口、
#        上下文已满时拒绝新请求（不裁剪历史）
# ============================================================
$ErrorActionPreference = 'Stop'
$base = 'http://127.0.0.1:9090'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Post-Json([string]$path, $obj) {
    $body = ($obj | ConvertTo-Json -Depth 8 -Compress)
    return Invoke-WebRequest -Uri "$base$path" -Method Post -ContentType 'application/json; charset=utf-8' `
        -Body $utf8.GetBytes($body) -TimeoutSec 15
}

function Wait-Result([string]$ticket, [int]$rounds = 90) {
    $res = $null
    for ($i = 0; $i -lt $rounds; $i++) {
        Start-Sleep -Seconds 1
        $res = Invoke-RestMethod -Uri "$base/api/result?ticket=$ticket" -TimeoutSec 5
        if ($res.state -ne 'queued' -and $res.state -ne 'generating') { break }
    }
    return $res
}

Write-Host '=== 1. 首页 ==='
$h = Invoke-WebRequest -Uri "$base/" -TimeoutSec 10
Write-Host "HTTP $($h.StatusCode) 长度 $($h.Content.Length) 含示例按钮: $($h.Content -match 'class="chip"')"

Write-Host ''
Write-Host '=== 2. 配置接口 ==='
$cfg = Invoke-RestMethod -Uri "$base/api/config" -TimeoutSec 5
$cfgKeys = ($cfg.PSObject.Properties.Name) -join ','
Write-Host "ctx=$($cfg.ctx_size) 提示词长度=$($cfg.system_prompt.Length) 返回字段=$cfgKeys"
Write-Host "  不含 max_tokens: $(-not ($cfg.PSObject.Properties.Name -contains 'max_tokens'))"
Write-Host "  提示词预览: $($cfg.system_prompt.Substring(0, [Math]::Min(40, $cfg.system_prompt.Length)))"

Write-Host ''
Write-Host '=== 3. 第一轮对话（system 提示词由服务器注入）==='
$m1 = @(
    @{ role = 'user'; content = '我喜欢的数字是 42' }
)
$r1 = Post-Json '/api/chat' @{ client = 'e2e-user-1'; messages = $m1; max_tokens = 512 }
$t1 = ($r1.Content | ConvertFrom-Json).ticket
Write-Host "ticket=$t1"
$res1 = Wait-Result $t1
Write-Host "第一轮: state=$($res1.state) prompt=$($res1.prompt_tokens) comp=$($res1.completion_tokens)"
$text1 = [string]$res1.text
Write-Host "  思考块标签数: $(([regex]::Matches($text1, '<thinking>')).Count) / $(([regex]::Matches($text1, '</thinking>')).Count)"
$answer1 = $text1 -replace '<thinking>[\s\S]*?</thinking>', ''
Write-Host "  回答预览: $(($answer1 -replace '\s+', ' ').Substring(0, [Math]::Min(60, ($answer1 -replace '\s+', ' ').Length)))"

Write-Host ''
Write-Host '=== 4. 第二轮（引用第一轮内容，验证连续对话）==='
$m2 = @(
    @{ role = 'user'; content = '我喜欢的数字是 42' },
    @{ role = 'assistant'; content = $answer1 },
    @{ role = 'user'; content = '我刚才说的数字是多少？只回答数字' }
)
$r2 = Post-Json '/api/chat' @{ client = 'e2e-user-1'; messages = $m2; max_tokens = 200 }
$t2 = ($r2.Content | ConvertFrom-Json).ticket
$res2 = Wait-Result $t2
$answer2 = ([string]$res2.text) -replace '<thinking>[\s\S]*?</thinking>', ''
$answer2 = ($answer2 -replace '\s+', ' ')
Write-Host "第二轮: state=$($res2.state) 回答: $($answer2.Substring(0, [Math]::Min(80, $answer2.Length)))"

Write-Host ''
Write-Host '=== 5. 状态接口 ==='
$st = Invoke-RestMethod -Uri "$base/api/status?client=e2e-user-1" -TimeoutSec 5
Write-Host "llama_ok=$($st.llama_ok) ctx=$($st.ctx_size) queue=$($st.queue_len) pos=$($st.your_position)"

Write-Host ''
Write-Host '=== 6. 提示词装不下：应返回 409 且不裁剪历史 ==='
$big = ('这是一段用于测试上下文上限的长文本。' * 2600)
$code = 0
$errText = ''
try {
    $rb = Post-Json '/api/chat' @{ client = 'e2e-ctx-full'; messages = @(@{ role = 'user'; content = $big }); max_tokens = 2048 }
    $code = [int]$rb.StatusCode
    $errText = [string]$rb.Content
} catch {
    $resp = $_.Exception.Response
    if ($resp) {
        $code = [int]$resp.StatusCode
        $errText = $_.ErrorDetails.Message
    }
}
Write-Host "HTTP $code  含 context_full: $($errText -match 'context_full')"
if ($code -ne 409) { Write-Host '  !! 期望 409' }

Write-Host ''
Write-Host '=== 全部测试完成 ==='
