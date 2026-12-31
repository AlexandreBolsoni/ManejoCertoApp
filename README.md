# Manejo Certo — App Mobile (Flutter)

<p align="center">
  <strong>Inteligência climática, manejo agronômico offline-first, radar meteorológico, cotações agrícolas e widgets nativos para o produtor rural.</strong>
</p>

<p align="center">
  <a href="https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/latest/download/ManejoCerto-Android.apk">
    <img src="https://img.shields.io/github/v/release/AlexandreBolsoni/ManejoCertoApp?style=for-the-badge&logo=android&logoColor=white&label=Baixar%20APK%20Android&color=15803D" alt="Baixar APK Android v3.0.1" />
  </a>
  <a href="https://github.com/AlexandreBolsoni/ManejoCertoApp/releases">
    <img src="https://img.shields.io/badge/Releases-Histórico%20de%20Versões-0F172A?style=for-the-badge&logo=github&logoColor=white" alt="Ver todas as versões no GitHub Releases" />
  </a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Versão%20atual%20no%20código-v3.0.1-15803D?style=flat-square" alt="Versão v3.0.1" />
  <img src="https://img.shields.io/badge/Flutter-3.47%2B-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.13%2B-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Arquitetura-Offline--First%20(Drift)-15803D?style=flat-square" alt="Offline-First" />
  <img src="https://img.shields.io/badge/Acessibilidade-WCAG%202.3.1-2563EB?style=flat-square" alt="WCAG 2.3.1" />
</p>

---

## Download Direto (Android) — `v3.0.1`

> **[Clique aqui para baixar o APK mais recente (`ManejoCerto-Android.apk`)](https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/latest/download/ManejoCerto-Android.apk)**

- **Versão exibida no botão acima:** sincronizada em tempo real com a tag da última **GitHub Release** publicada (`releases/latest`), permitindo confirmar visualmente que o download está puxando exatamente a versão mais nova.
- **Versão atual no código:** **`v3.0.1`** (180 testes validados · `flutter analyze` com 0 alertas).
- **Novidades da `v3.0.1`:**
  - **Atualização mais segura:** antes de abrir o instalador, o aplicativo confere se o APK é mesmo do Manejo Certo.
  - **Mais privacidade ao sair da conta:** os dados pessoais guardados no aparelho são apagados. O perfil e o histórico de irrigação continuam no celular.
  - **Estatísticas de uso desligadas por padrão**, e texto de permissão que explica para quais serviços a localização é enviada.
  - **Conta mais protegida:** senhas novas com pelo menos 8 caracteres, e-mail de verificação no cadastro e saída automática quando a senha é trocada em outro aparelho.
  - **Widgets com textos novos:** letras menores, máxima, mínima e chuva em cores, e setas de alta e queda no Mercado.
- **Novidades da `v3.0.0`:**
  - **Exclusão de conta com 15 dias para recuperar.**
  - **Céu novo com nuvens volumétricas:** o fundo da tela acompanha a hora do dia, a cobertura de nuvens, o vento, a chuva e a visibilidade da previsão.
  - **Widgets refeitos:** visual novo, imagens mais leves e movimento que respeita o ajuste de animações do Android e do aplicativo.
  - **"Agora" igual à previsão de 24 horas:** temperatura, umidade, vento e chuva atuais usam o mesmo consenso de modelos da previsão por hora.
  - **Sem números inventados:** dado que não veio da fonte aparece como ausente, e as medições fixas de estações foram retiradas.
  - **Mercado mais claro:** "Ao vivo" só aparece em cotação do último dia útil; nas demais, o aplicativo mostra a data ou avisa que é média semanal.
  - **Propriedades em sincronia com o site:** só uma fica ativa por vez, no aparelho e na nuvem.
  - **Tela de atualização reorganizada.**
- **Novidades da `v2.24.5`:**
  - **Diagnóstico nativo de animações Android (`SystemDiagnosticsChannel`):** identifica automaticamente se a trava do sistema vem da **Economia de bateria** (`PowerManager.isPowerSaveMode`), da **Escala de duração do Animator = 0×** ou de **Acessibilidade → Remover animações**, exibindo o motivo exato, botão `(i)` com passo a passo e atalho direto para a tela certa dos Ajustes do Android.
  - **Opção "Forçar animações neste app":** permite ao produtor ignorar explicitamente a restrição do sistema operacional apenas dentro do Manejo Certo, liberando imediatamente o céu animado e o controle livre de **Sem clarões de raio na tela**.
  - **Reestilização simétrica das telas de Cadastro (Conta e Propriedade):** cabeçalho bilateral (`44dp` esquerda · `BrandLogo` central · `44dp` direita), rótulos externos uniformes acima de todos os campos, barra de etapas 50/50 (`1 · Local e Mapa` | `2 · Lavoura e Culturas`), 2 cards limpos, atalhos rápidos de culturas e barra fixa inferior para salvar.
  - **Atualização com salto direto garantido:** `AppUpdateService` agora consulta a lista de releases publicadas sem cache (`releases?per_page=12`) e escolhe sempre a maior versão semântica com APK anexado, pulando versões intermediárias em um único download.
  - **Switch "Sem clarões de raio" destravado no modo Suaves:** agora pode ser ligado/desligado livremente tanto em `Completas` quanto em `Suaves`, exibindo motivo claro quando bloqueado em `Estáticas` ou por acessibilidade do Android.
  - **Estilos de widget autoexplicativos:** descrições claras em linguagem simples para `Tradicional`, `Atmosférico` e `Neutro`, além de botão `(i)` comparando os três modos.
  - **Barra inferior mais limpa (4 abas):** removido o botão `Mais` da barra de navegação inferior (`Hoje`, `Radar`, `Locais`, `Mercado`).
  - **Topo flutuante separado:** o sino de **Alertas/Notificações** e o botão de **Conta (`Mais`)** agora flutuam em cápsulas independentes no canto superior direito.
  - **Notificações separadas em Alertas:** todas as configurações de avisos no celular e linguagem simples foram movidas para o botão `Configurar avisos` dentro da tela de Alertas (em modal dispensável).
  - **Preferências do campo minimalistas e sem jargão:** removido o Simulador de Céu, removidos termos técnicos como `(Q8)` e `WorkManager`, adicionados botões `(i)` com explicações simples para usuários leigos e seção retrátil de Mercado.
  - **Cards minimalistas de 7 dias fixos (Irrigação e Pulverização):** todos os 7 dias (`Hoje` + 6 dias) cabem lado a lado sem rolagem horizontal, com ponto indicador de disponibilidade, horário em destaque, barra luminosa `00h–24h`, linha clicável `Outra opção`, grade compacta de 3 métricas simétricas com explicação ao toque e notas detalhadas discretas abaixo.
  - **Culturas encapsuladas na tela Hoje:** o seletor horizontal de culturas agora vive dentro de um container vitral com a mesma largura dos demais cards.
  - **Paridade visual completa no Mercado e CEASA-ES:** cards de commodities com sparkline + data curta (`23/12`), referências regionais (`MS · AgroDoc`, `ES`), botão `Ver saca` e barra verde `Saca 60 kg` no Trigo; CEASA-ES com busca dedicada, botão verde `Ver todos os preços (N)`, cards individuais com seletor de unidade por produto (`1 kg ⌄`, `cx 20 kg`...) e modais `(i)` detalhados.
  - **Filtro inteligente por variedade na CEASA-ES:** selecionar uma variedade específica (ex.: `Banana da Terra`) agora filtra exclusivamente aquela variedade sem misturar com Prata, Nanica, Maçã ou Figo, mantendo `Tomate` agrupando todas as variedades frescas.
  - **Irrigação Nível 1 + Nível 2 (Balanço Hídrico FAO-56):** configuração opcional por talhão (sistema de irrigação, estágio fenológico com `Kc` real, textura do solo `TAW`/`RAW` e profundidade radicular), registro manual de regas (`mm`), barra de reserva FAO-56, 0/1/2 oportunidades operacionais alternativas e comparativo claro entre janela encerrada hoje, próxima opção hoje e amanhã cedo (`★ Amanhã · Melhor opção ›`).
  - **Pulverização (5 dias fixos + 3 estados):** estados explícitos (*Favorável nos critérios*, *Desfavorável* e *Indeterminado*), 1 janela contínua (`2h–4h`) por dia, `★ Melhor dia` excluindo Hoje quando encerrado, rótulo visual **`Condição da gota (ΔT)`** (Stull 2011 sem piso artificial `0,5 °C`), horas reais sem chuva da previsão, rajadas + direção do vento, alertas filtrados por geocode IBGE, triagem auxiliar de inversão térmica e aviso de bula.
  - **Simetria `2 × 2` acessível, correção `"Choveu?"` e Widgets unificados:** mini-cards em Grade `2 × 2` sem overflow até `textScaler 1.6×`, relatos de chuva isolados por fazenda e revogáveis, e Widgets Android 100% alinhados aos motores da tela Hoje.
- **Autoatualização dentro do app (a partir da `v2.22.0`):** o aplicativo compara automaticamente a versão instalada com a última release do GitHub, baixa o APK com barra de progresso, valida o SHA-256 e abre o instalador oficial do Android direto pelo app (também disponível em **Mais → Versão e Atualização**).
- Sempre que uma nova versão é publicada no GitHub Releases, o botão verde acima mostra o novo número e baixa o APK dela, porque o arquivo tem sempre o mesmo nome (`ManejoCerto-Android.apk`) — sem versionar binários pesados no Git.

### Como instalar no celular Android
1. Baixe o arquivo `ManejoCerto-Android.apk` pelo botão acima.
2. Abra o arquivo baixado no aparelho e autorize **Instalar apps desconhecidos** para o seu navegador/gerenciador de arquivos, se solicitado.
3. Em atualizações futuras, basta baixar novamente pelo mesmo botão e instalar **por cima** da versão atual (seus dados locais e login são preservados).

---

## Principais Funcionalidades

### Painel Operacional (`Hoje`)
- **Condição atual triangulada** (Open-Meteo, estações INMET, ANA HidroWeb e Embrapa Agritempo) com exibição clara da fonte e do horário real da última sincronização.
- **Irrigação 7 dias + Pulverização 7 dias** com seletor clicável de dias da semana, cálculo psicrométrico real de **Delta-T de Stull (2011)** e base de conhecimento para **46 culturas oficiais** (com especialização por cultura ao tocar no chip).
- **Previsão de 7 dias e 24 horas refinada:** classificação fina multi-variável (WMO, cobertura de nuvens, insolação, precipitação e alertas oficiais) com ícones climáticos dedicados em cada dia.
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
- **Alertas Oficiais e Central de Notificações (INMET / Defesa Civil):** alertas por severidade, canais dedicados de alertas, mudanças no tempo/chuva e janelas de manejo, botão de teste imediato, push em background (FCM/APNs) e permissões explicadas em linguagem simples antes de qualquer solicitação ao aparelho.
- **Radar Meteorológico:** camadas interativas de chuva, satélite IR, temperatura e vento sobre mapa nativo.
- **Propriedades e Culturas:** cadastro por CEP/IBGE/GPS, mini-mapa estático no card, edição completa de locais e múltiplas culturas em chips.
- **Mercado Agrícola:** câmbio (Dólar/Euro), cotações nacionais (CEPEA), exterior, CEASA-ES, busca global e filtro por culturas da propriedade.

### Widgets Nativos de Tela Inicial (Android)
7 presets redimensionáveis sem corte de texto (`OPTION_APPWIDGET_SIZES` no Android 12+), **11 cenas climáticas `OS-2026-02`** (incluindo amanhecer, entardecer, neblina e noite), prévias reais no seletor de widgets (Xiaomi MIUI/HyperOS e Android 12+) e atualização em background (`WorkManager`):
- **Compacto (`2×2`)**, **Padrão (`4×2`)**, **Amplo (`5×2`)** e **Painel (`4×3`)** (com chuvas da semana + mini-cards de Irrigação e Pulverização);
- **Carrossel Interativo (`4×2`)** com botões amplos `‹` / `›` e **4 abas diretas tocáveis** (*Clima*, *Horas*, *Manejo* e *Mercado*);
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
├── test/                  # Suíte automatizada (97+ testes unitários, widget e matriz visual)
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

# Gerar o APK de lançamento em dist/<versão>/ManejoCerto-Android.apk (PowerShell)
./tools/prepare_apk_release.ps1
```

---

## Publicação Manual de Novas Versões

1. Atualize a versão em `pubspec.yaml` (ex.: `3.0.2+235`; o número depois do `+` sempre aumenta).
2. Rode `./tools/prepare_apk_release.ps1`: ele valida, compila e cria a pasta `dist/<versão>/`.
3. No GitHub, crie a release com a tag `3.0.2` (sem `v`) e o nome `v3.0.2`, e anexe os dois arquivos da pasta: `ManejoCerto-Android.apk` e `ManejoCerto-Android.apk.sha256`.

O nome do APK não muda entre versões: é ele que o aplicativo e o site procuram, e quem indica a versão nova é a tag.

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
