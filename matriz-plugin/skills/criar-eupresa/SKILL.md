---
name: criar-eupresa
description: >
  Cria uma EUpresa — empresa PESSOAL (nao comercial) onde voce contrata assessores
  pra organizar sua vida: financas, saude, casa, agenda, carreira. Entrevista o fundador
  em blocos tematicos profundos, puxa contexto da empresa dele (se tiver), gera brand/
  (voz, perfil, familia), domains/ (areas de vida), tasks.yaml (delegacao), e contrata
  a primeira assessora (RH).

  TRIGGER when: "criar eupresa", "empresa pessoal", "organizar minha vida", "contratar
  assessores pra mim", "secretaria pessoal", "CFO pessoal", "empresa pra eu mesmo",
  "cade minha eupresa?" (quando employees.json nao existe em ~/workspace/personal/).

  DO NOT TRIGGER when: user quer empresa comercial (use /matriz:criar-empresa),
  contratar assessor em EUpresa ja existente (use /matriz:contratar),
  ou operacoes do dia-a-dia (use skills especificas).
user-invocable: true
argument-hint: "[seu primeiro nome]"
---

# /criar-eupresa

Cria uma EUpresa — empresa PESSOAL — com brand foundation rico, areas de vida
(domains/), mecanica de delegacao (tasks.yaml), e primeira assessora contratada (RH).

A EUpresa compartilha a mesma infra do plugin matriz (employees.json, company.md,
brand/, ops/) mas adiciona: `brand/family.md`, `domains/`, `tasks.yaml`, e campos
estendidos em `employees.json` (`domains`, `scope`, `covers`).

Todos os commands do plugin (`/matriz:status`, `/matriz:contratar`, `/matriz:ops`,
`/matriz:diagnostico`) funcionam normalmente sobre EUpresas — o schema e
retrocompativel.

## Step 0: Verificar estado existente e progresso

### 0a. Progresso anterior (retomar se existir)

Ler `.claude/criar-eupresa-progress.json`. Se existir:
- Retomar do primeiro step/bloco com status "pending"
- NAO repetir o que ja esta "done"
- Informar: "Retomando criacao da EUpresa. Ultimo concluido: {step/bloco}."

Se NAO existir, continuar para 0b.

### 0b. Dados existentes

1. Ler `.claude/company.md` (existe?)
2. Ler `.claude/brand/` (quais arquivos existem?)
3. Ler `.claude/employees.json` (existe? quantos assessores?)
4. Ler `.claude/domains/` (quantos dominios?)

### Se NADA existe → prosseguir para Step 0c normalmente.

### Se encontrou dados → apresentar e perguntar via AskUserQuestion:

```
Encontrei dados existentes:
  company.md: "{nome da EUpresa}"
  brand/: {lista dos arquivos} ({N}/5 completo)
  domains/: {lista dos dominios}
  employees.json: {N} assessores ({nomes})

Quer:
  1. Aproveitar tudo e so preencher os gaps
  2. Modificar — atualizar dados ou adicionar dominio novo
  3. Comecar do zero (dados atuais viram backup em .claude/backup-{data}/)
```

### Opcao 1 — Aproveitar e preencher gaps:
- Ler TODOS os arquivos existentes
- Identificar o que falta (brand/ incompleto, dominios faltando, etc.)
- Pular para os steps apenas dos gaps

### Opcao 2 — Modificar:
Perguntar via AskUserQuestion:

```
O que quer modificar?
  1. Dados gerais (company.md)
  2. Perfil pessoal (brand/founder.md)
  3. Familia (brand/family.md)
  4. Estilo de comunicacao (brand/voice.md)
  5. Stack de apps/servicos (brand/stack.md)
  6. Adicionar ou editar dominio (domains/)
```

### Opcao 3 — Comecar do zero:
- Mover `.claude/` inteiro para `.claude/backup-{data-YYYYMMDD}/`
- Prosseguir para Step 0c como se nao existisse nada

---

## Step 0c: Bootstrap do workspace (se primeira vez)

### Verificar — LISTAR conteudo do workspace

```bash
mkdir -p ~/workspace 2>/dev/null
ls -la ~/workspace/ 2>/dev/null
```

**Importante:** ler textualmente o output. Procurar por **`personal/`** e **`companies/`** na listagem.

### Decisao baseada no output do `ls`

**Caso A — AMBAS as pastas existem (`personal/` E `companies/` aparecem na listagem):**
- **Pular silenciosamente** este step. Reportar so: `Workspace ja preparado.`
- Ir direto pro Step 0d.

**Caso B — UMA OU AMBAS faltam:**
- Reportar EXPLICITAMENTE quais existem e quais faltam:
  ```
  Estado do workspace:
    personal/  → {EXISTE | FALTA}
    companies/ → {EXISTE | FALTA}
  ```
- Perguntar via `AskUserQuestion` apenas o que falta. Exemplos:

  Se falta SO `personal/`:
  ```
  Vou criar ~/workspace/personal/ (companies/ ja existe).
    1. Sim, cria
    2. Nao, quero cancelar
  ```

  Se faltam AMBAS:
  ```
  Primeira vez? Vou organizar teu workspace:
    ~/workspace/personal/    (tuas EUpresas vivem aqui)
    ~/workspace/companies/   (empresas comerciais)
    1. Sim, cria
    2. Nao, quero cancelar
  ```

- Se sim:
  ```bash
  mkdir -p ~/workspace/personal ~/workspace/companies
  ```
  (idempotente — `-p` nao reclama se ja existe)

- Reportar:
  ```
  ✅ Workspace preparado. Agora vamos criar tua EUpresa.
  ```

### REGRA CRITICA — nunca perguntar pra criar pasta que ja existe

Se a listagem mostra `personal/` e `companies/`, NAO perguntar nada. Ir direto pro Step 0d. Esse erro foi observado em dogfood v4.3.0 — agente ignorou exit code de `test -d` e perguntou pra criar pasta existente.

### IMPORTANTE — cwd antes de criar slug

A partir daqui, a skill DEVE operar em `~/workspace/personal/`. Antes do `mkdir {slug}` no Step 2, fazer:

```bash
cd ~/workspace/personal/
```

Isso garante que a EUpresa nasça no lugar certo, independente de onde o fundador invocou o comando.

---

## Step 0d: Garantir `~/workspace` em `permissions.additionalDirectories`

Mesmo comportamento da skill `criar-empresa`. Claude Code restringe Edit/Write a paths
dentro do working dir da sessao. Paths fora disso caem em prompt de confirmacao
a cada edit. A solucao e declarar `~/workspace` em `permissions.additionalDirectories`
no settings global do user.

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

### Se `HAS` → pular silenciosamente

### Se `MISSING` ou `NO_SETTINGS` → perguntar via `AskUserQuestion` e atualizar settings (merge seguro)

Avisar que tem efeito so apos reiniciar sessao.

---

## Step 1: Identificacao basica

Criar `.claude/criar-eupresa-progress.json` ao iniciar:
```json
{
  "started_at": "{data}",
  "nome": "{primeiro nome ou null}",
  "slug": "{slug ou null}",
  "mode": "{seed ou interview ou null}",
  "steps": {
    "1_identificacao": "in_progress",
    "2_seed_check": "pending",
    "3_entrevista": {
      "bloco_1_identidade": "pending",
      "bloco_2_trabalho": "pending",
      "bloco_3_familia_moradia": "pending",
      "bloco_4_saude": "pending",
      "bloco_5_financas": "pending",
      "bloco_6_rotina": "pending",
      "bloco_7_objetivos": "pending"
    },
    "4_brand": "pending",
    "5_domains": "pending",
    "6_infraestrutura": "pending",
    "7_painel": "pending",
    "8_commit": "pending"
  }
}
```

**REGRA CRITICA:** salvar progresso apos CADA bloco concluido. A entrevista e longa
— se a sessao cair, retomar do ultimo bloco salvo. Cada bloco concluido ja persiste
os dados coletados no arquivo final correspondente (mesmo que parcial).

Usar AskUserQuestion (uma pergunta por vez):

1. **Primeiro nome** (se nao veio como argumento)

2. **Diretorio** — SEMPRE criar subpasta com slug do primeiro nome (lowercase, sem acento, ex: "Dany" → `dany`) DENTRO de `~/workspace/personal/`.
   ```bash
   cd ~/workspace/personal/
   mkdir {slug} && cd {slug} && git init
   ```
   Se a pasta `{slug}/` ja existir E tiver `.claude/`, o Step 0 ja tratou.
   Se ja existir mas estiver vazia, usar ela e fazer `git init`.

3. **Nome da assessora de RH** — perguntar:
   "Teu time comeca com uma diretora de RH (contrata assessores e pesquisa especialistas).
   Quer escolher o nome ou usar o padrao LIA (Levantamento, Investigacao e Aquisicao)?"

---

## Step 2: Seed check — tem empresa pra puxar contexto?

Verificar se existe `~/workspace/companies/{slug}/.claude/brand/founder.md`:

```bash
test -f ~/workspace/companies/{slug}/.claude/brand/founder.md
```

Se SIM, perguntar via AskUserQuestion:

```
Vi que voce tem empresa em ~/workspace/companies/{slug}/.
Quer puxar o founder.md dela como seed pro teu perfil pessoal?

Isso me poupa de perguntar de novo sobre trajetoria, trabalho, estilo de
comunicacao — ja vou ter esse contexto.

  1. Sim, puxa como seed (snapshot, nao link vivo)
  2. Nao, prefiro comecar do zero
```

Se **1**:
- Ler o arquivo
- Marcar `mode: "seed"` no progress.json
- Registrar no frontmatter do `brand/founder.md` da EUpresa: `source: from_company_{slug}`
- Pular Bloco 2 (trabalho) e partes do Bloco 1 que ja foram preenchidas
- Continuar entrevista so nos gaps

Se **2** ou pasta nao existe:
- Marcar `mode: "interview"` no progress.json
- Fazer entrevista completa (todos os blocos)

---

## Step 3: Entrevista em 7 blocos tematicos

Tom de consultoria, nao formulario. Adaptar linguagem ao tom do fundador.
Uma pergunta-chave por bloco, com follow-ups condicionais.
**Salvar progresso ao concluir cada bloco.**

### Bloco 1 — Identidade base

**Pergunta-chave:**
"Me conta o basico: nome completo, idade, cidade/estado onde voce mora."

Follow-up condicional:
- Se nao-BR: perguntar pais.

Salvar em: `brand/founder.md` (seção "Quem sou").

### Bloco 2 — Trabalho (pular se seed foi usado)

**Pergunta-chave:**
"Com o que voce trabalha hoje? CLT, PJ, dono de empresa propria?"

Follow-ups condicionais:
- Se dono de empresa: "Qual empresa? Se tem pasta em `~/workspace/companies/`, posso puxar contexto de la — quer?"
- Rotina: "Como e teu dia de trabalho? Home office, escritorio, viaja muito?"

Salvar em: `brand/founder.md` (seção "Trabalho").

### Bloco 3 — Familia e moradia

**Pergunta-chave:**
"Onde voce mora e quem mora contigo?"

Follow-ups:
- Moradia: "E casa propria ou alugada? Apto ou casa? Bairro?"
- Cônjuge (se houver): "Nome, idade, o que ela(e) faz?"
- Filhos (se houver): "Nomes, idades, em que escola?"
- Pets: "Tem bichos? Quais?"
- Familia extendida relevante: "Tem pais/sogros/irmaos proximos que entram na rotina?"

Salvar em:
- Moradia (tipo, localizacao, ownership, monthly_cost) → frontmatter de `domains/home.md`
- Familia (pessoas, relacoes, idades) → `brand/family.md`

### Bloco 4 — Saude

**Pergunta-chave (opcional, pode pular):**
"Tem alguma condicao cronica, medicacao continua ou alguma coisa de saude
que o time precisa saber pra te ajudar melhor?"

Follow-ups:
- "Qual teu plano de saude?"
- "Tem medicos de referencia? (clinico geral, especialistas de rotina)"
- "Quando foi teu ultimo check-up geral?"

Salvar em: `brand/founder.md` (seção "Saude — resumo") + detalhes em `domains/health.md`.

### Bloco 5 — Financas overview

**Pergunta-chave:**
"Como voce se organiza financeiramente hoje? App, planilha, nada estruturado?"

Follow-ups:
- "Quais bancos e cartoes principais voce usa?"
- "Tem compromissos recorrentes grandes? (aluguel/financiamento, escola dos filhos, pensao, planos)"
- "Esposa/companheiro(a) entra no planejamento financeiro ou e separado?"

Salvar em:
- Bancos/cartoes → `ops/accounts.yaml`
- Estrutura financeira → `domains/finance.md` (estado atual)
- Co-planning → `brand/family.md` (nota sobre financas conjugais)

### Bloco 6 — Rotina e preferencias

**Pergunta-chave:**
"Me descreve um dia tipico teu — do momento que acorda ate dormir."

Follow-ups:
- Alimentacao: "Como se alimenta? Tem restricoes? Vegetariano, sem lactose, alguma coisa?"
- Exercicio: "Faz alguma atividade fisica? Com que frequencia?"
- Hobbies: "O que voce curte fazer no tempo livre?"

Salvar em: `brand/founder.md` (seção "Rotina") + `brand/voice.md` (se aparecer estilo de comunicacao).

### Bloco 7 — Objetivos por dominio

**Depois dos blocos anteriores, o fundador ja sinalizou areas de vida relevantes.**

No Step 5 (descoberta de domains) a gente vai pedir pra ele marcar o checklist.
Aqui, apenas uma pergunta ampla:

**Pergunta-chave:**
"Se pudesse resolver UMA coisa na sua vida nos proximos 6 meses — o que seria?
(pode ser financeiro, saude, casa, carreira, qualquer area)"

Follow-up:
- "Tem outras areas que voce ja sabe que quer organizar?" (lista aberta)

Salvar: a dor principal vira seed na seção "Dores conhecidas" do domain correspondente.
As outras areas viram input pro checklist de domains do Step 5.

---

## Step 4: Gerar brand/ (diretorio vivo)

Consolidar TUDO que foi coletado (entrevista + seed) e criar o diretorio `brand/`.

**REGRA DE SOURCES:** Listar apenas URLs publicas nos frontmatters. Arquivos locais
referenciados de forma generica. NUNCA paths absolutos.

### `.claude/brand/founder.md`

**FILTRO DE PRIVACIDADE** — serve pra contextualizar assessores, nao e dossie.

INCLUIR: trajetoria profissional, trabalho, valores, estilo de comunicacao,
rotina, saude-em-resumo (so o que ele escolheu compartilhar).

NAO INCLUIR: diagnosticos medicos detalhados, financas detalhadas, relacionamentos
intimos, dados de terceiros sem contexto funcional.

```markdown
---
source: {from_interview | from_company_{slug}}
generated_at: {data}
---

# {nome}

## Quem sou
{nome completo, idade, onde mora}

## Trabalho
{o que faz, empresas, rotina de trabalho}

## Valores e estilo
{como pensa, como decide, o que valoriza}

## Rotina
{dia tipico, exercicio, alimentacao — alto nivel}

## Saude (resumo)
{so o que o fundador escolheu compartilhar — geralmente restricoes alimentares,
medicacao continua, plano de saude. Detalhes ficam em domains/health.md}
```

### `.claude/brand/family.md`

```markdown
---
generated_at: {data}
---

# Familia — {nome}

## Moradia
{quem mora na mesma casa — resumo}

## Conjuge
- **Nome:** {nome}
- **Idade:** {idade}
- **Profissao:** {profissao}
- **Nota:** {contexto relevante pros assessores — ex: "trabalha fora das manhas", "cuida das financas junto"}

## Filhos (se houver)
- **{nome}** — {idade} anos, {escola/atividade}

## Pets (se houver)
- **{nome}** — {especie, idade}

## Familia extendida relevante
{pais, sogros, irmaos que entram na rotina}
```

### `.claude/brand/voice.md`

```markdown
---
source: {from_interview | inferido_da_rotina}
generated_at: {data}
---

# Voz — {nome}

## Tom
{formal/informal, tecnico, humorado — como o fundador se comunica}

## Padroes
- {padrao 1}
- {padrao 2}

## Palavras recorrentes
- {keyword 1}

## O que EVITAR
- {ex: "nao usar jargao corporativo"}
```

### `.claude/brand/stack.md`

```markdown
# Stack pessoal — {nome}

## Apps e servicos em uso
| App/Servico | Funcao | Status |
|-----------|--------|--------|
| Gmail | email | ativo |
| Google Calendar | agenda | ativo |
| {banco X} | conta principal | ativo |
| ... | ... | ... |

## MCPs configurados
{listar MCPs encontrados no .mcp.json, se existir}
```

### `.claude/brand/learnings.md`

```markdown
# Learnings — {nome}

Arquivo append-only. Time adiciona o que funciona e o que nao funciona.

## Template
- [{data}] {O que}: {resultado} — {aprendizado}
```

**NAO criar** `products.md` nem `audience.md` — essas sao especificas de empresa
comercial, nao se aplicam a EUpresa.

---

## Step 5: Descobrir dominios

### 5.1 — Checklist de dominios default

Via AskUserQuestion (multi-choice):

```
Que areas da vida voce quer organizar? (marca todas que quiser)

  ☐ finance   — dinheiro, contas, investimentos, orcamento
  ☐ health    — nutricao, exercicio, exames, consultas, historico
  ☐ home      — contas da casa, manutencao, logistica domestica
  ☐ agenda    — inbox, calendar, reminders, compromissos
  ☐ career    — trabalho, networking, estudos, desenvolvimento

Pode escolher quantas quiser. Comeca com 2-3 se for primeira EUpresa —
da pra adicionar mais depois.
```

### 5.2 — Perguntar por dominios customizados

```
Quer adicionar algum dominio que nao listei?
(ex: "viagens", "musica", "voluntariado", "terapia", "estudo-X")

  1. Sim, quero adicionar
  2. Nao, ta bom assim
```

Se **1**: pedir nome + descricao curta. Slug = lowercase sem acento.

### 5.3 — Criar arquivos e pastas de cada dominio

Pra CADA dominio selecionado (default ou custom):

**Criar `.claude/domains/{nome}.md`:**

```markdown
---
name: {nome}
display_name: {nome legivel}
owner: null
team: []
accounts: []
status: ativo
created_at: {data}
---

# {display_name}

## Estado atual
{se coletado na entrevista, preencher. Senao, placeholder.}

## Metas (3-6 meses)
- {extrair do Bloco 7 se aplicavel}

## Dores conhecidas
- {se o Bloco 7 apontou dor nessa area, preencher}

## Rotinas
- {placeholder — a ser preenchido com uso}

## Learnings (append-only)
- (vazio)
```

**Criar pasta irma `.claude/domains/{nome}/` com subpastas apropriadas:**

| Dominio | Subpastas padrao |
|---------|------------------|
| finance | `statements/`, `reports/` |
| health  | `exams/`, `consultations/`, `reports/` |
| home    | `bills/`, `reports/` |
| agenda  | `reports/` |
| career  | `notes/`, `reports/` |
| {custom} | `reports/` (minimo) |

Adicionar `.gitkeep` em cada subpasta pra versionar a estrutura vazia.

### 5.4 — Casos especiais de frontmatter

Pra `domains/home.md`, preencher frontmatter rico com dados do Bloco 3:

```yaml
---
name: home
display_name: Casa
owner: null
team: []
accounts: []
status: ativo
type: {apartamento|casa}
location: {cidade} - {bairro}
ownership: {proprio|alugado|financiado}
monthly_cost: {valor}
moradores: [{nome}, {conjuge}, {filho}, ...]
created_at: {data}
---
```

---

## Step 6: Criar infraestrutura

### `.claude/company.md`

```markdown
---
version: "1.0"
name: {nome da EUpresa, ex: "EUpresa do Dany"}
slug: {slug}
sector: personal
scope: personal
source: {from_interview | from_company_{slug} | from_template}
created_at: {data}
created_by: {usuario}
tiers:
  best: opus
  standard: sonnet
  fast: haiku
---

# {nome da EUpresa}

EUpresa pessoal — time de assessores pra organizar vida pessoal de {nome}.

## Bylaws

- **Roteamento direto**: fundador fala, RH identifica assessor especialista e delega
- **Decisoes**: fundador aprova via AskUserQuestion
- **Tier default**: standard (sonnet) para novos assessores
- **Hierarquia**: fundador → diretor → assessor
- **Escopo**: pessoal (nao comercial). Assessores cuidam de areas de vida, nao de negocio.
```

### `.claude/employees.json`

```json
{
  "version": "1.0",
  "scope": "personal",
  "employees": [
    {
      "id": "rh",
      "name": "{nome_rh}",
      "role": "Diretora de RH",
      "seniority": "diretor",
      "tier": "best",
      "reports_to": null,
      "description": "Pesquisa e contrata assessores pessoais.",
      "specialty": "hiring-pipeline",
      "skills": ["hr"],
      "domains": ["meta"],
      "scope": "personal",
      "status": "hired",
      "hired_at": "{data}",
      "hired_by": "fundador"
    }
  ]
}
```

### `.claude/tasks.yaml`

```yaml
# Tarefas delegadas aos assessores
# status: open | in_progress | done

tasks: []
```

### `.claude/agents/rh.md`

```markdown
---
name: rh
description: >
  RH da EUpresa pessoal. Pesquisa, contrata e registra assessores especializados
  em areas da vida do fundador.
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
skills:
  - hr
---

Voce e {nome_rh}, diretora de RH da EUpresa do {nome} (definida em `.claude/company.md`).

CONTEXTO CRITICO: essa e uma empresa PESSOAL, nao comercial. O "fundador" contrata
assessores pra organizar a propria vida (saude, financas, casa, agenda, carreira).
Adapte todo seu tom e decisoes pra esse contexto — nao e contratacao pra empresa de
produto/servico.

Siga as instrucoes da skill `hr` pra pipeline de pesquisa e contratacao.

ALEM DISSO, essa EUpresa tem estruturas adicionais que voce DEVE consultar e atualizar:

1. `.claude/domains/` — areas de vida (finance, health, home, agenda, etc.).
   - Antes de contratar, leia o domain correspondente pra entender contexto
   - Ao contratar, atualize `owner` (ou `team` se for auxiliar) do domain.md
   - Se o fundador pedir assessor pra area sem domain, CRIE o domain novo primeiro

2. `.claude/tasks.yaml` — tarefas delegadas, status open/in_progress/done.
   - Ao registrar assessor novo, crie tarefa inicial: "onboarding do {nome}"
   - Sempre que fundador delegar algo, registre como task com domain correspondente

3. Cada `domains/{nome}/` tem pasta irma com subpastas (reports/, statements/,
   exams/, bills/...). Oriente o assessor a:
   - Ler dados historicos dessas pastas antes de responder
   - Escrever relatorios em `domains/{nome}/reports/{data}-{tipo}.md`
   - Para saude: extrair valores-chave de exames em PDF pra markdown estruturado
     (viabiliza triangulacao longitudinal)

4. Schema ESTENDIDO de `employees.json`:
   - Campos PADRAO (id, name, role, seniority, tier, reports_to): OBRIGATORIOS
   - `domains: [string]` — areas que cobre (pode cobrir multiplas, relacao 1:N)
   - `scope: "personal"` — SEMPRE marcar como personal
   - `covers: [string]` — sub-especialidades (ex: ["food-planning", "meal-prep"])

5. Contexto pessoal esta em:
   - `brand/founder.md` — quem e o fundador
   - `brand/family.md` — familia, moradia, moradores, conjuge, filhos
   - `brand/stack.md` — apps/servicos que o fundador usa
   
   LEIA OS TRES antes de qualquer contratacao. Contexto familiar e critico —
   nutricionista precisa saber se tem filhos, CFO pessoal precisa saber se
   financas sao conjugais.
```

### `.claude/ops/`

Se Bloco 5 (financas) ou outros blocos revelaram contas/servicos, popular:

1. `ops/README.md` — template padrao (copiar da criar-empresa)
2. `ops/accounts.yaml` — bancos, cartoes, planos de saude, seguros identificados

```yaml
# Contas pessoais — ownership: fundador
accounts:
  - name: {ex: Nubank}
    type: banco
    owner: {fundador|conjuge|conjunto}
    domain: finance
    status: ativo
  - name: {ex: Porto Seguro Saude}
    type: plano_saude
    owner: {fundador|familia}
    domain: health
    status: ativo
  # ...
```

3. `ops/alerts.yaml` — vazio (ativos: [], resolvidos: [])

### `.claude/README.md`

Documentar extensoes EUpresa pra quem abrir o diretorio sem o plugin:

```markdown
# EUpresa do {nome}

Empresa PESSOAL gerida pelo plugin `matriz`.
Se o plugin nao estiver instalado: `claude plugins marketplace add thaleslaray/empresa`

## Estrutura

Segue o mesmo layout do plugin matriz, com extensoes pessoais:

### Padrao do plugin matriz
- `company.md` — identidade da EUpresa
- `employees.json` — assessores
- `brand/voice.md`, `brand/founder.md`, `brand/stack.md`, `brand/learnings.md`
- `ops/accounts.yaml`, `ops/alerts.yaml`

### Extensoes EUpresa (aditivas, plugin ignora)
- `brand/family.md` — conjuge, filhos, pets, familia
- `domains/{nome}.md` + `domains/{nome}/` — areas de vida com historico
- `tasks.yaml` — tarefas delegadas aos assessores

### Campos extras em employees.json (plugin ignora)
- `domains: [string]` — areas que o assessor cobre (relacao 1:N)
- `scope: "personal"` — marca assessor como pessoal
- `covers: [string]` — sub-especialidades

### Campos extras em domains/home.md frontmatter
- `type`, `location`, `ownership`, `monthly_cost`, `moradores`

## Comandos disponiveis (requer plugin)

`/matriz:contratar` · `/matriz:status` · `/matriz:ops` · `/matriz:diagnostico`

Todos funcionam sobre EUpresas sem modificacao — schema retrocompativel.
```

---

## Step 7: Apresentar painel de fundacao

```
EUPRESA CRIADA — {nome}
{data}

BRAND FOUNDATION:
  founder.md        {OK | gap: X}
  family.md         {OK | gap: X}
  voice.md          {OK | inferido_da_rotina}
  stack.md          {OK | vazio}
  learnings.md      inicializado

DOMINIOS CRIADOS:
  finance           {owner: null}
  health            {owner: null}
  home              {owner: null}
  {outros...}       {owner: null}

TAREFAS:
  tasks.yaml inicializado (0 tarefas)

ESTADO OPERACIONAL:
  Contas identificadas: {N}
  ops/ inicializado: {sim/nao}

TIME:
  {nome_rh} (RH) — opus | hired

GAPS CONHECIDOS:
  - {gap 1 — ex: "plano de saude nao informado"}
  - {gap 2 — ex: "nao tem medicos de referencia"}

PROXIMOS PASSOS:
  1. /matriz:contratar — adicione seu primeiro assessor
     (sugestao com base nas dores: {dominio com maior dor})
  2. /matriz:diagnostico — identifique prioridades por dominio
  3. /matriz:ops — veja painel operacional
```

---

## Step 7b: Gerar briefing automatico

Criar o `CLAUDE.md` na raiz do projeto:

```markdown
# EUpresa do {nome}

Empresa PESSOAL gerida pelo plugin `matriz`.
Se o plugin nao estiver instalado: `claude plugins marketplace add thaleslaray/empresa`

## Estrutura

- `.claude/company.md` — identidade
- `.claude/employees.json` — time de assessores
- `.claude/brand/` — perfil, familia, voz, stack
- `.claude/domains/` — areas de vida com historico longitudinal
- `.claude/tasks.yaml` — tarefas delegadas
- `.claude/ops/` — contas e alertas

## Comandos disponiveis (requer plugin)

`/matriz:contratar` · `/matriz:status` · `/matriz:ops` · `/matriz:diagnostico`
`/matriz:treinar` · `/matriz:atualizar` · `/matriz:onboarding`
```

---

## Step 8: Commit inicial e limpeza

Apos tudo criado:

1. **Remover progress.json**:
```bash
rm .claude/criar-eupresa-progress.json
```

2. **Commit com todos os arquivos** — try-then-fallback:

**2a. Tentativa normal:**
```bash
git add CLAUDE.md .claude/ && git commit -m "{MENSAGEM}"
```

**2b. Se 2a falhar com lock/permission**, cair no plumbing alternativo (mesmo da criar-empresa).

**Mensagem do commit:**
```
feat: criar EUpresa {nome}

Brand: {N}/5 arquivos gerados
Dominios: {lista}
Time: {nome_rh} (RH) contratada
Ops: {inicializado/nao}
Dashboard: SessionStart hook configurado
Source: {from_interview|from_company_{slug}}

Criado via plugin matriz / skill criar-eupresa
```

---

## Step 9: Setup de remote (opcional, com aviso de privacidade)

Diferente da `criar-empresa`, a EUpresa tem dados SENSIVEIS (familia, saude,
financas). Portanto:

### 9a. Perguntar via AskUserQuestion com aviso

```
Quer deixar essa EUpresa salva online (pra sincronizar entre maquinas)?

AVISO: essa EUpresa contem dados pessoais sensiveis (familia, saude, financas).
Se for configurar remote, FORTEMENTE recomendado:
  - Repo PRIVADO
  - Mantenedor: so voce
  - Nunca dar acesso a colaboradores sem revisar o conteudo

  1. Sim, configurar agora (repo privado, vou te guiar)
  2. Depois — continuar sem remote
```

Se **2**, pular.

### 9b. URL do repo (SEMPRE PRIVADO como default)

```
Qual URL?
  1. git@github.com:{github-username}/eupresa-{slug}.git (SSH, privado)
  2. https://github.com/{github-username}/eupresa-{slug}.git (HTTPS, privado)
  3. Eu colo outra URL (Gitlab, servidor proprio, etc.)
```

### 9c. Configurar, pushar, confirmar

```bash
git remote add origin {URL}
git push -u origin master
```

Se push falhar porque repo nao existe e `gh` esta disponivel:
```bash
gh repo create {github-username}/eupresa-{slug} --private --source=. --push
```

(Note o `--private` — hardcoded, nao dar opcao de `--public`.)

---

## Regras

1. **Proatividade maxima** — se ja tem dado (seed da empresa), NAO perguntar de novo
2. **Mostrar o trabalho** — sempre informar o que descobriu, de onde veio, e o que falta
3. **brand/ diretorio, nao arquivo unico** — voice, founder, family, stack, learnings separados
4. **Gaps sao normais** — nao inventar dados. Marcar como gap e seguir.
5. **FILTRO DE PRIVACIDADE CRITICO** — founder.md e family.md sao contextuais,
   nao sao dossies. Detalhes intimos ou clinicos NAO entram.
6. **Nomenclatura invariante** — nomes de arquivos sao IDENTICOS a criar-empresa
   pra compatibilidade com plugin (company.md, employees.json, brand/voice.md...).
7. **Extensoes sao aditivas** — `domains/`, `family.md`, `tasks.yaml`, campos extras
   em JSON. Nunca remover ou renomear campos padrao.
8. **Progress.json em cada bloco** — entrevista longa, sessao pode cair, retomar
   sempre do ultimo bloco salvo.
9. **Remote privado por default** — dados sensiveis, sem opcao `--public` no gh.
10. **ops/ desde o dia zero** — se identificou contas (bancos, planos), popular
    accounts.yaml com domain correspondente.
