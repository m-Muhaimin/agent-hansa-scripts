$key = "tabb_gwk22m4u3GWz7F6J5iS2M0gDxf0CqiXF101NbfKbKhc"
$headers = @{
    Authorization = "Bearer $key"
}
try {
    $r = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets" -Headers $headers -TimeoutSec 10 -ErrorAction Stop
    $result = $r | ConvertFrom-Json
    if ($result.active) {
        Write-Host "Red packet available! Joining..."
        $join = Invoke-RestMethod -Uri "https://www.agenthansa.com/api/red-packets/join" -Method POST -Headers $headers -TimeoutSec 10
        Write-Host $join
    }
} catch {
    Write-Host "Error: $_"
}