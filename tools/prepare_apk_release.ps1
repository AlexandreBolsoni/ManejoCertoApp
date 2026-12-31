# Gera o APK de lancamento em dist/<versao>/ManejoCerto-Android.apk.
# A versao fica na pasta; o nome do arquivo e sempre o mesmo, porque e ele que
# o aplicativo e o site procuram na release do GitHub.
param(
    [string]$DefineFile = "env/android.dev.json",
    [switch]$SkipTests,
    # Empacota o APK ja compilado em build/, sem validar nem compilar de novo.
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"

$pubspec = Get-Content -Path "pubspec.yaml" -Raw
if ($pubspec -match '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)') {
    $appVersion = $Matches[1]
    $appBuild = $Matches[2]
} else {
    throw "Nao foi possivel extrair a versao do pubspec.yaml"
}

if (-not $SkipBuild) {
    if (-not (Test-Path "android/key.properties")) {
        throw "android/key.properties nao encontrado: sem ele o APK sairia com assinatura de teste."
    }
    if (-not (Test-Path $DefineFile)) {
        throw "Arquivo de definicoes local nao encontrado: $DefineFile"
    }

    Write-Host "==> Validando projeto Flutter..." -ForegroundColor Cyan
    flutter analyze
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    if (-not $SkipTests) {
        flutter test --timeout 60s
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }

    Write-Host "==> Compilando APK release assinado e ofuscado (v$appVersion)..." -ForegroundColor Cyan
    flutter build apk --release `
        --obfuscate `
        --split-debug-info=build/debug-info `
        --dart-define-from-file=$DefineFile
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

$sourceApk = "build/app/outputs/flutter-apk/app-release.apk"

# Le a versao de dentro do APK: um arquivo antigo em build/ nao pode sair na
# pasta da versao nova.
$sdkLine = Get-Content "android/local.properties" | Where-Object { $_ -match '^sdk\.dir=' } | Select-Object -First 1
$sdkDir = ($sdkLine -replace '^sdk\.dir=', '') -replace '\\\\', '\' -replace '\\:', ':'
$aapt = Get-ChildItem -Path (Join-Path $sdkDir "build-tools") -Filter "aapt2.exe" -Recurse |
    Sort-Object FullName | Select-Object -Last 1
if (-not $aapt) { throw "aapt2 nao encontrado em $sdkDir\build-tools" }
$badging = (& $aapt.FullName dump badging $sourceApk | Select-Object -First 1)
if ($badging -notmatch "versionCode='$appBuild' versionName='$([regex]::Escape($appVersion))'") {
    throw "O APK compilado nao e o da versao $appVersion+$appBuild. Encontrado: $badging"
}

$targetDir = "dist/$appVersion"
New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
$fileName = "ManejoCerto-Android.apk"
$targetApk = "$targetDir/$fileName"
Copy-Item -LiteralPath $sourceApk -Destination $targetApk -Force

$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $targetApk).Hash.ToLowerInvariant()
"$hash  $fileName" | Set-Content -Path "$targetApk.sha256" -Encoding Ascii

$sizeMb = [Math]::Round((Get-Item $targetApk).Length / 1MB, 2)
Write-Host ""
Write-Host "APK pronto: $targetApk ($sizeMb MB, versao $appVersion+$appBuild)" -ForegroundColor Green
Write-Host "SHA-256:    $hash" -ForegroundColor Green
Write-Host "No GitHub:  tag $appVersion, nome v$appVersion, anexe os dois arquivos de $targetDir" -ForegroundColor Green
