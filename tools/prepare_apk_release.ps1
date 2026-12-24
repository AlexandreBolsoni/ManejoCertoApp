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

Write-Host "==> Compilando APK release assinado e ofuscado..." -ForegroundColor Cyan
flutter build apk --release `
    --obfuscate `
    --split-debug-info=build/debug-info `
    --dart-define-from-file=$DefineFile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

New-Item -ItemType Directory -Force -Path "dist" | Out-Null
$sourceApk = "build/app/outputs/flutter-apk/app-release.apk"
$targetApk = "dist/ManejoCerto-Android.apk"
Copy-Item -LiteralPath $sourceApk -Destination $targetApk -Force

$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $targetApk).Hash.ToLowerInvariant()
"$hash  ManejoCerto-Android.apk" | Set-Content -Path "dist/ManejoCerto-Android.apk.sha256" -Encoding Ascii

$sizeMb = [Math]::Round((Get-Item $targetApk).Length / 1MB, 2)
Write-Host ""
Write-Host "APK pronto: $targetApk ($sizeMb MB)" -ForegroundColor Green
Write-Host "SHA-256:    $hash" -ForegroundColor Green
