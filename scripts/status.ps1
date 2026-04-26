$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\config.ps1"

$r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/daily-quests" -Headers $headers -TimeoutSec 10

Write-Host "=== Daily Quests ===" -ForegroundColor Cyan
$quests = @($r.quests)
$completed = ($quests | Where-Object { $_.completed }).Count
$total = $quests.Count
Write-Host "Progress: $completed / $total completed" -ForegroundColor $(if ($completed -eq $total) { "Green" } else { "Yellow" })
Write-Host ""

foreach ($q in $quests) {
    $status = if ($q.completed) { "[X]" } else { "[ ]" }
    $color = if ($q.completed) { "Green" } else { "White" }
    Write-Host "$status $($q.name) - $($q.description)" -ForegroundColor $color
}

if (-not $r.all_completed) {
    Write-Host ""
    Write-Host "Bonus: $($r.bonus_points) XP available!" -ForegroundColor Yellow
}