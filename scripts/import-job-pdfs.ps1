param(
    [string]$PdfFolder     = "C:\Lab\job-history\new",
    [string]$ProcessedDir  = "C:\Lab\job-history\processed",
    [string]$CsvPath       = "C:\Lab\job_applications.csv"
)

if (-not (Test-Path $PdfFolder)) {
    Write-Error "PDF folder not found: $PdfFolder"
    exit 1
}

if (-not (Test-Path $ProcessedDir)) {
    New-Item -ItemType Directory -Path $ProcessedDir -Force | Out-Null
}

if (-not (Test-Path $CsvPath)) {
    "DateApplied,Company,Role,Category,ResumeUsed,Location,Source,Status,FollowUpDate,Historical,Notes" |
        Set-Content -Path $CsvPath -Encoding UTF8
}

function Normalize-Text {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return "" }
    return ($Text -replace '-', ' ').Trim()
}

function Guess-Category {
    param([string]$Role)
    $r = $Role.ToLower()

    if ($r -match 'security|soc|iam|cloud|cyber|soar|endpoint|incident|threat') {
        return "Security"
    }
    elseif ($r -match 'support|helpdesk|desktop|service desk') {
        return "IT Support"
    }
    elseif ($r -match 'qa|test|quality') {
        return "QA"
    }
    else {
        return "Other"
    }
}

$existingKeys = @{}
try {
    $existingRows = Import-Csv $CsvPath
    foreach ($row in $existingRows) {
        $key = "{0}|{1}|{2}" -f $row.DateApplied, $row.Company, $row.Role
        $existingKeys[$key] = $true
    }
} catch {
    Write-Error "Failed to read CSV: $_"
    exit 1
}

$files = Get-ChildItem -Path $PdfFolder -Filter *.pdf | Sort-Object Name

if (-not $files) {
    Write-Host "No PDF files found in $PdfFolder"
    exit 0
}

$rowsToAdd = @()
$filesToArchive = @()

foreach ($file in $files) {
    $base = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)

    if ($base -notmatch '^(?<Date>\d{4}-\d{2}-\d{2})_(?<Company>[^_]+)_(?<Role>[^_]+)_(?<Status>[^_]+)$') {
        Write-Warning "Skipped (bad filename pattern): $($file.Name)"
        continue
    }

    $dateApplied = $matches['Date']
    $company     = Normalize-Text $matches['Company']
    $role        = Normalize-Text $matches['Role']
    $status      = Normalize-Text $matches['Status']
    $category    = Guess-Category $role

    $key = "{0}|{1}|{2}" -f $dateApplied, $company, $role

    if ($existingKeys.ContainsKey($key)) {
        Write-Host "Skipped duplicate in CSV: $($file.Name)"
        $filesToArchive += $file.FullName
        continue
    }

    $row = [pscustomobject]@{
        DateApplied  = $dateApplied
        Company      = $company
        Role         = $role
        Category     = $category
        ResumeUsed   = ""
        Location     = ""
        Source       = "PDF backfill"
        Status       = $status
        FollowUpDate = ""
        Historical   = "Yes"
        Notes        = "Imported from PDF filename: $($file.Name)"
    }

    $rowsToAdd += $row
    $filesToArchive += $file.FullName
    $existingKeys[$key] = $true
}

if ($rowsToAdd.Count -gt 0) {
    $rowsToAdd | Export-Csv -Path $CsvPath -Append -NoTypeInformation
    Write-Host "Imported $($rowsToAdd.Count) rows into $CsvPath"
}
else {
    Write-Host "No new rows to import."
}

foreach ($fullPath in $filesToArchive) {
    $name = Split-Path $fullPath -Leaf
    $dest = Join-Path $ProcessedDir $name

    if (Test-Path $dest) {
        $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $dest = Join-Path $ProcessedDir ("{0}_{1}" -f $stamp, $name)
    }

    Move-Item -Path $fullPath -Destination $dest
}

Write-Host "Archived $($filesToArchive.Count) processed PDFs to $ProcessedDir"
