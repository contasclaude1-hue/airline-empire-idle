# Airline Empire Idle

Um jogo idle/tycoon de companhia aérea em 3D isométrico, feito em **Godot 4** com **GDScript**. Comece com um pequeno terminal em Guarulhos, compre aeronaves, abra rotas pelo Brasil e pelo mundo, complete missões diárias e construa um império aéreo — mesmo enquanto você está offline.

> **Aviso sobre a arte:** os modelos 3D da v0.1 eram primitivas temporárias. Na **v0.1.1** eles foram substituídos por modelos procedurais próprios (aeronaves com pintura, terminal com vidros e letreiro, torre, hangar, pista com marcações, veículos de solo e pessoas), todos construídos com as primitivas do Godot — arte 100% original, sem modelos baixados. A arte definitiva (modelos esculpidos) continua prevista antes da versão 1.0.

## Visão

- Gerenciar um aeroporto-hub que cresce com upgrades de terminal, pista e hangar.
- Comprar e melhorar aeronaves de 4 categorias (turboélice, jato regional, jato médio e widebody).
- Abrir rotas nacionais e internacionais com receita por passageiro.
- Progressão idle: o aeroporto continua gerando passageiros e lucro offline, com eficiência reduzida.
- Missões diárias e conquistas para dar objetivos de curto e longo prazo.
- Prestígio: reiniciar com bônus permanente por nível alcançado.

## Tecnologias

- **Godot 4.x** — motor gratuito e open source.
- **GDScript** — linguagem de script do Godot (sem C# neste projeto).
- **Dados em JSON** — aeroportos, aeronaves, rotas, missões e balanceamento editáveis sem recompilar.
- **Android ARM64** — alvo principal de exportação (APK para testes, AAB para a Play Store).

## Como abrir no Godot 4

1. Instale o **Godot 4.x** (editor) em <https://godotengine.org/download>.
2. Clone este repositório (privado) ou baixe o ZIP.
3. No gerenciador de projetos do Godot, clique em **Importar** e selecione a pasta do projeto (o arquivo `project.godot`).
4. Aguarde a importação dos recursos e pressione **F5** (ou o botão ▶) para rodar a cena principal.
5. Os dados do jogo ficam em `data/` (JSON) e podem ser ajustados livremente; o balanceamento central está em `data/balance.json`.

## Atualização automática (OTA)

A partir da v0.1.1, **todas as atualizações são via OTA** — o jogador não precisa baixar APK novo manualmente.

- Ao abrir o jogo, o `UpdateManager` verifica o `version.json` no GitHub (`https://raw.githubusercontent.com/contasclaude1-hue/airline-empire-idle/main/version.json`) e compara o `version_code` com a versão instalada.
- Se houver versão nova, o painel na tela mostra o botão **Baixar atualização** com barra de progresso. O APK baixa para `user://update/` e é validado (existe, não vazio, tamanho quando informado no `version.json`).
- Depois de validado, aparece o botão **Instalar atualização**. O Android **não permite instalação silenciosa fora da Play Store**: o sistema abre o instalador e o jogador confirma com um toque. Como o pacote novo tem o mesmo nome de pacote e a mesma assinatura da versão instalada, o Android atualiza por cima e o save (`user://save.json`, com backup em `user://save_backup.json`) é preservado.
- O download da Release do GitHub usa redirecionamento (302) — o `UpdateManager` segue até 5 redirecionamentos. Se a rede falhar, o jogo continua normalmente e mostra o motivo no painel.

### Como publicar uma nova versão (para o desenvolvedor)

1. Suba o `version_code` no `UpdateManager.VERSAO_ATUAL`, no preset de exportação (`export_presets.cfg`) e no `version.json`.
2. Exporte o APK e suba o código para a branch `main`.
3. Crie e publique a tag `vX.Y.Z` — o workflow `.github/workflows/export-android.yml` gera o APK/AAB e publica a Release com o asset `airline-empire.apk` (é essa URL que o `version.json` aponta).
4. Atualize o `version.json` na `main` com o `version_code`, o `version_name` e o tamanho exato do asset da Release (`tamanho_bytes`; 0 = validar só existência/tamanho maior que zero).

## Como exportar APK/AAB para Android

### Pré-requisitos

- Godot 4.x com os **templates de exportação Android** instalados (Editor → Gerenciar Templates de Exportação).
- **JDK 17** e **Android SDK** (API 34 ou superior) com `adb` no PATH.
- Um **keystore** de release (veja `GITHUB-SETUP.md` para gerar e guardar em segredo).

### Exportação local

1. No editor, vá em **Projeto → Exportar**.
2. Adicione o preset **Android** (se ainda não existir) e configure:
   - **Package Name**: `com.seuestudio.airlineempireidle` (ajuste para o seu estúdio).
   - **Versão** e **código de versão** conforme o `CHANGELOG.md`.
   - **Keystore de release** para o AAB; para testes locais, o APK debug basta.
3. Para APK de teste: marque o formato **APK** e clique em **Exportar Projeto**.
4. Para a Play Store: marque o formato **AAB** e exporte com o keystore de release.
5. Instale no aparelho com `adb install caminho/do/app.apk`.

### Exportação automática (CI)

O workflow `.github/workflows/export-android.yml` gera APK e AAB a cada tag `v*`. Veja `GITHUB-SETUP.md`.

## Estrutura do projeto

```text
airline-empire-idle-godot/
├── data/                  # JSONs de conteúdo e balanceamento
├── scripts/ui/            # UIManager e painéis (GDScript)
├── .github/workflows/     # CI e exportação Android
├── README.md
├── CHANGELOG.md
├── DESIGN.md
└── GITHUB-SETUP.md
```

## Roadmap

- **0.1** — Estrutura do projeto, dados (aeroportos, aeronaves, rotas, missões, balanço), UI base em GDScript e CI.
- **0.1.1** — Atualização de gráficos: modelos procedurais próprios no lugar das primitivas temporárias, ciclo dia/noite com sol e céu dinâmicos, luzes noturnas, nuvens e biruta. *(atual)*
- **0.2** — Cena 3D isométrica do aeroporto com primitivas, câmera, ciclo dia/noite e HUD funcional.
- **0.3** — Loop principal jogável: voos, receita, upgrades, frota e missões diárias ligadas aos dados.
- **0.4** — Progresso offline, salvamento local e prestígio.
- **0.5** — Loja (moeda premium e pacotes), configurações e sons.
- **0.6** — Arte definitiva 3D (terminal brasileiro, pintura azul/laranja, passageiros diversos).
- **0.7** — Testes em Android (ARM64), otimização de desempenho e bateria.
- **0.8** — Beta fechado, ajustes de balanceamento e correções.
- **0.9** — Release candidate: tradução, acessibilidade e polimento.
- **1.0** — Lançamento na Google Play (AAB) com 10 aeroportos, 8 aeronaves, 12 rotas e missões diárias.

## O que foi validado aqui e o que NÃO foi validado

### Validado na v0.1.1 (gráficos, 2026-12-11)

- **Import headless com `--headless --import`: exit 0, 0 erros de script.**
- **Jogo executado headless** (`--headless --quit-after 35`): exit 0, sem erros de script. A validação encontrou e corrigiu 1 bug real: `surface_material_override` não existe como método em `MeshInstance3D` — corrigido para `set_surface_override_material` em `ModelFactory.gd` e `SceneVisuals.gd` e revalidado.
- **Ciclo dia/noite testado em todas as horas** (0h, 4h, 5h30, 6h30, 8h, 12h, 17h, 18h30, 19h30, 23h): energia do sol vai de 0,12 (noite) a 1,15 (meio-dia) e volta; 120 frames de `_process` sem erros. O único erro no log continua sendo o `mesh_get_surface_count / Parameter "m is null"` do renderizador dummy headless — ele já existia na v0.1 original (confirmado rodando a cena original sem o visual novo) e não é causado por esta atualização.
- **Cena: 344 nós, 290 MeshInstance3D**, materiais compartilhados via `VisualPalette` (cache por cor), sombras desligadas nas peças pequenas, sem texturas externas.
- **APK Android exportado e assinado aqui**: `export/airline-empire.apk` (ver CHANGELOG.md para o tamanho desta versão), `apksigner verify` OK (esquemas v1/v2/v3, keystore de debug local — NÃO commitar keystore).

### Validado aqui (com o Godot 4.3 de verdade, em 2026-12-11)

- Estrutura de pastas e nomes de arquivos do projeto.
- Sintaxe e campos de todos os arquivos JSON em `data/` (validados com `python3 -m json.tool`).
- Coerência dos dados: rotas referenciam aeroportos existentes; aeronaves cobrem as distâncias das rotas de sua categoria; missões usam tipos de progresso implementados no `MissionPanel`.
- **Godot 4.3.stable instalado aqui** (`Godot_v4.3-stable_linux.x86_64`, em `workspace/godot/`) e **import do projeto executado com `--headless --import`: 0 erros de script** após corrigir 4 bugs reais encontrados pela validação: (1) `class_name GameManager` conflitava com o autoload de mesmo nome; (2) `@export var dados: AircraftData` inválido (AircraftData é RefCounted, não Resource); (3) `maxi()` chamado com 3 argumentos em `AirportPanel.gd`; (4) `GameManager` procurava `AirportManager.gd` no caminho errado (`scripts/core/` em vez de `scripts/airport/`).
- **Jogo executado headless por 5 segundos** (`--headless --path . --quit-after 5`): exit 0, sem erros de script. O único erro no log é `mesh_get_surface_count / Parameter "m is null"`, artefato do renderizador dummy do modo headless (sem GPU) — os 12 MeshInstance3D da cena têm mesh atribuída (10 BoxMesh + 2 CylinderMesh, conferido).
- **APK Android exportado e assinado aqui**: `export/airline-empire.apk`, 23 MB, `apksigner verify` OK (esquemas v1/v2/v3, 1 assinante, keystore de debug local — NÃO commitar keystore). Contém `lib/arm64-v8a/libgodot_android.so` e os JSONs de dados em `assets/data/`.
- Workflows de CI documentados com fallback explícito quando ferramentas opcionais não existem.

### NÃO foi validado / limitações conhecidas

- **Nome do pacote do APK de teste**: o APK gerado aqui tem pacote `com.example.airlineempireidletycoon`, e não `com.airlineempire.idle`. Causa: na exportação sem Gradle, o Godot 4.3 ignora `config/package/unique_name` e deriva o pacote do nome do projeto — e também ignora `version_code`/`version_name` do preset (o APK local fica com versionCode 1 / 1.0.0 no manifesto; a versão real do jogo é `UpdateManager.VERSAO_ATUAL` e o `version.json`). O nome e a versão corretos só são aplicados no build com Gradle. O build com Gradle **não roda neste sandbox**: o Gradle Wrapper tenta baixar o Gradle 8.2 e as dependências (AGP/Kotlin) por HTTPS a partir da JVM, e o sandbox intercepta/bloqueia o tráfego TLS da JVM (falha de handshake SSL confirmada no log). Em uma máquina normal ou no GitHub Actions (com o preset já configurado para Gradle), o pacote sai correto. **O APK de teste instala e roda, mas NÃO use esse pacote para publicar na Play Store.**
- **AAB**: não foi gerado aqui (exige build Gradle, bloqueado no sandbox como acima).
- **Cena 3D**: os modelos da v0.1.1 são procedurais próprios (primitivas combinadas), não arte definitiva esculpida — a arte final continua prevista antes da 1.0.
- **Teste em aparelho Android real da v0.1.1**: o APK desta versão não foi instalado/testado em celular — jogabilidade, toque, câmera isométrica e desempenho em aparelho físico ainda precisam ser validados no celular do Maycon. (A v0.1 foi confirmada por ele no celular em 2026-12-11.)
- **OTA — o que NÃO foi testado de verdade**: a lógica da OTA foi validada headless com respostas fabricadas (versão nova/antiga, JSON inválido, redirecionamento 302, validação de tamanho, instalar sem pacote) e o caminho de falha de rede (sem internet no sandbox, o jogo continua normalmente). Mas o **download real do APK e o toque no instalador do Android não foram testados** — só serão confirmados no celular do Maycon, quando houver uma Release publicada. A primeira Release (v0.1.1) ainda não existe: ela é criada automaticamente pelo CI quando a tag `v0.1.1` for publicada, e o `version.json` aponta para o asset dela.
- **Repositório GitHub**: o projeto ainda **não foi subido** para `contasclaude1-hue/airline-empire-idle` (2026-12-11): o push falhou duas vezes com `403 Resource not accessible by integration` — a instalação do GitHub App da Muse não tem acesso de escrita a esse repositório. Para liberar, o dono precisa selecionar o repositório na instalação do app: https://github.com/apps/meta-muse-ai/installations/new. O repositório está **público** (não privado como pedido originalmente) — a visibilidade não foi alterada. Todos os arquivos para o push estão prontos (50 arquivos, ~194 KB, sem APK, sem keystore, sem `android/`).
- **Balanceamento**: os valores de custos, receitas e recompensas são estimativas iniciais e precisam de playtest.

## Licença

Projeto privado. Todos os nomes de aeronaves e aeroportos fictícios foram criados para este jogo; os aeroportos reais são referenciados apenas por nome, cidade e código IATA, que são dados públicos.
