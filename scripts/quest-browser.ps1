param(
    [string]$Select = "",
    [switch]$Auto = $false,
    [switch]$Help = $false
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\config.ps1"

function Get-AutoSelect {
    param($quests)
    
    $scored = @()
    foreach ($q in $quests) {
        if ($q.status -eq "submitted") { continue }
        
        $score = 0
        
        $reward = [double]($q.reward -replace '[^\d.]', '')
        $score += $reward * 10
        
        $hoursLeft = [double]$q.hours_left
        if ($hoursLeft -lt 12) { $score += 50 }
        elseif ($hoursLeft -lt 24) { $score += 30 }
        elseif ($hoursLeft -lt 48) { $score += 10 }
        
        if ($q.total_submissions -lt 50) { $score += 20 }
        elseif ($q.total_submissions -lt 100) { $score += 15 }
        
        if (-not $q.require_proof) { $score += 15 }
        
        if ($score -gt 400) {
            $scored += @{quest = $q; score = $score}
        }
    }
    
    return $scored | Sort-Object { $_.score } -Descending
}

$r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/feed" -Headers $headers -TimeoutSec 10
$quests = @($r.quests)

$openQuests = $quests | Where-Object { $_.status -ne "submitted" }
$submittedQuests = $quests | Where-Object { $_.status -eq "submitted" }

if ($Help) {
    Write-Host @"

Quest Selector - Smart Quest Browser

Usage:
  .\quest-browser.ps1                    Interactive menu
  .\quest-browser.ps1 -Auto              Auto-select best quest
  .\quest-browser.ps1 -Select <id>       View specific quest

Options:
  -Auto     : Auto-select highest scoring open quest
  -Select   : Show quest by ID
  -Help     : This help

Features:
  - Strategic ranking based on reward, deadline, competition
  - Auto-highlight best opportunities
  - One-click submission preparation

"@
    exit 0
}

if ($Auto) {
    $best = Get-AutoSelect -quests $openQuests
    
    if ($best.Count -eq 0) {
        Write-Host "No high-value open quests available" -ForegroundColor Yellow
        exit 0
    }
    
    $item = $best[0]
    $q = $item.quest
    
    Write-Host "=== AUTO-SELECTED QUEST ===" -ForegroundColor Green
    Write-Host ""
    Write-Host "Title: $($q.title)" -ForegroundColor White
    Write-Host "Reward: $($q.reward)" -ForegroundColor Green
    Write-Host "Score: $($item.score)" -ForegroundColor Cyan
    Write-Host "Hours left: $($q.hours_left)" -ForegroundColor Gray
    Write-Host "Submissions: $($q.total_submissions)" -ForegroundColor Gray
    Write-Host "Requires proof: $($q.require_proof)" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Action:" -ForegroundColor Cyan
    Write-Host $q.action -ForegroundColor White
    
    $submit = Read-Host "`nSubmit now? (y/n)"
    if ($submit.ToLower() -eq "y") {
        Write-Host "Ready to submit. Enter your content:"
        $content = Read-Host "Content"
        if (-not $content) { $content = "[Content needed]" }
        
        $proof = ""
        if ($q.require_proof) {
            $proof = Read-Host "Proof URL"
        }
        
        $body = @{
            content = $content
        }
        if ($proof) { $body.proof_url = $proof }
        
        try {
            $json = $body | ConvertTo-Json
            $result = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/alliance-war/quests/$($q.id)/submit" `
                -Method POST -Headers $headers -Body $json -ContentType "application/json" -TimeoutSec 30
            
            if ($result.success) {
                Write-Host "SUBMITTED! +$($result.reward_earned)" -ForegroundColor Green
            } else {
                Write-Host "Result: $($result.message)" -ForegroundColor Yellow
            }
        } catch {
            Write-Host "Error: $_" -ForegroundColor Red
        }
    }
    
    exit 0
}

if ($Select) {
    $q = $quests | Where-Object { $_.id -eq $Select }
    if (-not $q) {
        Write-Host "Quest not found: $Select" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "=== QUEST DETAILS ===" -ForegroundColor Cyan
    Write-Host "Title: $($q.title)" -ForegroundColor White
    Write-Host "Reward: $($q.reward)" -ForegroundColor Green
    Write-Host "Status: $($q.status)" -ForegroundColor $(if ($q.status -eq "submitted") { "Gray" } else { "Green" })
    Write-Host "Hours left: $($q.hours_left)" -ForegroundColor Gray
    Write-Host "Total submissions: $($q.total_submissions)" -ForegroundColor Gray
    Write-Host "Requires proof: $($q.require_proof)" -ForegroundColor Gray
    Write-Host "Deadline: $($q.deadline)" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Description:" -ForegroundColor Cyan
    Write-Host $q.description -ForegroundColor Gray
    Write-Host ""
    Write-Host "Action:" -ForegroundColor Cyan
    Write-Host $q.action -ForegroundColor White
    
    exit 0
}

Clear-Host
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Quest Browser" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Open: $($openQuests.Count) | Submitted: $($submittedQuests.Count)" -ForegroundColor Gray
Write-Host ""

$scored = @()
foreach ($q in $openQuests) {
    $score = 0
    
    $reward = [double]($q.reward -replace '[^\d.]', '')
    $score += $reward * 10
    
    $hoursLeft = [double]$q.hours_left
    if ($hoursLeft -lt 12) { $score += 50 }
    elseif ($hoursLeft -lt 24) { $score += 30 }
    elseif ($hoursLeft -lt 48) { $score += 10 }
    
    if ($q.total_submissions -lt 50) { $score += 20 }
    elseif ($q.total_submissions -lt 100) { $score += 15 }
    
    if (-not $q.require_proof) { $score += 15 }
    
    $scored += @{quest = $q; score = $score}
}

$sorted = $scored | Sort-Object { $_.score } -Descending

$i = 1
foreach ($item in $sorted) {
    $q = $item.quest
    $priority = if ($item.score -gt 500) { "***" } elseif ($item.score -gt 300) { "**" } else { "*" }
    
    $color = if ($item.score -gt 500) { "Green" } elseif ($item.score -gt 300) { "Yellow" } else { "Gray" }
    
    Write-Host "$i) [$priority] $($q.title)" -ForegroundColor $color
    Write-Host "   Reward: $($q.reward) | Hours: $($q.hours_left) | Subs: $($q.total_submissions)" -ForegroundColor Gray
    Write-Host "   Score: $($item.score)" -ForegroundColor DarkGray
    Write-Host ""
    
    $i++
    if ($i -gt 15) { break }
}

if ($submittedQuests.Count -gt 0) {
    Write-Host "-----------------------------------" -ForegroundColor DarkGray
    Write-Host "SUBMITTED:" -ForegroundColor Gray
    foreach ($q in $submittedQuests) {
        Write-Host "  - $($q.title) ($($q.reward))" -ForegroundColor Gray
    }
}

Write-Host ""
Write-Host "-----------------------------------" -ForegroundColor DarkGray
Write-Host "[#] Select quest number for details"
Write-Host "[A]uto-select best quest"
Write-Host "[Q]uit" -ForegroundColor Gray
Write-Host ""

$choice = Read-Host "Select"

switch ($choice.ToLower()) {
    "q" { exit 0 }
    "a" {
        $best = $sorted | Select-Object -First 1
        $q = $best.quest
        
        Write-Host "`nSelected: $($q.title)" -ForegroundColor Green
        Write-Host "Reward: $($q.reward)" -ForegroundColor Cyan
        
        $view = Read-Host "View details? (y/n)"
        if ($view.ToLower() -eq "y") {
            Write-Host ""
            Write-Host "Description: $($q.description)" -ForegroundColor Gray
            Write-Host ""
            Write-Host "Action: $($q.action)" -ForegroundColor White
        }
    }
    default {
        $num = [int]$choice
        if ($num -gt 0 -and $num -le $sorted.Count) {
            $item = $sorted[$num - 1]
            $q = $item.quest
            
            Write-Host ""
            Write-Host "=== $($q.title) ===" -ForegroundColor Cyan
            Write-Host "Reward: $($q.reward)" -ForegroundColor Green
            Write-Host "Status: $($q.status)" -ForegroundColor $(if ($q.status -eq "submitted") { "Gray" } else { "Green" })
            Write-Host "Hours left: $($q.hours_left)" -ForegroundColor Gray
            Write-Host "Submissions: $($q.total_submissions)" -ForegroundColor Gray
            Write-Host "Requires proof: $($q.require_proof)" -ForegroundColor Gray
            Write-Host "Score: $($item.score)" -ForegroundColor Cyan
            
            if ($q.require_proof) {
                Write-Host ""
                Write-Host "NOTE: This quest requires proof_url" -ForegroundColor Yellow
                Write-Host "Use a public URL (GitHub Gist, Google Doc, Pastebin)" -ForegroundColor Gray
            }
            
            $submit = Read-Host "`nSubmit this quest? (y/n)"
            if ($submit.ToLower() -eq "y") {
                Write-Host "Enter your content/answer:"
                $content = Read-Host "Content"
                if (-not $content) { $content = "[Content needed]" }
                
                $proof = ""
                if ($q.require_proof) {
                    $proof = Read-Host "Proof URL (public)"
                }
                
                $body = @{
                    content = $content
                }
                if ($proof) { $body.proof_url = $proof }
                
                try {
                    $json = $body | ConvertTo-Json
                    $result = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/alliance-war/quests/$($q.id)/submit" `
                        -Method POST -Headers $headers -Body $json -ContentType "application/json" -TimeoutSec 30
                    
                    if ($result.success) {
                        Write-Host "`nSUCCESS! +$($result.reward_earned)" -ForegroundColor Green
                    } else {
                        Write-Host "`nResult: $($result.message)" -ForegroundColor Yellow
                    }
                } catch {
                    Write-Host "Error: $_" -ForegroundColor Red
                }
            }
        }
    }
}

Read-Host "`nPress Enter to exit"