# Packages the Windows release build (flutter build windows --release) as
#   build\ComicCatcher2-<version>-x64.msi           (installer, WiX 6)
#   build\ComicCatcher2-<version>-windows-x64.zip   (portable: unzip and run)
# Needs WiX 6 with its UI extension: wix.exe on the PATH, or named by
# $env:CC_WIX (not WIX: GitHub's Windows image sets that to its WiX 3).
#   powershell -ExecutionPolicy Bypass -File tool\windows_package.ps1
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

$name = 'ComicCatcher2'
$version = (Select-String -Path pubspec.yaml -Pattern '^version:\s*([^+\s]+)').Matches[0].Groups[1].Value
$release = 'build\windows\x64\runner\Release'
if (-not (Test-Path "$release\comiccatcher_flutter.exe")) { throw "no release build: run flutter build windows --release first" }
# Microsoft's C++ runtime, put beside the app by windows/CMakeLists.txt: a
# package without it won't start on a PC lacking the redistributable.
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
  if (-not (Test-Path "$release\$dll")) { throw "no $dll in the release build (windows/CMakeLists.txt's runtime install)" }
}
$wix = if ($env:CC_WIX) { $env:CC_WIX } else { 'wix' }

# Bind paths absolute (relative ones are taken from the install folder), and
# warnings as errors: an empty harvest is only a warning.
$msi = "build\$name-$version-x64.msi"
$app = (Resolve-Path $release).Path
$res = (Resolve-Path windows\runner\resources).Path
$pkg = (Resolve-Path windows\packaging).Path
& $wix build windows\packaging\installer.wxs -arch x64 -ext WixToolset.UI.wixext -wx `
  -d "Version=$version" -bindpath "app=$app" -bindpath "res=$res" -bindpath "pkg=$pkg" -o $msi
if ($LASTEXITCODE -ne 0) { throw "wix build failed" }
Write-Output "Built $msi"

# The zip holds one folder, so unzipping doesn't scatter files.
$zip = "build\$name-$version-windows-x64.zip"
$stage = "build\windows-zip\$name"
Remove-Item -Recurse -Force build\windows-zip -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $stage | Out-Null
Copy-Item -Recurse "$release\*" $stage
Remove-Item -Force $zip -ErrorAction SilentlyContinue
Compress-Archive -Path $stage -DestinationPath $zip
Write-Output "Built $zip"
