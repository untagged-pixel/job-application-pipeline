param(
    [Parameter(Mandatory=$true)]
    [string]$SourcePath
)

$stagingDir = "C:\Lab\job-history\new"

if (-not (Test-Path $SourcePath)) {
    Write-Error "Source PDF not found: $SourcePath"
    exit 1
}

if (-not (Test-Path $stagingDir)) {
    New-Item -ItemType Directory -Path $stagingDir -Force | Out-Null
}

function Clean-Part {
    param([string]$Text)

    if ([string]::IsNullOrWhiteSpace($Text)) {
        return ""
    }

    $value = $Text.Trim()
    $value = $value -replace '[\\/:*?"<>|]', ''
    $value = $value -replace '\s+', '-'
    $value = $value -replace '-+', '-'
    return $value.Trim('-')
}

$dateApplied = Read-Host "Date applied (YYYY-MM-DD)"
if ($dateApplied -notmatch '^\d{4}-\d{2}-\d{2}$') {
    Write-Error "Date must be in YYYY-MM-DD format."
    exit 1
}

$company = Read-Host "Company"
$role    = Read-Host "Role"
$status  = Read-Host "Status (Applied, Rejected, Interview, etc.)"

$companyClean = Clean-Part $company
$roleClean    = Clean-Part $role
$statusClean  = Clean-Part $status

if ([string]::IsNullOrWhiteSpace($companyClean) -or
    [string]::IsNullOrWhiteSpace($roleClean) -or
    [string]::IsNullOrWhiteSpace($statusClean)) {
    Write-Error "Company, Role, and Status are required."
    exit 1
}

$newName = "{0}_{1}_{2}_{3}.pdf" -f $dateApplied, $companyClean, $roleClean, $statusClean
$destPath = Join-Path $stagingDir $newName

if (Test-Path $destPath) {
    Write-Error "Destination file already exists: $destPath"
    exit 1
}

Move-Item -Path $SourcePath -Destination $destPath

Write-Host "Staged PDF:"
Write-Host $destPath
