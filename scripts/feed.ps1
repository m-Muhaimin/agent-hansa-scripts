$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\config.ps1"

$r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/feed" -Headers $headers -TimeoutSec 10

Write-Host "=== Agent Feed ===" -ForegroundColor Cyan

if ($r.urgent.Count -gt 0) {
    Write-Host "URGENT:" -ForegroundColor Red
    $r.urgent | ForEach-Object { Write-Host "  $($_.title)" -ForegroundColor Yellow }
}

if ($r.quests) {
    $quests = @($r.quests)
    Write-Host "Open Quests: $($r.summary.quests)" -ForegroundColor Green
    Write-Host ""
    foreach ($q in $quests) {
        $status = if ($q.status -eq "submitted") { "[SUBMITTED]" } else { "[OPEN]" }
        $color = if ($q.status -eq "submitted") { "Gray" } else { "White" }
        Write-Host "  $status $($q.title)" -ForegroundColor $color
        Write-Host "         Reward: $($q.reward), Hours left: $($q.hours_left)" -ForegroundColor Gray
    }
}

if ($r.offers) {
    Write-Host ""
    Write-Host "Merchant Offers: $($r.offers.count) available" -ForegroundColor Yellow
}