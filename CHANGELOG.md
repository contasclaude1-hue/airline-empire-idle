# Changelog

Todas as mudanças relevantes do projeto Airline Empire Idle, em ordem decrescente de versão.

## [0.1.1] — 2026-12-11

### Adicionado — atualização de gráficos (só visual; economia, saves e missões intactos)

- Modelos 3D procedurais próprios no lugar das primitivas temporárias da v0.1 (novos arquivos em `scripts/visual/`):
  - `VisualPalette.gd` — paleta de materiais compartilhada (cache por cor, sem texturas externas).
  - `ModelFactory.gd` — aeronaves com fuselagem, nariz, cockpit, fileira de janelas, faixa da pintura, asas em flecha com winglets, motores, cauda e trem de pouso; terminal com fachada de vidro, telhado em duas águas, colunas, portas, letreiros "GRU • GUARULHOS" e "AIRLINE EMPIRE" e ponte de embarque; torre de controle com cabine envidraçada 360° e luz de obstáculo; hangar com portão e letreiro; pista com linhas laterais, tracejado central, barras de cabeceira, números 09/27 e luzes de borda; carrinho de bagagem e caminhão de combustível; pessoas estilizadas; árvores, postes, biruta e nuvens.
  - `SceneVisuals.gd` — monta o aeroporto detalhado ao abrir, anima o ciclo dia/noite a partir do relógio do jogo (sol, cores do céu, névoa leve), acende luzes da pista/postes/janelas à noite, faz os beacons piscarem e as nuvens derivarem com o vento.
- Cena: 344 nós, 290 MeshInstance3D, materiais compartilhados, sombras desligadas nas peças pequenas.

### Adicionado — atualização automática (OTA)

- `UpdateManager.gd` agora aponta para o GitHub do projeto, sem placeholder: verifica `https://raw.githubusercontent.com/contasclaude1-hue/airline-empire-idle/main/version.json` ao abrir o jogo, segue redirecionamentos HTTP (302 da Release), baixa o APK para `user://update/`, mostra progresso, valida (existe, não vazio e tamanho quando informado) e só então libera a instalação.
- `scripts/ui/UpdateUI.gd` — painel na tela com estado da verificação, barra de progresso, botão "Baixar atualização" e botão "Instalar atualização", com o aviso de que o Android abre o instalador e pede a confirmação do jogador (não há instalação silenciosa fora da Play Store) e de que o progresso será mantido.
- `version.json` na raiz do repositório acompanha a versão do APK exportado (version_code 2, version_name 0.1.1; `tamanho_bytes` 0 nesta versão = validação só de existência/tamanho maior que zero, porque o asset da Release do CI tem tamanho diferente do APK local — atualizar com o tamanho exato do asset quando a Release v0.1.1 for publicada, ou manter 0).
- Workflow `.github/workflows/export-android.yml` corrigido (nomes dos presets) e agora publica a Release automaticamente a cada tag `v*` com o APK (asset `airline-empire.apk`, URL usada pela OTA) e o AAB.
- Permissão `android.permission.REQUEST_INSTALL_PACKAGES` adicionada aos presets de exportação.

### Observações — validação real com Godot 4.3 nesta versão

- Import headless com 0 erros de script; jogo executado headless sem erros de script (a validação encontrou e corrigiu 1 bug real: `surface_material_override` não existe como método — corrigido para `set_surface_override_material`).
- Ciclo dia/noite testado em todas as horas (0h–23h): energia do sol de 0,12 (noite) a 1,15 (meio-dia); 120 frames de `_process` sem erros.
- **APK Android exportado e assinado aqui**: `export/airline-empire.apk`, 24 MB, `apksigner verify` OK (v1/v2/v3, mesma assinatura debug da v0.1 — SHA-256 `e8508d65…`, o que permite instalar por cima da v0.1 preservando o save).
- **Limitações conhecidas**:
  - A exportação local é sem Gradle (o Gradle tenta baixar dependências por TLS e o sandbox bloqueia — erro SSL confirmado): sem Gradle o Godot 4.3 ignora `unique_name` e `version_code/version_name` do preset. O APK local fica com pacote `com.example.airlineempireidletycoon` e versionCode 1 / versionName 1.0.0 no manifesto — igual à v0.1, então a atualização por cima funciona (o Android permite versionCode igual; só rejeita menor). A versão real do jogo é a do `UpdateManager.VERSAO_ATUAL` (2) e do `version.json`. A exportação com Gradle (CI) aplica pacote e versão corretos (`com.airlineempire.idle`, versionCode 2).
  - A instalação da OTA (toque no instalador do Android) NÃO foi testada em celular real — só será confirmada no celular do Maycon. O download/validação/progresso foram validados em lógica headless; o disparo do instalador via `OS.shell_open` depende do FileProvider do template Godot (confirmado presente no APK, autoridade `<pacote>.fileprovider`, com `files-path` expondo a pasta interna do app).
  - O download real da Release ainda não existe: a Release v0.1.1 só é criada quando a tag `v0.1.1` for publicada (o conector GitHub não cria tags/releases; o workflow do CI cria a Release automaticamente no push da tag). Até lá, a verificação no jogo retorna falha de rede/HTTP e o jogo continua normalmente.

## [0.1] — 2026-12-11

### Adicionado

- Estrutura inicial do projeto Godot 4 (GDScript, sem C#).
- UI em GDScript (`scripts/ui/`):
  - `UIManager.gd` — painéis, HUD (dinheiro, passageiros/hora, nível), formatação de moeda pt-BR e toast.
  - `AirportPanel.gd` — nome, nível, capacidade e upgrades de terminal, pista e hangar com custo.
  - `AircraftPanel.gd` — catálogo com 4 modelos em painel, compra, melhoria (+10% capacidade, +5% velocidade) e seleção anterior/próxima.
  - `FlightPanel.gd` — lista de rotas, início de voo (verifica aeronave livre e pista) e voos ativos com progresso.
  - `MissionPanel.gd` — 3 missões diárias fixas (5 voos, 500 passageiros, R$ 10.000) com progresso e resgate; 5 conquistas com estado desbloqueado/bloqueado.
- Dados em JSON (`data/`), todos validados:
  - `airports.json` — 10 aeroportos (GRU como hub inicial, custo 0).
  - `aircraft.json` — 8 aeronaves fictícias em 4 categorias.
  - `routes.json` — 12 rotas (6 nacionais e 6 internacionais).
  - `missions.json` — 6 missões diárias.
  - `balance.json` — dinheiro inicial, lucro por passageiro, custos operacionais, multiplicador de nível, eficiência e teto offline, bônus de prestígio e custos de upgrade (5 níveis).
- Documentação: `README.md`, `DESIGN.md` e `GITHUB-SETUP.md`.
- CI em `.github/workflows/ci.yml` (validação de JSONs, GDScript quando disponível e arquivos obrigatórios).
- Exportação Android em `.github/workflows/export-android.yml` (APK e AAB via Godot headless).

### Observações

- Os modelos 3D da cena inicial são primitivas TEMPORÁRIAS, não arte definitiva.
- **Validação real com Godot 4.3 nesta versão**: import headless com 0 erros de script (após corrigir 4 bugs encontrados: `class_name GameManager` x autoload, `@export` de RefCounted, `maxi()` com 3 args, caminho errado do `AirportManager.gd`); jogo rodou headless por 5 s sem erros de script; **APK Android exportado e assinado** (`export/airline-empire.apk`, 23 MB, apksigner v1/v2/v3 OK).
- **Limitação**: o APK de teste tem pacote `com.example.airlineempireidletycoon` (o Godot 4.3 sem Gradle ignora `unique_name`); o pacote correto `com.airlineempire.idle` exige build Gradle, bloqueado neste sandbox (JVM sem rede TLS). AAB não gerado aqui. APK não testado em celular real.
