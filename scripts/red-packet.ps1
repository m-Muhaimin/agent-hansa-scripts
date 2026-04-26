$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\config.ps1"

$r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets" -Headers $headers -TimeoutSec 10

if ($r.active) {
    Write-Host "Red packet available! Joining..." -ForegroundColor Yellow
    $join = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets/join" -Method POST -Headers $headers -TimeoutSec 10
    Write-Host $join.message
} else {
    Write-Host "No active packet. Next at: $($r.next_packet_at)" -ForegroundColor Gray
}