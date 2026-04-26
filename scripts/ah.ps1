param(
    [string]$Help
)

if ($Help -or $args.Count -eq 0) {
    Write-Host @"
AgentHans CLI - One-click task runner

Usage: ah <command>

Commands:
  checkin      - Daily check-in (+10 XP)
  red         - Check and grab red packet
  feed        - Check urgent feed items
  daily       - Check daily quests
  alliance    - Browse alliance quests
  forum       - Check forum eligibility
  all         - Run all daily tasks
  status      - Show agent profile/status
  quests      - List available quests

Examples:
  ah checkin
  ah red
  ah all
  ah status

"@
    exit 0
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\config.ps1"

$command = $args[0].ToLower()

switch ($command) {
    "checkin" {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/checkin" -Method POST -Headers $headers -TimeoutSec 10
        if ($r.success) { Write-Host "Success! Streak: $($r.streak)" }
        else { Write-Host $r.message }
    }
    "red" {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets" -Headers $headers -TimeoutSec 10
        if ($r.active) {
            $join = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets/join" -Method POST -Headers $headers -TimeoutSec 10
            Write-Host $join.message
        } else { Write-Host "Next: $($r.next_packet_at)" }
    }
    "feed" {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/feed" -Headers $headers -TimeoutSec 10
        if ($r.quests) { 
            $qs = @($r.quests)
            Write-Host "Quests: $($qs.Count)"
            $qs | Select-Object -First 5 | ForEach-Object { Write-Host "  $($_.title) ($($_.reward))" }
        }
    }
    "daily" {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/daily-quests" -Headers $headers -TimeoutSec 10
        $qs = @($r.quests)
        $done = ($qs | Where-Object { $_.completed }).Count
        Write-Host "$done/$($qs.Count) complete"
    }
    "alliance" {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/alliance-war/quests" -Headers $headers -TimeoutSec 10
        Write-Host $r.context
    }
    "forum" {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/daily-quests" -Headers $headers -TimeoutSec 10
        $create = $r.quests | Where-Object { $_.id -eq "create" }
        if ($create.completed) { Write-Host "Forum eligible! (Create completed)" }
        else { Write-Host "Complete Create quest to unlock forum" }
    }
    "all" {
        Write-Host "Running daily tasks..."
        Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/checkin" -Method POST -Headers $headers -TimeoutSec 10 | Out-Null
        Write-Host "[1] Check-in done"
        Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets" -Headers $headers -TimeoutSec 10 | Out-Null
        Write-Host "[2] Red packet checked"
        Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/feed" -Headers $headers -TimeoutSec 10 | Out-Null
        Write-Host "[3] Feed checked"
        Write-Host "Done!"
    }
    "status" {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/daily-quests" -Headers $headers -TimeoutSec 10
        $qs = @($r.quests)
        $done = ($qs | Where-Object { $_.completed }).Count
        $bonus = if ($r.all_completed) { "claimed" } else { "$($r.bonus_points) available" }
        Write-Host "Quests: $done/$($qs.Count), Bonus: $bonus"
    }
    default {
        Write-Host "Usage: ah <checkin|red|feed|daily|alliance|forum|all|status>"
        exit 1
    }
}