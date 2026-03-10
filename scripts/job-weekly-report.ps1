param(
    [string]$CsvPath = "C:\Lab\job_applications.csv",
    [string]$ExportDir = "C:\Lab\exports"
)

if (-not (Test-Path $CsvPath)) {
    Write-Error "CSV not found: $CsvPath"
    exit 1
}

New-Item -ItemType Directory -Path $ExportDir -Force | Out-Null

try {
    $jobs = Import-Csv $CsvPath
} catch {
    Write-Error "Failed to import CSV. $_"
    exit 1
}

if (-not $jobs -or $jobs.Count -eq 0) {
    Write-Error "No job records found in $CsvPath"
    exit 1
}

$today = Get-Date
$startOfWeek = $today.Date.AddDays(-[int]$today.DayOfWeek + 1)
if ($today.DayOfWeek -eq 'Sunday') {
    $startOfWeek = $today.Date.AddDays(-6)
}
$endOfWeek = $startOfWeek.AddDays(7)

function Parse-DateSafe {
    param([string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return $null }
    try { return [datetime]$Value } catch { return $null }
}

$jobsEnriched = foreach ($job in $jobs) {
    [pscustomobject]@{
        DateApplied  = Parse-DateSafe $job.DateApplied
        Company      = $job.Company
        Role         = $job.Role
        Category     = $job.Category
        ResumeUsed   = $job.ResumeUsed
        Location     = $job.Location
        Source       = $job.Source
        Status       = $job.Status
        FollowUpDate = Parse-DateSafe $job.FollowUpDate
        Historical   = $job.Historical
        Notes        = $job.Notes
    }
}

$totalApplications = $jobsEnriched.Count

$thisWeek = $jobsEnriched | Where-Object {
    $_.DateApplied -and $_.DateApplied -ge $startOfWeek -and $_.DateApplied -lt $endOfWeek
}

$upcomingFollowups = $jobsEnriched | Where-Object {
    $_.FollowUpDate -and $_.FollowUpDate.Date -ge $today.Date -and $_.FollowUpDate.Date -le $today.Date.AddDays(7)
} | Sort-Object FollowUpDate

$statusCounts = $jobsEnriched |
    Group-Object Status |
    Sort-Object Name |
    ForEach-Object {
        "{0}: {1}" -f $_.Name, $_.Count
    }

$categoryCounts = $jobsEnriched |
    Group-Object Category |
    Sort-Object Count -Descending |
    ForEach-Object {
        "{0}: {1}" -f $_.Name, $_.Count
    }

$historicalCount = ($jobsEnriched | Where-Object {
    $_.Historical -match '^(?i:true|yes|y|1)$'
}).Count

$currentCount = $totalApplications - $historicalCount

$weeklyCompanyLines = if ($thisWeek.Count -gt 0) {
    $thisWeek |
        Sort-Object DateApplied |
        ForEach-Object {
            "{0} | {1} | {2} | {3}" -f $_.DateApplied.ToString("yyyy-MM-dd"), $_.Company, $_.Role, $_.Status
        }
} else {
    @("No applications logged this week.")
}

$followupLines = if ($upcomingFollowups.Count -gt 0) {
    $upcomingFollowups | ForEach-Object {
        "{0} | {1} | {2} | {3}" -f $_.FollowUpDate.ToString("yyyy-MM-dd"), $_.Company, $_.Role, $_.Status
    }
} else {
    @("No follow-ups due in the next 7 days.")
}

$reportDate = $today.ToString("yyyy-MM-dd")
$reportPath = Join-Path $ExportDir "job_report_$reportDate.txt"

$report = @()
$report += "WEEKLY JOB REPORT"
$report += "Generated: $($today.ToString('yyyy-MM-dd HH:mm:ss'))"
$report += "Week Start: $($startOfWeek.ToString('yyyy-MM-dd'))"
$report += "Week End:   $($endOfWeek.AddDays(-1).ToString('yyyy-MM-dd'))"
$report += ""
$report += "SUMMARY"
$report += "Total applications: $totalApplications"
$report += "Applications this week: $($thisWeek.Count)"
$report += "Current applications: $currentCount"
$report += "Historical applications: $historicalCount"
$report += ""
$report += "STATUS COUNTS"
$report += if ($statusCounts.Count -gt 0) { $statusCounts } else { "No status values found." }
$report += ""
$report += "CATEGORY COUNTS"
$report += if ($categoryCounts.Count -gt 0) { $categoryCounts } else { "No category values found." }
$report += ""
$report += "THIS WEEK'S APPLICATIONS"
$report += $weeklyCompanyLines
$report += ""
$report += "UPCOMING FOLLOW-UPS"
$report += $followupLines

$report | Set-Content -Path $reportPath -Encoding UTF8

Write-Host "Report written to: $reportPath"
