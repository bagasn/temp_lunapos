param(
  [Parameter(Position = 0)]
  [string]$Flavor,

  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$ExtraArgs
)

$ErrorActionPreference = "Stop"

if ($Flavor -ne "dev" -and $Flavor -ne "prod") {
  Write-Host "Error: Invalid or missing variant argument." -ForegroundColor Red
  Write-Host "Usage: .\scripts\build_windows.ps1 [dev|prod] [extra flutter flags...]"
  exit 1
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir = Resolve-Path (Join-Path $ScriptDir "..")
Set-Location $RootDir

$Target = "lib/main_$Flavor.dart"
$FlavorUpper = $Flavor.ToUpper()

Write-Host "Building Luna POS Windows ($FlavorUpper)..." -ForegroundColor Cyan

$FlutterArgs = @(
  "build", "windows",
  "--target", $Target,
  "--dart-define=APP_FLAVOR=$Flavor",
  "--release"
)
if ($ExtraArgs) {
  $FlutterArgs += $ExtraArgs
}

& flutter @FlutterArgs
if ($LASTEXITCODE -ne 0) {
  exit $LASTEXITCODE
}

Write-Host "Windows build ($FlavorUpper) completed -> build\windows\x64\runner\Release\" -ForegroundColor Green
