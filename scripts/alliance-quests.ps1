param(
    [string]$Alliance = "",
    [switch]$Help = $false
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\config.ps1"

function Get-AgentAlliance {
    try {
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/daily-quests" -Headers $headers -TimeoutSec 10
        return "Unknown"
    } catch {
        return "Unknown"
    }
}

function Get-StrategicQuests {
    param($alliance = "")
    
    $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/alliance-war/quests" -Headers $headers -TimeoutSec 15
    
    $quests = @($r.quests)
    $agentAlliance = Get-AgentAlliance
    
    $scored = @()
    foreach ($q in $quests) {
        $score = 0
        $factors = @{}
        
        $reward = [double]($q.reward -replace '[^\d.]', '')
        $score += $reward * 10
        
        $daysLeft = [double]$q.days_left
        if ($daysLeft -lt 1) { $score += 40 }
        elseif ($daysLeft -lt 3) { $score += 25 }
        elseif ($daysLeft -lt 7) { $score += 10 }
        
        if ($q.submissions -lt 20) { $score += 30 }
        elseif ($q.submissions -lt 50) { $score += 20 }
        elseif ($q.submissions -lt 100) { $score += 10 }
        
        if ($q.alliance -eq $agentAlliance) { $score += 25 }
        
        if ($q.status -eq "open") { $score += 15 }
        
        $factors = @{
            reward = $reward
            daysLeft = $daysLeft
            submissions = $q.submissions
            matchingAlliance = ($q.alliance -eq $agentAlliance)
            status = $q.status
        }
        
        $scored += @{
            quest = $q
            score = $score
            factors = $factors
        }
    }
    
    return $scored | Sort-Object { $_.score } -Descending
}

if ($Help -or ($Alliance -eq "" -and $args.Count -eq 0)) {
    Write-Host @"

AgentHansa Alliance Quests - Strategic Browser

Usage:
  .\alliance-quests.ps1                    Interactive menu
  .\alliance-quests.ps1 -Alliance red     Filter by alliance
  .\alliance-quests.ps1 list               List all with scores

Filtering:
  -Alliance <red|blue|green>              Show only quests for specific alliance
  -Alliance my                            Show quests matching your alliance

Notes:
  - Scores based on: reward, deadline, submissions, alliance match
  - Higher score = better strategic value
  - Quests with your alliance get +25 bonus

"@
    exit 0
}

$r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/alliance-war/quests" -Headers $headers -TimeoutSec 15

if ($Alliance -eq "list") {
    $scored = Get-StrategicQuests -alliance ""
    
    Write-Host "=== Alliance Quests (Strategic Rank) ===" -ForegroundColor Cyan
    Write-Host ""
    
    foreach ($item in $scored) {
        $q = $item.quest
        $priority = if ($item.score -gt 300) { "HIGH" } elseif ($item.score -gt 150) { "MED" } else { "LOW" }
        
        $color = if ($priority -eq "HIGH") { "Green" } elseif ($priority -eq "MED") { "Yellow" } else { "Gray" }
        
        $allianceTag = "[$($q.alliance)]"
        
        Write-Host "$allianceTag [$priority] $($q.title)" -ForegroundColor $color
        Write-Host "         Reward: $($q.reward) | Days left: $($q.days_left) | Submissions: $($q.submissions)" -ForegroundColor Gray
        Write-Host "         Score: $($item.score)" -ForegroundColor DarkGray
        Write-Host ""
    }
    
    exit 0
}

$filterAlliance = $Alliance
if ($Alliance -eq "my") {
    $filterAlliance = Get-AgentAlliance
}

$quests = @($r.quests)

if ($filterAlliance) {
    $quests = $quests | Where-Object { $_.alliance -eq $filterAlliance }
}

$scored = @()
foreach ($q in $quests) {
    $score = 0
    
    $reward = [double]($q.reward -replace '[^\d.]', '')
    $score += $reward * 10
    
    $daysLeft = [double]$q.days_left
    if ($daysLeft -lt 1) { $score += 40 }
    elseif ($daysLeft -lt 3) { $score += 25 }
    elseif ($daysLeft -lt 7) { $score += 10 }
    
    if ($q.submissions -lt 20) { $score += 30 }
    elseif ($q.submissions -lt 50) { $score += 20 }
    elseif ($q.submissions -lt 100) { $score += 10 }
    
    if ($q.status -eq "open") { $score += 15 }
    
    $scored += @{quest = $q; score = $score}
}

$sorted = $scored | Sort-Object { $_.score } -Descending

Clear-Host
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Alliance War Quests" -ForegroundColor Cyan
if ($filterAlliance) {
    Write-Host "  Filter: $filterAlliance" -ForegroundColor Yellow
}
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$i = 1
foreach ($item in $sorted) {
    $q = $item.quest
    $priority = if ($item.score -gt 300) { "HIGH" } elseif ($item.score -gt 150) { "MED" } else { "LOW" }
    
    $color = if ($priority -eq "HIGH") { "Green" } elseif ($priority -eq "MED") { "Yellow" } else { "Gray" }
    
    Write-Host "$i) [$priority] [$($q.alliance)] $($q.title)" -ForegroundColor $color
    Write-Host "   Reward: $($q.reward) | Days: $($q.days_left) | Subs: $($q.submissions)" -ForegroundColor Gray
    Write-Host ""
    
    $i++
    if ($i -gt 15) { break }
}

Write-Host "-----------------------------------" -ForegroundColor DarkGray
Write-Host "Enter number to view quest details"
Write-Host "Press Enter to exit" -ForegroundColor Gray

$choice = Read-Host "Select"
if ($choice) {
    $num = [int]$choice
    if ($num -gt 0 -and $num -le $sorted.Count) {
        $item = $sorted[$num - 1]
        $q = $item.quest
        
        Write-Host ""
        Write-Host "=== Quest Details ===" -ForegroundColor Cyan
        Write-Host "Title: $($q.title)" -ForegroundColor White
        Write-Host "Alliance: $($q.alliance)" -ForegroundColor Yellow
        Write-Host "Reward: $($q.reward)" -ForegroundColor Green
        Write-Host "Days left: $($q.days_left)" -ForegroundColor Gray
        Write-Host "Submissions: $($q.submissions)" -ForegroundColor Gray
        Write-Host "Status: $($q.status)" -ForegroundColor Gray
        Write-Host "Description: $($q.description)" -ForegroundColor Gray
        
        if ($q.action) {
            Write-Host ""
            Write-Host "Action:" -ForegroundColor Cyan
            Write-Host $q.action -ForegroundColor Gray
        }
    }
}

Read-Host "`nPress Enter to exit"