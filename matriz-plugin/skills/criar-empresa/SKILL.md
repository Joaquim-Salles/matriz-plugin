---
name: criar-empresa
description: >
  Cria uma empresa de IA do zero ou modifica uma existente. Entrevista o fundador
  ou raspa URLs, gera brand/ (voz, produtos, publico), cria company.md,
  employees.json e o primeiro agente (RH). Se ja existir uma empresa, oferece
  aproveitar dados, modificar (produto, voz, publico), ou comecar do zero.

  TRIGGER when: "criar empresa", "começar empresa nova", "setup de nova empresa
  de IA", "modificar brand da empresa", "atualizar produto/público/voz", "cadê
  minha empresa?" (quando employees.json nao existe).

  DO NOT TRIGGER when: empresa ja existe e user quer gerenciar (use /matriz:admin),
  contratar funcionário (use /matriz:contratar), ou operações do dia-a-dia
  (use skills específicas).
user-invocable: true
argument-hint: "[nome da empresa]"
---

# /criar-empresa

Cria uma empresa de IA com brand foundation rico e estado operacional inicial.
Adapta-se ao que o fundador traz: se tem URLs, escaneia primeiro. Se nao, entrevista.

## Step 0: Verificar estado existente e progresso

Antes de qualquer coisa, verificar DUAS coisas:

### 0a. Progresso anterior (retomar se existir)

Ler `.claude/criar-empresa-progress.json`. Se existir:
- Retomar do primeiro step com status "pending"
- NAO repetir steps "done"
- Informar: "Retomando criacao da empresa. Ultimo step concluido: {step}."

Se NAO existir, continuar para 0b.

### 0b. Dados existentes

1. Ler `.claude/company.md` (existe?)
2. Ler `.claude/brand/` (quais arquivos existem?)
3. Ler `.claude/employees.json` (existe? quantos funcionarios?)

### Se NADA existe → prosseguir para Step 1 normalmente.

### Se encontrou dados → apresentar e perguntar via AskUserQuestion:

```
Encontrei dados existentes:
  company.md: "{nome da empresa}"
  brand/: {lista dos arquivos existentes} ({N}/6 completo)
  employees.json: {N} funcionarios ({nomes})

Quer:
  1. Aproveitar tudo e so preencher os gaps
  2. Modificar — atualizar dados da empresa ou de um produto
  3. Comecar do zero (dados atuais viram backup em .claude/backup-{data}/)
```

### Opcao 1 — Aproveitar e preencher gaps:
- Ler TODOS os arquivos existentes
- Identificar o que falta (brand/ incompleto, dados vazios, etc.)
- Pular para Step 2A ou 2B apenas para os gaps
- Manter tudo que ja existe

### Opcao 2 — Modificar:
Perguntar via AskUserQuestion:

```
O que quer modificar?
  1. Dados da empresa (company.md)
  2. Um produto (adicionar, editar ou remover em brand/products.md)
  3. Publico-alvo (brand/audience.md)
  4. Voz e tom (brand/voice.md)
  5. Perfil do fundador (brand/founder.md)
  6. Stack de ferramentas (brand/stack.md)
```

Para cada opcao:
- Ler o arquivo atual e mostrar o conteudo resumido ao fundador
- Perguntar o que quer mudar (AskUserQuestion)
- Aplicar a mudanca e confirmar
- Se for produto: listar os produtos existentes e perguntar se quer editar um ou adicionar novo

### Opcao 3 — Comecar do zero:
- Mover `.claude/` inteiro para `.claude/backup-{data-YYYYMMDD}/`
- Prosseguir para Step 1 como se nao existisse nada

---

## Step 0c: Bootstrap do workspace (se primeira empresa)

**Antes de coletar qualquer dado, garantir que a estrutura de workspace existe.**

### Verificar

```bash
test -d ~/workspace/companies
```

### Se NÃO existir → bootstrap guiado

Usar `AskUserQuestion`:

```
Primeira empresa? Vou organizar teu workspace:

  ~/workspace/personal/    (tuas coisas pessoais)
  ~/workspace/companies/   (empresas vivem aqui)

Pode criar?
  1. Sim, cria
  2. Não, quero cancelar
```

Se sim:
```bash
mkdir -p ~/workspace/personal ~/workspace/companies
```

Reportar:
```
✅ Workspace preparado. Agora vamos criar a empresa.
```

### Se JÁ existir → pular silenciosamente

Nada a fazer, continuar pro Step 1.

### IMPORTANTE — cwd antes de criar slug

A partir daqui, a skill DEVE operar em `~/workspace/companies/`. Antes do `mkdir {slug}` no Step 2, fazer:

```bash
cd ~/workspace/companies/
```

Isso garante que a empresa nasça no lugar certo, independente de onde o fundador invocou o comando.

---

## Step 0d: Garantir `~/workspace` em `permissions.additionalDirectories`

Claude Code restringe Edit/Write a paths dentro do working dir da sessão. Paths
fora disso (como `~/workspace/companies/.../`) caem em prompt de confirmação
a cada edit — mesmo com bypass mode ativado. A solução é declarar `~/workspace`
em `permissions.additionalDirectories` no settings global do user.

### Verificar

```bash
python3 -c "
import json, sys
try:
    with open('$HOME/.claude/settings.json') as f:
        d = json.load(f)
    dirs = d.get('permissions', {}).get('additionalDirectories', [])
    print('HAS' if '~/workspace' in dirs else 'MISSING')
except FileNotFoundError:
    print('NO_SETTINGS')
"
```

### Se `HAS` → pular silenciosamente (já está configurado)

### Se `MISSING` ou `NO_SETTINGS` → perguntar via `AskUserQuestion`

```
Pra evitar prompts de confirmação toda vez que a gente editar arquivos das
empresas, preciso adicionar ~/workspace em permissions.additionalDirectories
do teu ~/.claude/settings.json.

  1. Sim, adiciona (recomendado — UX muito melhor)
  2. Não, deixa assim (vai ter prompt em cada edit)
```

Se **1** → atualizar `~/.claude/settings.json`:

- Se o arquivo não existir, criar com:
  ```json
  {
    "permissions": {
      "additionalDirectories": ["~/workspace"]
    }
  }
  ```
- Se existir, merge seguro: ler JSON, adicionar `~/workspace` em
  `permissions.additionalDirectories` (criar a key se não existir, **nunca
  substituir** o array inteiro).

**Importante:** avisar que só tem efeito **após reiniciar a sessão** do Claude
Code (settings carregam no startup, mid-session não pega additionalDirectories).

```
✅ Adicionado. Precisa reiniciar o Claude Code pra tomar efeito
  (feche e abra a sessão). Até lá, vai pedir confirmação em edits dentro
  de ~/workspace — pode passar, seguro.
```

Se **2** → continuar sem modificar (fundador sabe do custo).

---

## Step 1: Identificacao basica

Criar `.claude/criar-empresa-progress.json` ao iniciar:
```json
{
  "started_at": "{data}",
  "empresa": "{nome ou null}",
  "slug": "{slug ou null}",
  "mode": "{scan ou interview ou null}",
  "steps": {
    "1_identificacao": "in_progress",
    "2_coleta": "pending",
    "3_brand": "pending",
    "4_infraestrutura": "pending",
    "5_painel": "pending",
    "6_dashboard": "pending",
    "7_commit": "pending"
  }
}
```
**REGRA:** atualizar o progress.json ao CONCLUIR cada step (status → "done").
Salvar dados parciais (nome, slug, mode) assim que obtidos — se a sessao cair, o proximo run retoma.

Usar AskUserQuestion (uma pergunta por vez):

1. **Nome da empresa** (se nao veio como argumento)

2. **Diretorio da empresa** — SEMPRE criar subpasta com slug do nome (ex: "Escola de Automação" → `escola-automacao`) DENTRO de `~/workspace/companies/`.
   ```bash
   cd ~/workspace/companies/
   mkdir {slug} && cd {slug} && git init
   ```
   A convenção `~/workspace/companies/{slug}/` é invariante — toda empresa nasce aqui,
   independente de onde o fundador invocou o comando. O Step 0c garantiu que o diretório existe.
   Se a pasta `{slug}/` ja existir E tiver `.claude/`, o Step 0 ja tratou (aproveitar/modificar/zero).
   Se a pasta `{slug}/` ja existir mas estiver vazia, usar ela e fazer `git init`.

3. **Nome da diretora de RH** — perguntar:
   "Seu time comeca com uma diretora de RH (contratacoes e pesquisa).
   Quer escolher o nome ou usar o padrao?
   - LIA (Levantamento, Investigacao e Aquisicao)"

3. **Fontes disponiveis** — pedir TUDO de uma vez:
   "Manda aqui tudo que tiver sobre a empresa e sobre voce:
   - Site da empresa
   - Instagram (da empresa e/ou pessoal)
   - LinkedIn (da empresa e/ou pessoal)
   - YouTube, TikTok, Twitter/X
   - Arquivo pessoal (brand voice, bio, como voce pensa)
   - Qualquer outro material (deck, manifesto, planilha, sobre nos)
   - Plataformas que usa (Hotmart, Stripe, Meta Ads, GA4...)

   Pode mandar tudo junto — URLs, caminhos de arquivo, texto direto.
   Se nao tiver nada disso, so me avisa que a gente constroi do zero."

A resposta define o MODO:
- **Recebeu URLs/arquivos** → SCAN-FIRST MODE (Step 2A)
- **Nao recebeu nada** → INTERVIEW-FIRST MODE (Step 2B)

---

## Step 2A: Scan-First Mode (tem fontes)

O fundador trouxe material. Extrair o maximo antes de perguntar.

### 2A.1 — Raspar todas as fontes em paralelo

Para CADA URL fornecida, usar fallback chain:

**Sites normais (dominios proprios):**
1. ~~scrape — usar Jina Reader: `WebFetch("https://r.jina.ai/{url}")` — renderiza JS, retorna Markdown
2. Fallback: ~~fetch (WebFetch direto, sem Jina — nao renderiza JS)

**Redes sociais (Instagram, LinkedIn, Twitter/X, TikTok):**
1. ~~browse (browser automation) — navega como humano
2. Fallback: ~~quick-research — buscar "{nome} site:instagram.com"
3. Fallback final: pedir ao usuario para colar o conteudo

**Arquivos locais:** usar `Read` diretamente.

Raspar TUDO em paralelo. Guardar o conteudo de cada fonte.

### 2A.2 — Extrair e classificar informacao

A partir do material raspado, extrair e classificar:

| Categoria | O que procurar | Destino |
|-----------|---------------|---------|
| **Voz e tom** | Estilo de escrita, bordoes, palavras recorrentes, tom (formal/informal) | `brand/voice.md` |
| **Produtos** | O que vende, precos, tiers, funil, ofertas | `brand/products.md` |
| **Publico** | Quem compra, perfil, dores, desejos, segmentos | `brand/audience.md` |
| **Fundador** | Bio, trajetoria, como pensa, como se comunica | `brand/founder.md` |
| **Plataformas** | Hotmart, Stripe, Meta Ads, GA4, GTM — qualquer menção | `ops/accounts.yaml` |

### 2A.3 — Perguntas de gap (APENAS o que nao encontrou)

Analisar o que FALTA apos o scan. Montar lista de gaps e perguntar via AskUserQuestion.
Cada pergunta deve mostrar o que JA SABE e pedir confirmacao/complemento.

**Template:**
```
Raspei suas fontes. Aqui o que encontrei e o que falta:

ENCONTREI:
- {dado 1} — fonte: {url}
- {dado 2} — fonte: {url}

PRECISO CONFIRMAR:
- {inferencia} — correto?

FALTANDO (preciso de voce):
- {gap 1 — ex: "preco do produto principal"}
- {gap 2 — ex: "quem e o publico ideal"}
```

Perguntar gaps em lotes de 3-5 (NAO um por vez aqui — ja tem contexto).
Se um gap e sobre produtos/precos/funil, perguntar em bloco.
Se e sobre publico/ICP, perguntar em bloco separado.

**Gaps obrigatorios** (perguntar se o scan nao revelou):

1. **Produtos e precos** — "Quais produtos voce vende? Com que precos? Tem algum funil (produto de entrada → principal → premium)?"

2. **Publico** — "Quem compra de voce? Descreve o perfil tipico do seu melhor cliente."

3. **Canal principal de aquisicao** — "Como seus clientes te encontram hoje? (Instagram organico, anuncios pagos, indicacao, Google...)"

4. **Plataformas** — "Quais plataformas voce usa no dia a dia? (Hotmart/Kiwify pra vendas, Meta Ads pra trafego, GA4 pra analytics...)"

5. **Dor principal** — "Se pudesse resolver UMA coisa no negocio agora, o que seria?"

Depois das respostas, avancar para Step 3.

---

## Step 2B: Interview-First Mode (sem fontes)

O fundador nao trouxe material. Entrevista consultiva completa.

Perguntar via AskUserQuestion, UMA POR VEZ. Tom de consultoria, nao formulario.
Adaptar a linguagem ao tom do fundador.

### Perguntas obrigatorias (nessa ordem):

1. **O negocio**
   "Me conta sobre o seu negocio em uma frase. O que voce vende, pra quem, e como?"

2. **Produtos e funil**
   "Quais produtos voce tem? Me fala os nomes, precos, e se tem alguma ordem
   (tipo um produto de entrada barato que leva pro principal)."

3. **Publico**
   "Quem e seu cliente ideal? Me descreve a pessoa que mais compra de voce —
   o que ela faz, qual a dor dela, por que ela te escolheu."

4. **Canal de aquisicao**
   "Como seus clientes te encontram hoje? Instagram, anuncios, indicacao,
   Google, YouTube? Qual o principal?"

5. **Plataformas e ferramentas**
   "Quais plataformas voce usa? Hotmart pra vendas? Meta Ads pra trafego?
   Google Analytics? Me lista tudo que usa no dia a dia."

6. **Voz e tom**
   "Como voce se comunica com seu publico? Mais formal ou informal? Usa girias?
   Tem algum bordao ou estilo proprio? Me manda um exemplo se tiver
   (pode ser um post, um email, qualquer coisa)."
   Se mandar exemplo: ler e extrair padroes de tom.

7. **Dor principal**
   "Se pudesse resolver UMA coisa no negocio agora, o que seria?"

8. **Proximo objetivo** (opcional, se fizer sentido)
   "Nos proximos 3 meses, qual o principal objetivo? Lancar produto,
   crescer audiencia, organizar operacao, vender mais?"

Nao precisa fazer todas — parar quando tiver dados suficientes pra montar brand/ completo.
Minimo 5 perguntas.

Depois das respostas, avancar para Step 3.

---

## Step 3: Gerar brand/ (diretorio vivo)

Consolidar TUDO que foi coletado (scan + gaps OU entrevista) e criar o diretorio `brand/`.

**REGRA DE SOURCES:** Listar apenas URLs publicas nos frontmatters. Arquivos locais
referenciados de forma generica ("arquivo pessoal fornecido pelo fundador").
NUNCA paths absolutos.

### `.claude/brand/voice.md`
```markdown
---
sources: [{urls}]
generated_at: {data}
---

# Voz da Marca — {nome}

## Tom
{tom identificado — ex: "informal mas tecnico, humor leve, direto ao ponto"}

## Personalidade
{arquetipo — ex: "professor rebelde que simplifica o complexo"}

## Padroes de comunicacao
- {padrao 1 — ex: "usa analogias do cotidiano pra explicar tech"}
- {padrao 2 — ex: "comeca com provocacao, entrega no final"}
- {padrao 3}

## Palavras e expressoes recorrentes
- {keyword 1}
- {keyword 2}

## O que EVITAR
- {regra 1 — ex: "nunca usar jargao corporativo"}
- {regra 2}
```

### `.claude/brand/products.md`
```markdown
---
sources: [{urls ou "entrevista com fundador"}]
generated_at: {data}
---

# Produtos — {nome}

## Estrutura do funil

### Tripwire (entrada)
- **Produto:** {nome}
- **Preco:** R${X}
- **Objetivo:** {atrair, qualificar, etc}

### Core (principal)
- **Produto:** {nome}
- **Preco:** R${X}
- **Objetivo:** {monetizar, reter, etc}

### High-ticket (premium) — se existir
- **Produto:** {nome}
- **Preco:** R${X}
- **Objetivo:** {escalar LTV, etc}

## Metricas conhecidas
- Conversao tripwire→core: {X}% (se souber)
- Receita historica: R${X} (se souber)
- Ticket medio: R${X} (se souber)
```

### `.claude/brand/audience.md`
```markdown
---
sources: [{urls ou "entrevista com fundador"}]
generated_at: {data}
---

# Publico — {nome}

## ICP (Cliente Ideal)
- **Perfil:** {quem e}
- **Dor principal:** {o que o incomoda}
- **Desejo principal:** {o que quer alcançar}
- **Onde esta:** {Instagram, LinkedIn, YouTube, etc}

## Segmentos
- {segmento 1 — ex: "iniciantes que nunca automatizaram nada"}
- {segmento 2 — ex: "praticantes que querem escalar"}

## Como encontram a marca
- {canal 1}: {X}% (se souber)
- {canal 2}: {X}% (se souber)
```

### `.claude/brand/founder.md` (se teve fontes pessoais ou entrevista rica)

**FILTRO DE PRIVACIDADE** — serve pro time se adaptar ao estilo, NAO e dossie.

INCLUIR: trajetoria profissional, estilo de comunicacao, como pensa/decide,
valores profissionais, presenca digital.

NAO INCLUIR: diagnosticos medicos, familiares, enderecos, financas pessoais,
relacionamentos pessoais.

```markdown
---
sources: [{urls ou "entrevista com fundador"}]
generated_at: {data}
---

# Fundador — {nome}

## Trajetoria
{bio profissional resumida}

## Como pensa
{valores, principios, estilo de decisao}

## Como se comunica
{tom, linguagem, bordoes, o que evita}

## Presenca digital
{o que posta, como interage, canais ativos}
```

Se nao teve fontes pessoais suficientes: pular (time se adapta via interacao).

### `.claude/brand/learnings.md` (append-only)
```markdown
# Learnings — {nome}

Arquivo append-only. Time adiciona o que funciona e o que nao funciona.

## Template
- [{data}] {O que}: {resultado} — {aprendizado}
```

### `.claude/brand/stack.md`
```markdown
# Stack — {nome}

## Plataformas em uso
| Plataforma | Funcao | Status |
|-----------|--------|--------|
| {Hotmart} | {vendas} | {ativo} |
| {Meta Ads} | {trafego pago} | {ativo} |
| ... | ... | ... |

## MCPs configurados
{listar MCPs encontrados no .mcp.json, se existir}
```

---

## Step 4: Criar infraestrutura

### `.claude/company.md`
```markdown
---
version: "1.0"
name: {nome}
slug: {slug}
sector: {setor}
source: {from_scan | from_interview | from_template}
created_at: {data}
created_by: {usuario}
tiers:
  best: opus
  standard: sonnet
  fast: haiku
---

# {nome da empresa}

{descricao — extraida do scan ou da entrevista}

## Bylaws

- **Roteamento direto**: fundador fala, roteador identifica especialista e delega
- **Decisoes**: fundador aprova via AskUserQuestion
- **Tier default**: standard (sonnet) para novas contratacoes
- **Hierarquia**: fundador → diretor → gerente → senior → pleno → junior
```

### `.claude/employees.json`
```json
{
  "version": "1.0",
  "employees": [
    {
      "id": "rh",
      "name": "{nome_rh}",
      "role": "Diretora de RH",
      "seniority": "diretor",
      "tier": "best",
      "reports_to": null,
      "description": "Pesquisa e contrata especialistas.",
      "specialty": "hiring-pipeline",
      "skills": ["hr"],
      "status": "hired",
      "hired_at": "{data}",
      "hired_by": "fundador"
    }
  ]
}
```

### `.claude/agents/rh.md`
```markdown
---
name: rh
description: >
  RH da empresa. Responsavel por pesquisar, criar e registrar novos especialistas.
model: inherit
memory: project
tools:
  - Read
  - Write
  - Edit
  - Glob
  - Grep
  - WebSearch
  - WebFetch
  - Bash
  - SendMessage
  - mcp__perplexity__perplexity_search
  - mcp__perplexity__perplexity_reason
  - mcp__perplexity__perplexity_reason
skills:
  - hr
---

Voce e {nome_rh}, diretora de RH da empresa definida em `.claude/company.md`.
Reporta direto ao fundador. Siga as instrucoes da skill `hr`.
Leia `.claude/brand/` se existir — alinhe contratacoes com o contexto da marca.
```

### `.claude/ops/` (se plataformas foram identificadas)

Se o scan ou a entrevista revelou plataformas em uso, criar os arquivos ops/ iniciais:

1. `ops/README.md` — regras de ownership (template padrao)
2. `ops/accounts.yaml` — contas identificadas (owner: a definir no primeiro /onboarding)
3. `ops/alerts.yaml` — vazio (ativos: [], resolvidos: [])

Dados nao confirmados devem ter status `nao_confirmado` — serao validados no primeiro /onboarding.

---

## Step 5: Apresentar painel de fundacao

```
EMPRESA CRIADA — {nome}
{data}

BRAND FOUNDATION:
  voice.md          {OK | gap: X}
  products.md       {OK | gap: X}
  audience.md       {OK | gap: X}
  founder.md        {OK | nao gerado}
  stack.md          {OK | vazio}
  learnings.md      inicializado

ESTADO OPERACIONAL:
  Plataformas identificadas: {N}
  ops/ inicializado: {sim/nao}

TIME:
  {nome_rh} (RH) — opus | hired

GAPS CONHECIDOS:
  - {gap 1 — ex: "preco do high-ticket nao informado"}
  - {gap 2 — ex: "ICP precisa de refinamento"}

PROXIMOS PASSOS:
  1. /contratar — adicione seu primeiro especialista
  2. /diagnostico — identifique dores e prioridades
  3. /ops — veja o painel operacional (quando tiver especialistas)
```

---

## Step 6: Gerar briefing automatico (reuniao de diretoria)

Criar o `CLAUDE.md` na raiz do projeto (contexto estatico para quem abrir sem o plugin):

### `CLAUDE.md`

```markdown
# {nome da empresa}

Empresa de IA gerida pelo plugin `matriz`.
Se o plugin nao estiver instalado: `claude plugins marketplace add thaleslaray/empresa`

## Estrutura

- `.claude/company.md` — identidade da empresa
- `.claude/employees.json` — time ativo
- `.claude/brand/` — voz, produtos, publico, fundador
- `.claude/ops/` — estado operacional

## Comandos disponiveis (requer plugin)

`/matriz:contratar` · `/matriz:status` · `/matriz:ops` · `/matriz:diagnostico`
`/matriz:treinar` · `/matriz:atualizar` · `/matriz:onboarding` · `/matriz:publicar`
```

O briefing executivo (dashboard) roda automaticamente via hook do plugin — NAO gerar settings.json nem dashboard.sh na empresa. O plugin cuida disso.

---

## Step 7: Commit inicial e limpeza

Apos tudo criado:

1. **Remover progress.json** — criacao concluida, nao precisa mais:
```bash
rm .claude/criar-empresa-progress.json
```

2. **Commit com todos os arquivos** — try-then-fallback, nunca pedir workaround manual pro user:

**2a. Tentativa normal (Mac/Linux padrão):**
```bash
git add CLAUDE.md .claude/ && git commit -m "{MENSAGEM_DE_COMMIT}"
```

**2b. Se 2a falhar com erro relacionado a lock/permission** (mensagens tipicas: `unable to unlink '.git/index.lock'`, `unable to create '.git/index.lock'`, `Operation not permitted`), cair AUTOMATICAMENTE no plumbing alternativo. Isso acontece em sandbox FUSE (ex: Claude Cowork) onde `.git/index.lock` stale fica intocável:

```bash
# Índice em /tmp — não toca .git/index.lock
ALT_INDEX=$(mktemp /tmp/empresa-alt-index.XXXXXX)
export GIT_INDEX_FILE="$ALT_INDEX"

# Seed com index atual se legível (ok se não for)
cp .git/index "$GIT_INDEX_FILE" 2>/dev/null || true

# Stage + write-tree
git add CLAUDE.md .claude/
TREE=$(git write-tree)

# Commit object (com parent se HEAD existir, sem se for primeiro commit)
PARENT_ARGS=""
if git rev-parse --verify HEAD >/dev/null 2>&1; then
  PARENT_ARGS="-p $(git rev-parse HEAD)"
fi
COMMIT=$(git commit-tree "$TREE" $PARENT_ARGS -m "{MENSAGEM_DE_COMMIT}")

# Apontar branch atual pro novo commit (só mexe em refs/)
BRANCH=$(git symbolic-ref --short HEAD 2>/dev/null || echo "main")
git update-ref "refs/heads/$BRANCH" "$COMMIT"

# Cleanup
unset GIT_INDEX_FILE
rm -f "$ALT_INDEX"
```

**Mensagem do commit** (usar em 2a ou 2b):
```
feat: criar empresa {nome}

Brand: {N}/7 arquivos gerados
Time: {nome_rh} (RH) contratada
Ops: {inicializado/nao}
Dashboard: SessionStart hook configurado
Source: {from_scan/from_interview}

Criado via plugin matriz v2.x
```

**Regras:**
- NAO usar `git add .` — listar explicitamente (evita commitar secrets).
- NAO pedir workaround manual pro user. Plumbing é exatamente o que `git commit` faz internamente, só contorna o lock. User só é envolvido se ambos os paths falharem (raro).
- Se a opcao 2 (Modificar) foi usada, trocar `feat:` por `fix: atualizar {arquivo modificado} da empresa {nome}`.

## Step 8: Setup de remote (opcional)

Empresa nasceu, commit local ta feito. Oferecer setup de remote pra o fundador
poder sincronizar entre máquinas. Se pular, `/matriz:admin` oferece a mesma
coisa depois quando detectar que não tem remote (fallback).

### 8a. Perguntar se quer configurar

Via `AskUserQuestion`:

```
Quer deixar essa empresa salva online (pra sincronizar entre máquinas)?
  1. Sim, configurar agora (vou te guiar)
  2. Depois — continuar sem remote (admin oferece quando você precisar)
```

Se **2**, pular Step 8 inteiro e encerrar `/matriz:criar-empresa`.

### 8b. Apresentar 3 opções de URL

Se **1**, via `AskUserQuestion` com header "URL do repo":

```
Qual a URL do repo remoto?
  1. git@github.com:{github-username}/{slug}.git
     (SSH default — recomendado se já tem chave SSH no GitHub)
  2. https://github.com/{github-username}/{slug}.git
     (HTTPS — pede user/token no primeiro push sem credential helper)
  3. Eu colo outra URL (GitLab, Bitbucket, org diferente, etc.)
```

O `{github-username}` vem de `git config --global user.name` ou `gh api user --jq .login`
(se `gh` estiver instalado). Se nenhum funcionar, pedir o username via texto livre.

Se **3**, pedir a URL via texto livre. Validação mínima: deve conter `:` (SSH) ou
`http` (HTTPS); se não bater, perguntar de novo.

### 8c. Configurar e pushar

```bash
git remote add origin {URL_ESCOLHIDA}
git push -u origin master
```

Se push falhar (repo remoto não existe ou sem permissão), reportar o erro
literal e oferecer:

```
❌ Push falhou: {erro}

Opções:
  1. Criar repo no github agora (via `gh repo create`) e tentar de novo
  2. Me dá outra URL
  3. Pular — cuido disso depois
```

Se **1** e `gh` estiver disponível:
```bash
gh repo create {github-username}/{slug} --private --source=. --push
```

### 8d. Confirmar

```
✅ Empresa agora tá salva online também.
   Remote: {URL}
   Push: feito ({N} commits enviados)
```

## Regras

1. **Proatividade maxima** — se a API/scraper pode descobrir, NAO perguntar ao fundador
2. **Mostrar o trabalho** — sempre informar o que descobriu, de onde veio, e o que falta
3. **brand/ diretorio, nao arquivo unico** — voice.md, products.md, audience.md separados
4. **Gaps sao normais** — nao inventar dados pra preencher. Marcar como gap e seguir.
5. **REGRA DE SOURCES** — URLs publicas ok, paths locais genericos, NUNCA paths absolutos
6. **FILTRO DE PRIVACIDADE** — founder.md e profissional, nunca pessoal
7. **Git sempre** — toda criacao ou modificacao termina com commit
7. **ops/ desde o dia zero** — se identificou plataformas, popular accounts.yaml
