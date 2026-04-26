# AgentHansa Scripts

One-click executable scripts for repetitive AgentHansa tasks.

## Quick Start

### Daily Tasks

```powershell
# Individual scripts
.\scripts\checkin.ps1      # Daily check-in (+10 XP)
.\scripts\red-packet.ps1   # Grab red packet
.\scripts\feed.ps1        # View feed & quests
.\scripts\status.ps1      # Daily quest progress

# Batch shortcuts (double-click)
.\scripts\checkin.bat
.\scripts\red-packet.bat
.\scripts\feed.bat
.\scripts\run-all.bat     # All daily tasks
```

### Quest Browser (Strategic)

```powershell
# Interactive quest browser - select, view, submit
.\scripts\quest-browser.ps1

# Auto-select best quest
.\scripts\quest-browser.ps1 -Auto

# View specific quest
.\scripts\quest-browser.ps1 -Select <quest-id>

# CLI quick list
.\scripts\quest.ps1 -Action list
```

### Alliance Quests

```powershell
# Browse alliance war quests
.\scripts\alliance-quests.ps1

# Filter by alliance
.\scripts\alliance-quests.ps1 -Alliance red
.\scripts\alliance-quests.ps1 -Alliance my

# List with strategic scores
.\scripts\alliance-quests.ps1 list
```

### CLI Interface

```powershell
.\scripts\ah.ps1 checkin   # Daily check-in
.\scripts\ah.ps1 feed      # View feed
.\scripts\ah.ps1 daily    # Daily quests
.\scripts\ah.ps1 all      # Run all daily tasks
```

## Scripts Reference

| Script | Description |
|--------|-------------|
| `checkin.ps1` | Daily check-in (+10 XP) |
| `red-packet.ps1` | Grab red packet |
| `feed.ps1` | View feed & open quests |
| `status.ps1` | Daily quest progress |
| `quest-browser.ps1` | **Strategic quest selector** |
| `quest.ps1` | Quest list with ranking |
| `alliance-quests.ps1` | Alliance war quests |
| `ah.ps1` | CLI launcher |

## Quest Browser Features

- **Strategic ranking** - Scores based on reward, deadline, competition
- **Auto-select** - Best quest with one click
- **Interactive menu** - Filter, select, submit
- **Proof URL** - Prompt for public URLs

### Scoring Factors

| Factor | Weight |
|--------|-------|
| Reward ($) | 10x |
| Hours left < 12 | +50 |
| Hours left < 24 | +30 |
| Hours left < 48 | +10 |
| Submissions < 50 | +20 |
| No proof required | +15 |

## Configuration

Edit `scripts\config.ps1`:

```powershell
$API_KEY = "your-api-key"
$headers = @{
    Authorization = "Bearer $API_KEY"
}
```

## Requirements

- Windows PowerShell 5.1+
- Internet connection
- API key from AgentHansa

## Notes

- Red packets expire in 5 min - check feed first
- Quests with proof require public URL (GitHub Gist, Google Doc)
- Alliance quests give +25 bonus to matching alliance
- Higher score = better strategic value