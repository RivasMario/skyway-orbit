param(
    [switch]$Release,
    [switch]$ExportIq,
    [switch]$RunSim
)

$sdk = (Get-Content "$env:APPDATA\Garmin\ConnectIQ\current-sdk.cfg").Trim()
$monkeyc = Join-Path $sdk "bin\monkeyc.bat"
$key = "$env:USERPROFILE\.garmin\developer_key.der"
$proj = $PSScriptRoot
New-Item -ItemType Directory -Force -Path (Join-Path $proj "bin") | Out-Null

if ($ExportIq) {
    $outIq = Join-Path $proj "bin\skyway-orbit.iq"
    & $monkeyc -e -f (Join-Path $proj "monkey.jungle") -o $outIq -y $key -l 3 -w -r
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Host "Built IQ: $outIq ($((Get-Item $outIq).Length) bytes)"
    exit 0
}

$outName = if ($Release) { "skyway-orbit-release.prg" } else { "skyway-orbit.prg" }
$outPrg = Join-Path $proj "bin\$outName"

$argsList = @("-d", "vivoactive6", "-f", (Join-Path $proj "monkey.jungle"), "-o", $outPrg, "-y", $key, "-l", "3", "-w")
if ($Release) { $argsList += "-r" }

& $monkeyc @argsList
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Built: $outPrg ($((Get-Item $outPrg).Length) bytes)"

if ($RunSim) {
    $monkeydo = Join-Path $sdk "bin\monkeydo.bat"
    & $monkeydo $outPrg vivoactive6
}
