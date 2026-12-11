# GitHub Setup — Airline Empire Idle

Passo a passo em pt-BR para criar o repositório, subir o projeto, ativar a CI, configurar segredos, publicar a primeira release e preparar a atualização OTA.

> **Repositório privado.** Não torne este repositório público sem revisar os arquivos: ele pode conter chaves, nomes de pacotes e planos internos.

## 1. Criar o repositório PRIVADO `airline-empire-idle`

1. Acesse <https://github.com/new>.
2. Em **Repository name**, digite `airline-empire-idle`.
3. Em **Description**, escreva algo como: "Jogo idle/tycoon de companhia aérea em Godot 4 — 3D isométrico, Android ARM64."
4. Selecione **Private**.
5. **Não** marque "Add a README file", ".gitignore" ou "Choose a license" — o projeto já tem README e os arquivos serão enviados por você.
6. Clique em **Create repository**.
7. Guarde a URL: `https://github.com/SEU-USUARIO/airline-empire-idle.git`.

## 2. Subir o projeto

No terminal, dentro da pasta `airline-empire-idle-godot`:

```bash
git init
git add .
git commit -m "v0.1: estrutura inicial, dados, UI e CI"
git branch -M main
git remote add origin https://github.com/SEU-USUARIO/airline-empire-idle.git
git push -u origin main
```

Confira no GitHub se os arquivos `data/`, `scripts/ui/`, `.github/workflows/` e os arquivos `.md` aparecem na branch `main`.

## 3. Ativar as Actions

1. No repositório, clique na aba **Actions**.
2. Se aparecer o botão **"I understand my workflows, go ahead and enable them"**, clique nele.
3. Os workflows `ci.yml` e `export-android.yml` passam a aparecer na lista.
4. Faça um commit qualquer (por exemplo, ajuste no README) e empurre para `main` para ver a primeira execução do CI.
5. Um selo verde significa que os JSONs passaram na validação e os arquivos obrigatórios existem.

## 4. Configurar os Secrets

Vá em **Settings → Secrets and variables → Actions → New repository secret** e crie:

| Secret | Para que serve | Como gerar |
|---|---|---|
| `ANDROID_KEYSTORE_BASE64` | Keystore de release codificado em base64, usado para assinar o AAB | Gere o keystore (abaixo) e rode `base64 -w 0 release.keystore` |
| `ANDROID_KEYSTORE_PASSWORD` | Senha do keystore | A senha que você definiu ao criar o keystore |
| `ANDROID_KEY_ALIAS` | Nome da chave dentro do keystore | Ex.: `airline-empire` |
| `ANDROID_KEY_PASSWORD` | Senha da chave | Pode ser igual à senha do keystore |

### Gerar o keystore (uma única vez, no seu computador)

```bash
keytool -genkeypair -v -keystore release.keystore \
  -alias airline-empire -keyalg RSA -keysize 2048 \
  -validity 10000
```

> **Nunca** suba o arquivo `release.keystore` nem as senhas para o repositório. Faça backup do keystore e das senhas em local seguro: sem ele, você não consegue atualizar o app na Play Store depois.

## 5. Primeira Release

1. No Godot, exporte o AAB de release localmente (ou aguarde o workflow de exportação).
2. No GitHub, clique em **Releases → Draft a new release**.
3. Em **Tag**, crie `v0.1.0` e marque **"Create new tag on publish"**.
4. Em **Release title**, escreva `v0.1.0 — Estrutura inicial`.
5. Descreva as mudanças (copie o conteúdo de `CHANGELOG.md` para a v0.1).
6. Arraste o arquivo `.aab` (e o `.apk`, se quiser) para a área de anexos.
7. Clique em **Publish release**.
8. A publicação da tag `v0.1.0` também dispara o workflow `export-android.yml`, que gera APK e AAB automaticamente e os anexa como artefatos da execução.

## 6. OTA (atualização sem reinstalar)

Este projeto ainda não tem servidor de OTA próprio. O caminho recomendado é:

1. **Atualização de conteúdo (sem novo APK)**: altere apenas os JSONs em `data/` e distribua o pacote de dados pelo seu servidor ou pela próxima release; o jogo baixa o pacote e recarrega os dados na abertura.
2. **Atualização de código (novo APK/AAB)**: suba a versão no `project.godot`, crie a tag (`v0.2.0`, `v0.3.0`...) e publique a release; o workflow gera os artefatos assinados.
3. **Na Play Store**: envie o AAB da release; os jogadores recebem a atualização automaticamente pela loja.
4. **Fora da loja (teste)**: distribua o APK gerado pelo workflow e oriente a instalação manual; o app verifica a versão no servidor e avisa quando houver uma mais nova (a implementar a partir da 0.4).

## Checklist final

- [ ] Repositório privado `airline-empire-idle` criado.
- [ ] Projeto enviado para a branch `main`.
- [ ] Actions ativadas e CI verde.
- [ ] Secrets do keystore configurados (sem segredos no código).
- [ ] Release `v0.1.0` publicada com AAB/APK.
- [ ] Backup do keystore guardado fora do repositório.
