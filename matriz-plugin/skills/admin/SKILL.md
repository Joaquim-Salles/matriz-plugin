---
name: admin
description: >
  Painel administrativo do portfólio do fundador. Lista TODOS os times de agentes —
  empresas comerciais em ~/workspace/companies/ E EUpresas pessoais em
  ~/workspace/personal/ — permite selecionar um, marca como ativo, e oferece menu
  com 4 ações (dashboard, diagnóstico, contratar, sincronizar). Entry point primário
  do dia a dia — antes de qualquer trabalho específico, o fundador usa /matriz:admin
  pra "entrar" no time desejado (comercial ou pessoal).

  TRIGGER when: "qual empresa?", "entra no iautomate", "mostra minhas empresas",
  "quero trabalhar em X", "painel de empresas", "admin empresas", "minha eupresa",
  "entrar na vida pessoal", "qual time?".

  DO NOT TRIGGER when: o fundador está querendo CRIAR (use /matriz:criar-empresa
  para comercial ou /matriz:criar-eupresa para pessoal), ou quando já está dentro
  do contexto de um time e quer fazer outra ação.
user-invocable: true
disable-model-invocation: true
argument-hint: "[slug-da-empresa ou vazio pra listar]"
---

# /matriz:admin

Painel administrativo. Lista empresas, entra numa, marca ativa, oferece menu.

## Quando usar

- Começo de sessão, quer decidir onde trabalhar hoje
- Perdeu contexto e quer "voltar pra uma empresa específica"
- Quer escolher uma ação operacional (dashboard, contratar, sincronizar, etc.)

## Paths fixos

```
WORKSPACE_ROOT     = ~/workspace
COMPANIES_DIR      = ~/workspace/companies/   (empresas comerciais)
PERSONAL_DIR       = ~/workspace/personal/    (EUpresas pessoais)
EMPRESA_ATIVA_DIR  = ~/.claude/empresa-ativa.d/    (estado per-sessão, v4.5.0+)
EMPRESA_ATIVA      = ~/.claude/empresa-ativa       (legado, fallback de leitura)
```

**Por que estado per-sessão (v4.5.0):** múltiplas sessões Claude Code em paralelo (ex: uma em `companies/escola-automacao`, outra em `personal/thales`) escreviam no mesmo arquivo `~/.claude/empresa-ativa` e se sobrescreviam. Resultado real observado: vazamento de empresa pessoal pra comercial e vice-versa. Solução: 1 arquivo por sessão, chave = session UUID que o próprio Claude Code escreve em `~/.claude/projects/<slug>/<uuid>.jsonl`.

## Helper de empresa ativa (inline em todo bloco Bash)

Skills que precisam ler/escrever a empresa ativa **devem** colar este snippet no início do bloco Bash. Não dá pra externalizar via `source` porque o cache do plugin pode estar em diferentes paths e Claude Code não expõe `CLAUDE_PLUGIN_ROOT` consistentemente em Bash calls.

```bash
# Helper per-sessão — chave = session UUID do Claude Code
empresa_session_key() {
  local pid=$$ claude_pid="" cmd="" exe_base=""
  for _ in 1 2 3 4 5 6 7 8; do
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
    [ -z "$pid" ] || [ "$pid" = "0" ] || [ "$pid" = "1" ] && break
    cmd=$(ps -o command= -p "$pid" 2>/dev/null)
    exe_base=$(basename "$(echo "$cmd" | awk '{print $1}')" 2>/dev/null)
    if [ "$exe_base" = "claude" ]; then
      claude_pid="$pid"
    elif [ "$exe_base" = "node" ] && echo "$cmd" | grep -q "/claude"; then
      claude_pid="$pid"
    fi
  done
  if [ -z "$claude_pid" ]; then
    echo "fallback-noclaude-$$-$(date +%s)"; return
  fi
  local cwd
  cwd=$(lsof -p "$claude_pid" 2>/dev/null | awk '$4=="cwd"{print $NF; exit}')
  if [ -z "$cwd" ]; then echo "fallback-nocwd-$claude_pid"; return; fi
  local slug proj_dir recent
  slug=$(echo "$cwd" | sed 's|/|-|g')
  proj_dir="$HOME/.claude/projects/$slug"
  [ ! -d "$proj_dir" ] && { echo "fallback-noproj-$claude_pid"; return; }
  recent=$(ls -t "$proj_dir"/*.jsonl 2>/dev/null | head -1)
  [ -z "$recent" ] && { echo "fallback-empty-$claude_pid"; return; }
  basename "$recent" .jsonl
}

empresa_ativa_get() {
  local key file
  key=$(empresa_session_key)
  file="$HOME/.claude/empresa-ativa.d/$key"
  if [ -f "$file" ]; then cat "$file"
  elif [ -f "$HOME/.claude/empresa-ativa" ]; then cat "$HOME/.claude/empresa-ativa"
  fi
}

empresa_ativa_set() {
  local path="$1" key
  key=$(empresa_session_key)
  mkdir -p "$HOME/.claude/empresa-ativa.d"
  echo "$path" > "$HOME/.claude/empresa-ativa.d/$key"
}
```

**Quando NÃO precisa do helper:** scripts Python usam `_session_helper.py` (ver `skills/contratar/scripts/_session_helper.py`). Skill que só lê path absoluto direto não precisa do helper se já recebe o path como argumento.

---

## Fluxo

### Fase 1 — Verificar workspace

**Antes de listar, fazer cleanup-de-órfãos** em `~/.claude/empresa-ativa.d/` — remove entradas cuja sessão Claude Code não está mais viva. Custo trivial; mantém o diretório enxuto sem cron externo.

```bash
# Cleanup de órfãos: remove arquivos cuja chave (UUID ou fallback) não tem
# sessão Claude Code correspondente viva.
if [ -d "$HOME/.claude/empresa-ativa.d" ]; then
  # UUIDs vivos = todos os jsonls em ~/.claude/projects/
  live_uuids=$(find "$HOME/.claude/projects" -name "*.jsonl" -type f 2>/dev/null \
               | xargs -n1 basename 2>/dev/null \
               | sed 's|\.jsonl$||' \
               | sort -u)
  now=$(date +%s)
  for f in "$HOME/.claude/empresa-ativa.d"/*; do
    [ -f "$f" ] || continue
    key=$(basename "$f")
    case "$key" in
      fallback-*)
        # Remove fallbacks com mais de 24h
        mtime=$(stat -f %m "$f" 2>/dev/null || stat -c %Y "$f" 2>/dev/null)
        [ -n "$mtime" ] && [ $((now - mtime)) -gt 86400 ] && rm -f "$f"
        ;;
      *)
        # UUID: remove se não está mais em projects/
        echo "$live_uuids" | grep -qx "$key" || rm -f "$f"
        ;;
    esac
  done
fi
```

Listar conteudo de AMBOS os diretorios:

```bash
ls -la ~/workspace/companies/ 2>/dev/null
ls -la ~/workspace/personal/ 2>/dev/null
```

Se NENHUM dos dois existe (ou ambos vazios sem subpastas validas):

```
⚠️ Workspace não inicializado.

Não há empresas comerciais (~/workspace/companies/) nem EUpresas pessoais
(~/workspace/personal/). Crie a primeira:

  /matriz:criar-empresa "<nome>"      (empresa comercial)
  /matriz:criar-eupresa <primeiro-nome>  (empresa pessoal)
```

Encerrar. Admin não cria estrutura — responsabilidade do criar-empresa / criar-eupresa.

### Fase 2 — Listar empresas + EUpresas (com display name humano)

Listar de ambos os diretórios e ler o `name:` do frontmatter de cada `company.md` pra mostrar nome humano. **Em EUpresas (scope: personal), strip prefixo "EUpresa do/da "** — UI mostra só "Thales" em vez de "EUpresa do Thales", mas o `name:` formal continua no source of truth.

**Bug histórico evitado:** o helper como `function shell` falhou no sandbox do Claude Code Bash tool — `basename` e `awk` não foram resolvidos via PATH dentro de function. Solução: loop direta `for path in .../*/` + parameter expansion (`${path##*/}` em vez de basename) + path absoluto pra awk (`/usr/bin/awk`).

```bash
> /tmp/admin-empresas.tsv

# Comerciais — display name = name: do frontmatter, sem strip
for path in "$HOME"/workspace/companies/*/; do
  [ -d "$path" ] || continue
  slug="${path%/}"; slug="${slug##*/}"
  name=""
  if [ -f "$path/.claude/company.md" ]; then
    name=$(/usr/bin/awk '/^---$/{c++; next} c==1 && /^name:/{sub(/^name: */, ""); gsub(/^"|"$/, ""); print; exit}' "$path/.claude/company.md")
  fi
  [ -z "$name" ] && name="$slug"
  printf "comercial|%s|%s\n" "$slug" "$name" >> /tmp/admin-empresas.tsv
done

# Pessoais (EUpresas) — strip prefixo "EUpresa do/da "
for path in "$HOME"/workspace/personal/*/; do
  [ -d "$path" ] || continue
  slug="${path%/}"; slug="${slug##*/}"
  name=""
  if [ -f "$path/.claude/company.md" ]; then
    name=$(/usr/bin/awk '/^---$/{c++; next} c==1 && /^name:/{sub(/^name: */, ""); gsub(/^"|"$/, ""); print; exit}' "$path/.claude/company.md")
  fi
  [ -z "$name" ] && name="$slug"
  # Strip prefixo case-insensitive "EUpresa do " ou "EUpresa da " (ou variações)
  name=$(echo "$name" | /usr/bin/sed -E 's/^[Ee][Uu]presa d[oa] //')
  # Capitaliza primeira letra (pra slugs minúsculos virarem nome próprio quando fallback)
  name="$(echo ${name:0:1} | /usr/bin/tr '[:lower:]' '[:upper:]')${name:1}"
  printf "pessoal|%s|%s\n" "$slug" "$name" >> /tmp/admin-empresas.tsv
done

# Contar
COMPANIES_COUNT=$(/usr/bin/awk -F'|' '$1=="comercial"' /tmp/admin-empresas.tsv | /usr/bin/wc -l | /usr/bin/tr -d ' ')
PERSONAL_COUNT=$(/usr/bin/awk -F'|' '$1=="pessoal"' /tmp/admin-empresas.tsv | /usr/bin/wc -l | /usr/bin/tr -d ' ')
TOTAL=$((COMPANIES_COUNT + PERSONAL_COUNT))

/bin/cat /tmp/admin-empresas.tsv
echo "TOTAL=$TOTAL · COMERCIAIS=$COMPANIES_COUNT · PESSOAIS=$PERSONAL_COUNT"
```

Tipo é inferido pelo path: `companies/X` → 📊 Comercial, `personal/X` → 🏠 Pessoal. Display name vem do frontmatter `name:` em `.claude/company.md` (com strip de "EUpresa do/da " em pessoal); se ausente, fallback pro slug com primeira letra maiúscula.

### Fase 3 — Roteamento baseado em $TOTAL

- **`$TOTAL = 0`** → Caso A (tudo vazio, encerrar)
- **`$TOTAL = 1`** → Caso B (entrada única, pular menu de seleção)
- **`$TOTAL ≥ 2`** → Caso C (menu unificado ou argumento)

#### Caso A — Zero entradas

```
📋 Workspace vazio.

Pra criar a primeira:
  /matriz:criar-empresa "<nome>"      (comercial)
  /matriz:criar-eupresa <primeiro-nome>  (pessoal)
```

Encerrar.

#### Caso B — 1 entrada (companies OU personal)

Identificar qual e onde está, usando o **display name** lido do frontmatter:

```
📋 Entrada única: {display_name} ({tipo: 📊 Comercial | 🏠 Pessoal})
```

Pular pra Fase 4 com `{path}` apontando pro diretório correto.

#### Caso C — N entradas (`$TOTAL ≥ 2`) OU argumento passado

**Se argumento `{slug}` foi passado:**
- Procurar primeiro em `~/workspace/companies/{slug}` — se existe, usar
- Senão, procurar em `~/workspace/personal/{slug}` — se existe, usar
- Se em nenhum, erro: "slug não encontrado em companies/ nem personal/"

**Senão, fluxo em 2 partes — primeiro lista bonita em texto, depois `AskUserQuestion` com labels limpas:**

**Parte 1 — texto markdown ANTES do AskUserQuestion** (renderiza bonito no terminal):

```
**Qual time?**

📊 Comercial:
  · Escola de Automação
  · IAutomate

🏠 Pessoal:
  · EUpresa do Thales
  · EUpresa da Dany
```

Render esse bloco usando os display names lidos da Fase 2 (`/tmp/admin-empresas.tsv`).

**Parte 2 — `AskUserQuestion` com labels = display names puros** (sem emoji, sem repetir tipo na description — o contexto já tá no texto acima):

```
question: "Qual time?"
header:   "Empresa"
options:
  - label: "Escola de Automação"  description: "📊 Comercial"
  - label: "EUpresa do Thales"    description: "🏠 Pessoal"
  ...
```

**Mapping label → slug:** quando user escolher uma opção (ex: "Escola de Automação"), procurar no `/tmp/admin-empresas.tsv` a linha com esse display name e extrair `slug` + `tipo` pra montar `EMPRESA_PATH` na Fase 4.

```bash
ESCOLHA="Escola de Automação"  # vem da resposta do AskUserQuestion
LINHA=$(grep -F "|$ESCOLHA" /tmp/admin-empresas.tsv | head -1)
TIPO=$(echo "$LINHA" | cut -d'|' -f1)   # comercial | pessoal
SLUG=$(echo "$LINHA" | cut -d'|' -f2)
[ "$TIPO" = "comercial" ] && EMPRESA_PATH="$HOME/workspace/companies/$SLUG" || EMPRESA_PATH="$HOME/workspace/personal/$SLUG"
```

Limite: 4 opções por `AskUserQuestion`. Se `$TOTAL` > 4, ordenar todas (companies + personal misturadas) por mtime do diretório e mostrar as 4 mais recentes. User digita slug ou nome via "Other" pra acessar outras (a busca aceita ambos via `grep -i`).

### Fase 4 — Marcar entrada ativa

Claude Code v2.1.x reseta o cwd entre Bash calls — `cd` não persiste. Estado vive em arquivo per-sessão (v4.5.0+):

```bash
# Determinar path completo baseado em onde o slug foi achado
if [ -d "$HOME/workspace/companies/{slug}" ]; then
  EMPRESA_PATH="$HOME/workspace/companies/{slug}"
elif [ -d "$HOME/workspace/personal/{slug}" ]; then
  EMPRESA_PATH="$HOME/workspace/personal/{slug}"
fi

# Usa o helper inline (ver "Helper de empresa ativa" no topo deste SKILL.md)
empresa_ativa_set "$EMPRESA_PATH"
```

Skills de empresa leem esse arquivo no início de cada Bash call usando o mesmo helper:
`ACTIVE=$(empresa_ativa_get)`. O helper resolve a chave per-sessão (UUID do Claude Code) e cai pro arquivo legado `~/.claude/empresa-ativa` se a chave não tem entrada (compat com sessões antigas).

O path armazenado é absoluto e completo — skills downstream não precisam saber se é comercial ou pessoal, só usam o path.

### Fase 5 — Menu de ações

`AskUserQuestion` com 4 opções (sem verificações pesadas antes — sync check
vira ação opcional, não default):

```
O que quer fazer na {empresa}?
  1. Ver dashboard          — status + time + alertas (leve, local)
  2. Diagnóstico            — identifica gaps e sugere próximos passos
  3. Contratar              — adicionar especialista ao time
  4. Sincronizar            — checar git remote (behind/ahead/diverged)
```

Baseado na resposta, executar a **Ação** correspondente. Se o user escolher
"Other" e digitar outra coisa, interpretar como pedido livre e responder.

---

## Ações

### Ação 1 — Ver dashboard

Ler arquivos via `Read` usando o path da entrada ativa (companies/ ou personal/):

```bash
ACTIVE=$(empresa_ativa_get)
```

Arquivos a ler:
```
$ACTIVE/.claude/company.md
$ACTIVE/.claude/employees.json
$ACTIVE/.claude/ops/alerts.yaml          (se existir)
$ACTIVE/.claude/CLAUDE.md                (se existir)
$ACTIVE/.claude/brand/family.md          (so EUpresa, se existir)
$ACTIVE/.claude/domains/                 (so EUpresa, se existir)
```

**Detectar tipo:** ler `scope` no frontmatter de `company.md`. Se `scope: personal` → EUpresa. Senão → empresa comercial.

Montar painel **adaptado ao tipo**:

**Comercial (default):**
```
📊 {NOME_EMPRESA}

{resumo de 1-2 linhas extraído de company.md — missão/proposta}

👥 Time ({N} funcionários):
  - LIA (RH director, opus)
  - Renata (Meta Ads manager, sonnet)
  ...

⚠️ Alertas ({N} críticos, {N} avisos):
  - [crítico] {alerta mais importante}

📍 Path: {ACTIVE}/

Próximas ações sugeridas:
  /matriz:status · /matriz:diagnostico · /matriz:contratar · /matriz:ops
```

**Pessoal (EUpresa, scope: personal):**
```
🏠 EUpresa do {nome}

{resumo de 1-2 linhas extraído de company.md}

👥 Time ({N} assessores):
  - LIA (RH director, opus)
  - {Nutri} (health, sonnet)
  - {Secretária} (agenda, sonnet)
  ...

🌐 Domínios ativos ({N}):
  - finance     (owner: {assessor ou null})
  - health      (owner: {assessor ou null})
  - ...

📋 Tarefas abertas: {N} (em {dominios}) — ler tasks.yaml se existir

⚠️ Alertas ({N} críticos, {N} avisos):
  - [crítico] {alerta — ex: vencimento IPTU}

📍 Path: {ACTIVE}/

Próximas ações sugeridas:
  /matriz:status · /matriz:diagnostico · /matriz:contratar · /matriz:ops
```

Encerrar.

### Ação 2 — Diagnóstico

Invocar via `Skill(skill="empresa:diagnostico")`. Diagnóstico roda em cima da
empresa ativa (lê `~/.claude/empresa-ativa`).

### Ação 3 — Contratar

Invocar via `Skill(skill="empresa:contratar")`. Também opera sobre empresa ativa.

### Ação 4 — Sincronizar

Sub-fluxo de verificação de sync com github. Só roda quando user escolhe.

#### 4a — Detectar estado

```bash
cd "$(empresa_ativa_get)"

HAS_REMOTE=$(git remote 2>/dev/null | grep -c origin)

if [ "$HAS_REMOTE" = "0" ]; then
  STATE="no-remote"
else
  git fetch origin --quiet 2>/dev/null

  LOCAL=$(git rev-parse HEAD 2>/dev/null)
  # --verify suprime echo da ref inválida no stdout (sem --verify, rev-parse
  # de ref inexistente imprime a string + exit non-zero; 2>/dev/null só
  # captura stderr, então $REMOTE fica poluído com "origin/master\n<hash>").
  REMOTE=$(git rev-parse --verify origin/master 2>/dev/null || git rev-parse --verify origin/main 2>/dev/null)
  BASE=$(git merge-base HEAD "$REMOTE" 2>/dev/null)

  if [ -z "$REMOTE" ]; then
    STATE="no-remote-branch"
  elif [ "$LOCAL" = "$REMOTE" ]; then
    STATE="synced"
  elif [ "$LOCAL" = "$BASE" ]; then
    STATE="behind"
  elif [ "$REMOTE" = "$BASE" ]; then
    STATE="ahead"
  else
    STATE="diverged"
  fi
fi
```

#### 4b — Traduzir commits técnicos → linguagem humana

Nunca expor git/commit/hash/branch. Traduzir conventional commits pra ações
de negócio.

Pegar últimos N commits relevantes:

```bash
# Commits no remote que local não tem (quando behind):
git log HEAD..origin/master --format="%h|%s|%an|%ar"

# Commits locais que remote não tem (quando ahead):
git log origin/master..HEAD --format="%h|%s|%an|%ar"
```

Tabela de tradução:

| Padrão conventional | Tradução humana |
|---|---|
| `feat(team): hire {X}` ou `feat(team): contratar {X}` | "Contratou {X} no time" |
| `feat(team): fire {X}` ou `feat(team): dispensar {X}` | "Dispensou {X}" |
| `feat(skill): {X}` | "Criou a habilidade {X}" |
| `feat(brand): {X}` | "Adicionou {X} à marca" |
| `fix(brand): {X}` | "Corrigiu {X} na marca" |
| `fix(skill): {X}` ou `fix({nome-skill}): {X}` | "Corrigiu a skill {nome}: {X}" |
| `fix(team): {X}` | "Corrigiu dados do funcionário {X}" |
| `refactor(brand): {X}` | "Reorganizou {X} na marca" |
| `refactor(ops): {X}` | "Reorganizou dados operacionais ({X})" |
| `docs: {X}` ou `docs({scope}): {X}` | "Atualizou documentação: {X}" |
| `chore: {X}` | "Ajuste técnico" (sem detalhe — é ruído) |
| `feat: {X}` (sem scope) | "Nova funcionalidade: {X}" |
| `fix: {X}` (sem scope) | "Correção: {X}" |
| **Outro** (não reconhecido) | Mostra a descrição sem prefixo |

Se descrição for genérica (`update`, `wip`, <10 chars), avisar no fim que
detalhes estão pouco claros.

Traduzir tempo relativo do git ("2 hours ago") pra PT-BR: "há 2 horas",
"ontem", "há 3 dias", etc.

#### 4c — Mostrar estado + ação

**Estado: synced**

```
✅ {NOME} já está sincronizado com online.
```

Encerrar.

**Estado: behind**

```
📬 Tem mudanças novas na {empresa} feitas em outra máquina:

  • {tradução do commit 1} ({tempo}, por {autor})
  • ...

Quer trazer essas mudanças?
  1. Sim, atualizar agora
  2. Só me mostra o que mudou com detalhes
  3. Depois eu decido — continuar sem atualizar
```

Se **1**: `git pull origin master --rebase` + "✅ Atualizado."
Se **2**: `git show --stat {hash}` com tradução → volta ao menu.
Se **3**: continua sem pull.

**Estado: ahead**

```
📤 Você fez mudanças aqui que ainda não estão salvas online:

  • {tradução commit 1}
  • ...

Salvar online agora?
  1. Sim, salvar
  2. Depois eu faço — continuar
```

Se **1**: `git push origin master` + "✅ Salvo online."
Se **2**: continua.

**Estado: diverged**

```
⚠️ Você e outra pessoa mexeram na empresa ao mesmo tempo.

  Você mexeu em: {lista de arquivos só-locais}
  Em outra máquina mexeram em: {lista de arquivos só-remotes}

  1. Me ajuda a juntar (vou tentar automático)
  2. Eu resolvo sozinho (me dá os comandos)
  3. Continuar mesmo assim sem resolver (não recomendado)
```

Se **1**: `git pull origin master --rebase`. Se conflict: listar arquivos
conflituosos em linguagem humana e pedir edição manual.
Se **2**: mostrar comandos git exatos.
Se **3**: avisar risco e continuar.

**Estado: no-remote / no-remote-branch**

```
ℹ️ Esta empresa só existe nesta máquina (ainda não tá salva online).

Quer deixar ela salva online?
  1. Sim, configurar agora
  2. Não, só aqui mesmo — continuar
```

Se **1**: subfluxo de setup de remote (mesma lógica do Step 8 de
`/matriz:criar-empresa` — 3 opções de URL: SSH / HTTPS / colar outra).
Se **2**: continua sem remote.

---

## Tratamento de erros

### Entrada selecionada tem estrutura quebrada

Se `.claude/company.md` e `.claude/employees.json` não existem numa pasta que
aparece em `companies/` ou `personal/`:

```
⚠️ Pasta {slug} encontrada mas sem .claude/ válido.

Isso pode ser:
  - Empresa/EUpresa meia-criada (criar-empresa ou criar-eupresa interrompido)
  - Pasta residual (backup, archive)

Opções:
  1. Retomar criação:
     /matriz:criar-empresa (se em companies/)
     /matriz:criar-eupresa (se em personal/)
  2. Ignorar essa pasta e escolher outra
```

### Mais de N entradas listadas

Admin limita menu a 4 opções (limite do `AskUserQuestion`). Se `$TOTAL` > 4:

- Ordenar TODAS (companies + personal misturadas) por mtime do diretório, pegar as 4 mais recentes
- Avisar: "Você tem {TOTAL} entradas ({COMPANIES_COUNT} comerciais + {PERSONAL_COUNT} pessoais). Mostrando as 4 mais recentes. Pra entrar direto em outra, rode: `/matriz:admin {slug}`"
- User pode usar "Other" no menu pra digitar o slug

---

## Regras de ouro

1. **Read-only no fluxo principal** — Fases 1-5 nunca criam/editam empresa.
   Só a Ação 4 (Sincronizar) modifica estado (git pull/push/remote add).
2. **Não redundar criar-empresa** — se estrutura não existe, apontar pra quem cria.
3. **Menu antes de dashboard** — oferecer escolha rápido, não forçar briefing.
4. **Defaults sensatos** — 1 empresa → entrar direto, zero → redirecionar.
5. **Argumento aceita shortcut** — `/matriz:admin iautomate` pula o menu de seleção
   (mas continua oferecendo o menu de ações depois).
6. **Sync não é default** — network call só roda quando user pedir explicitamente.

---

## Estado final esperado

Após execução bem-sucedida:

```
No Claude Code session (v4.5.0+):
  - ~/.claude/empresa-ativa.d/<session-uuid> contém o path absoluto da entrada
    selecionada (1 arquivo por sessão Claude Code rodando em paralelo).
    O <session-uuid> é o UUID que o próprio Claude Code escreve em
    ~/.claude/projects/<slug>/<uuid>.jsonl.
  - Se user escolheu "Dashboard": painel exibido (formato adaptado ao tipo:
    comercial mostra plataformas/alertas; pessoal mostra domínios/tasks)
  - Se user escolheu ação operacional: skill correspondente invocada
    (/matriz:diagnostico, /matriz:contratar, ou sub-fluxo de sync)
  - Próximas skills de empresa usam empresa_ativa_get (helper inline)
    que resolve a chave per-sessão e cai pro legado se necessário.

Fora do Claude Code:
  - Nada foi criado/editado além de ~/.claude/empresa-ativa.d/<key>
    (1 linha + cleanup automático de órfãos no próximo /matriz:admin)
  - Arquivo legado ~/.claude/empresa-ativa fica intocado se já existir —
    leitura cai nele como fallback se a chave per-sessão não tem entrada
  - Entrada continua no mesmo estado em
    ~/workspace/companies/{slug}/ ou ~/workspace/personal/{slug}/
  - Exceção: se user escolheu "Sincronizar", git pull/push pode ter rodado
```
