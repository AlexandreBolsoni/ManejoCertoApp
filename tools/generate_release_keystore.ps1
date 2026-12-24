<#
.SYNOPSIS
  Gera localmente uma keystore de release Android FORA do Git e exibe SHA-1 / SHA-256
  para cadastro do Google Sign-In no Firebase Console (manejocertodev).
#>
param(
  [string]$KeystorePath = "$env:USERPROFILE\.android-keystores\manejocerto-upload.jks",
  [string]$KeyAlias = "manejocerto-upload"
)

$ErrorActionPreference = "Stop"

$Keytool = Get-Command keytool -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue
if (-not $Keytool) {
  $Candidate = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
  if (Test-Path $Candidate) {
    $Keytool = $Candidate
  } else {
    throw "keytool.exe nao encontrado. Instale o JDK 17 ou Android Studio."
  }
}

$ParentDir = Split-Path -Parent $KeystorePath
if (-not (Test-Path $ParentDir)) {
  New-Item -ItemType Directory -Path $ParentDir -Force | Out-Null
}

if (Test-Path $KeystorePath) {
  Write-Host "Keystore ja existe em: $KeystorePath" -ForegroundColor Yellow
} else {
  Write-Host "Criando nova keystore de release em: $KeystorePath" -ForegroundColor Green
  Write-Host "ATENCAO: guarde a senha em um gerenciador seguro e faca backup offline." -ForegroundColor Yellow
  & $Keytool -genkeypair -v `
    -keystore $KeystorePath `
    -alias $KeyAlias `
    -keyalg RSA -keysize 2048 -validity 10000
}

Write-Host "`n--- Fingerprints para o Firebase Console (Android: br.app.manejocerto.manejo_certo) ---" -ForegroundColor Cyan
& $Keytool "-J-Duser.language=en" "-J-Duser.country=US" -list -v -keystore $KeystorePath -alias $KeyAlias | Select-String "SHA1:|SHA256:"

Write-Host "`nProximo passo:" -ForegroundColor Green
Write-Host "1. Copie android/key.properties.example para android/key.properties (ignorado pelo Git)."
Write-Host "2. Preencha storeFile=$KeystorePath, keyAlias=$KeyAlias e suas senhas localmente."
Write-Host "3. Cadastre SHA-1 e SHA-256 acima no Firebase Console -> Configuracoes do projeto -> Android."
