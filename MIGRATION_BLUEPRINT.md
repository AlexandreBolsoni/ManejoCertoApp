# ManejoCerto — Plano Mestre de Migração para Flutter/Dart

> **Documento-mestre vivo.** Consulte-o no início de cada etapa e atualize o painel de progresso ao concluir cada módulo ou tela.

| Campo | Valor |
| :--- | :--- |
| Versão deste documento | 2.19 — Execução completa da `OS-2026-02` (Pacotes 1–4 + `OS-2.10`): cadência independente por camada com `RepaintBoundary`, crossfade atmosférico 950 ms, continuidade real pós-background, nuvens orgânicas sem "bolhas" com iluminação solar vetorial, neblina dinâmica, Lua velada, chuva física em 3 planos + respingos + gotículas laterais, parallax nativo desacoplado (`DeviceTiltChannel.kt`), acessibilidade WCAG 2.3.1 com soberania do SO e selo climático animado nativo no Hero |
| Data da auditoria | 23/12/2026 |
| Estado | **Fidelidade visual v2.15 + animações v2.16 + bússola v2.17 + widgets v2.18 + motor atmosférico cinematográfico `OS-2026-02` v2.19**: validado (`flutter analyze` 0 issues, `93/93` testes, comparação visual Antes × Depois + 4 storyboards multi-quadro e **APK release v2.19 de 68,3 MB**) |
| Fonte original de referência | `ManejoCerto` Web v2.14.2 (commit `e1b41f18374b558999c580b838fc752b2da5a734`, cópia local removida em 23/12/2026 após consolidação 100% Flutter) |
| Repositório Flutter | Raiz de `ManejoCertoApp/` (Flutter **3.47.1** stable / Dart **3.13.1**) |
| Idioma do produto e da documentação | Português do Brasil |

**Escopo e limites desta auditoria.** Foi feita revisão estática dos arquivos-fonte, configurações, regras, recursos e documentação de `ManejoCerto/`. Não foi executado build, deploy, chamada de rede ou teste de comportamento em navegador. `node_modules/`, artefatos de `dist/` e os PDFs foram tratados como secundários; o código e as configurações versionadas prevaleceram sobre README, CHANGELOG e portal `/docs`. O conteúdo de `.env` não foi transcrito; apenas o modelo público de `.env.example` foi consultado. Nenhum arquivo de `ManejoCerto/` foi alterado.

**Legenda de maturidade usada nas tabelas**

- **Real:** há integração de rede e persistência correspondentes ao fluxo descrito.
- **Híbrido:** combina dado real com dado local, estimativa, valor de referência ou cálculo próprio; a origem precisa ficar explícita no produto.
- **Demonstrativo:** valor fixo/local, sem fonte externa ativa; não deve ser apresentado como dado atual.
- **Planejado:** contrato ou tela reservada, sem backend funcionando.
- **Dormante:** código existente, porém inacessível pelas rotas ativas.

---

## 1. Resumo executivo

### 1.1 O que é o ManejoCerto hoje

O ManejoCerto é uma SPA/PWA React de inteligência climática e apoio à decisão agronômica, com painel autenticado/visitante, landing page, portal técnico e uma camada adicional de páginas públicas de SEO geradas estaticamente ou por SSR. O produto atende principalmente o Espírito Santo, mas aceita coordenadas e municípios de outras regiões do Brasil.

**Base tecnológica observada**

| Camada | Tecnologia / versão efetiva no lockfile | Evidência |
| :--- | :--- | :--- |
| UI | React 19.3.1, React DOM 19.3.1, TypeScript 5.7.3 | `ManejoCerto/package.json`, `package-lock.json` |
| Build | Vite 6.4.6; build TypeScript + Vite + pré-render SSR + páginas SEO + sitemap | `ManejoCerto/package.json`, `vite.config.ts` |
| Mapas | Leaflet 1.9.4 + tiles raster CARTO/Esri + overlays rasterizados em canvas + partículas de vento | `InteractiveLocationMap.tsx`, `LiveRadarMap.tsx`, `weatherOverlay.ts` |
| Nuvem | Firebase 13.4.0: Authentication, Cloud Firestore, Analytics; Storage inicializado, sem uso de upload localizado | `src/core/firebase/firebase.config.ts`, `src/modules/account/utils/avatarImage.ts` |
| Fontes e assets | DM Sans e Manrope via `@fontsource`; SVGs proprietários; fotos WebP/JPEG; ícones PNG maskable | `src/fonts.css`, `public/` |
| Estilo | CSS artesanal com variáveis e `data-theme`; sem framework de UI | `src/styles.css`, `src/dashboard.css`, `src/permissions-popup.css`, `src/pwa-install.css` |

**Dimensão do código auditado:** 133 arquivos em `src/` (~1,73 MB), 22 em `public/`, 23 em `seo/`, 4 scripts de build, 1 função serverless em `api/` e 12 documentos/geradores em `docs/`. O CSS agregado soma **19.901 linhas** (`dashboard.css`: 14.341; `styles.css`: 4.769; `permissions-popup.css`: 490; `pwa-install.css`: 186; `fonts.css`: 115), sendo `dashboard.css` o maior ativo de estilo.

### 1.2 Arquitetura web encontrada

- Componentização por módulos de domínio (`public`, `auth`, `weather`, `fields`, `alerts`, `market`, `account`, `docs`) com separação nominal `models → repositories → services → controllers (hooks) → views`.
- Roteamento próprio por History API, com 19 caminhos SPA declarados em `src/core/router/routes.config.ts`, aliases legados por hash e ajuda de `popstate`; não há React Router.
- Estado distribuído entre singletons de serviço, assinaturas manuais (`subscribe/notify`), Context API para tema, autenticação, PWA e roteador, além de `localStorage`.
- Firebase Auth é o provedor de identidade. Cloud Firestore funciona como espelho em nuvem para perfil, localizações, fazendas e registros de chuva; há cache persistente do SDK em IndexedDB. A maior parte do estado local, contudo, continua em `localStorage`, não no Firestore.
- `ManejoCertoDB` (IndexedDB versão 3, 9 object stores) guarda snapshots de telemetria, estações, alertas, satélite, radar, grade espacial, cache postal e territórios IBGE. O Service Worker versionado complementa o cache de assets, fontes e tiles base.
- As mesmas estatísticas de acessos/SEO são atendidas por dois caminhos: SPA React e páginas SEO fora do React (`seo/`). O sitemap versionado lista **137 URLs**.

### 1.3 Diagnóstico que condiciona toda a migração

O projeto tem boa amplitude funcional, mas **não se deve migrar a interface como se todos os números exibidos fossem dados reais**. A auditoria encontrou três categorias misturadas na mesma narrativa:

1. **Dados efetivamente remotos:** Open-Meteo (previsão e grade), AwesomeAPI (câmbio), possivelmente AgroDoc (soja/milho em saca), resposta do endpoint externo `radarmeteorologico.com.br` para alertas, frames RainViewer, serviços de CEP/geocodificação/IBGE e Firebase.
2. **Valores locais usando vocabulário de observação oficial:** temperature/umidade/vento “INMET” são substituídos pelos valores do Open-Meteo; cota e chuva “ANA”, refletividade “REDEMET”, topo de nuvem/raios “GOES-19”, telemetria “IFES/WeatherLink”, ET₀/balanço “Embrapa” e “triangulação multi-fonte” são, em grande parte, dados estáticos ou funções determinísticas do próprio app. O peso da fonte “IFES” pode dominar o IDW mesmo com `sourceMode: "triangulated_fallback"`.
3. **Demonstração/placeholder:** café Arábica e Conilon, preços de exportação, séries históricas e variações semanais do Mercado; produtos CEASA-ES sem preço; alertas locais de chuva/raios/enchentes rotulados como “INMET informa”/“Defesa Civil informa”; dados de equipe e planos.

A migração nativa deve preservar a **capacidade de decisão agronômica e a experiência visual**, mas adotar uma regra de produto mais forte: **nenhum fallback sintético pode ser exibido como leitura observada, atual ou oficial**. O padrão será: cache íntegro com data/hora → indicação de desatualizado → estado vazio/erro explícito e ação de tentar novamente.

### 1.4 Arquitetura-alvo recomendada

**Flutter nativo feature-first (Android + iOS), escopo exclusivamente operacional (Landing, `/docs` e SEO ficam na web), offline-first com SQLite/Drift como fonte de verdade local, `flutter_riverpod` para estado/DI, `go_router` para navegação e adaptadores finos para Firebase e APIs.** Leituras chegam ao banco local antes da rede; a UI reage a consultas reativas e revalida em segundo plano. Escritas entram em uma **outbox transacional** no SQLite e só são declaradas sincronizadas após confirmação do servidor. Firestore continua como autoridade remota das coleções existentes — **sem Cloud Functions e sem Cloud Run** (Q5).

A lógica de fontes/dados do MVP mantém paridade com o comportamento atual do `ManejoCerto/` (Q4), mas com rigor de higiene: sem copiar segredos/chaves de fallback, sem horários fixos e sempre com indicação explícita de origem e data/hora da última atualização. **Home Screen Widgets Android** (`home_widget 0.11.0`, AppWidgets redimensionáveis com presets `2×2`, `4×2`, `5×2` e `4×3` + `workmanager 0.10.10`) foram **destravados e implementados (Q3 atualizada — v2.4)**; a extensão iOS WidgetKit permanece pendente de ambiente macOS/Xcode. **Notificações com o app fechado usarão FCM/APNs com emissor no servidor desde o MVP** (Q7) — registrando a dependência crítica Q5 × Q7 de hospedar esse emissor **fora** de Cloud Functions/Cloud Run (ver §6.7 e §9).

```text
Flutter Android + iOS (celular/tablet — apenas painel operacional)
  └─ apresentação (features) ── flutter_riverpod / go_router
       └─ casos de uso + agronomia pura (Delta-T Stull 2011)
            └─ repositórios
                 ├─ Drift/SQLite  ◄── fonte de verdade local + outbox
                 ├─ Dio          ◄── APIs públicas (mesma lógica do web)
                 └─ Firebase     ◄── Auth, Firestore, App Check, FCM, Analytics (opt-in)
                            │
                            └─ sync (foreground + WorkManager)
                                 └─ [F11B - Futura] snapshot leve ─► home_widget ─► AppWidget / WidgetKit
                            ▲
                            └─ Emissor server-side FCM/APNs (externo a Cloud Functions/Cloud Run — bloqueador Q5×Q7)
```

---

## 2. Inventário do projeto web

### 2.1 Estrutura de pastas e responsabilidades

```text
ManejoCerto/
├── package.json, package-lock.json, tsconfig.json, vite.config.ts
├── index.html                         # shell da SPA
├── firebase.json, firestore.rules     # hosting/rewrites/headers e regras Firestore
├── vercel.json                        # redeploys, rewrites SSR/SSG e cabeçalhos
├── public/                            # manifesto, SW, ícones, fontes de SEO, openapi, PDFs
├── src/
│   ├── main.tsx, App.tsx
│   ├── routes/                       # públicas, privadas, composição de rotas
│   ├── layouts/                      # PublicLayout, DashboardLayout
│   ├── core/
│   │   ├── agronomy/                 # JSON de 46 perfis + normalização + motor de decisão
│   │   ├── api/                      # agregador meteorológico + grade espacial
│   │   ├── database/                 # IndexedDB + metadados/constantes de estações
│   │   ├── firebase/                 # Firebase, Firestore lazy/persistente, sync
│   │   ├── geo/                      # IBGE, proximidade de alertas
│   │   ├── network/                  # timeout, qualidade de rede, economia rural
│   │   ├── postal/                   # CEP, geocoding, geolocalização
│   │   ├── pwa/                      # instalação nativa/ios/desktop
│   │   ├── router/                   # History API + tabela de rotas
│   │   ├── security/                 # sanitização, CSRF, rate limit, auditoria
│   │   ├── storage/                  # wrapper de localStorage
│   │   ├── theme/                    # tema + ciclo solar
│   │   └── ui/                       # Icon, Modal, PageTitle, loading, scroll guard
│   ├── modules/
│   │   ├── public/ auth/ weather/ fields/ alerts/ market/ account/ docs/
│   └── styles.css, dashboard.css, permissions-popup.css, pwa-install.css, fonts.css
├── seo/                              # catálogos, fetchers, renderizadores SSG/SSR, design tokens
├── api/seo.ts                        # única função serverless; somente SEO
├── scripts/                          # pré-render, geração SSG, sitemap, teste SSR
└── docs/                             # guias, geradores e PDFs (documentação secundária)
```

`firebase.json` configura Firestore, Hosting, redirect global para `https://manejocerto.app.br`, rewrites e CSP. `vercel.json` também configura build, rewrites das rotas SEO, headers e redirects. Há, portanto, **duas configurações de hospedagem concorrentes** no repositório; a topologia efetivamente publicada precisa ser confirmada antes de definir a origem oficial das APIs no app.

### 2.2 Dependências e scripts

- Dependências de runtime: `react`, `react-dom`, `firebase`, `leaflet`, `@fontsource/dm-sans`, `@fontsource/manrope`, `@types/leaflet`.
- Desenvolvimento: `typescript`, `vite`, `@vitejs/plugin-react`, tipos de React/DOM. O build também usa `esbuild` transitivamente em `scripts/` e `seo/`.
- Scripts: `dev` (Vite), `build` (checagem TS → build Vite → build SSR → pré-render → páginas SEO → sitemap), `preview`, `deploy` (build + Firebase Hosting).
- O build injeta versão/hash no Service Worker e a lista de assets precacheáveis (`vite.config.ts:7-54`), mas não há suíte de testes automatizados de aplicação identificada nos scripts.
- O código não usa biblioteca de gráficos: sparklines, curvas, roscas, bússola e timeline são SVG/HTML/CSS artesanais. Mapas usam Leaflet diretamente, sem wrapper React.

### 2.3 Rotas SPA e telas ativas

Fonte primária: `ManejoCerto/src/core/router/routes.config.ts`, `src/routes/AppRoutes.tsx`, `src/routes/public.routes.tsx`, `src/routes/private.routes.tsx`. O roteador normaliza caminhos desconhecidos para `/`, aceita aliases antigos por hash (`#hoje`, `#mercado`, etc.) e usa `replaceState`/`pushState`.

| # | Rota | Acesso / layout | Tela e arquivo de referência | Finalidade e observações |
| ---: | :--- | :--- | :--- | :--- |
| 1 | `/` | Público — `PublicLayout` | **LandingPage** — `ManejoCerto/src/modules/public/views/LandingPage.tsx` | Hero com foto, fontes, prévia “Meu local”/busca de cidade, clima atual, três fatos climáticos, cinco horários, resumo de mercado, área bloqueada para conta, recursos, motor, FAQ, validação de chuva, cadastro. Em PWA standalone, `/` redireciona para login/painel conforme sessão. |
| 2 | `/docs` | Público — `PublicLayout` | **DocsPage** — `ManejoCerto/src/modules/docs/DocsPage.tsx` + `docs.data.ts` | Portal técnico pesquisável: arquitetura, catálogo de páginas, dados, agronomia, radar, PWA, segurança, futura API; baixa PDF, abre OpenAPI, copia exemplos. Conteúdo parcialmente desatualizado frente ao código. |
| 3 | `/pulverizacao` | Público — `PublicLayout` | **PublicSprayingPage** — `ManejoCerto/src/modules/public/views/PublicLeadPages.tsx` (`46`–`336`) | Calculadora interativa de Delta-T/Vento: cultura, temperatura, umidade e vento; diagnóstico, recomendação de gota, tabela de referência e CTA de cadastro. |
| 4 | `/cotacoes-agricolas` | Público — `PublicLayout` | **PublicQuotesPage** — `PublicLeadPages.tsx` (`342`–`493`) | Cotações de câmbio e grãos/café, amostra CEASA-ES sem preços e CTA. Herda os dados de referência do Mercado. |
| 5 | `/radar-meteorologico` | Público — `PublicLayout` | **PublicRadarPage** — `PublicLeadPages.tsx` (`499`–`604`) | Página de aquisição sobre radar/GOES/alertas; cartões com condições dos “polos” (na prática, valores fallback), CTAs para o painel. Não exibe mapa ao vivo. |
| 6 | `/entrar` | Sem layout de painel; `PrivateRoutes` trata como standalone; rota declarada `isPublic:false` | **LoginPage** — `ManejoCerto/src/modules/auth/views/LoginPage.tsx` + `AuthFormCard.tsx` | Login, cadastro, recuperação de senha, Google, continuar como visitante; se autenticado redireciona para `/configurar-localizacao` ou `/hoje`. Também é o `start_url` do PWA. |
| 7 | `/hoje` | Painel — `DashboardLayout` | **TodayPage** — `ManejoCerto/src/modules/weather/views/TodayPage.tsx` + `useToday.controller.ts` | Tela principal: herói atmosférico, banner de alerta oficial, recomendações de irrigação e pulverização (7 dias), previsão 24h, 7 dias, mini radar/satélite, vento, estações, chuva/rio, umidade, pressão, UV, satélite, precipitação, sensação, visibilidade, lua e validação de chuva. |
| 8 | `/radar` | Painel; exige `isUnlocked` | **RadarPage** — `ManejoCerto/src/modules/weather/views/RadarPage.tsx` + `LiveRadarMap.tsx` | Se bloqueada, mostra `LockedFeatureCard`. Desbloqueada: mapa grande, cinco camadas meteorológicas, três bases, linha do tempo/play, miniaturas de estações, sondagem por toque, isóbaras, vento animado, quatro indicadores explicáveis e pesos da triangulação. |
| 9 | `/talhoes` | Painel; requer autenticação para gerenciar | **FieldsPage** — `ManejoCerto/src/modules/fields/views/FieldsPage.tsx` | Lista de **localizações salvas** (`users/{uid}/locations`), activar/editar/excluir, CEP, área, coordenadas e culturas. Visitante vê cartão bloqueado. |
| 10 | `/configurar-localizacao` | Standalone, sem sidebar/navbar nem banner de chuva | **LocationSetupPage** — `ManejoCerto/src/modules/auth/views/LocationSetupPage.tsx` + `InteractiveLocationMap.tsx` | Cadastro/edição: CEP, busca de município/CEP, GPS/IP, município/UF, área, endereço, multi-culturas e mapa Leaflet com PIN arrastável. Salvar exige login; visitante pode preencher e é convidado a entrar. |
| 11 | `/alertas` | Painel | **AlertsPage** — `ManejoCerto/src/modules/alerts/views/AlertsPage.tsx` + `useAlerts.controller.ts` | Avisos ativos, importantes, não vistos, resolvidos; pedir permissão de notificação, canal severo, marcar lido/resolvido, reabrir, apagar, detalhes/orientação e link para fonte. |
| 12 | `/mercado` | Painel; visitante vê resumo; completo exige `isUnlocked` | **MarketPage** — `ManejoCerto/src/modules/market/views/MarketPage.tsx` + `useMarket.controller.ts` | Abas Tudo/Nacionais/Exterior/CEASA-ES; cartões de câmbio, gráfico semanal interativo, valores nacionais/exportação, filtros de visibilidade, modo resumido, atualização. |
| 13 | `/mais` | Painel | **MorePage → UnifiedAccountMoreView** — `ManejoCerto/src/modules/account/views/MorePage.tsx`, `UnifiedAccountMoreView.tsx` | Página “Mais, Conta e Ajustes”: tema, perfil, segurança, filtros do Mercado, preferências, atalhos, instalação, sair. |
| 14 | `/conta` | Painel | **AccountPage → UnifiedAccountMoreView(focus="account")** — `AccountPage.tsx` | Mesmo conteúdo unificado com título/descrição de conta. Não é uma tela separada de fato. |
| 15 | `/preferencias` | Painel | **PreferencesPage** — `PreferencesPage.tsx` + `PreferencesSettingsSection.tsx` + `MarketVisibilitySection.tsx` | Tela focada de tema, aparência, notificações, unidades, abrangência de alertas, economia rural, sincronização offline, linguagem simples, confirmação de ações e filtros do Mercado. |
| 16 | `/fontes` | Painel | **SourcesPage** — `ManejoCerto/src/modules/weather/views/SourcesPage.tsx` | Cartões de INMET/Defesa Civil, INMET, IFES, ANA, REDEMET/ForTraCC, GOES-19, Open-Meteo/MET Norway, Embrapa; diálogo com métricas e link para fonte oficial. Parte das métricas é sintética (ver §4). |
| 17 | `/fazendas` | Alias | **FieldsPage** (`private.routes.tsx:91-97`) | Rota legada declarada, mas não abre a antiga `FarmsPage`; renderiza a lista de localizações. |
| 18 | `/equipe` | Alias | **MorePage** (`private.routes.tsx:105-108`) | Rota legada renderiza Mais. `TeamPage.tsx` existe, mas não é alcançável. |
| 19 | `/plano` | Alias | **MorePage** (`private.routes.tsx:105-108`) | Rota legada renderiza Mais. `PlanPage.tsx` existe, mas não é alcançável. |

**Rotas legadas por hash:** `#docs`, `#pulverizacao`, `#cotacoes-agricolas`, `#radar-meteorologico`, `#entrar`, `#hoje`, `#radar`, `#talhoes`, `#fazendas`, `#alertas`, `#mais`, `#conta`, `#mercado`, `#fontes`, `#equipe`, `#preferencias`, `#plano`.

**Rotas sem correspondência:** normalização devolve `/`; não há página 404 própria na SPA. As páginas SEO possuem 404 real separado.

### 2.4 Shell, navegação e superfícies transitórias

| Superfície | Arquivo de referência | Comportamento |
| :--- | :--- | :--- |
| Shell do painel | `ManejoCerto/src/layouts/DashboardLayout.tsx` | Sidebar fixa de 248 px; navegação principal Hoje, Radar, Localizações, Mercado, Mais; atalhos instalar, Fontes, Conta e perfil. Em ≤960 px a sidebar vira barra superior de 60 px e aparece navegação inferior flutuante de 5 itens. FABs de instalar e alertas no canto superior; botão flutuante “Choveu?” em todas as páginas do painel. |
| Gaveta móvel “Mais” | `DashboardLayout.tsx:520-608` e `dashboard.css:9444+` | O botão “Mais” da barra inferior abre uma gaveta com Conta, Instalar aplicativo, Fontes e Mais. Fecha por backdrop, Escape ou navegação. No desktop “Mais” navega direto. |
| Shell público | `ManejoCerto/src/layouts/PublicLayout.tsx` | Cabeçalho sticky com logo, menu responsivo, tema, instalar e CTA de sessão; links para landing, páginas SEO, `/docs` e rodapé. |
| Modal genérico | `ManejoCerto/src/core/ui/Modal.tsx` | Backdrop com fechamento por clique externo/Escape; conteúdo rolável; usado em vários fluxos. |
| Autenticação em modal | `auth/views/AuthOnboardingModal.tsx`, `AuthFormCard.tsx`, `GuestAccountPromptPopup.tsx` | Login/cadastro Google ou e-mail em modal; convite a visitante para criar conta aparece após consentimentos e pode ser fechado. |
| Consentimentos | `auth/views/PermissionsBottomBanner.tsx` | Aceitar tudo, recusar opcionais ou personalizar GPS, cookies/cache, alertas severos e telemetria. Persistido em `permissions_consent_v1`. |
| Registro de chuva | `weather/views/RainFeedbackModal.tsx` + `useRainFeedback.controller.ts` | “Choveu na sua lavoura?” Sim/Não + volume opcional (mm); acessível pelo FAB global, CTA de Hoje e ações de alerta. **Atenção:** o subtítulo atual exibe horário fixo `"Detectamos chuva às 14:32."` (`RainFeedbackModal.tsx:17`), devendo virar timestamp real no nativo. |
| Detalhes/orientação de alerta | `alerts/views/AlertOrientationModal.tsx` | Severidade, vigência, descrição, instruções, métricas explicadas, link oficial, ação primária e resolver/reabrir. |
| Instalação PWA | `core/pwa/PwaInstallModal.tsx`, `PwaInstallContext.tsx` | `beforeinstallprompt` quando disponível; instruções passo a passo iOS, Android e desktop; detecta standalone. |
| Cartões bloqueados | `auth/views/LockedFeatureCard.tsx` | Bloqueia irrigação/pulverização/radar, radar completo, localizações e recursos do Mercado para visitante ou conta sem localização. |
| Carregamento e feedback | `core/ui/LoadingScreen.tsx`, `DashboardLayout.tsx` | Tela de boot, cartões de carregamento, spinner/barra indeterminada, toasts temporários, faixa de rede offline/pendências/economia e banner de instalação. |
| Diálogos de confirmação | `FieldsPage.tsx`, `UnifiedAccountMoreView.tsx`, `FarmsPage.tsx`, `TeamPage.tsx` | Excluir localização; sair da conta; cadastrar fazenda/equipe (estes dois últimos apenas em telas dormentes). |

**Componentes legados ou dormentes:** `FieldsPage` já não usa `FarmsPage`, `NewFieldModal` nem os controladores de `useFields.controller.ts`; `TeamPage`, `PlanPage` e suas funções em `useAccount.controller.ts`/`account.service.ts` não são alcançáveis pelas rotas atuais. O `fieldService` legado, porém, **continua sendo usado indiretamente** como fazenda/área padrão pelo clima e pelos alertas. Essa duplicidade entre “fazenda/talhão local” e “localização Firestore” é dívida estrutural relevante.

### 2.5 Páginas públicas de SEO/SSG/SSR (fora da SPA)

A camada `ManejoCerto/seo/` é uma superfície pública adicional, com HTML próprio e CSS/JS de SEO. O registro único é `ManejoCerto/seo/data/seoRoutesRegistry.ts`. O sitemap versionado `ManejoCerto/public/sitemap.xml` contém **137 URLs**: 13 entradas-base, 46 páginas de cultura e 78 páginas de clima municipais.

| Grupo / rota | Quantidade | Fonte / arquivo de referência | Conteúdo e observações |
| :--- | ---: | :--- | :--- |
| `/`, `/pulverizacao`, `/cotacoes-agricolas`, `/radar-meteorologico`, `/docs` | 5 | `scripts/prerender.mjs`, `src/entry-prerender.tsx`, telas React | Pré-render das rotas públicas principais. |
| `/metodologia` | 1 | `seo/buildEntry.ts`; `seo/renderers/methodologyPage.ts` | Metodologia e fontes. |
| `/calculadora/delta-t` | 1 | `seo/renderers/deltaTCalculatorPage.ts`, `public/seo-delta-t.js` | Calculadora psicrométrica estática/interativa (Stull 2011), FAQ, tabela de faixas. |
| `/culturas` | 1 | `seo/renderers/cropsHubPage.ts`, `seo/data/cropsCatalog.ts` | Hub das culturas, seis grupos. |
| `/culturas/{slug}` | 46 | `seo/renderers/cropDetailPage.ts`; catálogo derivado do JSON agronômico | Uma página por entrada do catálogo (45 culturas + pecuária), com parâmetros, orientações e links relacionados. |
| `/clima` e `/clima/es` | 2 | `seo/ssrRouter.ts`; `climateHubPage.ts`, `climateEsHubPage.ts` | Hubs nacional e do Espírito Santo. |
| `/clima/es/{municipio}` | 78 | `seo/ssrRouter.ts`; `esMunicipalities.ts`; `municipalityClimatePage.ts`; fetcher Open-Meteo | Todos os 78 municípios do ES, ondas 1 e 2 liberadas (`ACTIVE_CLIMATE_MAX_WAVE = 2`); climatologia própria, dados atuais e fallback degradado. |
| `/alertas/es` | 1 | `seo/ssrRouter.ts`; `alertsEsPage.ts`; `officialAlertsFetcher.ts` | Página SSR de alertas oficiais no ES. |
| `/cotacoes/cafe-conilon` | 1 | `seo/ssrRouter.ts`; `coffeeQuotePage.ts`; `marketQuotesFetcher.ts` | Conteúdo de café Conilon; o fetcher busca câmbio, não uma cotação oficial do café. |
| `/cotacoes/ceasa-es` | 1 | `seo/ssrRouter.ts`; `ceasaEsPage.ts` | Página de referência CEASA-ES; não há integração de preços CEASA localizada. |
| `/cotacoes` | — | `seo/ssrRouter.ts:56-58` | Alias 301 para `/cotacoes-agricolas`. |
| `/404` | — | `seo/shared/htmlShell.ts` | Página de erro, fora do sitemap. |

SSR usa `api/seo.ts` (somente GET/HEAD), timeout padrão de 2,3 s, cache CDN e respostas degradadas com HTTP 200 marcadas `degraded`. Não é uma API de dados do aplicativo. Os arquivos de `dist/` são artefatos e não ampliam o inventário de funcionalidades.

**As 46 entradas da base agronômica** (`ManejoCerto/src/core/agronomy/culturas_parametros_climaticos.json`):

| # | id | Nome | # | id | Nome |
| ---: | :--- | :--- | ---: | :--- | :--- |
| 1 | `cafe_conilon` | Café Conilon | 24 | `morango` | Morango |
| 2 | `cafe_arabica` | Café Arábica | 25 | `goiaba` | Goiaba |
| 3 | `pimenta_do_reino` | Pimenta-do-Reino | 26 | `uva` | Uva |
| 4 | `pimentao_e_pimentas` | Pimentão e Pimentas | 27 | `laranja` | Laranja |
| 5 | `mamao` | Mamão (Formosa e Solo/Papaia) | 28 | `limao_taiti_e_siciliano` | Limão (Taiti e Siciliano) |
| 6 | `chuchu` | Chuchu | 29 | `tangerina_murcot` | Tangerina / Murcot |
| 7 | `inhame` | Inhame | 30 | `acerola` | Acerola |
| 8 | `repolho` | Repolho | 31 | `graviola` | Graviola |
| 9 | `tomate` | Tomate | 32 | `caju` | Caju |
| 10 | `pepino` | Pepino | 33 | `jabuticaba` | Jabuticaba |
| 11 | `gengibre` | Gengibre | 34 | `carambola` | Carambola |
| 12 | `pecuaria` | Pecuária | 35 | `pitaya` | Pitaya |
| 13 | `banana_prata` | Banana Prata | 36 | `cana_de_acucar` | Cana-de-açúcar |
| 14 | `banana_cavendish` | Banana Cavendish (Nanica) | 37 | `milho_em_grao` | Milho em grão |
| 15 | `banana_terra` | Banana Terra | 38 | `feijao` | Feijão |
| 16 | `banana_ouro` | Banana Ouro | 39 | `mandioca` | Mandioca |
| 17 | `banana_maca` | Banana Maçã | 40 | `amendoim` | Amendoim |
| 18 | `coco_da_baia` | Coco-da-Baía | 41 | `soja` | Soja |
| 19 | `maracuja_azedo_e_doce` | Maracujá (Azedo e Doce) | 42 | `trigo` | Trigo |
| 20 | `abacaxi` | Abacaxi | 43 | `azeitona_olivicultura` | Azeitona / Olivicultura |
| 21 | `cacau` | Cacau | 44 | `eucalipto` | Eucalipto (Celulose e Madeira) |
| 22 | `manga` | Manga | 45 | `seringueira` | Seringueira (Látex Natural) |
| 23 | `abacate` | Abacate | 46 | `palmito_pupunha` | Palmito Pupunha |

Observação: “Pecuária” é um perfil válido na base, mas é excluído das recomendações de manejo vegetal por `resolveCropProfiles` e `isLivestockActivity`.

### 2.6 Documentação e contratos auxiliares

- `ManejoCerto/README.md`, `CHANGELOG.md` e `docs/*.md` descrevem a arquitetura e regras, mas estão defasados em pontos como versão (2.0.x), número de stores do IndexedDB (documentos dizem v1/6; código usa v3/9), TTL do Open-Meteo (documento cita 10 min; código usa 30/60 min), armazenamento e estado de notificações. Servem como contexto, não como prova.
- `ManejoCerto/public/openapi.json` é **“ManejoCerto API — Especificação Planejada”**, versão `2.0.0-spec`: cinco endpoints (`/weather/triangulation`, `/agronomy/advisory`, `/radar/grid`, `/market/overview`, `/locations/rain-feedback`). Não há implementação localizada desses endpoints; não contar com REST v1 no app sem criá-lo.
- `ManejoCerto/public/farm-field.webp` e `.jpg` são a fotografia do hero; `og-cover.jpg` é capa social; `manejo-certo-logo.svg` é o logotipo; `icon.svg` é o ícone gráfico da nuvem com “M”. PDFs são material de documentação e não fontes normativas.

---

## 3. Identidade visual e sistema de design

### 3.1 Paleta e temas

Fonte de tokens: `ManejoCerto/src/dashboard.css:1-156` (painel), `src/styles.css:1-41` (landing) e `src/core/theme/ThemeContext.tsx:47-78` (metatema).

| Papel semântico | Escuro (padrão do painel no CSS) | Claro |
| :--- | :--- | :--- |
| Fundo da página | `#121212` | `#F4F6F5` |
| Sidebar / superfície forte | `#0A0B0A` / `#0D0F0E` | `#FFFFFF` / `#F8FAFC` |
| Cartão | `#181A19` | `#FFFFFF` |
| Cartão sutil / hover | `#202321` / `#222624` | `#F8FAFC` |
| Borda | `#2A2E2C` | `#E2E8F0` |
| Texto primário | `#F3F4F6` | `#111827` |
| Texto secundário | `#A1A1AA` | `#4B5563` |
| Texto discreto | `#71717A` | `#6B7280` |
| Verde principal / hover | `#22C55E` / `#16A34A` | `#15803D` / `#166534` |
| Fundo verde suave | `rgba(34,197,94,.15)` | `#DCFCE7` |
| Texto verde suave | `#4ADE80` | `#166534` |
| Texto sobre botão primário | `#06180C` | `#FFFFFF` |
| Aviso (fundo/borda/texto) | `rgba(245,158,11,.12)` / `#D97706` / `#FBBF24` | `#FEF3C7` / `#F59E0B` / `#92400E` |
| Entrada, modal, toast | `#121413` / `#181A19` / `#181A19` | `#FFFFFF` / `#FFFFFF` / `#FFFFFF` |

Outras cores aparecem em gráficos e dados: paletas de alerta/radar azul, ciano, verde, amarelo, laranja, vermelho e roxo (`weatherOverlay.ts:43-90`); marcações de estações no mapa (você `#16a34a`, INMET próxima `#f97316`, INMET `#f59e0b`, IFES `#0284c7`). A landing usa ainda famílias de verdes legadas (`#15803D`, `#166534`, `#DCFCE7`, fundos claros próximos de `#F4F6F5`) e, no escuro, carvão + esmeralda.

O `theme-color` do navegador varia com a fase solar: escuro `#0d1629` (dia), `#15213e` (amanhecer), `#1b172c` (entardecer); claro `#6db3f2`, `#88b5e4`, `#6e7aa8`. Isso é cor de chrome, não cor de cartão.

### 3.2 Regra de tema e ciclo solar

`ThemeContext.tsx` e `solarCycle.ts` implementam mais do que `ThemeMode.system`:

- Preferência persistida: `system`, `light` ou `dark` (chave `theme_preference`).
- `dark`, ou `system` com aparelho escuro, permanece escuro 24 h.
- `light`, ou `system` com aparelho claro, é claro durante o dia e **vira escuro automaticamente após o pôr do sol e antes do nascer do sol** (`isSolarNightMode`). O rótulo na UI explica esse comportamento.
- A janela solar padrão é 05:30–18:15 até chegar `sunriseTime`/`sunsetTime` do snapshot meteorológico; é persistida em `solar_window` e atualizada por `updateSolarWindow`.
- Fases atmosféricas (`dawn`, `day`, `dusk`, `night`): amanhecer de 35 min antes a 55 min depois do nascer; entardecer de 50 min antes a 35 min depois do pôr do sol; noite no restante. O tema efetivo noturno muda exatamente no nascer/pôr, não nas bordas dessas fases.
- Há sobreposição por query `?clima=...` para pré-visualizar condições/fases em desenvolvimento; é ferramenta web, não requisito de produto nativo.
- Troca de tema usa transição global de ~1,15 s; deve respeitar movimento reduzido.

Na arquitetura Flutter, isso exige um `ThemeExtension` próprio, um relógio solar testável e observação do ciclo de vida (retomar o app recalcula a fase); não basta usar `ThemeMode` padrão do Material.

### 3.3 Tipografia, espaçamento e formas

| Elemento | Fonte / medida observada | Direção para Flutter |
| :--- | :--- | :--- |
| Corpo e controles | DM Sans 400/600/700; base 400 | Empacotar DM Sans localmente (sem dependência de rede). |
| Títulos e números de destaque | Manrope; o CSS referencia pesos 700/800, mas `src/fonts.css` empacota apenas **400, 600 e 700** (o peso 800 é sintetizado pelo navegador); títulos de página `clamp(26px,2.8vw,34px)`, herói meteorológico `clamp(68px,8vw,96px)` | Empacotar Manrope com peso 800 real (ou fonte variável oficial) — ou padronizar no peso 700. Criar escala tipográfica responsiva e honrar `textScaler`. |
| Rótulos técnicos | 9,5–13 px em muitos cartões, caixa alta, peso 700–800, tracking até ~0,1em | **Não copiar tamanhos tão pequenos.** Mínimo prático de 12–13 sp para rótulos e 14–16 sp para corpo, com contraste e toque adequados. |
| Cartões | Raio 24 px; internos 12–22 px; aparência “glass” com borda de 1 px | `BorderRadius.circular(24)` como token, `ClipRRect`; fundo sólido na maior parte, blur seletivo. |
| Pílulas, chips, botões | Raio 999 px; altura recorrente 38–48 px; ícones 15–19 px | Formas pill; alvo mínimo de 48×48 dp mesmo quando o visual for 38–40 dp. |
| Grid e espaçamento | Base de 4/8 px; gaps de 18 px no grid de 4 colunas (14 px em tablet; 12 px em celular); padding de cartão 18×20 px e 14–16 px no celular | Tokens `4, 8, 12, 16, 20, 24, 32, 48`; LayoutBuilder em vez de larguras fixas. |
| Contêiner do painel | `max-width: 1380px`; sidebar 248 px; conteúdo desktop com topo 72 px e margens laterais fluidas; 20 px de topo em telas menores | Limitar largura de leitura em tablet/desktop; usar SafeArea/insets, não margens fixas de viewport. |
| Foco e toque | Outline de foco 3 px; `prefers-reduced-motion`; bloqueio de gesto de mapa em telas de toque | Equivalente nativo: foco de teclado, semântica, feedback de toque, motor de gestos do mapa. |

### 3.4 Expressão visual, efeitos e animações

- **Marca:** wordmark `manejo-certo-logo.svg`, com letras geométricas e ligadura “o-C” semelhante a um infinito, cor `#1d5512`, aplicado em verde ou invertido para branco no escuro. O ícone `icon.svg` é uma nuvem branca com “M” verde em quadrado carvão com brilho verde; o manifesto usa o nome **“Clima”**, divergente do wordmark e do produto. Confirmar marca antes da publicação nativa.
- **Atmosfera “glassmorphism agrícola”:** cartões claros/escuros com borda fina e sombra suave; barras fixas, modais, sidebar, navbar inferior e gavetas usam `backdrop-filter: blur` (57 ocorrências no CSS). No escuro, o fundo do app tem gradiente radial verde muito discreto; luz e sombras criam profundidade.
- **Fundo meteorológico dinâmico:** `WeatherAtmosphereBackdrop.tsx` + `WebGLSkyCanvas.tsx` + CSS desenham céu por condição (`clear`, `partly_cloudy`, `cloudy`, `fog`, `rain`, `thunderstorm`), fase solar, sol/lua, estrelas, nuvens deslocando, chuva inclinada pelo vento e relâmpagos. É procedural, não imagem/vídeo. Em redes normais usa WebGL; em economia/reduced-motion usa camadas leves/estáticas.
- **Qualidade adaptativa:** Tier 3 alto (5 oitavas, escala 0,50, nuvens 30 fps, chuva 60 fps); Tier 2 equilibrado (3 oitavas, 0,35, 24/45 fps); Tier 1 eco (sem WebGL, canvas simples); Tier 0 mínimo (gradiente estático/reduced motion). O chunk WebGL é lazy e não é baixado em economia rural.
- **Animações CSS encontradas:** `mapPinPulse`, `mcIndeterminateSlide`, `mcLoadingFadeIn`, `mcPulseDot`, `mcSpinRing`, `mobileDrawerRise`, `pwaHintCountdown`, `radarTileWhisperPulseDark/Light`, `todayGridReveal`, `weatherCloudDriftSlow/Reverse`, `weatherHorizonBreathe`, `weatherStarTwinkle`, `weatherSunPulse/Rotate`; há ainda transições de 150–600 ms em hovers, acordeões, bússola, tema e carregamentos. No nativo, usar `AnimationController`/implicit animations, shaders e respeitar `MediaQuery.disableAnimations`.
- **Gráficos e indicadores:** SVG artesanal para curva horária de temperatura com preenchimento em gradiente, sparklines, gráfico de área selecionável de 7 dias, rosca de umidade, barra de UV, mostrador de pressão, bússola de 36 marcações, mini esferas da lua e timelines de irrigação/pulverização. Não há ECharts/Chart.js.
- **Mapas:** cartografia raster de ruas, satélite e relevo; overlay próprio georreferenciado em Web Mercator; gradientes de chuva/acúmulo/satélite/vento/temperatura; isóbaras e partículas vetoriais de vento. A identidade é “instrumento de campo”: cartões bento, dados grandes, pílulas de estado, pouco ruído.

### 3.5 Ícones e recursos

- Conjunto autoral de **46 ícones lineares** em `src/core/ui/Icon.tsx`: `alertTriangle, arrow, bell, building, calendar, chart, check, chevron, clock, cloud, cloudLightning, cloudMoon, cloudRain, cloudSun, compass, crown, download, drop, eye, gauge, info, leaf, location, logout, map, moon, more, navigation, plus, radar, refresh, ruler, settings, share, shield, sliders, snow, sprout, sun, sunset, thermometer, today, user, users, wifi, wind`.
- `IconBadge` envolve ícones em fundo suave. Os ícones de clima também recebem classes específicas de cor conforme condição e tema.
- Ativos visuais em `public/`: logotipo SVG; ícone SVG; `pwa-192x192.png`, `pwa-512x512.png`, `pwa-maskable-512x512.png`, `apple-touch-icon.png`; `farm-field.webp` (versão preferida, ~73 KB) e `.jpg` (fallback, ~279 KB); favicons; `og-cover.jpg`; imagem/banner de documentação. Para o app nativo, usar o SVG da marca e gerar os tamanhos de ícone/launch a partir de fonte vetorial, sem redesenhar a marca.

---

## 4. Funcionalidades, dados, integrações e offline

### 4.1 Modos de acesso e regras de liberação

`AuthContext.tsx:119-125` define:

- `isAuthenticated = Boolean(record?.user)`.
- `hasRegisteredLocation = Boolean(record?.location && record?.onboardingCompleted)`.
- `isUnlocked = isAuthenticated && hasRegisteredLocation`.

| Estado | Experiência |
| :--- | :--- |
| Público | Landing, calculadora, cotações, página de radar, documentação e páginas SEO. |
| Visitante no painel | Pode abrir Hoje, Alerts, Market resumido, Mais/Conta/Preferências e Fontes sem conta. Em Hoje, vê clima corrente, previsão horária/diária e métricas básicas com dados do “guest”/fazenda demo, mas irrigação, pulverização e radar ficam bloqueados. Em Mercado, vê apenas cartões principais de moedas e valores nacionais; gráficos, exterior e CEASA ficam bloqueados. Em Localizações, vê cartão de login. Alertas são acessíveis, embora derivem de dados locais/estimados. |
| Autenticado sem localização | Pode acessar o painel, mas `isUnlocked` continua falso; login redireciona para `/configurar-localizacao`. |
| Autenticado com localização | Painel completo, sujeito às preferências de visibilidade do Mercado. |

A proteção é majoritariamente de apresentação/UX. No Firestore, a autorização real vem de `firestore.rules`. No app nativo, os mesmos estados devem existir no roteador e na UI, mas nenhuma regra crítica pode depender apenas de um booleano local.

### 4.2 Autenticação, perfil, localizações e preferências

**Autenticação — real (Firebase Auth)**

- E-mail/senha: entrar, criar conta (nome, e-mail, senha, confirmação), recuperar senha, reautenticação para trocar senha e confirmação por e-mail antes de trocar o login. Senha mínima de 6 caracteres e máxima de 128 em `validatePasswordStrength`.
- Google: `signInWithPopup` na web; provedor identificado como `google.com`. Contas Google não mostram troca de senha/e-mail.
- Perfil: nome de exibição, função na propriedade (lista fixa de cinco opções), telefone/WhatsApp; iniciais calculadas. Também grava `displayName` no Firebase Auth.
- Foto: `avatarImage.ts` aceita JPEG/PNG/WebP, até 5 MB, até 8192×8192 px, valida magic bytes, recorta no centro em quadrado 160×160, exporta JPEG qualidade 0,82 e guarda como data URL (limites de 60.000 caracteres no utilitário e 65.000 na regra/serviço) em `customPhotoUrl`/`photoUrl` no documento do usuário; `photoRemoved` controla remoção. **Não usa Firebase Storage.**
- O `AuthProvider` pré-carrega sessão/registro do cache e depois confirma com `onAuthStateChanged`; o boot aguarda 520 ms artificiais em páginas privadas.
- Mensagens de erro Firebase são traduzidas para pt-BR. `loginWithGoogle` (`src/modules/auth/services/auth.service.ts:375`) usa `signInWithPopup`, inadequado para app nativo (usar SDK nativo).

**Localizações — real na nuvem, com modelo paralelo**

- `UserLocationProfileModel`: CEP, nome da propriedade, cidade, UF, código IBGE, bairro, referência, cultura principal (`cropName`), lista `crops[]`, área em ha, latitude, longitude, `registeredAt`.
- Lista em `users/{uid}/locations/{id}`; cache local `user_locations_<uid>`; também há escrita do documento principal em `locations/{uid}` e de uma fazenda resumida em `farms/{uid}_farm`. `id = loc_<timestamp>` para novos cadastros; ao editar mantém o id; ao ativar, marca `isActive` e replica o registro principal em `users/{uid}.location`.
- Criação/edição/ativação/exclusão em `auth.service.ts` e `auth.repository.ts`; validação de coordenadas, limite de área 0,1–500.000 ha, sanitização e resolução IBGE. A exclusão remove localmente, tenta remover no Firestore e, se necessário, promove outra localização ativa; se nenhuma resta, limpa `location` e `onboardingCompleted`.
- **Fluxo de localização:** `LocationSetupPage.tsx` oferece 8 municípios rápidos do ES/MT, base postal local, busca remota, CEP, geolocalização do navegador com fallback por IP, geocodificação reversa, PIN arrastável/clique e entradas manuais de latitude/longitude. A lista de culturas da tela tem 17 principais + 29 outras + campo livre; não é idêntica, em nomenclatura, às 46 chaves do motor. Nome livre desconhecido tende a cair em Café Conilon no motor.
- O mapa de localização (`InteractiveLocationMap.tsx`) usa CARTO Voyager, ArcGIS World Imagery e CARTO Voyager sem rótulos; zoom 4–18, três estilos, marcador com cartão/pulso, HUD de coordenadas e “estação vinculada” por proximidade euclidiana aproximada de uma lista estática de 11 estações.
- O `fieldService` contém outro modelo local: `fields_list_v2_<uid>`, `farms_list_v2_<uid>`, `selected_field_id_<uid>`, com dados demonstrativos iniciais (Fazenda Santa Teresa, áreas, culturas e status). Hoje usa esse modelo para nome/cidade/coordenadas padrão e seleção de área; a localização da conta é sobreposta quando existe. O app nativo deve unificar em `Location` e `ProductionArea` apenas se isso for decisão de produto; no mínimo, não manter duas fontes concorrentes para o mesmo conceito.

**Perfil/preferências locais e Firestore**

- `account_profile`, `account_preferences`, `account_team`, `account_plans` são chaves **globais, não isoladas por uid**. `savePreferences`/`saveProfile` enviam cópias para `account_data/{uid}_profile` e `account_data/{uid}_preferences`, mas **não foi encontrada leitura desses documentos para hidratar outro dispositivo**. Ao trocar de conta no mesmo aparelho, as preferências locais anteriores podem permanecer. O perfil é parcialmente sobrescrito por dados da autenticação, mas as preferências não.
- Preferências modeladas: notificações da lavoura, unidades métricas, sincronização offline, economia rural, abrangência de alertas, linguagem simples, confirmação de ações importantes, cartões compactos do Mercado, idioma e visibilidade do Mercado.
- **O que realmente produz efeito hoje:** `notificationsEnabled` controla a tentativa de `new Notification`; `ruralDataSaver` alimenta o modo de economia rural; `alertGeoScope` filtra alertas; `confirmImportantActions` só foi localizado no fluxo de saída da conta; `compactMarketCards` e `marketVisibility` controlam o Mercado.
- **Interruptores persistidos, mas sem efeito funcional localizado:** `metricUnits`, `offlineSyncEnabled` e `simpleLanguageAlerts`. O app nativo não deve exibi-los como promessas ativas sem implementar o comportamento ou renegociar o escopo. O mesmo vale para “notificações em tempo real” na web.

### 4.3 Clima, agronomia, histórico e triangulação

**Aquisição meteorológica (`weatherProviders.api.ts`)**

- Open-Meteo `/v1/forecast`: chamada real para coordenada com `current`, `hourly` e `daily` (7 dias), timezone `America/Sao_Paulo`; tempo limite de 8 s; cache em memória de 30 min (60 min em economia rural); deduplicação de requisições; cooldown de 65 s após HTTP 429. Inclui temperatura, umidade, chuva, código WMO, vento/rajadas/direção, pressão, UV, nascer/pôr do sol, evapotranspiração FAO, visibilidade e CAPE.
- Snapshot integrado `IntegratedMultiSourceSnapshot`: corrente, 24/25 horas, 7 dias, métricas de fontes, triangulação, alertas e metadados. É persistido em IndexedDB `telemetry_snapshots`; o último snapshot também pode ficar em localStorage legado. TTL efetivo de previsão: 30 min normal / 60 min economia.
- “Alertas oficiais INMET/Defesa Civil” são obtidos de `https://radarmeteorologico.com.br/api/v1/alertas?uf=XX`, não de chamada direta ao INMET localizada no código. A resposta é mapeada, filtrada por UF, valida por vigência em BRT e cacheada 15 min (30 min economia) em memória e `official_alerts_cache_v1_<UF>`. A procedência e o contrato desse agregador precisam ser validados.
- A constante `OFFICIAL_DATA_SOURCES` e a UI anunciam várias fontes; é necessário separar **“fonte citada/referência”**, **“dado observado remoto”** e **“estimativa calculada”**.

**O que é real, híbrido ou demonstrativo no clima**

| Fonte exibida | Implementação localizada | Classificação e impacto |
| :--- | :--- | :--- |
| Open-Meteo | Requisição real de previsão; modelo numérico, não estação local | **Real** para previsão. Não chamar de observação in loco. |
| INMET | `INMET_ES_STATIONS_DB` com 12 estações e valores fixos; `resolveNearbyInmetStations` substitui temperatura/umidade/vento pelas leituras Open-Meteo e recalcula orvalho; não há chamada à API INMET | **Híbrido**. Código/nome/localização podem ser referência, mas valores exibidos como “Estação real no ES” não são telemetria oficial ao vivo. Radiação e chuva 24h permanecem estáticas ou derivadas. |
| ANA HidroWeb | `ANA_HYDRO_STATIONS_DB` com 4 estações fixas; `resolveAnaHydroStation` escolhe por nome de cidade e só substitui chuva 24h por `todayRainMm` | **Demonstrativo/híbrido**. Cota, vazão, status hidrológico e chuva 72h não são leituras vivas da ANA. Gera alertas de cheia a partir disso. |
| NOAA GOES-19 / GLM | `buildGoes19Telemetry` deriva topo de nuvem, raios e convecção de chuva/CAPE/lightning; não há chamada ao bucket AWS | **Estimativa local**. Exibir como “GOES-19” e “raios/15 min” é enganoso. Imagens de satélite RainViewer são outra coisa. |
| DECEA REDEMET / INPE ForTraCC | `buildRedemetForTraccTelemetry` (`weatherProviders.api.ts:928`) calcula dBZ, célula, velocidade, estágio e ETA a partir de chuva/vento; não há chamada REDEMET/ForTraCC | **Estimativa local**. Não é radar nem trajetória observada. |
| IFES / WeatherLink v2 | Chamada real somente no proxy de desenvolvimento Vite quando `VITE_ENABLE_WEATHERLINK_PROXY=true` e host local, mediante credenciais de ambiente. Em produção ou falha, retorna valores ajustados do Open-Meteo/INMET com `sourceMode: "triangulated_fallback"` | **Condicional**. Produção não tem proxy configurado no repositório; o fallback é sintético. |
| Embrapa Agritempo / ClimAPI | `buildEmbrapaAgritempoTelemetry` calcula ET₀ híbrida, VPD, balanço, umidade de solo por fórmula; sem chamada à API Embrapa | **Estimativa local**, não telemetria oficial. |
| OpenWeatherMap One Call | Metadados e campos legados; não foi localizada chamada à API One Call | **Não integrado**. Textos de consentimento que citam OpenWeather estão desatualizados. |
| MET Norway 2.0 | Citado em UI/documentação; não foi localizada chamada ativa no agregador | **Planejado/não integrado**. |

**Fórmulas de “triangulação” e confiança:** `computeTriangulation` usa pesos `1/(distância+3)^1.25` para IFES, `1/(distância+4)^1.25` para INMET, constantes 0,085 para Open-Meteo, 0,045 para ANA e 0,04 para radar; ANA/radar entram como se fossem temperatura/umidade/vento do modelo. A temperatura final é arredondada e substitui a temperatura corrente do snapshot. Confiança é `clamp(97 − spread×2,5, 78, 98)`. Sem telemetria real da maioria das fontes, esse número não deve ser comunicado como probabilidade calibrada. No app nativo, ou se consomem fontes oficiais reais e se recalibra com validação, ou se renomeia para “estimativa integrada” e não se usa para alertas oficiais.

**Motor agronômico — real como software, base estática licenciada a confirmar**

- `cropKnowledgeBase.ts` importa `culturas_parametros_climaticos.json` (46 perfis; metadados: compilação 18/11/2026, foco Brasil/ES; fontes citadas Embrapa, Incaper, MAPA/ZARC, IAC, Epagri/Ciram, ANA). Normaliza texto, extrai faixas numéricas, kc, janelas de irrigação/pulverização, sensibilidade, doenças e fontes. É necessário confirmar licença de uso dos dados e das fontes citadas antes de redistribuir no app.
- `resolveCropProfile`: aceita id, nome normalizado, aliases e alguns nomes parciais (ex.: “Café Catuaí” → Arábica); **fallback silencioso para Café Conilon** quando não reconhece, inclusive para culturas livres. Isso é perigoso para recomendação: o nativo deve mostrar “cultura não suportada / escolher perfil” em vez de aplicar recomendações de café a outra cultura. Pecuária é excluída das recomendações vegetais.
- **Pulverização (0–100):** vento até 30 pts, temperatura até 25, umidade/Delta-T até 25, janela sem chuva até 20, ajuste de horário `0/-4/-14`; se chuva atual/prevista, vento crítico, calor extremo ou ar muito seco zerarem/limiar crítico, a nota é limitada a 45. `≥76` bom, `56–75` cuidado, `<56` evitar. A semana avalia 7 dias e horas de 06h–19h, escolhe o melhor horário/faixa de 3 h (fim máximo 20h); uma janela é considerada viável a partir de 58. O texto exibe “melhor janela”, mas é uma pontuação heurística, não garantia de segurança.
- **Irrigação:** demanda diária = `et0Mm × kcPeak`; segura rega se chuva local confirmada ≥10 mm nas últimas 18 h, ou chuva prevista ≥12 mm, ou umidade de solo estimada ≥72% (≥64% para culturas sensíveis a encharcamento). Também aplica horários de manejo da cultura, escolhendo manhã ou fim de tarde e indicando próxima janela. A conclusão de “não irrigar” depende de `embrapa.soilMoisturePct`, que é estimativa local.
- **Sanidade e extremos:** compara temperatura atual/máx/mín com faixas ideais/críticas, rajadas com `criticalWindKmh`, chuva/umidade do solo com encharcamento e condições de umidade/calor/frio/seca com doenças descritas. É orientação heurística de apoio, não diagnóstico fitossanitário nem recomendação de defensivo; a UI deve manter aviso de responsabilidade técnica.
- **Divergência crítica de Delta-T:** a landing/calculadora e a página SEO usam a equação psicrométrica de Stull (2011) com `T − T_úmido`, mínimo 0,5 °C; o motor de pulverização (`evaluateSpraySlot`) usa a aproximação `(100 − UR)/5`. São números diferentes para o mesmo rótulo. A migração precisa escolher uma única implementação validada (preferencialmente psicrometria com propriedades documentadas e testes-ouro), versionar a fórmula e registrar a mudança.
- **Fallback que não pode atravessar para o nativo:** `ensureHourlyMatrix` sintetiza horas por curva térmica quando não há matriz; `syncAllProvidersForFarm` devolve snapshot inteiro sintético quando não há rede/cache; há numerosos defaults numéricos espalhados (ex.: 27 °C, 66%, 5 mm). O blueprint determina remover esse comportamento de dados: cache real expirado continua identificado como último dado real; sem cache, estado indisponível.
- **Ciclo de atualização web:** Hoje tenta sincronizar ao abrir, quando a aba volta a ficar visível e na virada de cada hora; dashboard sincroniza fontes ao ficar visível/online e a cada 15 min. Há atraso deliberado de renderização (até ~2,4 s para dados frios; 320 ms offline) para evitar layout instável; o nativo deve priorizar cache e usar indicadores de atualização não bloqueantes.
- **Alertas de tela:** `TodayPage` mostra banner com alerta oficial filtrado por UF/geografia quando disponível; se não houver, mostra estado calmo ou alerta local. Abre `AlertOrientationModal`. CTA de chuva e FAB chamam o mesmo modal.

### 4.4 Alertas e notificações

- Fonte principal: alertas do agregador externo, filtrados por UF, vigência e proximidade. O IBGE fornece municípios/microrregião/mesorregião por UF, cacheado 90 dias em IndexedDB; base postal local fornece código IBGE offline. Escopos: `municipality`, `microregion` (padrão), `mesoregion`, `state`; se não há geocódigo, o alerta é preservado como fallback estadual. A ordenação é por proximidade → vigente antes de futuro → severidade → início.
- Alertas derivados são construídos em `alert.service.ts`: lightning (WMO/CAPE/estimativa GLM), storm (chuva prevista/atual), flood (chuva + status ANA estático). Eles são rotulados como “INMET informa” ou “Defesa Civil informa” apesar de não serem emitidos por esses órgãos. Isso precisa ser corrigido no nativo: “Estimativa do ManejoCerto” não pode carregar brasão, cabeçalho ou URL de órgão oficial.
- Existem categorias/preferências para janelas de pulverização/irrigação e sanidade, mas a geração localizada usa apenas `severeWeatherAndWind`; as outras opções não têm efeito.
- Estado por uid em `alerts_state_v1_<uid>`: lidos, resolvidos, apagados (tombstones por 3 dias), histórico por categoria/escopo, notificados e preferências de canal. Esse estado **não é sincronizado com Firestore**.
- “Ativar avisos” pede permissão da Notification API. `new Notification` é disparado para até dois itens urgentes quando o serviço é notificado com o app aberto. O Service Worker **não tem handler `push` nem `notificationclick`**; não há VAPID/FCM, agendamento, retry ou entrega em segundo plano. Com aba/app fechado não há notificação confiável.
- Busca de alertas de tela é acessível sem login; visitante vê dados derivados do contexto guest.

### 4.5 Mercado agrícola

Fonte: `market.service.ts`, `market.repository.ts`, `useMarket.controller.ts`, `MarketPage.tsx`.

| Bloco | Fonte / estado real | Classificação |
| :--- | :--- | :--- |
| Dólar Americano e Euro | AwesomeAPI `json/last/USD-BRL,EUR-BRL` + histórico diário de 7 dias, bid/high/low/pctChange; cache `market_live_overview_v2`; TTL 20 min normal / 60 min economia | **Real** quando a chamada retorna; se falhar, o serviço tenta preservar o campo anterior do cache. |
| Soja e Milho em grão, saca | `https://agrodocai.com.br/api/v1/cotacao` para `soja`, `milho` (e boi gordo não exibido); ao vivo quando presentes; senão fallback estático | **Condicional**. Contrato, licença e cobertura da API AgroDoc devem ser confirmados; UI declara “CEPEA / AgroDoc” para dados ao vivo. |
| Café Arábica, Café Conilon | Sem chamada de rede; constantes `1625`/`942` etc.; variações “+1,2%”/“+0,9% na semana” fixas | **Demonstrativo**. Não exibir como cotação atual. |
| Exportação: soja, milho, gengibre por tonelada | Valores fixos em USD; apenas conversão para BRL usa o dólar corrente | **Demonstrativo** para o preço em dólar; conversão é cálculo real. |
| Séries semanais e sparklines | AwesomeAPI real para USD/EUR quando há ≥2 pontos; demais séries são arrays fixos; para soja/milho só o último ponto vem da API, os seis anteriores são fixos | **Híbrido/demonstrativo**. Não rotular todo o gráfico como “evolução real”. |
| CEASA-ES | Quatro cartões estáticos, preço `R$ --,--`, “Em breve / Aguardando API oficial”; unidades e praças descritas | **Planejado**. Não há integração CEASA ativa. |
| Data/hora de atualização | `lastSyncedLabel` usa horário de `syncedAtIso` quando há USD; se cai no fallback diz “Modo offline com valores de referência” | Necessário separar por bloco/fonte a data de cada dado; o selo global de câmbio não deve validar café/CEASA. |

O Mercado tem abas “Tudo/Nacionais/Exterior/CEASA-ES”, seleção de cotação para gráfico de área, mini sparklines, cartões compactos e filtros por bloco/item. Visitantes não desbloqueados recebem somente “Mercado · Resumo” com moedas e valores nacionais visíveis conforme filtros; o resto exige `isUnlocked`. A página pública `/cotacoes-agricolas` reutiliza os mesmos dados e herda esses problemas de origem.

### 4.6 Persistência local e caches

**`localStorage`** — wrapper `storageClient` prefixa `manejo_certo:` e serializa JSON; falhas de cota são silenciosas. Chaves lógicas localizadas:

| Domínio | Chaves |
| :--- | :--- |
| Tema | `theme_preference`, `last_resolved_theme`, `solar_window` |
| Autenticação | `auth_active_user_v1`, `auth_user_record_<uid>`, `user_locations_<uid>`, `permissions_consent_v1` |
| Conta | `account_profile`, `account_preferences`, `account_team`, `account_plans` (as duas últimas só em telas dormentes) |
| Campos/fazendas legados | `fields_list_v2_<uid>`, `farms_list_v2_<uid>`, `selected_field_id_<uid>` (`guest` para visitante) |
| Alertas | `alerts_state_v1_<uid>` |
| Clima/chuva | `weather_last_updated`, `weather_selected_period`, `weather_rain_submissions` (globais, não por uid), `public_rain_feedback` (landing), `official_alerts_cache_v1_<UF>`, `rainviewer_timeline_cache_v1` |
| Mercado | `market_live_overview_v2` |
| Rede | `rural_data_saver_manual_v1` |
| Segurança/infra | `csrf_token_v1` e `rate_limits_v1` em `sessionStorage`; `security_audit_log_v1`; `db_api_credentials`; `firestore_pending_watch_refs_v1` |
| Legado IndexedDB | `db_telemetry_snapshot_<store>_<id>` com prefixo direto `manejo_certo_` (não é o prefixo do wrapper) |

**IndexedDB `ManejoCertoDB`, versão 3**, stores com chave `id`: `telemetry_snapshots`, `inmet_stations`, `ana_hydro_stations`, `severe_alerts`, `satellite_goes19`, `radar_fortracc`, `spatial_weather_grids`, `postal_geocoding_cache`, `ibge_uf_territories`. Implementação: `manejoDatabase.ts`. Mantém espelho em memória para hidratação síncrona; stores pesadas ficam só no IndexedDB; demais tentam também localStorage por compatibilidade. Para snapshots, mantém só um espelho legado no localStorage para caber na cota. TTLs: grade espacial 15/30 min, geocodificação/CEP 30 dias, território IBGE 90 dias; snapshots meteorológicos são avaliados por idade em `weatherProviders.api.ts`.

**Outros caches:** Firestore SDK com `persistentLocalCache` + `persistentMultipleTabManager` (IndexedDB), iniciado sob demanda. O estado do React também funciona como cache em memória. Tiles e assets são cache maioritariamente do Service Worker.

**Problemas de isolamento local:** perfil/preferências, seleções e histórico de chuva não são todos escopados por uid; o cache de mercado é global (aceitável para dados públicos); `rural_data_saver_manual_v1` é global. O nativo deve escopar dados privados por conta e definir uma política segura de logout/troca de usuário.

### 4.7 Cloud Firestore: modelo, escritas e regras

**Projeto configurado:** `manejocertodev` (configuração pública do SDK web com fallback no código; chaves públicas de cliente não são segredos, mas devem ser fornecidas por flavor/ambiente nativo). `firestore.rules` é versionado e deve ser tratado como contrato de backend.

| Caminho | Conteúdo / escrita localizada | Leitura localizada | Regras relevantes |
| :--- | :--- | :--- | :--- |
| `users/{uid}` | Registro completo mesclado: perfil, provedor, consentimentos, localização principal, culturas, `onboardingCompleted`, timestamps | Sim, ao autenticar | Dono apenas; valida tamanho de strings, foto, coordenadas, área e limite de 25 campos. |
| `users/{uid}/locations/{locId}` | Localizações salvas, `isActive`, campos de endereço/área/culturas | Sim, lista | Dono; `isValidLocationPayload`; até 28 campos. |
| `locations/{docId}` e `farms/{docId}` | Espelhos/legado: `locations/{uid}` (principal) e `locations/{uid}_{fieldId}`; `farms/{uid}_farm`, `farms/{uid}_{farmId}` | Não localizada para hidratação | Dono; `docId` compatível com uid; limites de campos/coordenadas. |
| `account_data/{docId}` | `{uid}_profile`, `{uid}_preferences` via upsert | **Não localizada** | Dono; `docId` deve começar com uid; até 25 campos. |
| `rain_submissions/{docId}` | `{uid}_rain_<timestamp>` com resposta, volume, `recordedAt` | Não localizada para hidratação | Dono; até 12 campos; `volume` string segura. |
| `security_logs/{docId}` | `{uid}_<timestamp>` para eventos warn/high de segurança | Não localizada | Dono; create apenas, update/delete negados; detalhe limitado. |
| `telemetry_snapshots`, `public_reference`, subcoleções genéricas | Regras existem; **não foram localizadas escritas/leituras do cliente para telemetria** | — | Dono/limites; `public_reference` leitura pública e escrita negada; deny-by-default para o resto. |

A regra é, em geral, isolamento por `request.auth.uid`, deny-by-default, limite de campos e validação anti-HTML. Há tensões a resolver antes de confiar no sync nativo: (a) `locations` e `account_data` usam prefixos de id que precisam acompanhar o formato do uid; (b) regras de update em `locations/{docId}` consultam `resource`/`request.resource` de forma sensível a `get`/`setDoc(merge)` e devem ser cobertas por testes no Emulator; (c) campos novos de sync/versionamento aumentarão a contagem de campos e precisam caber nos limites; (d) regras não substituem validação de UX e não garantem autorização de leitura de queries amplas.

### 4.8 Catálogo consolidado de integrações externas

| Integração | Uso / endpoint principal | Onde | Dados e considerações |
| :--- | :--- | :--- | :--- |
| Firebase Authentication | E-mail/senha, Google, reset, troca de senha/e-mail | `auth.service.ts`, `firebase.config.ts` | Nativo requer SDK nativo e configuração de provedores; e-mail de ação depende de domínios/links tratados. |
| Cloud Firestore / Analytics | Perfil/localizações/chuva/auditoria; eventos de uso | `firebaseSync.service.ts`, auth/account/fields | Acesso direto do cliente; `firebase_analytics` só onde suportado. Consentimento de telemetria não é aplicado a `trackEvent`. |
| Open-Meteo Forecast | `api.open-meteo.com/v1/forecast`; previsão pontual e grade espacial | `weatherProviders.api.ts`, `spatialWeatherGrid.api.ts` | Público sem chave localizada; política de uso/limites e atribuição devem ser confirmados. |
| Open-Meteo Geocoding | Busca de municípios e geocodificação de CEP | `postalDatabase.ts` | Público; cache 30 dias; resultados podem divergir de base oficial. |
| radarmeteorologico.com.br | `/api/v1/alertas?uf=XX` | `fetchOfficialInmetDefesaCivilAlerts` | Fonte externa agregadora; sem autenticação localizada. Validar autorização, SLA e fidelidade “oficial”. |
| RainViewer | `api.rainviewer.com/public/weather-maps.json` e tiles `tilecache.rainviewer.com` | `weatherProviders.api.ts`, `LiveRadarMap.tsx` | Frames passados/nowcast e satélite; cache de metadados 10/20 min; termos e disponibilidade precisam ser avaliados. |
| AwesomeAPI | Câmbio USD/EUR atual e histórico 7 dias | `market.service.ts` | Público; sem chave no código; depender de disponibilidade de terceiro. |
| AgroDoc | `agrodocai.com.br/api/v1/cotacao` | `market.service.ts` | Contrato/cobertura/licença não documentados no repositório; usar somente após confirmação. |
| BrasilAPI CEP v2 | Consulta CEP, coordenadas quando disponíveis | `postalDatabase.ts` | Sem chave; fallback ViaCEP + geocoding; cache 30 dias. |
| ViaCEP | Consulta CEP + IBGE | `postalDatabase.ts` | Sem chave; fallback. |
| Nominatim/OpenStreetMap | Geocodificação reversa | `reverseGeocodeCoordinates` | Requer User-Agent/atribuição e respeito à política de uso; web usa fetch direto. |
| IBGE Localidades | Municípios, microrregião/mesorregião | `ibgeTerritory.service.ts` | Cache persistente 90 dias; usado na classificação de alertas. |
| ipwho.is / ipapi.co | Fallback de geolocalização por IP quando GPS indisponível | `postalDatabase.ts:687-738` | Dado aproximado e terceiro; consentimento e transparência necessários. |
| CARTO / Esri | Tiles raster de mapa e estilos | `InteractiveLocationMap.tsx`, `weatherOverlay.ts`, `LiveRadarMap.tsx` | API pública do CARTO e imagens Esri; **há chave padrão CARTO embutida como fallback em `weatherOverlay.ts:9-14`**, apesar do CHANGELOG dizer que foi removida. Não reutilizar segredo/chave; revisar termos de cache e atribuição. |
| WeatherLink v2 (IFES) | Proxy Vite de desenvolvimento para estações/current | `vite.config.ts`, `weatherProviders.api.ts:1634+` | Requer `WEATHERLINK_API_KEY_V2`/`WEATHERLINK_API_SECRET` no ambiente de dev; não há proxy de produção. Não embutir segredo no app. |
| WhatsApp | `wa.me` com boletim montado | `landing.service.ts:356-377` | Helper presente no controller, não foi localizado botão consumindo-o na LandingPage. Não presumir como funcionalidade ativa. |
| Firebase Storage | Inicializado | `firebase.config.ts:33` | Sem upload/leitura de avatar localizado; não é dependência funcional atual. |

**Contratos remotos:** os provedores retornam formatos diferentes e o web os normaliza dentro de serviços grandes. No app nativo, cada integração deve ter um **adapter/DataSource isolado** com DTOs versionados, timeout, cancelamento, tratamento de 429/5xx, telemetria mínima sem dados pessoais, validação numérica e origem registrada. Respostas brutas não devem ser consumidas diretamente por widgets.

### 4.9 Offline, PWA e comportamento em redes rurais

**O que a web realmente garante**

- Manifesto: `name`/`short_name` “Clima”, descrição, `start_url: /entrar?pwa=1`, `scope: /`, `display: standalone`, `display_override: [standalone, minimal-ui]`, orientação `any`, `lang: pt-BR`, `background_color` e `theme_color` `#121212`, ícones 192/512/maskable/any SVG. A divergência de nome é uma pendência de marca.
- Service Worker `public/sw.js`: versão injetada no build; precache do shell e assets; instalação resiliente com `skipWaiting`; limpeza de caches antigos e `clients.claim`.
  - Navegação e ícones/manifesto: **network-first com timeout de 3,5 s**, fallback para HTML em cache; navegação bem-sucedida é armazenada em `/index.html`; só cacheia HTML.
  - Chunks Vite com hash e estáticos da origem: cache-first versionado.
  - Fontes `fonts.googleapis.com`/`fonts.gstatic.com`: cache-first dedicado (o app carrega fontes empacotadas via `@fontsource`; a regra permanece para chamadas eventuais).
  - Tiles de `basemaps.cartocdn.com` e `server.arcgisonline.com`: cache-first com timeout de 6,5 s e LRU de **80 entradas**. O cache é pequeno para uso offline prolongado.
  - Recursos cross-origin não interceptados (ex.: metadados/tiles do RainViewer) não são cacheados pelo SW; apenas ficam sujeitos ao cache da aplicação/SDK. Overlays meteorológicos gerados em canvas são data URLs em memória.
  - Rotas SEO/SSR, `/api/*`, PDFs, sitemap, OpenAPI, manifestos e documentos são deliberadamente não interceptados para não mascarar erros/SEO; não há estratégia de offline para essas páginas.
  - Requisições não-GET não são tratadas. O Service Worker não faz sincronização em background nem push.
- **Economia de dados:** modo manual ou automático por `navigator.onLine`, Network Information API (`saveData`, `effectiveType` 2G/3G) e latência média de requisições (limiar 1,8 s; recuperação ≤850 ms); efeitos descritos nas seções de clima/gráficos, cache prolongado e mini-mapa sob demanda. É heurística de UX, não garantia de conectividade.
- **Indicadores:** faixa de rede mostra offline + último horário, registros pendentes e economia ativa; o `hasPendingWrites` do Firestore é observado por snapshot e lista de referências persistida. O app web depende de storage do navegador e do SDK; em modo privado/restrito pode degradar.
- **Offline-first é parcial:** não há dados de clima/mapa completos para qualquer região; não há banco relacional local; há fallbacks sintéticos que mascaram ausência de dados; `offlineSyncEnabled` não altera o motor. A base para o nativo é a ideia (cache imediato + revalidação + outbox), não a implementação web.

### 4.10 Segurança, privacidade e achados de auditoria

- **Não copiar segredos para o app.** A chave fallback CARTO em `weatherOverlay.ts` e eventuais valores de `.env`/ambiente não devem ser embutidos. Firebase Web API key é identificador de projeto, não segredo, mas App Check e regras continuam obrigatórios.
- **Sanitização/XSS é específica do DOM.** `escapeHtml`, remoção de tags e regex de padrões suspeitos existem em `security.utils.ts`; no Flutter, texto deve ser renderizado como texto, links oficiais validados por allowlist e campos limitados. Não é necessário replicar filtros de HTML como se fossem sandbox nativo; manter validação de comprimento/faixa e rejeitar conteúdo inesperado.
- **CSRF/rate limit client-side não são fronteira de segurança.** Token CSRF em sessão/cookie não protege chamadas diretas ao Firebase e não se aplica a um app nativo; os limites em `sessionStorage` são contornáveis. O nativo deve usar limites do Firebase/App Check/backend e manter throttling local apenas para UX/abuso básico.
- **Consentimento:** o banner coleta geolocalização, cookies, alertas e telemetria, mas o código localizado chama Analytics (`trackEvent`) sem consultar `telemetryAccepted`; o GPS só é solicitado após aceite em alguns fluxos, mas o fallback por IP e eventos de localização merecem revisão. `permissions_consent_v1` pode ser hidratado de conta sem consentimento explícito no dispositivo. No nativo, telemetria deve ser opt-in real e granular.
- **Dados na tela:** localizações, nome, função, telefone, foto, registros de chuva e localização ativa estarão no banco local/widget. Definir criptografia/ocultação de widgets, backup do SO e retenção no logout; não persistir dados de uma conta visíveis para outra.
- **Mensagens de sucesso:** a UI web declara “salva no Firestore” mesmo quando `syncUserRecordToFirestore` retorna `ok: true` após timeout ou em offline; `setDoc` pode ficar pendente. No nativo, a mensagem deve refletir “salvo neste aparelho; aguardando sincronização” e só virar “sincronizado” após ack.
- **Regra de produto para alertas:** não reutilizar os rótulos “INMET informa”/“Defesa Civil informa” em itens calculados localmente. Alertas oficiais só podem ser atribuídos à fonte emissora quando obtidos de fonte oficial/autorizada e com evidência de proveniência.
- **Legal/licenciamento:** confirmar termos de Open-Meteo, RainViewer, CARTO, Esri, AwesomeAPI, AgroDoc, Nominatim, radarmeteorologico.com.br, dados agronômicos e uso de marca/ícones; o repositório não contém contratos ou SLAs.

---

## 5. Lacunas, riscos e decisões que o código não resolve

### 5.1 Achados priorizados para a migração

| Prioridade | Achado | Evidência | Consequência / encaminhamento |
| :--- | :--- | :--- | :--- |
| P0 | Dados estimados e estáticos são apresentados com identidade de fontes oficiais | Constantes INMET/ANA, builders GOES/REDEMET/Embrapa/WeatherLink; ver §4.3 | Não portar rótulos/ícones como se fossem observação real. Definir fontes oficiais ou renomear como estimativa; bloquear alertas oficiais fabricados. |
| P0 | Fallback sintético silencioso e números “plausíveis” | `weatherProviders.api.ts:1559-1626`; `cropDecisionEngine.ts:132-201`; defaults em `weatherService` | Pode induzir decisão de campo com dado inventado. No nativo: somente cache real + estado indisponível; campos sem fonte = nulos, nunca defaults. |
| P0 | Mercado mistura dado ao vivo com demonstração | Café/exportação/séries fixas e CEASA sem preço em `market.service.ts`/`market.repository.ts` | Não exibir como cotação atual. Definir provedores licenciados ou transformar em conteúdo “referência histórica” claramente separado. |
| P0 | Notificações não funcionam com app fechado | `new Notification` apenas em memória; SW sem `push` | Não prometer alertas em tempo real sem FCM + backend de envio; planejar infraestrutura e consentimento. |
| P1 | Duas fontes de localização (conta vs fazenda/talhão demo) | `auth.repository.ts` vs `field.repository.ts` e `weather.service.ts:85-140` | Unificar modelo nativo; impedir que dados demo vazem para conta real. |
| P1 | Delta-T divergente | Stull em `landing.service.ts:28-42` vs `(100-UR)/5` em `cropDecisionEngine.ts:211` | Uma única fórmula versionada e testes-ouro antes de migrar as recomendações. |
| P1 | Preferências não hidratadas da nuvem e chaves não isoladas por uid | `account.repository.ts:11-14,126-177` | Sincronização nativa desde o início com escopo de conta; definir quais preferências são de dispositivo. |
| P1 | Toggles sem efeito e consentimento de telemetria não aplicado | §4.2 e §4.10 | Não reproduzir falsa sensação de controle; implementar ou remover do escopo/UI. |
| P1 | Fórmulas e dados agronômicos sem validação clínica/regulatória localizada | 46 perfis, heurísticas de pulverização/irrigação | Revisão agronômica e licenciamento antes de produção; manter avisos, escopo e rastreabilidade da versão da base. |
| P1 | Cultura desconhecida cai silenciosamente em Café Conilon | `cropKnowledgeBase.ts:375-416` | Retornar estado “não reconhecida” e solicitar escolha; não recomendar por aproximação sem confirmação. |
| P1 | Segredo/chave de tiles e proxy só em dev | `weatherOverlay.ts:9-14`; `fetchIfesWeatherLinkV2` | Mover para configuração segura/BFF ou remover integração; não copiar a chave. |
| P1 | Estado de sucesso do Firestore é otimista | timeouts de 4,5 s em `auth.repository.ts`; retorno `ok:true` offline | Outbox explícita e UI “pendente de sincronização” até ack. |
| P2 | Documentação, versão e deploy divergem | README/CHANGELOG/portal vs `package.json` 2.14.2; Firebase x Vercel | Fixar uma matriz de verdade no repositório e validar URL/domínio de produção antes de integrar. |
| P2 | Nome de app “Clima” x “ManejoCerto” | `manifest.webmanifest:3-4`, `PwaInstallModal.tsx`, `icon.svg` | Decidir nome legal/loja e identificadores; não propagar ambiguidade para ícone/launcher/widgets. |
| P2 | Sem testes de aplicação localizados | scripts package.json | Criar estratégia de testes desde a fundação, começando pelas fórmulas e sync. |
| P2 | Horário de chuva fixo no modal de feedback | `RainFeedbackModal.tsx:17` (`"Detectamos chuva às 14:32."`) | Substituir por timestamp real de detecção/previsão ou omitir quando não houver evento real. |

### 5.2 Consolidação das decisões de produto e arquitetura

As decisões Q1–Q8 foram respondidas e travadas na **§9 (Especificação Oficial Travada)**, incluindo a lista objetiva de pré-requisitos técnicos ainda pendentes (com destaque para o conflito de infraestrutura **Q5 × Q7** sobre o host do emissor FCM/APNs fora de Cloud Functions/Cloud Run).

---

## 6. Arquitetura proposta para `flutter_app/`

### 6.1 Princípios não negociáveis

1. **Fonte da verdade local primeiro:** toda leitura de domínio parte do SQLite; a rede atualiza o cache, nunca é pré-requisito para mostrar o que já foi salvo.
2. **Sem dado inventado:** `null`/ausência + estado de erro são preferíveis a defaults. Cada valor guarda origem, instante de referência, instante de busca e estado de validade.
3. **Escritas transacionais:** alteração local + evento na outbox na mesma transação; UI otimista, confirmação remota explícita, retry idempotente.
4. **Regras puras e testáveis:** agronomia, tema solar, frescor, conflitos e formatação não dependem de Flutter, Firebase ou widgets.
5. **Adaptação nativa, não transcrição:** manter marca, paleta, hierarquia, forma e linguagem de interação; usar Material/Cupertino/WidgetKit idiomaticamente, com gestos, safe areas, teclado, leitores de tela e tamanhos físicos adequados.
6. **Privacidade e consentimento reais:** telemetria opcional, widget sem segredos, logout com política explícita para dados locais/pendências.
7. **Compatibilidade de backend somente onde comprovada:** reaproveitar Auth/Firestore, mas introduzir versionamento de dados local e contrato de sync antes de gravar novos campos na nuvem.

### 6.2 Estrutura de diretórios alvo (feature-first)

Estrutura planejada; nenhum arquivo-fonte Flutter/Dart foi criado nesta etapa. A organização agrupa por capacidade de negócio e mantém infraestrutura transversal em `core/`.

```text
flutter_app/
├── MIGRATION_BLUEPRINT.md
├── pubspec.yaml                         # futuro; versões fixadas via pubspec.lock
├── analysis_options.yaml
├── assets/
│   ├── fonts/                           # DM Sans, Manrope e licenças
│   ├── icons/                           # ícones/SVG portados de ManejoCerto/public e src/core/ui/Icon.tsx
│   ├── images/                          # marca, foto do hero (se landing for nativa), ilustrações
│   ├── data/culturas_parametros_climaticos.json   # cópia versionada + hash + licença
│   └── shaders/                         # céu/nuvosidade se aprovados os efeitos procedurais
├── lib/
│   ├── main.dart / bootstrap.dart       # composição mínima e inicialização
│   ├── app/
│   │   ├── app.dart                     # MaterialApp/roteador/tema
│   │   ├── router/                      # rotas, redirecionamentos, deep links
│   │   ├── theme/                       # ThemeData, ThemeExtension, ciclo solar
│   │   └── shell/                       # scaffold responsivo, NavigationBar/Rail
│   ├── core/
│   │   ├── database/                    # banco Drift, migrações, DAOs transversais
│   │   ├── network/                     # Dio, conectividade, timeout, erros tipados
│   │   ├── sync/                        # outbox, coordenador, conflitos, revisão
│   │   ├── background/                  # WorkManager, agendadores, lifecycle
│   │   ├── notifications/               # FCM, permissões, canais, deep links
│   │   ├── home_widget_bridge/          # [F11B - Futura] reserva conceitual (não implementar na F1/MVP)
│   │   ├── firebase/                    # inicialização, Auth/Firestore/App Check/Analytics
│   │   ├── preferences/                 # preferências de dispositivo compatíveis
│   │   ├── telemetry/                   # abstração de logs/analytics com consentimento
│   │   └── utils/                       # tempo, formatação pt-BR, IDs, hashes
│   ├── shared/
│   │   ├── domain/                      # Value Objects/resultados comuns (sem UI)
│   │   └── presentation/
│   │       ├── widgets/                 # AppCard, StatusPill, AppButton, EmptyState, AsyncValueView...
│   │       ├── components/              # modal/sheet, campos, toggles, charts base, ícones
│   │       └── layout/                  # layout adaptativo, grade, spacing tokens
│   └── features/
│       ├── auth/                        # data/domain/presentation: sessão, login, cadastro, segurança
│       ├── locations/                   # localizações, CEP/geocoding, mapa de seleção, culturas
│       ├── weather/                     # DTOs, adaptadores, normalização, cache de previsão
│       ├── agronomy/                    # domain puro: perfis, normalização, motor, versionamento
│       ├── today/                       # orquestração e UI do painel Hoje
│       ├── radar/                       # camadas, grade espacial, mapa, animações, timeline
│       ├── alerts/                      # ingestão, classificação, estado, UI de alertas
│       ├── market/                      # cotações, séries, filtros, gráficos
│       ├── account_preferences/         # perfil, tema, preferências, filtros, logout
│       └── sources/                     # transparência de origem, estado, links e atribuição
├── android/                             # projeto Android nativo (app operacional + FCM)
├── ios/Runner/                          # projeto iOS nativo (app operacional + APNs/FCM)
# [F11B - Futura] android/.../widget/, ios/ManejoCertoWidget/ e features/widgets/
# [FORA DE ESCOPO - Q2] features/public_content/ (Landing, /docs e SEO ficam apenas na web)
├── test/                                # unitários, widget, golden, repositórios falsos
├── integration_test/                    # fluxos reais/emulador, offline, sync, widget bridge
└── docs/adr/                            # decisões arquiteturais e mudanças deste plano
```

Nomes de arquivos internos seguirão `snake_case`; classes/types em `PascalCase`; membros em `camelCase`. Cada feature terá `data/`, `domain/` e `presentation/` somente quando necessário — não criar camadas vazias. `agronomy` é domínio quase puro consumido por `today` e `alerts`; `weather` fornece os dados normalizados. Dependências apontam para dentro: apresentação → domínio/aplicação → interfaces de repositório; implementações em `data/` dependem de Drift/Dio/Firebase. Nenhum widget importa plugin de rede ou Firestore diretamente. `sources` não recalcula dados: lê metadados de origem produzidos pelos repositórios.

### 6.3 Gerenciamento de estado e injeção

**Escolha travada (Q5): Riverpod (`flutter_riverpod`), sem depender de code generation para regras de negócio.**

- Providers expõem serviços, repositórios, preferências, sessão e streams do Drift; `Notifier`/`AsyncNotifier` coordenam casos de uso e estado de tela.
- `StreamProvider`/`AsyncValue` representam carregando, dado local, revalidando, erro e dado desatualizado sem misturar tudo em um único booleano.
- DI por provider substituível em testes; não é necessário `get_it`/service locator global.
- Serviços puros (motor agronômico, cálculo solar, outbox) podem ser usados pelo worker em background sem árvore de widgets.
- Desvantagem: exige disciplina de `autoDispose`/famílias e entendimento de ciclos de vida assíncronos; mitigar com convenções e revisão.

### 6.4 Roteamento e navegação

**Escolha proposta: `go_router`.**

- `StatefulShellRoute.indexedStack` para as cinco abas de topo (`/hoje`, `/radar`, `/talhoes`, `/mercado`, `/mais`), preservando o estado de cada ramo e integrando NavigationBar (compacto) / NavigationRail (tablet).
- Rotas secundárias fora do shell: `/alertas`, `/fontes`, `/conta`, `/preferencias`; standalone: `/entrar`, `/configurar-localizacao`. Caminhos iguais aos da web para rastreabilidade e deep links; redirecionamentos para aliases (`/fazendas` → `/talhoes`) se links externos forem preservados.
- `redirect` avalia sessão e onboarding: visitante pode permanecer nas áreas de resumo; rotas de escrita exigem login; usuário autenticado sem localização é conduzido a `/configurar-localizacao` quando tenta ação bloqueada; login autenticado segue para Hoje ou configuração. A UI nunca presume autorização definitiva.
- Back nativo respeita a pilha; troca de aba usa volta ao topo; links de alerta/notificação/widget abrem a rota interna validada (allowlist), sem URLs arbitrárias.
- Deep Links/App Links para redefinição de e-mail/senha, retorno do Google e abertura de alertas vindos de push (**Android + iOS — Q1**).
- **Fora do escopo nativo (Q2):** Landing (`/`), `/docs`, `/pulverizacao`, `/cotacoes-agricolas`, `/radar-meteorologico`, calculadora web e as 137 URLs de `seo/` permanecem exclusivamente na web; quando referenciados no app, abrem via `url_launcher` em navegador externo com allowlist de domínio.

### 6.5 Rede, mapas, gráficos, efeitos e assets

**Escolha proposta de pacotes e justificativa**

| Área | Pacote(s) proposto(s) | Motivo e cuidado |
| :--- | :--- | :--- |
| Estado/DI | `flutter_riverpod` | Reatividade, testabilidade, suporte a streams e async; núcleo de negócio permanece independente. |
| Rota/deep links | `go_router` | Shells aninhados, redirects de sessão, restauração, deep links nativos. |
| HTTP | `dio` | Cancelamento, timeouts separados, interceptores de correlação/redação de logs, upload futuro; DTOs validados e adapters pequenos. |
| Conectividade | `connectivity_plus` | Dica de presença de rede e troca de tipo para agendar sync; **não** prova acesso à internet nem qualidade real. |
| Banco local | `drift`, `drift_flutter`, `sqlite3_flutter_libs` (quando necessário ao alvo); dev: `drift_dev`, `build_runner` | SQL tipado, transações reais para dados+outbox, streams reativas, índices, migrações versionadas e testes em memória. Alternativas NoSQL-style (Hive/Isar) perdem integridade relacional e transações maduras para sync. |
| Segurança local | `flutter_secure_storage` | Apenas material sensível de pequeno porte que não possa ficar sob gestão do SDK; tokens de sessão Firebase devem permanecer no SDK. |
| Firebase | `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_app_check`, `google_sign_in`, `firebase_messaging`, `firebase_analytics` (condicionado ao consentimento) | Mantém contas/coleções existentes; App Check e FCM/APNs nativos (Q1/Q7). **`firebase_storage` não entra no MVP** (avatar segue base64 JPEG 160×160 ≤60 KB no Firestore — Q4). |
| Mapas | `flutter_map` + `latlong2`; cache de tiles: `flutter_map_cache` **ou** `TileProvider` próprio com `path_provider` + LRU em disco, após spike de compatibilidade | Mantém provedores raster CARTO/Esri e estilo Leaflet sem Google Maps/billing; overlays customizados e controle de gestos. Validar manutenção do plugin de cache, política de User-Agent/atribuição e termos antes de armazenar tiles offline. |
| Gráficos | `fl_chart` para linhas/áreas interativas; `CustomPainter`/SVG para roscas, bússola, mostradores e timelines | Preserva interação e acessibilidade dos gráficos de mercado; instrumentos proprietários ficam mais fiéis em pintura customizada. |
| Ícones/marca | `flutter_svg` para logotipo e ícones vetoriais portados | Reutiliza os ativos oficiais sem dependência de icon font de terceiros. Fontes empacotadas em `assets/fonts`, nunca baixadas em runtime. |
| Efeitos atmosféricos | Recursos nativos do Flutter: `CustomPainter`, `AnimationController`, `FragmentProgram`/shaders compilados; opcionalmente `flutter_shaders` se simplificar o sampler animado | O céu original é procedural, não há vídeo/Lottie a reutilizar. Shader deve ser opcional por tier/plataforma; fallback em gradiente + camadas leves. |
| Widgets de tela inicial | `home_widget: ^0.11.0` (**Q3 destravada em v2.4 — Android ativo**) | Ponte `SharedPreferences` + deep links + `HomeWidgetBackgroundReceiver`/`HomeWidgetBackgroundWorker` para AppWidgets Android redimensionáveis (`2×2`, `4×2`, `5×2`, `4×3`). Extensão iOS WidgetKit pendente de macOS/Xcode. |
| Background | `workmanager`; `firebase_messaging` para push; `flutter_local_notifications` para avisos locais | WorkManager impõe periodicidade mínima prática de ~15 min no Android e é oportunista no iOS; FCM/APNs cobrem alertas com app fechado desde o MVP (Q7), exigindo emissor externo fora de Cloud Functions/Cloud Run (Q5). |
| Localização/permissões | `geolocator`, `permission_handler` | GPS nativo com precisão/negação permanente, abertura de configurações; manter fallback explícito, nunca silencioso. |
| Imagens/avatar | `image_picker`, `image` | Selecionar da galeria (câmera opcional futura), decodificar/reorientar, recortar quadrado 160×160, exportar JPEG 0,82 sem EXIF, aplicar limite de tamanho/qualidade (≤60 KB data URL). |
| Links externos | `url_launcher` | Abrir fontes oficiais, atribuições, Landing/`/docs` na web e política de privacidade. (`share_plus` fora do MVP — Q2.) |
| Localização/idioma | `flutter_localizations` (SDK), `intl` | pt-BR, moeda BRL, números (com suporte métrico/imperial real — Q8), datas em `America/Sao_Paulo`. |
| Modelos/imutabilidade | `freezed` e `json_serializable` (dev: `build_runner`) **ou** classes imutáveis manuais com testes de contrato | Codegen reduz erros em DTOs/sealed states; usar somente onde agregar valor. Não acoplar domínio a JSON de API. |
| Testes | `flutter_test`, `integration_test`; `mocktail`, `fake_async` (dev) | Unitários de regras, widget/golden, integração e controle de tempo para timers/TTL. |

**Política de versões:** não fixar números de versão de pacotes neste documento sem `flutter pub get` e build real. Na fase F1, escolher a versão estável atual do Flutter/Dart compatível com **Android + iOS (Q1)**, validar compatibilidade de pacotes (incluindo `workmanager` × `firebase_messaging` × versões de Android/iOS), registrar ADR e fixar versões exatas em `pubspec.lock`. Evitar dependências sem manutenção, licença incompatível ou plugins sem suporte às plataformas-alvo. Todo pacote deve ser justificado por capacidade, não por conveniência.

**Detalhes de implementação nativa dos recursos visuais**

- Tokens de cor/tipografia/raio/espaço em `ThemeExtension`; tema claro/escuro e paleta atmosférica separados das cores semânticas. Não usar as cores padrão do Material como identidade.
- Blur (`BackdropFilter`) somente em navegação/modais/overlays; cartões usam fundo opaco/semiopaco com borda e sombra para legibilidade ao sol e desempenho. Testar contraste AA, especialmente nos verdes e textos secundários.
- `flutter_map` para mapa de localização e radar; marcador como widget sobreposto ou `Marker` customizado; overlay meteorológico gerado como `ui.Image` a partir de grade normalizada e posicionado por `OverlayImage`/`RotatedOverlayImage` ou `CustomPainter` georreferenciado. Não portar JavaScript/Leaflet; portar conceitos e dados.
- Vento: `CustomPainter`/canvas com partículas controladas por `Ticker`, pausável e desligado em reduced motion/economia. Chuva/relâmpagos: `CustomPainter` leve; nuvens/céu: shader procedural isolado e testado em GPU baixa. Reaproveitar os stops de cor documentados em `weatherOverlay.ts` para legendas e gradientes, com arredondamento de amostras igual ao overlay web ou superior.
- Carregamento progressivo: cache local → render imediato → revalidação em segundo plano. Pull-to-refresh e botão “Atualizar” forçam rede; nenhuma tela fica bloqueada por um tempo fixo como o gate de 2,4 s do web.
- Memória visual: logos/ícones SVG, fotos WebP/JPEG convertidas/otimizadas por densidade; nenhum asset de rede obrigatório no primeiro frame. A fonte DM Sans/Manrope inclui glifos latinos necessários ao pt-BR; conferir acentuação e peso 800.

### 6.6 Modelo de dados local e sincronização offline-first

**Esquema conceitual Drift (a detalhar em ADR e migrações versionadas):**

| Tabela / agregado | Conteúdo essencial | Chave / índices |
| :--- | :--- | :--- |
| `accounts` / `user_profiles` | uid, nome, e-mail, provedor, função, telefone, avatar/estado; preferências de conta | `uid`; dados privados separados por conta. |
| `locations` | id local/remoto, todos os campos de `UserLocationProfileModel`, soft-delete/tombstone, revisão, atualizadoEm, estado de sync | PK id; índice `(accountId, isActive)`; timestamps UTC. **Modelo único travado (Q6)** — sem `field.repository.ts`/fazendas demo para contas autenticadas. |
| `production_areas` | **Fora do MVP (Q6)** | Não criar tabela separada até existir entidade real de talhões no produto; telas `FarmsPage`/`TeamPage`/`PlanPage` permanecem descartadas. |
| `weather_snapshots` | id local, accountId, locationId, coordenadas arredondadas, fonte, `fetchedAtUtc`, `validUntilUtc`, hora de referência, condição, números escalares, erro/última tentativa, versão do schema | Índice `(accountId, locationId, fetchedAtUtc desc)`; nunca guardar `now` como se fosse observação. |
| `weather_hourly` / `weather_daily` | séries normalizadas ligadas ao snapshot | FK snapshot + ordem; exclusão em cascata. |
| `official_alerts` | id da fonte, emissor, severidade, vigência, geocodes/UF, riscos, instruções, URL, origem, fetch | Índices por UF/validade; IDs estáveis para dedup. |
| `market_quotes` / `market_series` | id, grupo, unidade, preço bruto/formatado ou numérico, variação, moeda, referência temporal, fonte, `isReference/isLive`, `fetchedAtUtc` | Por provedor e quoteId; mantém lógica híbrida atual (Q4), sinalizando claramente o que é ao vivo vs. referência/em breve. |
| `rain_reports` | UUID cliente, accountId, locationId, resposta, volumeMm nullable, medidoEm UTC, criadoEm, estado de sync, erro | Idempotência por UUID; append-only (nunca sobrescreve relato anterior). |
| `alert_actions` | alertId/escopo, lido, resolvido, apagado (tombstone 3 dias), timestamps, deviceId | PK composta; **sincroniza por conta no Firestore (Q6)** em união de conjuntos. |
| `preferences` | chaves tipadas, escopo (`account` ou `device`), valor, atualizadoEm/revisão | PK `(scope, key)`. **Todas efetivas (Q8)**; preferências de conta hidratam de `account_data/{uid}_preferences`; tema permanece `device` por padrão (Q6). |
| `outbox_operations` | id, tipo, agregado, payload serializado/versão, baseRevision, tentativas, próximoRetry, estado, últimoErro, criadoEm | Transação junto à mutação local; índice por estado/próximoRetry. |
| `sync_state` | cursor/última sincronização por conta e agregado, ETag/seeds, último erro | Não confundir com frescor de cada dado. |
| `widget_snapshots` | **[F11B - Futura / Pós-MVP — Q3]** Projeção compacta por `locationId`/widgetKind | Não criar na F1/F2; mantida documentada para futura fase de widgets. |

**Fluxo de leitura:** UI observa consulta local → se existir cache, mostra em <1 frame lógico com `Atualizado às hh:mm` e idade; se estiver dentro do TTL, agenda revalidação conforme política; se expirado, inicia atualização e mantém dado rotulado como desatualizado; se a rede falhar, preserva o último dado real e o erro; se não existir cache, estado vazio com “Ainda não há dados para este local” e “Tentar novamente”. Nunca preencher lacunas com números fixos. Cada provedor atualiza seu bloco; falha de câmbio não invalida café, etc.

**Frescor e política de cache:** usar como ponto de partida os TTLs já implementados — previsão 30 min (60 min em economia), alertas 15/30 min, frames RainViewer 10/20 min, grade espacial 15/30 min, Mercado 20/60 min, CEP/geocodificação 30 dias, território IBGE 90 dias. Esses valores são política de produto a confirmar; TTL vencido não apaga o cache. Dados observados e previsões devem carregar `fetchedAt` e `validUntil`; o relógio do aparelho não pode transformar dado vencido em atual.

**Fluxo de escrita (outbox):**

1. Usuário edita perfil/localização/preferência ou registra chuva.
2. Em uma única transação SQLite: grava estado local otimista + `outbox_operations` com UUID idempotente e `payloadVersion`; UI atualiza imediatamente como “salvo neste aparelho · pendente”.
3. Worker de sync seleciona operações ordenadas por agregado, envia ao Firebase/HTTP, marca `sending`, e só então `acked`; atualiza revisão/cursor remoto. Falhas transitórias → `retry` com backoff exponencial + jitter e respeito a `Retry-After`; erros permanentes → `failed_permanent` visível ao usuário, sem loop infinito.
4. Operações dependentes do mesmo agregado preservam ordem; leituras de servidor não sobrescrevem mutação local pendente. Após drenar, faz pull incremental e reconcilia.
5. **Idempotência:** IDs de chuva/localização gerados no cliente antes do envio; retry do mesmo ID não duplica. O Firestore `setDoc(merge)` não deve apagar campos desconhecidos do servidor; payloads enviam somente campos alterados.
6. **Saída de conta (travado — Q6):** se houver outbox pendente, exibir diálogo explícito permitindo tentar sincronizar agora, manter pendente vinculado ao `uid` ou descartar. Dados privados visíveis em tela (localizações, perfil, alertas) são removidos/ocultados após logout; tokens FCM são desvinculados.
7. **Conflitos (travado — Q6):** dados append-only (`rain_reports`) não conflitam (idempotência por UUID); `alert_actions` usam união de conjuntos (`read`/`resolved`/`deleted` com tombstone de 3 dias); localizações, perfil e preferências de conta usam **prioridade do estado local pendente até `ack`**, seguido de *Last-Write-Wins* determinístico por campo (`updatedAt` UTC + `deviceId`) via `merge`. `isActive` migra gradualmente para campo único (`activeLocationId`) quando compatível com `firestore.rules`.

**Transporte e background:** Firestore SDK nativo pode enfileirar internamente, mas a UI não pode depender de `hasPendingWrites` como única fila, pois ela não sobrevive a logout, troca de banco ou lógica de negócio. A outbox SQLite é a fila canônica; o SDK é transporte. Sincronização roda: no cold start após primeira renderização; ao voltar ao foreground; ao recuperar conectividade; após escrita; em pull-to-refresh; em job periódico WorkManager com restrição de rede; e ao receber push silencioso quando o SO permitir. Cada execução tem orçamento de tempo, cancelamento e limite de tentativas; dados pesados (grade/radar) não são baixados em segundo plano por padrão.

### 6.7 Background, notificações push (MVP — F11A) e Home Screen Widgets (Futura — F11B)

**Home Screen Widgets — Android implementado na v2.4 (Q3 destravada)**

- Artefato `WidgetSnapshotV1` (`lib/core/home_widget/widget_snapshot.dart`): `schemaVersion: 1`, `status` (`ready` | `stale` | `empty` | `loggedOut`), `accountScopeHash` (FNV-1a 64-bit, sem UID/e-mail/tokens em claro), `locationId`, `locationLabel`, `conditionText`, `conditionIcon`, `tempDisplay`, `highLowDisplay`, `humidityDisplay`, `windDisplay`, `rainDisplay`, `deltaTDisplay` (**Stull 2011**), `managementSummary`, `managementTone`, `activeAlertsCount`, `topAlertTitle`, `sourceLabel`, `generatedAtUtc`, `sourceAsOfUtc`, `lastUpdatedLabel`, `isOffline`, `deepLinkUri` e `alertDeepLinkUri`.
- Transporte Android: `home_widget 0.11.0` gravando JSON em `SharedPreferences` sob a chave `mc_widget_snapshot_v1`, lido por `ManejoCertoWidgetRenderer.kt`.
- Presets redimensionáveis (`resizeMode="horizontal|vertical"`, `minResizeWidth/Height="110dp"`, layout dinâmico via `onAppWidgetOptionsChanged`):
  - `ManejoCertoCompactWidgetProvider` — **2×2** (`widget_compact_2x2.xml`);
  - `ManejoCertoExpandedWidgetProvider` — **4×2** (`widget_expanded_4x2.xml`);
  - `ManejoCertoWideWidgetProvider` — **5×2** (`widget_wide_5x2.xml`);
  - `ManejoCertoLargeWidgetProvider` — **4×3** (`widget_large_4x3.xml`).
- Sincronização e resiliência: `workmanager 0.10.10` (`mc_periodic_sync`, 30 min, `NetworkType.connected`, bateria não baixa) + refresh sob demanda via botão interativo (`HomeWidgetBackgroundReceiver` → `HomeWidgetBackgroundWorker` → `manejoCertoWidgetInteractivityCallback`). Respeita `offlineSyncEnabled` (Q8) e `metricUnits` (Q8), preserva a última leitura válida com rótulo `Offline · dd/MM HH:mm` sem rede e limpa dados privados no logout/exclusão de conta.
- Build Android: `compileSdk = 37` + `coreLibraryDesugaring` (`com.android.tools:desugar_jdk_libs:2.1.4`) configurados em `android/app/build.gradle.kts` (exigido por `flutter_local_notifications`, `permission_handler_android` e `androidx.core:1.19.0`). Aviso futuro registrado: `home_widget` e `workmanager_android` ainda aplicam Kotlin Gradle Plugin (KGP).
- Extensão iOS WidgetKit (`ios/`): pendente de macOS/Xcode/Apple Developer.

**Background e Push no MVP (F11A)**

| Mecanismo | Uso no MVP | Limites que a UI/documentação devem reconhecer |
| :--- | :--- | :--- |
| Sync em foreground / ao retomar | Prioridade máxima: previsão, alertas, mercado, outbox | Só roda com app ativo; respeita `offlineSyncEnabled` (Q8). |
| `connectivity_plus` | Disparar drenagem da outbox/revalidação ao reconectar | Não mede qualidade/latência; falha de DNS/timeout ainda precisa de retry. |
| WorkManager periódico | Drenar outbox e sincronizar dados leves (previsão/alertas) quando `offlineSyncEnabled` estiver ativo | Android: intervalo mínimo ~15 min e execução não exata (Doze, fabricante); iOS: `BGAppRefreshTask` oportunista, sem garantia de horário. |
| FCM/APNs (notificação e dados) | **Obrigatório no MVP (Q7)** para alertas com o app fechado, deep link para `/alertas` ou `/hoje` | Exige credenciais APNs (iOS) e **emissor server-side** com Service Account da API HTTP v1. |
| `flutter_local_notifications` | Apresentação em foreground, canais Android de severidade e avisos locais | Não busca dados remotos nem substitui push com app encerrado. |

> [!WARNING]
> **Tensão arquitetural bloqueante (Q5 × Q7):** Q5 define **“não haverá Cloud Functions / Cloud Run”**, enquanto Q7 exige **“FCM/APNs + emissor no servidor desde o MVP”**. Como a chave privada/Service Account da API HTTP v1 do Firebase **nunca** pode ser embutida no app Flutter, o cliente implementará todo o lado receptor/registro de token (`firebase_messaging` + `flutter_local_notifications` + canais Android + vínculo/remoção de token no Firestore por `uid` + deep links + deduplicação), **mas a entrega de push com app fechado depende de definir onde rodará o emissor externo** (ex.: VPS/servidor próprio, GitHub Actions agendado, Cloudflare Worker ou outro host fora de Cloud Functions/Cloud Run) antes de fechar a fase **F11A**.

**Fluxo de alerta no MVP:** o emissor server-side externo consulta os alertas por UF, cruza com `users/{uid}/locations` e `account_data/{uid}_preferences`, grava/deduplica e envia FCM/APNs para os tokens ativos (`users/{uid}/devices/{deviceId}` — exige confirmar/ajustar regras se necessário). O app registra/atualiza token FCM após login + permissão + consentimento e o remove no logout ou exclusão de conta. Push recebido exibe notificação no canal adequado (“Alertas severos”, “Janelas de manejo”, “Sanidade da lavoura”) e abre o destino validado.

### 6.8 Responsividade nativa: celular e tablet

**Breakpoints propostos (largura lógica em dp, não pixels físicos); combinados com orientação, tamanho da janela e escala de texto:**

| Classe | Largura | Navegação | Layout geral |
| :--- | :--- | :--- | :--- |
| Compacta | `< 600 dp` | `NavigationBar` inferior com 5 destinos + safe area; ações globais em AppBar/FAB contextual | Margem 16 dp; feed de uma coluna; pequenos indicadores do Hoje podem formar 2 colunas internas se couberem sem truncar; Mercado em um cartão por linha; gráfico abaixo dos cartões; mapa de localização em bloco vertical; diálogos viram bottom sheets altos/roláveis. |
| Média | `600–839 dp` | `NavigationRail` compacta; botão “Mais” como destino; telas secundárias empurradas na pilha | Margem 24 dp; conteúdo máxima ~840 dp; bento de 2 colunas; cartões de mercado 2 colunas; gráfico selecionado em painel inferior/seção; alertas em lista; preferências em cartões largos. |
| Expandida | `840–1199 dp` | `NavigationRail` com rótulos quando houver espaço; largura ~80–96 dp (ou 240 dp se estendida a partir de ~1080 dp) | Conteúdo máxima ~1200 dp; bento de 4 colunas com spans equivalentes ao web; Localização em duas colunas (formulário + mapa); Mercado com lista e gráfico lado a lado; Alertas com lista + detalhe lateral; Radar com controles em painel lateral/recolhível. |
| Grande | `≥ 1200 dp` | Rail estendida de ~240–248 dp (equivalente à sidebar web), se desktop for alvo | Conteúdo máxima ~1380–1440 dp; Radar com painel de camadas e mapa amplo; Mercado em três zonas (lista/seleção, gráfico, detalhes) quando houver dados; não esticar texto além de ~78 caracteres por linha. |

**Comportamento por tela**

- **Hoje:** cabeçalho atmosférico com hierarquia própria (local, temperatura, condição, máxima/mínima); cartões de decisão de irrigação/pulverização sempre primeiro. Em compacto, cada recomendação ocupa linha inteira e timeline semanal usa rolagem horizontal ou representação compacta acessível — não reduzir fonte a 8–9 px como no CSS. Em tablet, grade 4 colunas com cartões de 2 ou 4 spans; em paisagem, mapa/vento podem ocupar meia largura.
- **Localizações/Configuração:** em compacto, formulário em etapas/seções e mapa abre em tela cheia ou cartão com altura limitada; em ≥840 dp, formulário e mapa lado a lado. Gestos do mapa em tela cheia são diretos; em miniatura dentro de scroll, prévia estática abre o mapa ao toque (evita captura acidental de rolagem). O seletor de culturas usa busca e chips agrupados com expansão progressiva, não uma parede de 46 chips.
- **Radar:** mapa nunca fica espremido. Em compacto, mapa ocupa altura útil e controles/hud viram bottom sheet deslizante, com timeline fixa acima da barra de navegação; em tablet, camadas e legenda acompanham o mapa lateralmente. Tocar no mapa abre sonda em bottom sheet/popover; pausar animações é explícito. Em conexão fraca, iniciar em modo básico de tile/overlay e carregar recursos avançados sob demanda.
- **Mercado:** scroll único; seleção de cotação atualiza gráfico sem saltos de layout; números tabulares (`FontFeature.tabularFigures`), formatação BRL/USD pt-BR; em tablet, lista à esquerda/seleção à direita. Em compacto, “Em breve” CEASA é claramente informativo, sem simular preço.
- **Alertas/Fontes:** cartões em uma coluna no celular; em tablet, lista com filtro lateral e detalhe em painel; links externos via `url_launcher` com confirmação e domínios allowlisted. Tipos de alerta têm ícone + texto + cor (não só cor).
- **Mais/Conta/Preferências:** switches com linha inteira tocável, descrição e valor à direita; agrupamentos em cartões; telas standalone de login/configuração usam `SafeArea` e teclado não encobre o CTA. Tema, fonte e escala do sistema são respeitados.
- **Adaptação de alto nível:** `LayoutBuilder` + classes de janela (seguindo as faixas do Material 3 de 600/840/1200) + `MediaQuery` para insets, orientação e escala de texto; `NavigationBar`/`NavigationRail` idiomáticos em vez de recriar sidebar HTML. Não usar um único `PixelRatio` ou largura fixa para escolher layout; testar em 320–360 dp, telefones grandes, tablets 7–11", paisagem e divisão de tela. Limitar exageros de escala apenas com aviso/rolagem, nunca cortar conteúdo.
- **Acessibilidade:** alvos ≥48 dp, contraste AA, semântica em gráficos (resumo textual + valores), ordem de foco lógica, suporte a leitor de tela/teclado, animações reduzidas, legendas que não dependam de cor. O CSS web usa muitos rótulos de 9–12 px e baixo contraste; a tradução nativa deve corrigir isso sem perder a aparência.
- **DPI e desempenho:** usar `LayoutBuilder`/`MediaQuery`, SVGs escaláveis e imagens por densidade; medir jank em 60/120 Hz; mapas e animações pesadas só quando visíveis; limitar repaints; perfil release com DevTools. O web já corrigiu DPI 125–150% no último commit; no nativo, testar troca de fonte do sistema, rotação e janelas redimensionáveis é obrigatório.

### 6.9 Segurança, privacidade e confiabilidade na arquitetura nativa

- **Identidade remota:** manter Firebase Auth/Firestore; habilitar App Check (Play Integrity/App Attest ou DeviceCheck) antes de produção. Regras do Firestore ganham testes automatizados no Emulator; nunca afrouxar `allow` para fazer sync passar. Novos campos de revisão/sync devem ser compatíveis com os limites de campos existentes ou exigir migração explícita e versão das regras.
- **Segredos e APIs (Q4/Q5):** nenhum segredo de parceiro no binário. Como **não haverá Cloud Functions nem Cloud Run**, as APIs públicas permanecem consumidas por adaptadores tipados no cliente com timeout, cache e tratamento de 429/5xx. APIs com chave privada (WeatherLink/IFES, futura CEASA autenticada, tiles privados) não devem ser embutidas no app; permanecem inativas/em fallback até existir host externo autorizado. Configurações públicas do Firebase entram por flavor/ambiente (`--dart-define-from-file`), nunca hardcoded no código-fonte.
- **Armazenamento local:** SQLite no sandbox do app. Avaliar criptografia em repouso para dados de fazenda/localização se a política de privacidade exigir, e excluir banco/caches do backup automático quando apropriado. Logs não contêm e-mail, telefone, coordenadas exatas, token ou payload de auth; modo release sem log verboso.
- **Permissões, consentimento e exclusão de conta (Q8):** pedir GPS, notificações e galeria somente no contexto da ação; explicar finalidade; respeitar negação permanente com orientação para configurações. Fallback por IP deve ser opt-in e identificado como aproximado. Analytics/Crashlytics só após consentimento real (`telemetryAccepted`). **Exclusão de conta in-app obrigatória no MVP** (LGPD + diretrizes Google Play e App Store): reautenticação recente, remoção dos documentos do usuário no Firestore, limpeza local/tokens FCM e `user.delete()`.
- **Imagens (Q4):** `image_picker` a partir de fonte confiável, validação por decodificação real, limite de bytes/dimensões, remoção de metadados e reencodificação JPEG 160×160 (qualidade 0,82, ≤60 KB data URL) mantendo compatibilidade total com `firestore.rules` (sem Firebase Storage no MVP).
- **Observabilidade:** eventos internos de sync (duração, resultado, pendências) sem conteúdo sensível; Sentry/Crashlytics opcional após consentimento. Em caso de falha, priorizar dados locais e indicar recuperação, nunca autoapagar outbox silenciosamente.

---

## 7. Ordem recomendada de migração e checklist de acompanhamento

**Estratégia:** entregas verticais finas, da fundação ao maior risco. Cada fase lista uma condição objetiva de saída; somente então as caixas são marcadas e este documento é atualizado com data, commit e evidência. As decisões Q1–Q8 já estão travadas na **§9**; estimativas de prazo dependem do tamanho da equipe e da definição do host externo do emissor FCM/APNs (Q5×Q7).

### Painel de progresso

| Fase | Escopo | Status |
| :--- | :--- | :--- |
| F0 | Decisões Q1–Q8, contratos e pré-requisitos técnicos | Em andamento (Q1–Q8 travadas; versões Flutter/Dart/pacotes fixadas; pendências externas abertas) |
| F1 | Fundação do projeto, qualidade e design system | Concluída (base Android/iOS, Design System, responsividade, Drift v1, `analyze` e testes OK; flavors/CI/golden tests pendentes) |
| F2 | Banco local, repositórios, sincronização e outbox | Concluída (9 DAOs Drift, DTOs defensivos, datasources remotos, `OutboxSyncCoordinator`, `ConflictResolver` e 26/26 testes; testes no Emulator Firestore e UI de auth/reauth pendentes) |
| F3 | Autenticação, onboarding, perfil e exclusão de conta | Implementada (UI `/entrar`, `/conta`, consentimentos, logout pendente Q6 e exclusão in-app Q8; 30/30 testes OK; pendente config Firebase real e picker de avatar 160×160) |
| F4 | Localizações unificadas, CEP/geocoding e mapa | Não iniciada |
| F5 | Dados meteorológicos (lógica híbrida atual) + motor agronômico (Stull) | Não iniciada |
| F6 | Tela Hoje + registro de chuva offline | Não iniciada |
| F7 | Alertas e central de fontes | Não iniciada |
| F8 | Mercado com procedência e filtros | Não iniciada |
| F9 | Conta, todas as preferências (Q8), acessibilidade e economia de dados | Não iniciada |
| F10 | Radar, campos, satélite e efeitos atmosféricos | Não iniciada |
| F11A | Background sync (`workmanager`) + FCM/APNs e notificações | Não iniciada (bloqueador Q5×Q7: host do emissor) |
| F11B | Home Screen Widgets (`home_widget`, AppWidget/WidgetKit) | **Android concluída (v2.4 — Q3 destravada)**; iOS WidgetKit pendente de macOS/Xcode |
| F12 | Hardening, testes em dispositivos e publicação (Android + iOS) | **Auditoria de base concluída (v2.5)** — ícones adaptativos/legados/iOS, splash claro/escuro, `allowBackup=false`, R8/ProGuard, `key.properties.example`, `shareAcrossIsolates`, offline cold-start/auto-reconnect e stress tests `2.0x textScaler`; pendente concluir F4–F11A, keystore real e validação em aparelhos físicos |

### Checklist detalhado

**F0 — Decisões e provas de viabilidade**

- [x] Obter respostas para Q1–Q8 (§9) e consolidar especificação oficial travada neste blueprint (v2.0).
- [ ] Confirmar pré-requisitos de ambiente: `minSdk` Android / iOS target, acesso a macOS/Xcode/Apple Developer (Q1) e `applicationId`/`bundleId`.
- [ ] Confirmar host externo do emissor server-side de **FCM/APNs** (sem Cloud Functions/Cloud Run — tensão Q5×Q7) e credenciais APNs.
- [ ] Confirmar contrato/licença/atribuição das fontes externas e da base agronômica; revisar nomes oficiais vs. estimativas.
- [ ] Spike técnico Android/iOS: `workmanager` + SQLite no isolate + `firebase_messaging` em background.
- [x] Fixar versão estável do Flutter/Dart (**3.47.1** / **3.13.1**) e versões compatíveis dos pacotes no início da F1 (`flutter_app/pubspec.yaml`); pendente aprovar flavors de ambiente.

**F1 — Fundação e design system** *(19/12/2026 — `flutter analyze` sem alertas; `flutter test` 9/9 aprovados)*

- [x] Criar projeto Flutter somente em `flutter_app/` (Android `minSdk >= 24` + iOS), org `br.app.manejocerto`, projeto `manejo_certo`; pendente configurar flavors dev/homolog/prod, confirmar IDs finais de publicação e pipeline de CI.
- [x] Estrutura feature-first mínima (`app/`, `core/`, `data/`, `features/`, `shared/`, sem `public_content/`, sem `features/widgets/` e sem `home_widget` no MVP), lints estritos (`strict-casts`, `strict-inference`, `strict-raw-types`), `Result`, `AppLogger` com redação e `AppEnv` (`--dart-define-from-file`) sem segredos.
- [x] Portar tokens de cor/temas solar, tipografia variável DM Sans / Manrope (`assets/fonts/*.ttf`, licença SIL OFL), raios, espaçamento e 46 ícones lineares oficiais (`AppIcon` + `BrandLogo`).
- [x] Implementar tema claro/escuro/automático com regra solar (`ThemeController`), `ManejoCertoThemeColors` (`ThemeExtension`), `MaterialApp.router` (`pt_BR`) e shell responsivo (`_FloatingBottomNav` <600 dp, `NavigationRail` 600–1199 dp, `_ExtendedSidebar` 248 dp ≥1200 dp); golden tests de tokens ficam pendentes.
- [x] Definir biblioteca de componentes nativos (`AppCard`, `AppButton`, `AppStatusBadge`, `AppSkeletonBox`/`AppSkeletonCard`, `AppEmptyState`, `NetworkStatusStrip`, `WeatherSkyBackground`, `AppLoadingScreen`) sem lógica de domínio e com telas base sem dados fictícios.

**F2 — Dados locais, rede e sync** *(19/12/2026 — `flutter analyze` sem alertas; `flutter test` 26/26 aprovados)*

- [x] Modelar schema inicial Drift v1 (11 tabelas, sem `production_areas` e sem `widget_snapshots` — Q3/Q6) com todos os 9 DAOs (`PreferencesDao`, `OutboxDao`, `SyncStateDao`, `LocationsDao`, `WeatherDao`, `AlertsDao`, `MarketDao`, `RainReportsDao`, `GeoCacheDao`) e `build_runner` concluído; pendente migrações futuras/retenção.
- [x] Implementar cliente HTTP (`AppDioClient` / `dio`) com retry controlado, backoff + jitter, respeito a `Retry-After`, falha rápida offline e medição de latência (`NetworkQualityNotifier` + `connectivity_plus`).
- [x] Implementar `OutboxSyncCoordinator` transacional, idempotência por UUID, backoff+jitter, `failed_permanent`, respeito a `offlineSyncEnabled` (Q8) e `ConflictResolver` determinístico (união `alert_actions` + tombstone 3 dias e LWW por `updatedAtUtc`+`deviceId` — Q6); UI de diálogo de logout fica para F3/F9.
- [x] Implementar leitura cache-first com `CachedResource<T>`, `DataOrigin`, `CachePolicies` centralizado (TTLs normais/economia) e fallback offline sem inventar leituras climáticas (`WeatherRepository`, `AlertsRepository`, `MarketRepository`, `PostalGeoRepository`).
- [x] Implementar `FirebaseRuntime` (sem chaves fixas, App Check + Analytics opt-in), `FirestoreRemoteGateway` (compatível com `firestore.rules`), `AuthRepository` (incluindo `deleteAccount` in-app — Q8), `LocationsRepository` (unificado) e `AccountPreferencesRepository` (hidratação real de `account_data/{uid}_preferences`); pendente testes no Firebase Emulator e arquivos nativos de projeto.

**F3 — Autenticação, onboarding e exclusão de conta** *(19/12/2026 — `flutter analyze` sem alertas; `flutter test` 30/30 aprovados)*

- [x] Login/cadastro/reset com e-mail e senha, botão Google nativo (`google_sign_in` v7), tradução de erros e alternância de modos (`LoginScreen`, `AuthFormCard`, `/entrar?mode=register|reset`).
- [x] Sessão persistente em cache Drift e estados visitante/autenticado/offline/loading/erro (`AuthSessionNotifier`, `AccountProfileCard`); redirecionamento automático pós-onboarding depende da F4 (`/configurar-localizacao`).
- [x] Edição de nome/função/telefone e segurança de senha/e-mail com reautenticação apenas para contas `password` (`AccountProfileCard` + `AuthRepository`); pendente seletor/reencodificador de avatar 160×160 JPEG base64 (Q4).
- [x] Exclusão de conta in-app completa (`AccountDeleteDialog` + `AuthRepository.deleteAccount` — reautenticação, limpeza Firestore/local/outbox e `user.delete()` — Q8) e diálogo de logout com pendências (`LogoutPendingDialog` — Q6).
- [x] Consentimentos e permissões granulares (`PermissionsConsentSheet`: GPS, essencial offline, alertas e telemetria opt-in real — Q8).

**F4 — Localizações unificadas e mapa de configuração**

- [ ] Unificar modelo em `Location` (descartando dados demo de `field.repository.ts` para contas reais e removendo telas dormentes `FarmsPage`/`TeamPage`/`PlanPage` — Q6).
- [x] Fluxo CEP/busca/geocoding/IBGE/GPS com cache e fallback explícito em `LocationSetupScreen`.
- [x] Mapa nativo raster (`flutter_map` — `LocationPickerMap`), camadas `Ruas`/`Satélite`/`Relevo`, toque para posicionar PIN, centralização, GPS e atribuição visível (sem chave CARTO hardcoded).
- [x] Seletor das 46 culturas com busca e aviso explícito quando cultura personalizada não está no catálogo (sem herdar Café Conilon silenciosamente).
- [ ] CRUD offline com estados “pendente/sincronizado/erro”, ativação atômica, exclusão com tombstones e recuperação após reinício.

**F5 — Clima (paridade operacional atual) e motor agronômico**

- [x] Implementar adapters seguindo a lógica híbrida atual do `ManejoCerto/` (Q4) — Open-Meteo, `radarmeteorologico.com.br`, RainViewer, modelos calibrados locais — sem chave CARTO hardcoded.
- [x] Adaptar Open-Meteo pontual + grade (`5x5`/`3x3` em economia) com cache TTL/coalescência/cooldown 429.
- [x] Portar catálogo agronômico (46 entradas) em `CropKnowledgeBase` com normalização testada e tratamento explícito de cultura desconhecida.
- [x] Unificar **Delta-T com Stull (2011)** (Q7) e portar pontuação de pulverização, irrigação e saúde/extremos em `CropDecisionEngine` (`test/agronomy_and_push_test.dart`).
- [x] Conversão real de unidades métricas/imperiais (Q8) aplicada em `Hoje` e `Radar`.

**F6 — Tela Hoje e registro de chuva**

- [x] Cabeçalho atmosférico real, alerta oficial, cartões de irrigação e pulverização com timelines, 24 h, 7 dias, diagnóstico fitossanitário e métricas rápidas em `TodayScreen` (respeitando `metricUnits` e `simpleLanguageAlerts`).
- [x] Gating de visitante fiel à captura oficial (`LockedFeatureCard`, sem leituras inventadas).
- [x] Registro de chuva Sim/Não + mm via bottom sheet (`RainFeedbackSheet`) com horário real e integração ao motor de irrigação.
- [x] Pull-to-refresh, skeleton, cache offline/horário real, erro recuperável e sincronização do `WidgetSnapshotV1`.

**F7 — Alertas e central de fontes**

- [ ] Ingestão de alertas por UF/vigência/geocódigo IBGE, classificação de proximidade e deduplicação/histórico.
- [ ] Lista/filtros/detalhe/ações lido/resolvido/apagar (tombstone 3 dias) sincronizadas entre aparelhos (Q6); links oficiais allowlisted.
- [ ] Suporte real a `simpleLanguageAlerts` (Q8): alternar entre linguagem simplificada de campo e visão técnica detalhada.
- [ ] Fontes: cartões com origem, horário, classificação real/estimado e links de atribuição.

**F8 — Mercado (paridade v2.15.0 concluída)**

- [x] Endpoints reais v2.15.0 sem preços congelados (`"Sem cotação atual"` sem API/cache): AwesomeAPI ao vivo (USD/EUR + histórico 15 dias), Vercel CDN (`/api/market-coffee`, `/api/market-grains`, `/api/market-livestock`), espelho diário CEASA-ES (`https://manejocerto.app.br/data/ceasa-es-latest.json`) e paridade de exportação (`US$/t = usdValue * 1000 / 60`).
- [x] `MarketScreen` com abas `Tudo | Nacionais | Exterior | CEASA-ES`, gráfico interativo de 15 dias (`MarketTrendChart` com aspecto 1:1, margem Y 14%, anti-colisão no eixo X e guia/chip por toque), sparklines, alternância `Trigo: Ver saca / Ver t`, conversor CEASA-ES (`1 kg`..`1 t` apenas para itens em `KG`), busca textual, filtro `"Minhas"` com `CropMarketMatcher` anti-falso-positivo (`CACAO` ≠ Cacau, `UVA PASSAS` ≠ Uva, `FAR.DE MANDIOCA` ≠ Mandioca) e atribuições (CEPEA/ESALQ, AgroDoc AI, Painel Commodities, CEASA-ES).
- [x] Cache offline por fonte em Drift (`market_live_overview_v3`), atualização manual (*pull-to-refresh*), fallback individual por fonte e suíte `test/market_v215_test.dart` (`43/43` testes passando).

**F9 — Conta, preferências completas e acessibilidade**

- [ ] Perfil/segurança/exclusão de conta completos; implementar de verdade **todos** os controles (`notificationsEnabled`, `metricUnits`, `offlineSyncEnabled`, `ruralDataSaver`, `alertGeoScope`, `simpleLanguageAlerts`, `confirmImportantActions`, `compactMarketCards`, `marketVisibility` — Q8).
- [ ] Hidratação multi-dispositivo das preferências de conta (Q6); tema mantido no aparelho; logout/troca de conta sem vazamento e com diálogo para outbox pendente.
- [ ] Acessibilidade: tamanhos dinâmicos, contraste AA, leitores de tela, teclado, reduced motion e auditoria de textos.

**F10 — Radar, campos, satélite e efeitos atmosféricos**

- [x] `flutter_map` em `RadarScreen` com tiles públicos (`OpenStreetMap`/`Esri`/`OpenTopoMap`, `CARTO_API_KEY` opcional) e atribuição visível.
- [x] Camadas `Chuva (RainViewer)`, `Satélite IR`, `Temperatura` e `Vento` com grade `5×5`/`3×3`, sonda por toque, estações próximas, timeline play/pause/scrubber e atualização manual.
- [ ] Mini widget de radar/satélite sob demanda na `Hoje`.
- [x] Fundo atmosférico adaptativo com shader GLSL nativo (`shaders/sky.frag` + `SkyShaderParams`, 4 tiers adaptativos com fallback automático para `LinearGradient`).

**F11A — Background sync e notificações push FCM/APNs (MVP — Q7)**

- [x] Worker de background (`workmanager`) respeitando `offlineSyncEnabled`.
- [x] Cliente `PushNotificationService` (`firebase_messaging` + `flutter_local_notifications` v23): canais Android por severidade, allowlist de deep links, deduplicação e registro/remoção de token em `users/{uid}/devices/{deviceId}` (compatível com `firestore.rules`).
- [x] Emissor server-side externo standalone (`tools/push_emitter/emit-alert-push.mjs`, zero Cloud Functions/Cloud Run, `--dry-run` validado).
- [ ] Console `manejocertodev` configurado (23/12/2026): **FCM API v1 ativada** (Sender ID `950875050116`), **E-mail/senha + Google ativados**, apps **Web**, **Android** (`br.app.manejocerto.manejo_certo`, `1:950875050116:android:116d56578fd05f13fa72d1`, **SHA-1 e SHA-256 de release cadastrados**, OAuth `client_type: 1` ativo) e **iOS** (`br.app.manejocerto.manejoCerto`, `1:950875050116:ios:10d732ffeb41a28cfa72d1`, `ANDROID_CLIENT_ID` vinculado) registrados; `google-services.json` (atualizado), `GoogleService-Info.plist` (atualizado), `android/key.properties`, `env/dev.json`, `env/android.dev.json` e `env/ios.dev.json` instalados localmente (todos ignorados pelo Git). **Pendentes externos:** rotacionar senha da keystore antes da loja, hospedar `tools/push_emitter/` e vincular target WidgetKit + APNs `.p8` no macOS/Xcode.

**F11B — Home Screen Widgets (Q3 destravada em v2.4 — Android concluído, scaffold iOS pronto)**

- [x] Congelar `WidgetSnapshotV1` completo (local, temperatura, condição, umidade, vento, chuva, Delta-T Stull, manejo, alertas, origem/frescor e horário) + `WidgetDeepLink` com allowlist estrita.
- [x] Adicionar `home_widget 0.11.0`, implementar `HomeWidgetBridge` + `BackgroundSyncScheduler`/`BackgroundSyncService` (`workmanager 0.10.10`) respeitando `offlineSyncEnabled` e `metricUnits` (Q8) e limpeza no logout/exclusão.
- [x] Implementar AppWidgets Android redimensionáveis com presets `2×2`, `4×2`, `5×2` e `4×3`, cores claro/escuro, deep links, botão Atualizar em background e testes unitários (`test/home_widget_test.dart`, APK debug validado).
- [x] Criar scaffold SwiftUI completo em `ios/ManejoCertoWidget/` (`.systemSmall`/`.systemMedium`/`.systemLarge`, App Group, deep link e `README_XCODE.md`).
- [ ] Vincular target `ManejoCertoWidget` no `.xcodeproj`, configurar App Group e assinar em ambiente macOS/Xcode.

**F12 — Endurecimento e publicação (Android + iOS — Q1)**

- [ ] Suíte unitária (fórmulas Stull, sol, frescor, conflitos, conversor métrico/imperial), integração (offline→online, outbox, exclusão de conta), widget/golden responsivos, acessibilidade e regras Firestore.
- [ ] Matriz de dispositivos: Android baixo/médio/alto, tablet Android, iPhone e iPad, 2G simulada/offline/intermitente, rotação, fonte 200%, mudança de fuso e virada dia/noite.
- [ ] Revisão LGPD, política de privacidade/termos, atribuições de mapas/dados, consentimento e validação do fluxo de exclusão de conta nas lojas.
- [ ] Ícone/splash/nome oficial **Manejo Certo / ManejoCerto**, assinatura Android/iOS, versionamento, flavors de loja, crash reporting opcional consentido e plano de rollback.
- [ ] Confirmar links externos seguros para Landing, `/docs` e páginas SEO hospedadas na web (Q2).

### 7.1 Estratégia de verificação por camada

- **Unitário:** tabelas de decisão para pulverização/irrigação/saúde, equação psicrométrica, normalização de culturas, ciclo solar, formatação, cálculo de TTL/frescor, máquina de estados da outbox e conflitos. Comparar casos-ouro com o motor web apenas onde a regra for preservada; divergências intencionais (ex.: Delta-T unificado) documentadas.
- **Repositório local:** banco em memória, migrações desde versões anteriores, transação de escrita+outbox, retomada após crash, isolamento por uid, expurgo/retenção.
- **Rede:** servidor HTTP falso para timeout, 429, 500, JSON inválido, resposta parcial, latência alta, reconexão e payload antigo; testes de contrato gravados de respostas reais anonimizadas (sem chamar terceiros em CI).
- **Sync/Firebase:** Emulator/regras e testes de integração; nunca testar dados reais de produção.
- **Widget/UI:** golden em 360×800, 412×915, 600×960, 840×1180, 1280×800 e paisagem; textScale 1×/1,5×/2×; semântica; reduced motion; dark/light; mapa e shaders em dispositivos.
- **Campo:** teste manual roteirizado em aparelho real com modo avião: abrir com cache, registrar chuva, editar local, fechar, reabrir, reconectar, confirmar `ack` e push FCM/APNs em background (widgets entram apenas na F11B); medir tempo de abertura e tamanho do banco.

### 7.2 Critérios globais de “pronto” por módulo

Um módulo só muda para concluído quando: possui referência ao(s) arquivo(s) web correspondente(s) neste documento; regras/edge cases estão implementados sem placeholders; dados têm origem/frescor; estados offline/erro/vazio estão cobertos; acessibilidade e responsividade foram verificadas; testes relevantes passam; riscos residuais e decisões pendentes estão registrados aqui e no ADR; nenhuma alteração foi feita fora de `flutter_app/`.

---

## 8. Matriz resumida de divergências (Documentação Web × Código Web × Alvo Nativo)

| Tema | Documentação web (`README`/`docs`/`CHANGELOG`) | Código real em `ManejoCerto/` | Diretriz para `flutter_app/` |
| :--- | :--- | :--- | :--- |
| Versão da aplicação | `README`/`docs` falam em `2.0.0`/`2.0.1` | `package.json`: **`2.14.2`** | Adotar versionamento próprio do app nativo e referenciar commit `e1b41f18` como baseline. |
| IndexedDB | Guias citam v1 / 6 stores | `manejoDatabase.ts`: v3 / **9 stores** | Substituir por Drift/SQLite com migrações versionadas. |
| Chave Carto | `CHANGELOG 2.0.1` diz ter removido | `weatherOverlay.ts:9-14` mantém `DEFAULT_CARTO_TILE_KEY` como fallback | **Não copiar** chave hardcoded; usar tiles públicos/configuração por flavor e validar termos de cache offline. |
| TTL de previsão | Documento cita 10 min | `weatherProviders.api.ts:505-510`: 30/60 min (alertas 15/30 min; RainViewer 10/20 min) | Centralizar TTLs como constantes nomeadas em política única de frescor. |
| Nome do produto | `README`: “ManejoCerto” / “Manejo Certo” | `manifest.webmanifest` e `icon.svg`: **“Clima”** | Padrão travado: **Manejo Certo** (nome de exibição/lojas) e **ManejoCerto** (marca/wordmark) — validar IDs na F1 (Q8). |
| Delta-T | Guias citam Stull (2011) | Landing usa Stull; `cropDecisionEngine.ts:211` usa `(100 - UR) / 5` | **Travado (Q7):** equação psicrométrica de Stull (2011) como fórmula única. |
| Modal “Choveu?” | Apresenta confirmação de chuva real | `RainFeedbackModal.tsx:17` exibe `"Detectamos chuva às 14:32."` fixo | Usar horário real de chuva prevista/detectada ou ocultar se indisponível. |
| Pesos tipográficos | CSS declara `font-weight: 800` | `src/fonts.css` carrega apenas `400`, `600` e `700` | Empacotar peso 800/variável oficial ou padronizar no peso 700. |
| Hospedagem oficial | Firebase Hosting (`manejocerto.web.app`) | `firebase.json` + `vercel.json` redirecionando para `manejocerto.app.br` | Confirmar domínio/backend canônico antes de deep links e BFF. |

---

## 9. Especificação Oficial Travada — Decisões Q1–Q8

Decisões registradas com base nas respostas do responsável pelo produto em **19/12/2026**. Este bloco substitui as perguntas abertas e governa a implementação a partir da **Fase F1**.

| ID | Decisão travada | Diretriz oficial em `flutter_app/` | Observações / pré-requisitos remanescentes |
| :--- | :--- | :--- | :--- |
| **Q1** | **Android e iOS** | App nativo multiplataforma **Android + iOS** desde a F1 (celular e tablet responsivos). | Confirmar `minSdk` Android (sugestão: API 24+), deployment target iOS (sugestão: iOS 15+), `applicationId`/`bundleId` e acesso a macOS/Xcode/Apple Developer para assinatura e APNs. |
| **Q2** | **Apenas painel operacional no app** | Escopo nativo restrito a `/entrar`, `/configurar-localizacao`, `/hoje`, `/radar`, `/talhoes`, `/mercado`, `/alertas`, `/mais`, `/conta`, `/preferencias` e `/fontes`. **Landing (`/`), `/docs`, páginas de aquisição e 137 URLs de SEO ficam somente na web** (abertos externamente via `url_launcher`). | `features/public_content/` e `share_plus` ficam fora do escopo do MVP. |
| **Q3** | **Home Screen Widgets destravados (v2.4 — Android primeiro)** | Decisão atualizada em 19/12/2026: implementar **Android primeiro** com `home_widget 0.11.0` + `workmanager 0.10.10`, `WidgetSnapshotV1` completo e **4 presets redimensionáveis (`2×2`, `4×2`, `5×2`, `4×3`)** que adaptam o layout dinamicamente (`onAppWidgetOptionsChanged`). | Extensão iOS WidgetKit fica pendente de macOS/Xcode/Apple Developer. |
| **Q4** | **Lógica híbrida similar ao atual + avatar base64** | Manter o fluxo operacional atual do `ManejoCerto/` (Open-Meteo, `radarmeteorologico.com.br`, RainViewer, AwesomeAPI, AgroDoc condicional, BrasilAPI/ViaCEP/Nominatim/IBGE e modelos locais calibrados INMET/ANA/GOES-19/REDEMET/IFES fallback/Embrapa/IDW/Mercado referência/CEASA-ES em breve), com higiene visual (sem chave CARTO embutida, sem `"14:32"` fixo e sinalizando origem + última atualização). Avatar permanece **JPEG 160×160 base64 (≤60 KB)** no Firestore, sem Firebase Storage. | Quando houver APIs/chaves oficiais futuras (CEASA-ES, INMET ao vivo, WeatherLink), substituir apenas o adapter em `data/` sem alterar UI/domínio. |
| **Q5** | **Sem Cloud Functions / Cloud Run + `flutter_riverpod`** | **Não haverá Cloud Functions nem Cloud Run.** Estado/DI oficial travado em **`flutter_riverpod`** + `go_router` + `drift` + `dio`. | Chaves privadas de terceiros (ex.: WeatherLink IFES) **não** podem entrar no binário Flutter. Ver tensão crítica com Q7 abaixo. |
| **Q6** | **Modelo unificado + sync multi-dispositivo determinístico** | Decisão técnica delegada e travada: (1) unificar tudo em **`Location`** (`users/{uid}/locations`), descartando dados demo de `field.repository.ts` em contas autenticadas e removendo `FarmsPage`/`TeamPage`/`PlanPage` dormentes (aliases redirecionam para `/talhoes` e `/mais`); (2) **sincronizar entre aparelhos**: perfil, localizações, `rain_submissions` (UUID append-only), preferências de conta (`account_data/{uid}_preferences`, com hidratação real) e `alert_actions` (união de conjuntos + tombstone 3 dias); (3) **manter local**: tema (`theme_preference`), caches/tiles e `outbox_operations`; (4) conflitos: local pendente vence até `ack`, seguido de *Last-Write-Wins* determinístico por campo (`updatedAt` UTC + `deviceId`); logout com pendência exibe diálogo explícito. | Validar compatibilidade dos novos campos/preferências com os limites de campos de `firestore.rules`. |
| **Q7** | **FCM/APNs com emissor no servidor desde o MVP + Stull (2011)** | Notificações com app fechado usarão **FCM (Android) + APNs via FCM (iOS)** com **emissor no servidor desde o MVP** (incluindo registro/remoção de token por `uid`, canais Android e deep links). Fórmula única de Delta-T travada na **equação psicrométrica de Stull (2011)** (substituindo `(100 - UR) / 5`). | **Bloqueador de infraestrutura F11A (Q5 × Q7):** como não haverá Cloud Functions nem Cloud Run, o **emissor server-side** (dono da Service Account da API HTTP v1 do Firebase) **precisa ser hospedado fora do Cloud Functions/Cloud Run** (ex.: VPS/servidor próprio, Cloudflare Worker, GitHub Actions agendado ou outro host externo). Esse segredo **jamais** pode ficar no binário mobile. |
| **Q8** | **Implementar tudo (toggles + exclusão de conta + marca unificada)** | Implementar funcionalmente **todas** as preferências hoje inativas no web: `metricUnits` (conversão real métrico/imperial em todo o app), `offlineSyncEnabled` (liga/desliga sync automática/background) e `simpleLanguageAlerts` (linguagem simples de campo vs. técnica detalhada), além do **fluxo completo de exclusão de conta in-app** (LGPD + Google Play + App Store). Marca padrão travada: **Manejo Certo** (nome de exibição/lojas) e **ManejoCerto** (wordmark), removendo o legado “Clima”. | Conferir disponibilidade de `applicationId`/`bundleId` e validação final do nome antes da publicação nas lojas (F1/F12). |

