# Emissor Externo FCM/APNs (F11A · Q5 × Q7)

Como o projeto **não utiliza Cloud Functions nem Cloud Run (Q5)**, este utilitário Node.js puro (zero dependências externas) implementa o envio via **Firebase Cloud Messaging HTTP v1** usando `crypto` nativo (`RS256 JWT` + OAuth2) para rodar em:

- VPS / servidor próprio (cron / systemd)
- GitHub Actions agendado (usando `Secrets`)
- Cloudflare Worker / Railway / Render externo

## Segurança obrigatória
- **Nunca** coloque o JSON de Service Account dentro de `flutter_app/assets/`, `lib/`, `env/*.json` ou no Git.
- Armazene a credencial apenas em cofre de segredos do servidor / CI e informe `FIREBASE_SERVICE_ACCOUNT_PATH`.

## Teste local seguro (`--dry-run`)
```powershell
node emit-alert-push.mjs --dry-run --title="Tempestade" --severity=urgent --route=/alertas
```

## Envio real
```powershell
$env:FIREBASE_PROJECT_ID = "manejocertodev"
$env:FIREBASE_SERVICE_ACCOUNT_PATH = "C:\segredos\manejocertodev-sa.json"
node emit-alert-push.mjs --token="<TOKEN_FCM_DO_APARELHO>" --title="Alerta INMET" --body="Risco de rajadas" --severity=urgent --route=/alertas
```
