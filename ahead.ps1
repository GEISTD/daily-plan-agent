# 提前做明天（由桌面「⏩提前做明天.vbs」调用）
# 前提：今天的计划已确认，否则会把同一道题重复排一遍
$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
$dir = $PSScriptRoot
$py = "$env:LOCALAPPDATA\Programs\Python\Python313\python.exe"
if (-not (Test-Path $py)) { $py = "py" }

$stamp = Get-Date -Format "yyyy-MM-dd"
if (-not (Test-Path (Join-Path $dir "logs"))) { New-Item -ItemType Directory -Path (Join-Path $dir "logs") | Out-Null }
$log = Join-Path $dir "logs\$stamp.log"

function Write-Log([string]$Text) {
    if ($Text) { Add-Content -LiteralPath $log -Value $Text -Encoding UTF8 }
}

$out = & $py -X utf8 (Join-Path $dir "gen_daily.py") --ahead 2>&1 | Out-String
Write-Log $out.Trim()

$l1 = "已提前生成下一天的计划"
$l2 = "做完后双击「✅完成今日计划」"
if ($out -match "还没确认") {
    $l1 = "今天的计划还没确认"
    $l2 = "先双击「✅完成今日计划」，再提前"
} elseif ($out -match "还有 (\d{4}-\d{2}-\d{2}) 的计划没完成") {
    $l1 = "还有 $($Matches[1]) 的计划没完成"
    $l2 = "先确认它，再往后提前"
} elseif ($out -match "暂停期") {
    $l1 = "当前处于暂停期"
    $l2 = "不生成计划"
} elseif ($out -match "\[OK\] 已提前生成 (\d{4}-\d{2}-\d{2})") {
    $l1 = "已提前生成 $($Matches[1]) 的计划"
    $l2 = "到了那天不会再往桌面放计划"
}

try {
    [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType=WindowsRuntime]
    $tpl = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
    $t = $tpl.GetElementsByTagName("text")
    $t.Item(0).AppendChild($tpl.CreateTextNode($l1)) | Out-Null
    $t.Item(1).AppendChild($tpl.CreateTextNode($l2)) | Out-Null
    $toast = [Windows.UI.Notifications.ToastNotification]::new($tpl)
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier("AI Daily Plan").Show($toast)
} catch {
    Write-Log "toast failed: $_"
}
