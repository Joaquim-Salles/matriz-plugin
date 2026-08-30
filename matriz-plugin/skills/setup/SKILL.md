---
name: setup
description: >
  Configura o ambiente do plugin matriz do zero. Cria as pastas de workspace
  (~/workspace/companies/ e ~/workspace/personal/) e instala o comando 'matriz'
  no shell do usuario. Deve ser invocada quando o check-env.sh detectar ambiente
  incompleto, ou quando o usuario quiser reconfigurar o ambiente.

  TRIGGER when: check-env.sh reportou "SETUP NECESSARIO", "como instalo o matriz",
  "configurar ambiente", "setup do plugin", "primeiro uso", "comando matriz nao
  encontrado", "nao tenho pasta workspace".

  DO NOT TRIGGER when: ambiente ja esta configurado e usuario quer criar empresa
  (use /matriz:criar-empresa) ou entrar numa empresa existente (use /matriz:admin).
user-invocable: true
---

# /matriz:setup

Configura o ambiente completo do plugin para um usuario novo (ou reconfigura se
algo estiver faltando). Fluxo guiado, linguagem simples, sem jargao tecnico.

## Step 1 — Detectar o que falta

```bash
MISSING_COMPANIES=false
MISSING_PERSONAL=false
MISSING_SHELL_FN=false

[ ! -d "$HOME/workspace/companies" ] && MISSING_COMPANIES=true
[ ! -d "$HOME/workspace/personal"  ] && MISSING_PERSONAL=true
type matriz &>/dev/null 2>&1 || MISSING_SHELL_FN=true
```

Se NADA faltar: informar ao usuario que o ambiente ja esta completo e encerrar.

```
Tudo certo! Seu ambiente ja esta configurado:
  ✅ ~/workspace/companies/
  ✅ ~/workspace/personal/
  ✅ comando 'matriz' disponivel no shell
```

## Step 2 — Apresentar diagnostico e pedir confirmacao

Montar lista do que foi encontrado vs o que falta. Apresentar via `AskUserQuestion`:

```
Ola! Vou configurar o ambiente do plugin matriz.

Situacao atual:
  {✅ ou ❌} Pasta ~/workspace/companies/   (onde ficam suas empresas de IA)
  {✅ ou ❌} Pasta ~/workspace/personal/    (sua area pessoal)
  {✅ ou ❌} Comando 'matriz' no terminal   (abre Claude no projeto certo)

Posso criar o que falta agora?
  1. Sim, configurar tudo
  2. Nao, quero cancelar
```

Se o usuario cancelar: encerrar sem fazer nada.

## Step 3 — Criar pastas de workspace

Se `MISSING_COMPANIES=true` ou `MISSING_PERSONAL=true`:

```bash
mkdir -p "$HOME/workspace/companies"
mkdir -p "$HOME/workspace/personal"
```

Confirmar ao usuario: `✅ Pastas criadas em ~/workspace/`

## Step 4 — Instalar o comando 'matriz' no shell

Se `MISSING_SHELL_FN=false`: pular este step.

### 4a. Detectar shell do usuario

```bash
SHELL_CONFIG=""
SHELL_NAME=$(basename "$SHELL")

case "$SHELL_NAME" in
  zsh)  SHELL_CONFIG="$HOME/.zshrc" ;;
  bash) SHELL_CONFIG="$HOME/.bashrc" ;;
  *)    SHELL_CONFIG="" ;;
esac
```

Se shell desconhecido: apresentar via `AskUserQuestion`:

```
Qual terminal voce usa?
  1. zsh (padrao no Mac)
  2. bash
  3. Outro (vou mostrar o que copiar manualmente)
```

### 4b. Detectar path do plugin instalado

```bash
# Versao mais recente instalada no cache
PLUGIN_CACHE="$HOME/.claude/plugins/cache/thaleslaray-matriz/matriz"
if [ -d "$PLUGIN_CACHE" ]; then
  LATEST_VERSION=$(ls -v "$PLUGIN_CACHE" | tail -1)
  SCRIPT_PATH="$PLUGIN_CACHE/$LATEST_VERSION/scripts/matriz.sh"
else
  SCRIPT_PATH=""
fi
```

### 4c. Verificar se ja tem source no config

```bash
if grep -q "matriz.sh" "$SHELL_CONFIG" 2>/dev/null; then
  # Ja tem uma linha de source — pode ser versao antiga
  OLD_LINE=$(grep "matriz.sh" "$SHELL_CONFIG")
  # ... ver 4d
fi
```

### 4d. Montar linha de source e apresentar

**Se `SCRIPT_PATH` existe** (plugin instalado via marketplace):

```bash
SOURCE_LINE="source \"$SCRIPT_PATH\""
```

**Se plugin nao foi encontrado no cache** (raro — plugin instalado mas cache diferente):

```bash
SOURCE_LINE='# Substitua {VERSION} pela versao instalada do plugin:
# source "$HOME/.claude/plugins/cache/thaleslaray-matriz/matriz/{VERSION}/scripts/matriz.sh"'
```

Apresentar via `AskUserQuestion`:

```
Para o comando 'matriz' funcionar no terminal, preciso adicionar uma linha
ao seu {SHELL_CONFIG}.

Linha que vou adicionar:
  {SOURCE_LINE}

Posso adicionar automaticamente?
  1. Sim, adicionar (recomendado)
  2. Nao, quero copiar e colar manualmente
```

### 4e. Adicionar ao arquivo de config (se usuario escolheu opcao 1)

Verificar se ja existe linha anterior de matriz.sh no arquivo. Se existir, remover
a antiga antes de adicionar a nova (evita duplicatas).

```bash
# Remover linha antiga se existir
if grep -q "matriz.sh" "$SHELL_CONFIG" 2>/dev/null; then
  # Criar temp sem a linha antiga
  grep -v "matriz.sh" "$SHELL_CONFIG" > "${SHELL_CONFIG}.tmp"
  mv "${SHELL_CONFIG}.tmp" "$SHELL_CONFIG"
fi

# Adicionar nova linha
cat >> "$SHELL_CONFIG" <<EOF

# Plugin matriz — comando de navegacao de workspace
$SOURCE_LINE
EOF
```

Confirmar: `✅ Adicionado ao {SHELL_CONFIG}`

### 4f. Se usuario escolheu copiar manualmente (opcao 2)

Mostrar instrucao clara:

```
Adicione esta linha ao seu {SHELL_CONFIG}:

  {SOURCE_LINE}

Depois rode no terminal:
  source {SHELL_CONFIG}
```

## Step 5 — Instrucao de ativacao

O shell atual **nao recarrega automaticamente** apos editar o config. Informar:

```
✅ Configuracao completa!

Para ativar o comando 'matriz' agora:
  1. Abra um novo terminal (ou aba), OU
  2. No terminal atual, rode: source {SHELL_CONFIG}

Depois disso, voce pode digitar 'matriz' para navegar entre seus projetos
e abrir o Claude no projeto certo automaticamente.

Proximos passos:
  - Criar primeira empresa: /matriz:criar-empresa
  - Ver seus projetos existentes: /matriz:admin
```

## Tratamento de erros

### Permissao negada ao criar pasta

```
Nao consegui criar a pasta. Tente rodar manualmente:
  mkdir -p ~/workspace/companies ~/workspace/personal
```

### Config de shell nao encontrado

Se `SHELL_CONFIG` esta vazio ou arquivo nao existe:

```
Nao encontrei seu arquivo de configuracao de shell automaticamente.

Onde fica o seu arquivo de configuracao?
  1. ~/.zshrc   (zsh — padrao Mac)
  2. ~/.bashrc  (bash)
  3. ~/.profile (outros)
  4. Nao sei — me ajuda
```

### Plugin nao encontrado no cache

Se `$SCRIPT_PATH` nao existe (cache vazio ou plugin nao instalado):

```
Nao encontrei o plugin instalado em ~/.claude/plugins/cache/.

Voce ja instalou o plugin? Se sim, rode:
  /plugin marketplace update thaleslaray-matriz
  /reload-plugins

Depois rode /matriz:setup novamente.
```
