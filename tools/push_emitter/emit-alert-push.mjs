import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

/**
 * Emissor externo FCM HTTP v1 (Android + iOS via APNs no FCM).
 * Respeita Q5 x Q7: zero Cloud Functions, zero Cloud Run, zero dependencias npm.
 *
 * Uso:
 *   node emit-alert-push.mjs --dry-run
 *   node emit-alert-push.mjs --token="<FCM_TOKEN>" --title="Tempestade" --body="Risco na sua regiao" --severity=urgent --route=/alertas
 */

function parseArgs(argv) {
  const args = { dryRun: false, severity: 'attention', route: '/alertas' };
  for (const raw of argv) {
    if (raw === '--dry-run') args.dryRun = true;
    else if (raw.startsWith('--token=')) args.token = raw.slice(8);
    else if (raw.startsWith('--topic=')) args.topic = raw.slice(8);
    else if (raw.startsWith('--title=')) args.title = raw.slice(8);
    else if (raw.startsWith('--body=')) args.body = raw.slice(7);
    else if (raw.startsWith('--severity=')) args.severity = raw.slice(11);
    else if (raw.startsWith('--route=')) args.route = raw.slice(8);
    else if (raw.startsWith('--alert-id=')) args.alertId = raw.slice(11);
  }
  return args;
}

function resolveChannelId(severity) {
  if (severity === 'urgent' || severity === 'critical') return 'mc_alerts_urgent';
  if (severity === 'attention' || severity === 'warning') return 'mc_alerts_attention';
  return 'mc_alerts_general';
}

function sanitizeRoute(route) {
  const allowed = new Set(['/hoje', '/radar', '/talhoes', '/mercado', '/alertas', '/fontes']);
  return allowed.has(route) ? route : '/alertas';
}

function base64Url(input) {
  return Buffer.from(input)
    .toString('base64')
    .replace(/=/g, '')
    .replace(/\+/g, '-')
    .replace(/\//g, '_');
}

async function fetchAccessToken(serviceAccount) {
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const payload = base64Url(
    JSON.stringify({
      iss: serviceAccount.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: serviceAccount.token_uri || 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  );
  const unsigned = `${header}.${payload}`;
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(unsigned);
  const signature = base64Url(signer.sign(serviceAccount.private_key));

  const res = await fetch(
    serviceAccount.token_uri || 'https://oauth2.googleapis.com/token',
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        assertion: `${unsigned}.${signature}`,
      }),
    },
  );
  if (!res.ok) {
    throw new Error(`OAuth2 token falhou (${res.status}): ${await res.text()}`);
  }
  const json = await res.json();
  return json.access_token;
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  const projectId = process.env.FIREBASE_PROJECT_ID || 'manejocertodev';
  const token = args.token || process.env.TEST_FCM_TOKEN || '';
  const channelId = resolveChannelId(args.severity);
  const route = sanitizeRoute(args.route);
  const alertId = args.alertId || `alert_${Date.now()}`;

  const message = {
    message: {
      ...(args.topic ? { topic: args.topic } : { token: token || '<FCM_TOKEN_AQUI>' }),
      notification: {
        title: args.title || 'Manejo Certo · Alerta meteorológico',
        body: args.body || 'Verifique os avisos ativos para a sua região.',
      },
      data: {
        alertId,
        severity: args.severity,
        route,
        deepLink: `manejocerto://widget?route=${encodeURIComponent(route)}`,
      },
      android: {
        priority: args.severity === 'urgent' ? 'HIGH' : 'NORMAL',
        notification: {
          channel_id: channelId,
          tag: alertId,
        },
      },
      apns: {
        headers: {
          'apns-priority': args.severity === 'urgent' ? '10' : '5',
          'apns-collapse-id': alertId,
        },
        payload: {
          aps: {
            sound: 'default',
            'thread-id': 'manejocerto-alerts',
          },
        },
      },
    },
  };

  if (args.dryRun) {
    console.log(JSON.stringify({ projectId, channelId, dryRun: true, message }, null, 2));
    return;
  }

  if (!token && !args.topic) {
    throw new Error('Informe --token=... ou --topic=... (ou use --dry-run).');
  }

  const saPath = process.env.FIREBASE_SERVICE_ACCOUNT_PATH;
  if (!saPath) {
    throw new Error('Defina FIREBASE_SERVICE_ACCOUNT_PATH apontando para o JSON fora do Git.');
  }
  const absPath = path.resolve(saPath);
  if (!fs.existsSync(absPath)) {
    throw new Error(`Service account nao encontrada em: ${absPath}`);
  }
  const sa = JSON.parse(fs.readFileSync(absPath, 'utf8'));
  const accessToken = await fetchAccessToken(sa);

  const endpoint = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;
  const resp = await fetch(endpoint, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(message),
  });
  const body = await resp.text();
  if (!resp.ok) {
    throw new Error(`FCM v1 falhou (${resp.status}): ${body}`);
  }
  console.log('Push enviado com sucesso:', body);
}

main().catch((err) => {
  console.error(err.message);
  process.exit(1);
});
