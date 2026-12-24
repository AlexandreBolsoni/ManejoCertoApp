# Manejo Certo — App Mobile (Flutter)

<p align="center">
  <strong>Inteligência climática, manejo agronômico offline-first, radar meteorológico, cotações agrícolas e widgets nativos para o produtor rural.</strong>
</p>

<p align="center">
  <a href="https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/latest/download/ManejoCerto-Android.apk">
    <img src="https://img.shields.io/badge/Baixar%20APK%20Android-Última%20Versão-15803D?style=for-the-badge&logo=android&logoColor=white" alt="Baixar APK Android (Última Versão)" />
  </a>
  <a href="https://github.com/AlexandreBolsoni/ManejoCertoApp/releases">
    <img src="https://img.shields.io/badge/Releases-Histórico%20de%20Versões-0F172A?style=for-the-badge&logo=github&logoColor=white" alt="Ver todas as versões no GitHub Releases" />
  </a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.47%2B-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.13%2B-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Arquitetura-Offline--First%20(Drift)-15803D?style=flat-square" alt="Offline-First" />
  <img src="https://img.shields.io/badge/Acessibilidade-WCAG%202.3.1-2563EB?style=flat-square" alt="WCAG 2.3.1" />
</p>

---

## Download Direto (Android)

> **[Clique aqui para baixar o APK mais recente (`ManejoCerto-Android.apk`)](https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/latest/download/ManejoCerto-Android.apk)**

O botão acima aponta sempre para o último **GitHub Release** publicado (`releases/latest`). Sempre que uma nova tag `v*` é publicada ou um release é disparado no GitHub Actions, o APK assinado e ofuscado é atualizado automaticamente — sem precisar anexar binários manualmente nem versionar arquivos pesados no Git.

### Como instalar no celular Android
1. Baixe o arquivo `ManejoCerto-Android.apk` pelo botão acima.
2. Abra o arquivo baixado no aparelho e autorize **Instalar apps desconhecidos** para o seu navegador/gerenciador de arquivos, se solicitado.
3. Em atualizações futuras, basta baixar novamente pelo mesmo botão e instalar **por cima** da versão atual (seus dados locais e login são preservados).

---

## Principais Funcionalidades

### Painel Operacional (`Hoje`)
- **Condição atual triangulada** (Open-Meteo, estações INMET, ANA HidroWeb e Embrapa Agritempo) com exibição clara da fonte e do horário real da última sincronização.
- **Irrigação Geral + Pulverização 7 dias** com cálculo psicrométrico real de **Delta-T de Stull (2011)** e base de conhecimento para **46 culturas oficiais** (com especialização por cultura ao tocar no chip).
- **Bússola de vento ao vivo (Android):** integrada nativamente ao sensor de orientação do aparelho (`TYPE_ROTATION_VECTOR` com fallback acelerômetro + magnetômetro, zero permissões extras) com alternância **Ao vivo / Fixo N↑**.
- **Validação de campo ("Choveu?"):** confirmação local de chuva com fila offline (*outbox*) sincronizada automaticamente ao reconectar.
- **Fase da Lua sinódica real**, previsão 24 h, previsão 7 dias, pressão, umidade, radiação UV e sensação térmica.

### Motor Atmosférico Cinematográfico (`OS-2026-02`)
- **Composição em camadas independentes com `RepaintBoundary`:** shader GLSL nativo (`shaders/sky.frag`), nuvens volumétricas unificadas com iluminação solar vetorial, faixas de neblina dinâmicas, Lua velada em noites nubladas e selo climático animado nativo no Hero.
- **Chuva física em 3 planos de profundidade:** gravidade progressiva, gotas aerodinâmicas com brilho especular, micro-respingos no rodapé, granizo e gotículas laterais discretas no Tier 3.
- **Cadência independente por camada & continuidade pós-background:** céu/nuvens em 24–30 FPS, neblina em 18–24 FPS, estrelas em 16–22 FPS, chuva em 45–60 FPS e avanço real de fase ao retornar do background.
- **Parallax opcional por inclinação (`DeviceTiltChannel.kt`):** desacoplado da bússola, limitado em amplitude com filtro anti-tremor e fallback automático sem sensor.
- **Acessibilidade WCAG 2.3.1:** modos **Completas / Suaves / Estáticas** em Preferências, opção dedicada para **desativar flashes de relâmpago** (`<= 2 flashes/s` no modo Completo) e respeito soberano à redução de movimento do sistema operacional.

### Alertas, Radar, Locais e Mercado
- **Alertas Oficiais (INMET / Defesa Civil):** central por severidade, push em background (FCM/APNs) e deep links sanitizados.
- **Radar Meteorológico:** camadas interativas de chuva, satélite IR, temperatura e vento sobre mapa nativo.
- **Propriedades e Culturas:** cadastro por CEP/IBGE/GPS, mini-mapa estático no card, edição completa de locais e múltiplas culturas em chips.
- **Mercado Agrícola:** câmbio (Dólar/Euro), cotações nacionais (CEPEA), exterior, CEASA-ES, busca global e filtro por culturas da propriedade.

### Widgets Nativos de Tela Inicial (Android)
7 presets redimensionáveis sem corte de texto (`OPTION_APPWIDGET_SIZES` no Android 12+), cenas climáticas dinâmicas e atualização em background (`WorkManager`):
- **Compacto (`2×2`)**, **Padrão (`4×2`)**, **Amplo (`5×2`)** e **Painel (`4×3`)** (com chuvas da semana + mini-cards de Irrigação e Pulverização);
- **Carrossel Interativo (`4×2`)** com botões `‹` / `›` alternando entre *Clima e Semana*, *Próximas horas*, *Manejo* e *Mercado agrícola*;
- **Próximas horas (`4×2`)** e **Mercado (`4×2`)** dedicados.

### Experiência Offline-First e Responsiva
- Persistência local em **Drift (SQLite)** com retorno imediato de cache + atualização em segundo plano.
- **Modo Economia Rural** para redes lentas/instáveis (2G/3G/offline).
- Layout adaptativo para **celulares** (barra flutuante translúcida), **tablets retrato** (`NavigationRail`) e **tablets paisagem/telas largas** (sidebar estendida + grades Bento simétricas).

---

## Estrutura do Projeto

```text
ManejoCertoApp/
├── android/               # Código nativo Kotlin (bússola, tilt, 7 widgets Android, Gradle)
├── ios/                   # Projeto iOS e extensão WidgetKit
├── lib/
│   ├── app/               # Router (GoRouter), shell adaptativo e tema raiz
│   ├── core/              # Agronomia (Stull), sensores, rede, widgets, tema e ciclo solar
│   ├── data/              # Drift/SQLite, repositórios offline-first, Firestore/Auth e APIs
│   ├── features/          # today, radar, alerts, locations, market, auth, account, sources
│   └── shared/            # Design System, camadas atmosféricas, gráficos e componentes base
├── shaders/               # Shader GLSL ES nativo (sky.frag)
├── test/                  # Suíte automatizada (93+ testes unitários, widget e matriz visual)
├── tools/                 # Scripts auxiliares de keystore e empacotamento local
└── .github/workflows/     # Pipeline automático de build e publicação de APK no GitHub Releases
```

---

## Desenvolvimento Local

### Pré-requisitos
- **Flutter** `3.47+` e **Dart** `3.13+`
- **Android SDK** + JDK 17 (para compilar Android)
- Arquivos de configuração locais (**nunca versionados no Git**, todos bloqueados no `.gitignore`):
  - `android/app/google-services.json` (Firebase Android)
  - `ios/Runner/GoogleService-Info.plist` (Firebase iOS)
  - `android/key.properties` (assinatura release — ver [android/key.properties.example](android/key.properties.example))
  - Arquivo de `--dart-define-from-file` local com as chaves públicas de runtime do Firebase/API (mantido fora do controle de versão em `env/`)

### Comandos essenciais

```bash
# Instalar dependências
flutter pub get

# Análise estática
flutter analyze

# Rodar toda a suíte de testes
flutter test

# Executar em modo debug
flutter run --dart-define-from-file=env/android.dev.json

# Gerar APK release assinado e ofuscado localmente
flutter build apk --release --obfuscate --split-debug-info=build/debug-info --dart-define-from-file=env/android.dev.json
```

---

## Publicação Automática de Novas Versões (GitHub Actions)

O workflow [`.github/workflows/android-release.yml`](.github/workflows/android-release.yml) gera e publica automaticamente o arquivo `ManejoCerto-Android.apk` no **GitHub Releases** sempre que uma tag `v*` é enviada (ou ao acionar **Run workflow** manualmente na aba *Actions*).

### Secrets necessários no GitHub (`Settings → Secrets and variables → Actions`)
| Secret | Conteúdo |
| :--- | :--- |
| `ANDROID_KEYSTORE_BASE64` | Arquivo `.jks` de assinatura codificado em Base64 |
| `ANDROID_KEY_PROPERTIES` | Conteúdo completo do `android/key.properties` (usando `storeFile=upload-keystore.jks`) |
| `GOOGLE_SERVICES_JSON` | Conteúdo completo do `android/app/google-services.json` |
| `ANDROID_DART_DEFINES_JSON` | Conteúdo do JSON de `--dart-define-from-file` (chaves Firebase/API) |

### Como lançar uma nova versão sem enviar APK manualmente
```bash
git tag v2.20.0
git push origin v2.20.0
```
Em poucos minutos o GitHub Actions valida `flutter analyze` + `flutter test`, compila o APK assinado/ofuscado e atualiza o **Latest Release**, deixando o botão **Baixar APK Android** no topo deste README apontando imediatamente para a nova versão.

---

## Segurança e Privacidade
- Nenhum arquivo `.env`, pasta `env/`, `CustomInstructions.md`, keystore (`.jks`), `key.properties` ou credencial Firebase é versionado neste repositório.
- O aplicativo compartilha o banco de dados Firestore e o Firebase Authentication com o **Manejo Certo Web**, mantendo a mesma conta sincronizada entre web e celular.
