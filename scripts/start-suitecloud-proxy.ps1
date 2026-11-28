param(
  [Parameter(Mandatory = $false)]
  [ValidatePattern('^[A-Za-z0-9._-]+$')]
  [string]$AuthId,

  [ValidateRange(1024, 65535)]
  [int]$Port = 8383
)

$ErrorActionPreference = 'Stop'

$suitecloud = Get-Command suitecloud -ErrorAction Stop
$versionOutput = & suitecloud --version 2>&1
if ($LASTEXITCODE -ne 0) {
  throw "Unable to read SuiteCloud CLI version. Command exited with code $LASTEXITCODE."
}

$versionText = [string]::Join("`n", @($versionOutput | ForEach-Object { [string]$_ }))
$versionMatch = [regex]::Match(
  $versionText,
  '(?<!\d)(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?'
)
if (-not $versionMatch.Success) {
  throw "Could not determine the SuiteCloud CLI version from output: $versionText"
}

$cliVersion = [version]::new(
  [int]$versionMatch.Groups[1].Value,
  [int]$versionMatch.Groups[2].Value,
  [int]$versionMatch.Groups[3].Value
)
$isUnsupportedPrerelease = $cliVersion -eq [version]'3.0.0' -and $versionMatch.Groups[4].Success
if ($cliVersion -lt [version]'3.0.0' -or $isUnsupportedPrerelease) {
  throw "SuiteCloud CLI $($versionMatch.Value) is unsupported. Version 3.0.0 or later is required; the proxy was not started."
}

if ([string]::IsNullOrWhiteSpace($AuthId)) {
  Write-Host "Using SuiteCloud CLI $($versionMatch.Value). Starting the interactive Developer Assistant proxy setup."
  & suitecloud proxy:start --interactive
} else {
  Write-Host "Using SuiteCloud CLI $($versionMatch.Value). Starting Developer Assistant proxy on port $Port."
  & suitecloud proxy:start --authid $AuthId --port $Port
}
exit $LASTEXITCODE
