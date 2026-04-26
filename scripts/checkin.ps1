$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\config.ps1"

$r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/checkin" -Method POST -Headers $headers -TimeoutSec 10

if ($r.success) {
    Write-Host "Check-in successful!" -ForegroundColor Green
    Write-Host "Streak: $($r.streak) days"
} else {
    Write-Host $r.message -ForegroundColor Yellow
}