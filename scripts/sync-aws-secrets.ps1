param(
    [string]$Profile = "default",
    [string]$Repo = "ducthinhahihi/online-boutique-app",
    [string]$CredentialsFile = (Join-Path $env:USERPROFILE ".aws\credentials")
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Error "GitHub CLI (gh) is not installed. Install it from https://cli.github.com/ and run 'gh auth login'."
}

if (-not (Test-Path $CredentialsFile)) {
    Write-Error "AWS credentials file not found at: $CredentialsFile"
}

$inSection = $false
$creds = @{}

foreach ($rawLine in Get-Content -Path $CredentialsFile) {
    $line = $rawLine.Trim()
    if (-not $line -or $line.StartsWith("#") -or $line.StartsWith(";")) { continue }

    if ($line -match '^\[(.+)\]$') {
        $inSection = ($Matches[1].Trim() -eq $Profile)
        continue
    }

    if ($inSection -and $line.Contains("=")) {
        $parts = $line.Split("=", 2)
        $key = $parts[0].Trim().ToLowerInvariant()
        $val = $parts[1].Trim()
        $creds[$key] = $val
    }
}

$required = @("aws_access_key_id", "aws_secret_access_key", "aws_session_token")
foreach ($k in $required) {
    if (-not $creds.ContainsKey($k) -or [string]::IsNullOrWhiteSpace($creds[$k])) {
        Write-Error "Missing '$k' under profile [$Profile] in $CredentialsFile"
    }
}

Write-Host "==> Syncing AWS Learner Lab secrets from [$Profile] to GitHub repo $Repo..."
$creds["aws_access_key_id"]     | gh secret set AWS_ACCESS_KEY_ID     --repo $Repo
$creds["aws_secret_access_key"] | gh secret set AWS_SECRET_ACCESS_KEY --repo $Repo
$creds["aws_session_token"]     | gh secret set AWS_SESSION_TOKEN     --repo $Repo

Write-Host "==> Successfully updated AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_SESSION_TOKEN on $Repo!"
