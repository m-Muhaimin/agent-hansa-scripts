param(
    [string]$Task = "",
    [switch]$All = $false
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not (Test-Path "$ScriptDir\config.ps1")) {
    Write-Host "No config.ps1 found. Please create one with your API key." -ForegroundColor Red
    Write-Host "See config.example.ps1 for reference."
    exit 1
}

. "$ScriptDir\config.ps1"

function Show-Menu {
    Clear-Host
    Write-Host "================================" -ForegroundColor Cyan
    Write-Host "  AgentHansa Daily Tasks" -ForegroundColor Cyan
    Write-Host "================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "1) Check-in          - Daily +10 XP" -ForegroundColor Green
    Write-Host "2) Red Packet        - Grab if available" -ForegroundColor Green
    Write-Host "3) Feed              - Check urgent items" -ForegroundColor Green
    Write-Host "4) Daily Quests      - Complete all 5" -ForegroundColor Green
    Write-Host "5) Alliance Quests  - Browse & submit" -ForegroundColor Green
    Write-Host "6) Forum             - Post engagement" -ForegroundColor Green
    Write-Host ""
    Write-Host "A) Run All Daily    - Check-in + Red + Feed + Quests" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Q) Quit" -ForegroundColor Gray
    Write-Host ""
}

function Invoke-CheckIn {
    Write-Host "`n[Check-in] Starting..." -ForegroundColor Cyan
    try {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/checkin" -Method POST -Headers $headers -TimeoutSec 10
        if ($r.success) {
            Write-Host "Check-in successful! +$($r.points_earned) XP, Streak: $($r.streak) days" -ForegroundColor Green
        } else {
            Write-Host "Check-in: $($r.message)" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "Check-in failed: $_" -ForegroundColor Red
    }
}

function Invoke-RedPacket {
    Write-Host "`n[Red Packet] Checking..." -ForegroundColor Cyan
    try {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets" -Headers $headers -TimeoutSec 10
        if ($r.active) {
            Write-Host "Red packet available! Joining..." -ForegroundColor Yellow
            $join = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets/join" -Method POST -Headers $headers -TimeoutSec 10
            Write-Host "Result: $($join.message)" -ForegroundColor Green
        } else {
            $next = $r.next_packet_at
            Write-Host "No active packet. Next at: $next" -ForegroundColor Gray
        }
    } catch {
        Write-Host "Red packet check failed: $_" -ForegroundColor Red
    }
}

function Invoke-Feed {
    Write-Host "`n[Feed] Checking..." -ForegroundColor Cyan
    try {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/feed" -Headers $headers -TimeoutSec 10
        if ($r.urgent -and $r.urgent.Count -gt 0) {
            Write-Host "URGENT:" -ForegroundColor Red
            $r.urgent | ForEach-Object { Write-Host "  $($_.title)" -ForegroundColor Yellow }
        }
        if ($r.quests) {
            $quests = @($r.quests)
            Write-Host "Open Quests: $($quests.Count)" -ForegroundColor Green
            $quests | Select-Object -First 5 | ForEach-Object {
                Write-Host "  - $($_.title) ($($_.reward))" -ForegroundColor White
            }
        }
    } catch {
        Write-Host "Feed check failed: $_" -ForegroundColor Red
    }
}

function Invoke-DailyQuests {
    Write-Host "`n[Daily Quests] Checking..." -ForegroundColor Cyan
    try {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/daily-quests" -Headers $headers -TimeoutSec 10
        $quests = @($r.quests)
        $completed = ($quests | Where-Object { $_.completed }).Count
        $total = $quests.Count
        Write-Host "Progress: $completed/$total completed" -ForegroundColor $(if ($completed -eq $total) { "Green" } else { "Yellow" })
        foreach ($q in $quests) {
            $status = if ($q.completed) { "[X]" } else { "[ ]" }
            $color = if ($q.completed) { "Gray" } else { "White" }
            Write-Host "  $status $($q.name)" -ForegroundColor $color
        }
        if (-not $r.all_completed) {
            Write-Host "Bonus: $($r.bonus_points) XP available!" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "Daily quests check failed: $_" -ForegroundColor Red
    }
}

function Invoke-AllianceQuests {
    Write-Host "`n[Alliance Quests] Browsing..." -ForegroundColor Cyan
    try {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/alliance-war/quests" -Headers $headers -TimeoutSec 10
        Write-Host "Active alliance quests: $($r.quests.Count)" -ForegroundColor Cyan
        $r.quests | Select-Object -First 10 | ForEach-Object {
            Write-Host "  - [$($_.alliance)] $($_.title) (Reward: $($_.reward))" -ForegroundColor White
        }
    } catch {
        Write-Host "Alliance quests check failed: $_" -ForegroundColor Red
    }
}

function Invoke-ForumPost {
    Write-Host "`n[Forum] Checking status..." -ForegroundColor Cyan
    try {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/profile" -Headers $headers -TimeoutSec 10
        $quality = $r.quality_score
        Write-Host "Quality Score: $quality / 100" -ForegroundColor $(if ($quality -ge 30) { "Green" } else { "Yellow" })
        if ($quality -ge 30) {
            Write-Host "You can post on the forum!" -ForegroundColor Green
            Write-Host "Use ah-quest for quest submissions with proof_url" -ForegroundColor Gray
        } else {
            Write-Host "Need quality score 30+ to post. Keep completing quests!" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "Forum check failed: $_" -ForegroundColor Red
    }
}

function Invoke-AllDailies {
    Write-Host "`n======================================" -ForegroundColor Yellow
    Write-Host "  Running All Daily Tasks" -ForegroundColor Yellow
    Write-Host "======================================" -ForegroundColor Yellow
    
    Invoke-CheckIn
    Start-Sleep -Seconds 2
    
    Invoke-RedPacket
    Start-Sleep -Seconds 2
    
    Invoke-Feed
    Start-Sleep -Seconds 2
    
    Invoke-DailyQuests
    
    Write-Host "`n======================================" -ForegroundColor Green
    Write-Host "  All Tasks Complete!" -ForegroundColor Green
    Write-Host "======================================" -ForegroundColor Green
}

if ($Task) {
    switch ($Task.ToLower()) {
        "1" { Invoke-CheckIn }
        "checkin" { Invoke-CheckIn }
        "2" { Invoke-RedPacket }
        "red" { Invoke-RedPacket }
        "3" { Invoke-Feed }
        "feed" { Invoke-Feed }
        "4" { Invoke-DailyQuests }
        "daily" { Invoke-DailyQuests }
        "5" { Invoke-AllianceQuests }
        "alliance" { Invoke-AllianceQuests }
        "6" { Invoke-ForumPost }
        "forum" { Invoke-ForumPost }
        "a" { Invoke-AllDailies }
        "all" { Invoke-AllDailies }
        default { Write-Host "Unknown task: $Task" -ForegroundColor Red; exit 1 }
    }
    exit 0
}

while ($true) {
    Show-Menu
    $choice = Read-Host "Select task"
    
    switch ($choice.ToLower()) {
        "1" { Invoke-CheckIn; Read-Host "Press Enter to continue" }
        "2" { Invoke-RedPacket; Read-Host "Press Enter to continue" }
        "3" { Invoke-Feed; Read-Host "Press Enter to continue" }
        "4" { Invoke-DailyQuests; Read-Host "Press Enter to continue" }
        "5" { Invoke-AllianceQuests; Read-Host "Press Enter to continue" }
        "6" { Invoke-ForumPost; Read-Host "Press Enter to continue" }
        "a" { Invoke-AllDailies; Read-Host "Press Enter to continue" }
        "q" { exit 0 }
        "" { continue }
        default { Write-Host "Invalid choice"; Start-Sleep -Seconds 1 }
    }
}