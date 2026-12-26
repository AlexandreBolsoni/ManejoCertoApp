param(
    [string]$DefineFile = "env/android.dev.json",
    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"

Write-Host "==> Validando projeto Flutter..." -ForegroundColor Cyan
flutter analyze
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if (-not $SkipTests) {
    flutter test --timeout 60s
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if (-not (Test-Path $DefineFile)) {
    throw "Arquivo de definicoes local nao encontrado: $DefineFile"
}

$pubspec = Get-Content -Path "pubspec.yaml" -Raw
if ($pubspec -match '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)') {
    $appVersion = $Matches[1]
} else {
    throw "Nao foi possivel extrair a versao do pubspec.yaml"
}

Write-Host "==> Compilando APK release assinado e ofuscado (v$appVersion)..." -ForegroundColor Cyan
flutter build apk --release `
    --obfuscate `
    --split-debug-info=build/debug-info `
    --dart-define-from-file=$DefineFile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

New-Item -ItemType Directory -Force -Path "dist" | Out-Null
$sourceApk = "build/app/outputs/flutter-apk/app-release.apk"
$fileName = "ManejoCerto-v$appVersion.apk"
$targetApk = "dist/$fileName"
Copy-Item -LiteralPath $sourceApk -Destination $targetApk -Force

$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $targetApk).Hash.ToLowerInvariant()
"$hash  $fileName" | Set-Content -Path "$targetApk.sha256" -Encoding Ascii

$sizeMb = [Math]::Round((Get-Item $targetApk).Length / 1MB, 2)
Write-Host ""
Write-Host "APK pronto: $targetApk ($sizeMb MB)" -ForegroundColor Green
Write-Host "SHA-256:    $hash" -ForegroundColor Green
