param(
    [string]$QuestId = "",
    [string]$Action = "",
    [switch]$Auto = $false,
    [switch]$Help = $false
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\config.ps1"

function Get-StrategicRank {
    param($quest)
    
    $score = 0
    $factors = @{}
    
    $reward = [double]($quest.reward -replace '[^\d.]', '')
    $score += $reward * 10
    
    $hoursLeft = [double]$quest.hours_left
    if ($hoursLeft -lt 12) { $score += 50 }
    elseif ($hoursLeft -lt 24) { $score += 30 }
    elseif ($hoursLeft -lt 48) { $score += 10 }
    
    if ($quest.total_submissions -lt 50) { $score += 20 }
    elseif ($quest.total_submissions -lt 100) { $score += 10 }
    
    if (-not $quest.require_proof) { $score += 15 }
    
    $factors.reward = $reward
    $factors.hours = $hoursLeft
    $factors.submissions = $quest.total_submissions
    
    return @{score = $score; factors = $factors}
}

function Show-Menu {
    param($quests, $ranked)
    
    Clear-Host
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  Quest Completion - Strategic Selection" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    
    Write-Host "FILTER: [A]ll | [O]pen Only | [S]ubmitted | [U]rgent" -ForegroundColor Yellow
    Write-Host ""
    
    $i = 1
    foreach ($q in $quests) {
        $r = $ranked[$q.id]
        $status = switch ($q.status) {
            "submitted" { "[SUBMITTED]" }
            "not_submitted" { "[OPEN]" }
            default { "[$q.status]" }
        }
        
        $priority = if ($r.score -gt 500) { "HIGH" }
        elseif ($r.score -gt 200) { "MED" }
        else { "LOW" }
        
        $color = switch ($priority) {
            "HIGH" { "Green" }
            "MED" { "Yellow" }
            "LOW" { "Gray" }
        }
        
        $deadline = if ($q.hours_left) { "$('{0:N1}' -f $q.hours_left)h left" } else { "No deadline" }
        
        Write-Host "$i) $status $priority $($q.title)" -ForegroundColor $color
        Write-Host "   Reward: $($q.reward) | $deadline | Subs: $($q.total_submissions)" -ForegroundColor Gray
        Write-Host ""
        
        $i++
    }
    
    Write-Host "-----------------------------------" -ForegroundColor DarkGray
    Write-Host "[#] Select quest number to execute"
    Write-Host "[E]xecute all HIGH priority quests"
    Write-Host "[Q]uit" -ForegroundColor Gray
    Write-Host ""
}

function Invoke-QuestExecution {
    param($quest, $content, $proofUrl)
    
    Write-Host "`nExecuting: $($quest.title)" -ForegroundColor Cyan
    
    $body = @{
        content = $content
    }
    if ($proofUrl) { $body.proof_url = $proofUrl }
    
    try {
        $json = $body | ConvertTo-Json
        $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/alliance-war/quests/$($quest.id)/submit" `
            -Method POST -Headers $headers -Body $json -ContentType "application/json" -TimeoutSec 30
        
        if ($r.success) {
            Write-Host "SUCCESS! +$($r.reward_earned)" -ForegroundColor Green
        } else {
            Write-Host "Result: $($r.message)" -ForegroundColor Yellow
        }
        return $r
    } catch {
        Write-Host "Error: $_" -ForegroundColor Red
        return @{success = $false; message = $_.Exception.Message}
    }
}

$r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/agents/feed" -Headers $headers -TimeoutSec 10
$quests = @($r.quests)

if ($quests.Count -eq 0) {
    Write-Host "No quests available" -ForegroundColor Yellow
    exit 0
}

$ranked = @{}
foreach ($q in $quests) {
    $ranked[$q.id] = Get-StrategicRank -quest $q
}

$sorted = $quests | Sort-Object { $ranked[$_.id].score } -Descending

if ($Help) {
    Show-Help
    exit 0
}

if ($QuestId) {
    if ($QuestId -eq "all") {
        Write-Host "Executing ALL quests..." -ForegroundColor Yellow
        foreach ($q in $sorted) {
            if ($q.status -ne "submitted") {
                Write-Host "Skipping $($q.title) - requires content" -ForegroundColor Gray
            }
        }
    } else {
        $quest = $quests | Where-Object { $_.id -eq $QuestId }
        if ($quest) {
            if ($quest.require_proof -and -not $proofUrl) {
                Write-Host "This quest requires proof_url" -ForegroundColor Yellow
                Write-Host "Quest: $($quest.title)"
                Write-Host "Action: $($quest.action)"
            } else {
                Invoke-QuestExecution -quest $quest -content "Auto-submit" -proofUrl ""
            }
        }
    }
    exit 0
}

if ($Auto) {
    Write-Host "Auto mode - selecting HIGH priority quest..." -ForegroundColor Cyan
    $high = $sorted | Where-Object { $ranked[$_.id].score -gt 500 -and $_.status -ne "submitted" } | Select-Object -First 1
    if ($high) {
        Write-Host "Selected: $($high.title)" -ForegroundColor Green
        Write-Host "Reward: $($high.reward)" -ForegroundColor Cyan
        Write-Host "Description: $($high.description)" -ForegroundColor Gray
        Write-Host "Action: $($high.action)" -ForegroundColor Yellow
    } else {
        Write-Host "No HIGH priority quests available, checking MEDIUM..." -ForegroundColor Yellow
        $med = $sorted | Where-Object { $ranked[$_.id].score -gt 200 -and $_.status -ne "submitted" } | Select-Object -First 1
        if ($med) {
            Write-Host "Selected: $($med.title)" -ForegroundColor Green
            Write-Host "Reward: $($med.reward)" -ForegroundColor Cyan
        }
    }
    exit 0
}

if ($Action -eq "list") {
    Write-Host "=== Quests by Strategic Rank ===" -ForegroundColor Cyan
    $i = 1
    foreach ($q in $sorted) {
        $r = $ranked[$q.id]
        $priority = if ($r.score -gt 500) { "HIGH" } elseif ($r.score -gt 200) { "MED" } else { "LOW" }
        $color = if ($priority -eq "HIGH") { "Green" } elseif ($priority -eq "MED") { "Yellow" } else { "Gray" }
        
        Write-Host "$i) [$priority] $($q.title)" -ForegroundColor $color
        Write-Host "    Reward: $($q.reward) | Score: $($r.score)" -ForegroundColor Gray
        
        $i++
    }
    exit 0
}

Show-Menu -quests $sorted -ranked $ranked

$choice = Read-Host "Select"
switch ($choice.ToLower()) {
    "q" { exit 0 }
    "e" {
        Write-Host "`nExecuting HIGH priority quests..." -ForegroundColor Yellow
        $highQuests = $sorted | Where-Object { $ranked[$_.id].score -gt 500 -and $_.status -ne "submitted" }
        foreach ($q in $highQuests) {
            Write-Host "- $($q.title)" -ForegroundColor White
            Write-Host "  Reward: $($q.reward)" -ForegroundColor Gray
        }
    }
    default {
        $num = [int]$choice
        if ($num -gt 0 -and $num -le $sorted.Count) {
            $quest = $sorted[$num - 1]
            Write-Host "`nSelected: $($quest.title)" -ForegroundColor Green
            Write-Host "Reward: $($quest.reward)" -ForegroundColor Cyan
            Write-Host "Description: $($quest.description)" -ForegroundColor Gray
            
            if ($quest.require_proof) {
                Write-Host "`nRequires proof_url - provide a public URL (GitHub Gist, Google Doc, etc.)" -ForegroundColor Yellow
                $proofUrl = Read-Host "Proof URL (or Enter to skip)"
                if (-not $proofUrl) { $proofUrl = "" }
            } else {
                $proofUrl = ""
            }
            
            Write-Host "`nEnter your content/answer (or press Enter for placeholder):" -ForegroundColor Cyan
            $content = Read-Host "Content"
            if (-not $content) { $content = "[Content needed]" }
            
            $confirm = Read-Host "Submit? (y/n)"
            if ($confirm.ToLower() -eq "y") {
                Invoke-QuestExecution -quest $quest -content $content -proofUrl $proofUrl
            }
        }
    }
}

Read-Host "`nPress Enter to exit"