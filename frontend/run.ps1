# ZimStay Finder — start Flutter app (works without global PATH)
$flutter = "C:\flutter\bin\flutter.bat"
if (-not (Test-Path $flutter)) {
    Write-Error "Flutter not found at C:\flutter. Install from https://docs.flutter.dev/get-started/install/windows"
    exit 1
}
Set-Location $PSScriptRoot
$device = $args[0]
if ($device) {
    & $flutter run -d $device
} else {
    & $flutter run -d chrome
}
