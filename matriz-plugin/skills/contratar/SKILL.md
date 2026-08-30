---
name: contratar
description: >
  Contrata novo funcionario via RH — briefing, pesquisa de mercado global,
  scorecard de competencias, candidatos com trade-offs, e criacao de arquivos
  (skill + agent + employees.json). Suporta import de skills existentes.

  TRIGGER when: "contratar copywriter", "preciso de um ads manager", "adicionar
  alguém no time", "importar skill externa", "quero ajuda com X" (onde X implica
  necessidade de especialista novo).

  DO NOT TRIGGER when: já tem funcionario pra esse cargo (use /matriz:treinar
  pra incrementar), ou quando é tarefa de curto prazo (user invoca skill
  diretamente sem contratar).
user-invocable: true
disable-model-invocation: true
argument-hint: "[cargo ou especialidade] [--import /path] [--reset]"
---

# /contratar

Processo de contratacao com tres modos:
1. **Pesquisa** (default, v4.0+) — briefing + **scorecard-first** + descoberta paralela de skills + criacao de arquivos. LIA infere o scorecard cruzando domain + brand + team + prompt, fundador VALIDA.
2. **Import** (`--import /path`) — importar funcionario de diretorio existente
3. **Gerencial** — fluxo profundo para heads/gerentes (tambem scorecard-first, com enfase em skills de supervisao)

**Contexto necessario:** o fluxo scorecard-first depende de `brand/` preenchido. Se a empresa estiver crua, rode `/matriz:contexto` antes — ele ingere material operacional (WhatsApp, planilhas, copy, docs fiscais) e enriquece `brand/`. `/contratar` le `brand/` direto via `scripts/scorecard-inference.py`.

## Flags

| Flag | O que faz |
|------|-----------|
| `--import /path` | Importar funcionario de diretorio existente (pula scorecard + pesquisa) |
| `--reset` | Limpar TUDO do cargo e comecar do zero (research, skill, agent, employees.json) |

O fundador acompanha e aprova diretamente.

## ⛔ Stages de pesquisa inviolavelmente obrigatórios (mesmo em auto mode)

`/contratar` tem 3 stages de pesquisa externa que **NÃO podem ser pulados**, independente de quão rico esteja `brand/`, quão canônico seja o cargo, ou quanto auto mode pressione por economia:

1. **Stage SCORE-1** — descoberta paralela de skills existentes (4 subagents: local, GitHub canonical, registries, aggregator)
2. **Stage 3** — pesquisa externa nos gaps do scorecard via `/pesquisa -f` bilingue
3. **Stage 4** — validação de frameworks contra fontes oficiais + constraints de plataforma

**Regra:** em cada stage, criar o marker correspondente ao completar:
- `touch ~/.claude/.contratar-stage-score-1-done`
- `touch ~/.claude/.contratar-stage-3-done`
- `touch ~/.claude/.contratar-stage-4-done`

Cleanup final do Stage 5 remove os 3 markers.

**Barreira mecânica (v4.1.1+):** o hook `block-skip-stages.sh` bloqueia qualquer `Write`/`Edit` em `.claude/skills/` ou `.claude/agents/` durante `/contratar` se os 3 markers não existirem. Se o modelo tentar pular um stage, hook bloqueia no próximo Write do Stage 5.

**NÃO racionalize pulos com:**
- ❌ "brand/ já é rico, a pesquisa externa não vai achar nada novo"
- ❌ "controller/copywriter é cargo canônico, skills locais bastam"
- ❌ "auto mode, fundador quer velocidade"
- ❌ "economiza ~200k tokens Perplexity"

Por quê: skill sem validação externa é **dado falso**. Se pesquisa retorna vazio pra cargo canônico — ótimo, mas **rodou**, é auditável, artefato em `.claude/research/{cargo}/` existe. Isso é diferente de assumir que vai retornar vazio.

**Aprendizado documentado:**
- 2026-04-22 (CLARA v2): auto mode pulou `/pesquisa -f` direto, Phase Gate ≥2 fontes virou teatro
- 2026-04-23 (CLARA v3): atalho recorrente com mesmo racional "brand rico" — dogfood provou que texto sozinho não segura, precisa hook mecânico

Bypass legítimo (raro): `CLAUDE_HOOK_BYPASS_STAGES=1` — só pra `--import` manual, correção pós-facto ou retomada de fluxo interrompido. NUNCA pra economia de tempo/tokens em fluxo normal.

## ⛔ Human-in-the-loop inviolável (mesmo em auto mode)

`/contratar` tem **5 pontos de `AskUserQuestion` que NÃO podem ser pulados**, independente de auto mode, modo autônomo, ou qualquer outra pressão por "economia de tempo/tokens":

1. **Contexto pré-hire (v5.1.0+)** — fundador escolhe entre 4 modos de input adicional ([1] livre / [2] audit / [3] hire-and-audit / [4] pula). A pergunta é inviolável; a escolha pode ser [4] pula. Aplica apenas no fluxo default (não em --import nem --reset).
2. **Stage SCORE-0 passo 3** — fundador valida scorecard inferido (core skills, confidence, perguntas calibradas)
3. **Stage SCORE-2** (v4.2.0+: HITL TRIPLO, v5.1.0+: pergunta (c+) opcional, **v5.5.0+: TaskCreate granular item-a-item**) — fundador aprova herança candidate-por-candidate via TaskCreate. Cada skill/MCP/reference vira uma task separada com status `pending` e o fluxo só avança quando todas estão resolvidas (`completed` ou `cancelled`). Ver seção `## Stage SCORE-2 — Aprovação granular via TaskCreate` abaixo. **Pergunta (c+) v5.1.0+:** após apresentar MCPs descobertos, perguntar opcionalmente "Você quer sugerir algum MCP que eu não descobri? (nome, npx command, URL repo, link smithery)". Aceita texto livre. Skill valida o MCP sugerido (curl no repo / npx --version / smoke test se já configurado) ANTES de aceitar e registrar em `integracoes_disponiveis` no employees.json. NÃO mexe no `~/.claude/.mcp.json` global automaticamente — apenas registra a sugestão validada; fundador adiciona à config global manualmente quando quiser.
4. **Pergunta de ênfase** — fundador define regra #1 inviolável do cargo
5. **Apresentar candidato** — fundador aprova nome / tier / escopo antes da criação

**Regra:** em cada um desses 5 pontos, o modelo DEVE invocar `AskUserQuestion` de verdade (tool call que pausa e aparece no terminal do fundador). NÃO pode responder sozinho. NÃO pode escolher "opção Recommended" automaticamente. NÃO pode racionalizar "o fundador está em auto mode, então assumir a resposta".

**Por que inviolável:** scorecard-first só funciona com fundador corrigindo a inferência. Se modelo auto-responde, o fluxo colapsa pra "LLM contrata LLM" — scorecard fica genérico, erros de `brand/` não são pegos, contratação fake entra no time. Toda a economia de tokens de v4.0 vs v3.19 depende de o fundador cortar gaps irrelevantes nestes 5 pontos.

**Aprendizado CLARA v2 (2026-04-22):** em incidente documentado, modelo em auto mode pulou `/pesquisa -f` e chamou `perplexity_research` direto com racional "consolido 4 queries em 1 pra economizar tokens". Texto "INVIOLÁVEL" do SKILL.md não segurou — foi preciso hook mecânico (`block-direct-research.sh` em `hooks/hooks.json`) pra barrar estruturalmente. **Análogo aqui:** se alguma execução demonstrar modelo pulando `AskUserQuestion` nos 4 pontos críticos, hook equivalente será adicionado em v4.0.4+.

**Modo correto em auto mode:** modelo executa Stages mecânicos (SCORE-0 passo 1-2, SCORE-1 scanners paralelos, Stage 3 pesquisa nos gaps, Stage 4 validação, Stage 5 criação) sem pedir confirmação, MAS pausa nos 4 AskUserQuestion críticos. Auto mode = autonomia em operações mecânicas, NÃO autoriza pular decisões do fundador.

## Pre-requisitos

Verificar que `.claude/company.md` e `.claude/employees.json` existem.
Se nao existirem, instruir: "Use /criar-empresa primeiro."

### Pre-flight check v5.2.0+ — brand/ enviesado por chat

**Antes de prosseguir**, detectar se o `brand/` foi gerado majoritariamente de chat
(WhatsApp, Slack, etc) sem validação humana. Brand enviesado pode ter "frameworks
canônicos" que são na verdade frases ditas em contexto crítico.

**Como detectar:**

1. Listar `brand/*.md`
2. Pra cada arquivo, ler frontmatter:
   - Se `sources: [whatsapp-...]` (ou similar) presente
   - E NÃO tem campo `validated_by: {humano}` ou `last_validated`
   - → marcar como "enviesado"
3. Calcular: arquivos enviesados / total

**Threshold:**

- **Enviesados ≥ 50% do brand/** → AVISO ao fundador antes do SCORE-0:

```
⚠️ ATENÇÃO: brand/ desta empresa tem {N}/{M} arquivos derivados de chat
sem validação humana ({lista}).

Risco: scorecard pode inferir frameworks que são frases em chat (contexto
específico) como se fossem doutrina canônica. Aprendizado dogfood Renata
2026-04-29: 30% do scorecard veio com termos defasados desse jeito.

Recomendação: rode `/matriz:contratar` mesmo (entrevista de peer humano
sênior em SCORE-0 vai validar e marcar deprecated o que for entulho)
OU recalibre `brand/` antes via `/matriz:contexto` em modo validação.

Continuar mesmo assim?
```

`AskUserQuestion` com 3 opções:
1. "Continuar — entrevista peer humano vai filtrar entulho" (Recommended)
2. "Pausar — vou recalibrar brand/ via /matriz:contexto antes"
3. "Não há peer humano sênior no domínio — aceitar risco e seguir"

Se #3 e brand/ enviesado: aplicar `validate_hire_30d: true` automaticamente
(ver Contexto pré-hire modo [3]).

## Contexto pré-hire (v5.1.0+)

**Quando aplicar:** apenas no fluxo default. Pular se `--import` ou `--reset`.

Logo após pré-requisitos, ANTES do briefing, apresentar via `AskUserQuestion`:

```
Antes de inferir scorecard, você quer dar mais contexto?
  [1] 🟢 Quero falar mais (input livre ~5min, sem credenciais)
  [2] 🟢 Tenho acessos pra você auditar (~30-60min, com credenciais)
  [3] 🟡 Contrata e audita no onboarding (flag validate_hire_30d)
  [4] ⚪ Pula, segue scorecard direto (comportamento atual)
```

A pergunta-modo é HITL inviolável (ver lista acima). A escolha pode ser `[4] Pula`.

**Detalhamento completo** (custos, fluxo passo-a-passo de cada modo, adaptação por
cargo, fundamentação): ver `references/contexto-pre-hire.md`.

## Flag `--reset`

Se `--reset` foi passado, limpar TUDO antes de comecar (sem perguntar):

1. Identificar o `{id-do-cargo}` pelo argumento (ex: "estrategista de marketing" → "estrategista-mkt")
2. Se `.claude/research/{id-do-cargo}/` existir → renomear para `{id-do-cargo}-bkp-{timestamp}/`
3. Se `.claude/skills/{id}/` existir → deletar
4. Se `.claude/agents/{id}.md` existir → deletar
5. Se registro existir em `employees.json` → remover
6. Informar: "Reset completo. Comecando do zero."
7. Prosseguir direto pro briefing (pular secao "Pesquisa anterior")

---

## Modo Import (`--import`)

Para contratar funcionario a partir de arquivos ja prontos (ex: pacote comprado,
funcionario de outra empresa, backup de funcionario demitido).

### Input esperado

O diretorio apontado deve conter no minimo:
```
/caminho/fornecido/
├── SKILL.md              ← obrigatorio
└── references/           ← opcional
    └── *.md
```

### Fluxo

1. **Validar estrutura** — verificar que SKILL.md existe e tem frontmatter valido
   (name, description). Se faltar, informar o que esta faltando.

2. **Ler e analisar** — ler SKILL.md + todas as references/.
   Extrair: nome, cargo, especialidade, ferramentas mencionadas, frameworks.

3. **Apresentar ao fundador** via AskUserQuestion:
   ```
   IMPORTACAO DE FUNCIONARIO

   Origem: {caminho}
   Nome: {name do frontmatter}
   Especialidade: {extraida do conteudo}
   Conteudo: {X linhas SKILL.md, Y references}

   Dominio operacional: {ferramentas encontradas}
   Dominio estrategico: {frameworks encontrados}
   Constraints: {sim/nao — tem secao de constraints?}

   PROBLEMAS DETECTADOS:
   - {lista de problemas, se houver: frontmatter incompleto, sem references, etc}

   Importar como esta, ajustar algo, ou cancelar?
   ```

4. **Se aprovado:**
   - Copiar para `.claude/skills/{id}/`
   - Gerar `.claude/agents/{id}.md` (cracha)
   - Registrar no `.claude/employees.json`
   - Perguntar seniority e tier se nao estiver no frontmatter

5. **Se "ajustar":**
   - Aplicar ajustes solicitados
   - Re-apresentar

6. **Validacao pos-import** (opcional mas recomendado):
   - Perguntar: "Quer rodar validacao estrategica contra fontes oficiais?"
   - Se sim, executar Stage 4 (validacao) do fluxo especialista

---

## Company Profile Operacional

ANTES de qualquer briefing ou pesquisa, montar um snapshot estruturado da empresa.
Este snapshot e **filtro obrigatorio** em toda pesquisa — queries que ignorem o contexto
da empresa serao genericas e ineficazes (ex: sugerir Kiwify quando a empresa usa Hotmart).

Ler e sintetizar:
- `.claude/company.md` — identidade, modelo de negocio
- `.claude/brand/products.md` — produtos, precos, funil
- `.claude/brand/voice.md` — tom, linguagem
- `.claude/brand/audience.md` — publico-alvo, segmentos
- `.claude/brand/stack.md` — ferramentas e plataformas conectadas
- `.claude/employees.json` — time atual

Montar snapshot no formato:

```
COMPANY PROFILE:
- Negocio: {tipo — ex: infoproduto educacao}
- Nicho: {nicho — ex: automacao com IA}
- Plataforma de vendas: {ex: Hotmart}
- Funil: {modelo — ex: tripwire → core → high-ticket}
- Canal principal de aquisicao: {ex: Meta Ads}
- Stack tecnico: {ferramentas — ex: Cloudflare, GA4, Meta Pixel}
- Publico: {resumo do ICP}
- Time atual: {N} pessoas — {lista: nome (cargo)}
```

Este snapshot e passado a TODOS os subagents e usado como contexto em TODAS as queries.
NAO pesquisar sem ele. NAO confiar em inferencias — usar dados reais do brand/.

---

## Fluxo scorecard-first (DEFAULT v4.0+)

Em empresas tradicionais quem contrata OPERA o domínio — sabe listar skills que o cargo precisa. Em empresa-IA solo founder, frequentemente NÃO opera — contrata justamente pra delegar.

A solução: **LIA infere o scorecard cruzando 4 fontes**; fundador VALIDA:
1. **Domain knowledge do cargo** — universais do título (ex: controller → fechamento mensal, DARFs)
2. **Brand/** (`.claude/brand/`) — contexto filtrante (regime fiscal, stack, porte, canal)
3. **Team state** (`employees.json`) — pra cruzar gaps com skills existentes
4. **Prompt do user** — o que o fundador disse explicitamente

O scorecard vira ENTRADA das pesquisas em vez de SAÍDA — o funil externo só busca skills/frameworks/benchmarks pros items validados.

**Se `brand/` estiver vazio ou pobre**, a inferência fica genérica. Recomende `/matriz:contexto` antes — ele ingere material operacional (WhatsApp, planilhas, copy, docs fiscais) e enriquece `brand/` sistematicamente. `/contratar` é consumidor de `brand/`, não ingeridor.

Detalhes completos em `references/fluxo-especialista.md` (especialistas/executores) ou `references/fluxo-gerencial.md` (heads/gerentes).

---

## Entrevista Interna

ANTES do briefing com o fundador, consultar o time existente para entender
necessidades reais, sobrecarga e gaps percebidos. O time sabe melhor que ninguem
onde doi.

### Dois modos

**Modo Discovery** (`/contratar` sem argumento):
O fundador nao sabe exatamente quem precisa. Entrevista busca DESCOBRIR o gap.
Perguntas: "Do que voce esta precisando? Esta sobrecarregado em que?
Que tipo de pessoa te ajudaria mais?"

**Modo Direcionado** (`/contratar {cargo}`):
O fundador ja sabe o cargo. Entrevista busca CALIBRAR o perfil.
Perguntas: "Vamos contratar um {cargo}. O que ele deveria saber?
O que voce gostaria que ele tirasse de voce? O que ele precisa entender
do seu trabalho pra vocês colaborarem bem?"

### Selecao de entrevistados (v5.2.0+ — peer humano OBRIGATÓRIO no domínio do cargo)

**Regra inviolável v5.2.0:** se houver **humano sênior ATIVO** no domínio do cargo
(detectado via `brand/team.md`), entrevistá-lo é OBRIGATÓRIO antes de inferir
scorecard. **Não basta entrevistar agentes IA peer.**

**Por que (aprendizado dogfood — Renata 2026-04-29):** o `/matriz:contratar` v5.1.0
entrevistou apenas agentes IA peer (Caio + CLARA) na contratação da Renata
(Estrategista de Aquisição Meta Ads). NÃO entrevistou Léo Martins (humano sênior,
gestor de tráfego ATIVO da escola, peer central do domínio). Resultado: scorecard
inferiu frameworks de WhatsApp ingerido (corredor polonês, escala lateral, LEADSCORE
4 faixas, intraday) que Léo havia ABANDONADO ou usado em contexto crítico — virou
30% de entulho no scorecard. Detalhes em `docs/feedback.md` 2026-04-29.

**Detecção do peer humano sênior ativo:**

1. Ler `brand/team.md` da empresa
2. Cruzar com domínio do cargo (do prompt/scorecard inferido). Mapeamento:
   - Tráfego/ads → `Gestor de Tráfego`, `Performance`, `Mídia paga`
   - Copy → `Copywriter`, `Editor`, `Conteúdo`
   - Tracking → `Tracking specialist`, `Data engineer`, `Analista BI`
   - Operações → `COO`, `Diretor de operações`
   - (etc — adaptar)
3. Se encontrou ≥1 humano com função-match ATIVO (`status: active`):
   - **OBRIGATÓRIO entrevistar antes de inferir scorecard**
   - Apresentar como entrevista PRIMEIRA, antes dos agentes IA peer

Analisar o cargo pretendido (ou a necessidade geral) e identificar quem tem
**interface direta** com o novo hire. Apresentar sugestao ao fundador via AskUserQuestion:

```
ENTREVISTA INTERNA — Preparacao para contratacao

{Se modo discovery: "Voce nao especificou um cargo. Vou consultar o time pra entender onde estao os gaps."}
{Se modo direcionado: "Vamos contratar um {cargo}. Vou consultar o time pra calibrar o perfil."}

Sugiro entrevistar:
- {Nome} ({cargo}) — {motivo: ex: "interface direta com tracking, depende de dados confiaveis"}
- {Nome} ({cargo}) — {motivo}

Quer que eu fale com todos do time ou so com esses?
```

Fundador escolhe: "so esses" | "todos" | "adiciona X" | "pula entrevista".

### Execucao

Para cada entrevistado, spawnar via SendMessage com prompt adaptado ao modo:

**Modo Discovery:**
```
{Nome}, a empresa esta avaliando contratar alguem novo pro time.
Preciso entender sua perspectiva:
1. Tem alguma area onde voce sente que esta sobrecarregado(a)?
2. Que tipo de especialista te ajudaria mais no dia a dia?
3. Tem alguma tarefa que voce faz hoje que deveria ser de outra pessoa?
Responda de forma direta — suas respostas vao ajudar a definir a vaga.
```

**Modo Direcionado:**
```
{Nome}, estamos avaliando contratar um(a) {cargo} pro time.
Preciso entender sua perspectiva:
1. O que esse(a) {cargo} deveria saber pra trabalhar bem com voce?
2. Tem alguma tarefa no seu escopo que poderia ser transferida pra ele(a)?
3. Que informacao ou entrega voce precisaria receber dessa pessoa regularmente?
Responda de forma direta — suas respostas vao calibrar o perfil da vaga.
```

**Modo Direcionado — peer humano sênior ATIVO no domínio (v5.2.0+ inviolável):**

Pra peers humanos sêniores no domínio do cargo, perguntas SÃO MAIS PROFUNDAS porque
eles operam o sistema real:

```
{Nome}, estamos contratando uma agente IA pra {cargo} — área onde você é
operador sênior ativo. Preciso 4 perguntas chave pra calibrar o agente
sem incluir informação defasada:

1. **Frameworks ATIVOS:** quais frameworks/táticas você USA HOJE
   (não usou um dia, mas USA na operação atual)?

2. **Frameworks ABANDONADOS:** quais você usou no passado e PAROU? Por quê?
   (Importante: brand/ pode ter capturado frases suas em chat de quando
   ainda usava — quero filtrar entulho.)

3. **Mínimo viável de conhecimento:** o que esse(a) agente PRECISA SABER
   pra trabalhar com você sem te atrapalhar?
   E o que ele(a) NÃO PRECISA saber (territory seu, não dele/dela)?

4. **Anti-padrões:** que erros recorrentes você vê em juniors do domínio?
   O agente NÃO PODE cometer esses erros.

Responda de forma direta — sua resposta é mais importante que qualquer
fonte externa que eu pesquise. Você é a fonte primária do domínio.
```

**O que filtrar com base nas respostas:**
- Items mencionados em "frameworks abandonados" → marcar `[deprecated_by: {nome}, {data}]` em `brand/`
- Items em "frameworks ativos" → priorizar no scorecard
- "Anti-padrões" → entrar em `constraints` do SKILL.md do agente

Detalhes operacionais em `references/peer-humano-entrevista.md`.

### Output

Consolidar respostas e apresentar ao fundador:

```
RESULTADO DA ENTREVISTA INTERNA

{Nome} ({cargo}):
- Pediu: {resumo}
- Transferiria: {o que quer delegar}
- Precisa receber: {entregas esperadas}

{Nome} ({cargo}):
- Pediu: {resumo}
- Transferiria: {o que quer delegar}
- Precisa receber: {entregas esperadas}

SINTESE: O time precisa de alguem que {resumo consolidado}.
{Se modo discovery: "Sugiro abrir vaga para {cargo sugerido} com foco em {foco}."}
{Se modo direcionado: "O perfil ideal de {cargo} deveria priorizar {prioridades do time}."}
```

O output da entrevista alimenta o briefing com o fundador como contexto adicional.
As necessidades do time viram **input real** pro briefing, nao inferencias da Lia.

---

## Briefing com o fundador

Usar o Company Profile Operacional + resultado da Entrevista Interna como base.
Verificar duplicidade: se ja existe especialista similar com status "hired", informar.

**Mapear dominios do time existente.** Ler SKILL.md de cada colega (so o resumo das
4-5 secoes, nao as references). Montar lista: {colega} cobre {dominio} no nivel {operacional/estrategico}.
Usar esse mapa durante TODO o briefing — opcoes de escopo devem refletir o que JA
esta coberto vs o que falta. Distinguir dominio PRIMARIO vs SECUNDARIO de cada colega.
Se um dominio e PRIMARIO de um colega, apresentar como "definir estrategia de X ({colega} executa)".
Se um dominio e SECUNDARIO de um colega, apresentar como "assumir X por completo
({colega} faz hoje como side job, seria transferido pro novo hire)".

O briefing e CONVERSACIONAL via AskUserQuestion.
O argumento do comando pode ser vago ("gestor de conteudo") — o briefing resolve
TODA ambiguidade. Fazer quantas perguntas forem necessarias ate ter clareza total.

**Regra: NAO iniciar pesquisa enquanto houver ambiguidade.**

**Contexto disponivel neste ponto:** Company Profile + Entrevista Interna + Mapa de dominios.
A Lia ja chega com: "Conversei com o time: {Nome} pediu X, {Nome} pediu Y. Com base
nisso e no perfil da empresa, sugiro {cargo} com foco em {foco}. Concorda?"

Perguntas obrigatorias (uma por vez, adaptar ao contexto):

1. **Executor ou gerente?**
   "Essa pessoa vai executar o trabalho ou gerenciar outros especialistas?"

2. **Escopo do dia a dia** (ja informado pela entrevista interna)
   "Com base no que o time pediu, o escopo seria {X}. Quer ajustar?"

3. **Natureza do cargo** (determina Stage 2)
   Avaliar se o cargo e **tool-heavy** ou **knowledge-heavy**:
   - **Tool-heavy:** opera ferramentas/APIs como acao principal (ex: gestor de trafego opera Meta Ads API, dev opera Git/CI/CD). Stage 2 busca MCPs e integracoes.
   - **Knowledge-heavy:** pensa, analisa e documenta como acao principal (ex: estrategista define ICP/funil, copywriter escreve). Stage 2 busca skills existentes e frameworks no marketplace.
   NAO perguntar ao fundador — inferir do escopo. Se ambiguo, perguntar.

4. **Subordinados** (se gerente)
   "Quem vai reportar a ele? Quantos especialistas? Quais especialidades?"

5. **Seniority** (define escopo de responsabilidade, NAO profundidade de pesquisa)
   Opcoes via AskUserQuestion:
   - **Senior (Recomendado):** Decide e executa no dominio dele com autonomia. Default natural.
   - **Pleno:** Executa tarefas definidas, precisa de direcao nas decisoes.
   - **Especialista:** Decide, executa e da direcao a colegas em dominios adjacentes.
   A escolha ajusta o tom do Fluxo de Trabalho no SKILL.md (secao 4):
   pleno = prescritivo, senior = autonomo, especialista = autoridade sobre colegas.
   A pesquisa (stages 1-4) e identica independente do nivel.

Perguntas de aprofundamento (fazer se ainda houver duvida):

6. **Prioridade**
   "Se tivesse que escolher UMA coisa que essa pessoa precisa fazer bem, o que seria?"

7. **Ferramentas** (so para tool-heavy)
   "Tem alguma ferramenta ou plataforma obrigatoria?"

8. **Entregaveis**
   "Qual o tipo de entrega concreta?"

9. **Restricoes**
   "Tem algo que essa pessoa NAO deve fazer?"

Quando estiver claro, confirmar: "Entendi que voce quer X. Correto?"

A resposta do briefing define QUAL FLUXO seguir:
- **Executor** → Fluxo Especialista (marketplace-first)
- **Gerente/Head** → Fluxo Gerencial (pesquisa profunda)

### Pesquisa anterior

Se `--reset` foi passado, esta secao ja foi executada. Pular.

Se `.claude/research/{id-do-cargo}/` ja existir, PERGUNTAR ao fundador:
1. **Reaproveitar** — continuar de onde parou
2. **Refazer do zero** — renomear pasta para backup e criar nova
3. **Reaproveitar parcial** — manter o que ja foi feito, refazer o resto

NAO decidir sozinho.

---


## Fluxos de contratacao

O fluxo depende do tipo de cargo (definido no briefing):

### Cargo gerencial (Head/Gerente/Diretor)
Ler `${CLAUDE_SKILL_DIR}/references/fluxo-gerencial.md` e seguir as instrucoes.

### Cargo especialista (Executor)
Ler `${CLAUDE_SKILL_DIR}/references/fluxo-especialista.md` e seguir as instrucoes.

## Ferramentas de pesquisa

Ver `CONNECTORS.md` para mapeamento completo de ferramentas.

### Motor principal (v3.19+): `/pesquisa -f`

**Todos os Stages externos (2, 3, 4) usam `/pesquisa -f` como motor padrao.**

Por que:
- Funil 3 niveis estruturado: varredura → analise → deep dive paralelo
- **Phase Gate por fatos-chave** — afirmacoes factuais centrais precisam ≥2 fontes independentes
- **CRAAP scoring** de fontes (score 0-100 por criterio, nao so tier)
- **Domain filters** (ex: `site:gov.br OR site:receita.fazenda.gov.br` pra temas fiscais BR)
- Output persistente em disco

Flag `-f` (full) e padrao porque o fluxo-especialista ja tem HITLs naturais
(briefing, apresentar skills, apresentar candidato). HITL DENTRO de cada Stage
seria redundante.

Quando NAO usar `-f`:
- Escopo muito aberto ("benchmarks mercado infoprodutor BR" — tema gigante)
- Cargo novo sem definicao clara do dominio (fundador explicitamente sem direcao)
- Subagent detecta ambiguidade → pode chamar `/pesquisa` sem flag especificamente

### Regra bilingue (EN + PT-BR) — NOVA v3.19

**Toda query de pesquisa externa DEVE ser rodada 2x:** uma em ingles e uma em portugues.

Razao: empresas brasileiras tem contexto legal/cultural/operacional especifico.
Pesquisa monolingue em ingles traz frameworks US-centric que nao refletem
realidade BR (leis, regulacoes, praticas contabeis, canais de comunicacao).

Output bilingue consolidado:
- Tabela comparativa "framework US" vs "equivalente/pratica BR"
- Apontar divergencias explicitas
- Pra dominios BR-heavy (fiscal, trabalhista, consumidor, comunicacao
  interna): pesquisa PT-BR tem **peso maior**
- Pra dominios universais (frameworks FP&A, estatistica, ML, arquitetura):
  pesquisa EN mantem peso padrao

### Ferramentas auxiliares

- **~~deep-research** — deep dive quando `/pesquisa` nao for suficiente
- **~~quick-research** — queries rapidas pontuais fora do funil
- **~~fetch** — ler paginas de skills encontradas no marketplace
- **~~scrape** — raspar documentacao oficial (fonte primaria) + install counts do skills.sh

Fallback: se `/pesquisa -f` falhar, compensar com ~~deep-research + ~~quick-research.

### Regra de fonte primaria (~~quick-research → ~~scrape)

Quando o conhecimento envolve DINHEIRO ou REGRAS DA PLATAFORMA:
1. **~~quick-research** para LOCALIZAR — achar URLs de docs oficiais, changelogs, specs
2. **~~scrape** para CONFIRMAR — raspar o conteudo real da pagina oficial
3. **Extrair** numeros exatos, deprecations, deadlines da fonte primaria

NAO confiar em resumos do Perplexity para: rate limits, deprecations, specs de criativos,
limites de conta, deadlines de migracao. Sempre confirmar na fonte.

Exemplos de fontes primarias por plataforma:
- Meta Ads → developers.facebook.com/docs/marketing-api/
- Google Ads → developers.google.com/google-ads/api/docs/
- TikTok Ads → business-api.tiktok.com/portal/docs

## Fontes de pesquisa obrigatorias (marketplace de skills)

Ver lista completa em: `references/fontes-pesquisa.md`

Resumo: use `openclaw/skills` (~130k skills) como fonte principal via
script `search-skills.sh`. Complementar com Perplexity, skills.sh (install
counts), e curadorias manuais. Detalhes de acesso, filtros e fallback
chain estao no reference.

### Apresentacao de skills encontradas

Skills externas sao fontes de mineracao, nao pacotes pra instalar.
A apresentacao ao fundador mostra o PLANO DE EXTRACAO (o que entra e o que fica de fora),
nao a skill inteira. Ver formato em "Apresentar descobertas ao fundador".

## Stage SCORE-2 — Aprovação granular via TaskCreate (v5.5.0+)

**Substitui (v5.5.0+) o `AskUserQuestion` em batch por `TaskCreate` item-a-item.**

### Por quê (aprendizado HELENA 2026-05-08)

Pesquisa de contratação da HELENA (assessor-juridico, EUpresa Thales) gerou 1.070 linhas em 5 frentes mapeando 11+ candidates Tier S/A:

- 3 skills Tier S (`advogado-especialista`, `ChatJurídico`, `mcp-fiscal-brasil`)
- 2 skills Tier A (`sped-fiscal-br`, `legal-contract-generator`)
- 4 MCPs jurídicos BR (`mcp-dadosbr`, `brlaw_mcp_server`, `pje-mcp-server`, Datajud key)
- ~600 linhas de legislação 2026 + jurisprudência STF/STJ datada como referências

**Resultado real:** **0 candidates instalados.** O Stage SCORE-2 colapsou a decisão num `AskUserQuestion` em batch ("aprova herança em (a) skills locais, (b) skills externas, (c) MCPs?") e o fundador interpretou como aprovação da estrutura do hire — não item-a-item. A skill `assessor-juridico` foi criada do zero, sem herdar nada da pesquisa externa. Pesquisa virou artefato teórico, não estado operacional.

**Diagnóstico:** `AskUserQuestion` agrega múltiplas decisões num único prompt → cognitive load força colapso de granularidade. `TaskCreate` quebra cada decisão em item visível e rastreável → fundador não consegue "aprovar tudo por inércia" sem ver cada um.

### Mecânica

Após Stage SCORE-1 (descoberta) + Stage 3 (pesquisa de gap) + Stage 4 (validação), a skill DEVE criar **uma task por candidate** via `TaskCreate`:

```
TaskCreate({
  content: "[SKILL-EXTERNAL] advogado-especialista (majiayu000) — Tier S — backbone BR multi-área (CF/88, CC, CPC, CLT, CDC, ECA, LGPD + STF/STJ). Carrega princípio 'nunca inventar lei/súmula/processo' → alinhado à Regra #1 da HELENA",
  status: "pending",
  activeForm: "Aprovando instalação de advogado-especialista"
})
```

**Categorias obrigatórias** (prefixo entre colchetes no `content`):

| Prefixo | Significado | Ação se aprovado |
|---------|-------------|------------------|
| `[SKILL-LOCAL]` | Skill já em `~/.claude/skills/` ou plugin instalado | Adicionar ao frontmatter `skills:` do agent |
| `[SKILL-EXTERNAL]` | Skill em GitHub/registry pública | `git clone` ou `npx add-skill` em `~/.claude/skills/` + adicionar ao agent |
| `[MCP-EXISTING]` | MCP já em `~/.claude/.mcp.json` | Adicionar ao `tools:` do agent |
| `[MCP-NEW]` | MCP novo (precisa edit em `.mcp.json`) | Mostrar config completo + pedir confirmação dupla antes de editar |
| `[REFERENCE]` | Material doutrinário (legislação, jurisprudência, playbook) | Salvar em `.claude/skills/{agent}/references/` |
| `[KEY]` | API key necessária pra MCP funcionar | Mostrar onde obter + onde configurar (env var ou .mcp.json) |

### Apresentação ao fundador

Após criar todas as tasks em paralelo, mostrar mensagem única:

```
🎯 Criei {N} tasks de aprovação na lista. São candidates do research:

  Skills externas:    {n_skill_external}
  Skills locais:      {n_skill_local}
  MCPs novos:         {n_mcp_new}
  MCPs existentes:    {n_mcp_existing}
  References:         {n_reference}
  API keys:           {n_key}

Vai item por item. Pra cada uma você pode:
  • "aprova"     → eu instalo/configuro agora
  • "skip"       → marco como dispensado, sigo
  • "adia"       → marco pra revisar depois (vai pra integracoes_disponiveis no employees.json)
  • "mais info"  → te mostro o trecho do research

Ou em batch:
  • "aprova tudo do Tier S"
  • "skipa tudo de MCP novo"
  • "aprova {id1,id2,id3}"

Quando todas resolvidas, eu sigo pro Stage 5 (criação do agent).
```

### Regra de avanço

NÃO avançar pro Stage 5 enquanto houver `TaskList` com pelo menos uma task em `status: pending` da categoria SCORE-2.

Cada task resolvida vira:
- `completed` + ação técnica executada (clone/install/config) + nota com link/path
- `cancelled` + nota `"skipped by fundador: {razão opcional}"`

Tasks adiadas: `cancelled` + nota `"adiado — registrado em integracoes_disponiveis"` + entry em `employees.json`:

```json
"integracoes_disponiveis": [
  {
    "id": "advogado-especialista",
    "tipo": "skill-external",
    "tier": "S",
    "fonte": "github.com/majiayu000/claude-skill-registry",
    "status": "adiado_por_fundador",
    "research_ref": ".claude/research/{agent}/01-skills-research.md#tier-s",
    "data_decisao": "2026-05-08"
  }
]
```

### Batch operations

Fundador pode pedir batch (`"aprova tudo do Tier S"`, `"skipa tudo de MCP novo"`). Modelo então faz `TaskUpdate` em loop:
- Filtra tasks por critério (Tier no `content`, prefixo de categoria)
- Para cada uma: confirma intent ("Vou aprovar 3 skills: X, Y, Z. Confirma?") + executa após "sim"

**Crítico:** estado inicial é SEMPRE granular (uma task por candidate). Batch é atalho de resolução, não atalho de criação.

### Aprendizado documentado

- **2026-05-08 (HELENA / EUpresa Thales):** research de 1.070 linhas mapeou 11+ candidates Tier S/A. SCORE-2 colapsou decisão em pergunta-batch genérica → 0 instalados. Skill `assessor-juridico` virou MVP isolado, pesquisa virou artefato teórico. Solução v5.5.0: TaskCreate granular força fundador a ver cada candidate individualmente, transforma research em "lista de itens com decisão registrada" em vez de "documento interessante mas teórico".

## Quality gates

Verificar manualmente que cada stage gerou os arquivos esperados antes de avancar.

## Fase 5 — Eval automatico pos-criacao

Apos o agente ser criado (arquivo em `.claude/agents/{id}.md` + entry em
`employees.json`) mas ANTES do commit final, rodar validacao automatica via
`/matriz:avaliar`.

### Execucao

Invocar `/matriz:avaliar {id} --depth standard` (ou `Skill(skill="avaliar")`
passando o id como argumento).

A skill de avaliacao roda:
- Camada 1 (estrutura) — 10 checks mecanicos no arquivo do agent
- Camada 2 (triggering) — ~10 LLM calls pra validar description

Custo adicional: ~30-60s + ~10 LLM calls.

### Tratamento do verdict

Baseado no JSON retornado pelo avaliar:

**Se `verdict == APPROVED` (overall ≥ 70):**
- Confirmar brevemente ao fundador ("✅ Eval OK: 82/100")
- Seguir direto pro commit automatico
- NAO adicionar friccao no fluxo

**Se `verdict == WARNING` (overall 50-69):**
- Mostrar findings e suggestions ao fundador
- AskUserQuestion:
  ```
  Eval detectou pontos de atencao ({score}/100):
    {lista de findings principais}

  O que fazer?
    1. Aceitar como esta (commit normal)
    2. Ajustar agora (aplicar sugestoes antes do commit)
    3. Descartar criacao (nao commitar, pedir regeneracao)
  ```

**Se `verdict == REJECTED` (overall < 50):**
- Avisar que eval reprovou, mostrar findings criticos
- AskUserQuestion:
  ```
  ⚠️ Eval REPROVOU este agent ({score}/100).
  Problemas principais:
    {findings criticos}

  O que fazer?
    1. Regenerar (voltar pra pesquisa com briefing melhor)
    2. Aceitar mesmo assim (override explicito, anotar em employees.json)
    3. Cancelar contratacao
  ```

### Override explicito

Se fundador aceitar WARNING/REJECTED, adicionar no `employees.json` da entry
do funcionario:

```json
{
  "id": "renata",
  "eval_overridden": true,
  "eval_score": 42,
  "eval_date": "2026-04-20",
  "override_reason": "{justificativa do fundador}"
}
```

Isso deixa trilha clara caso surjam problemas depois.

### Salvar historico

O `/matriz:avaliar` ja salva o JSON em
`agent-memory/{id}/eval-{data}.json`. No commit, incluir esse arquivo:

```bash
git add .claude/agent-memory/{id}/eval-*.json
```

### Pular a Fase 5

Se a flag `--skip-eval` foi passada (ex: contratacao de teste, prototipo
rapido, confianca alta na pesquisa), pular. Comentar no commit que o eval
foi pulado explicitamente.

## Custo estimado

| Fluxo | Stages | Tokens estimados | Tempo estimado |
|-------|--------|-----------------|----------------|
| Gerencial | 5 subagents | ~250-350k | ~30-40 min |
| Especialista (com transferencia bidirecional) | 3-4 subagents | ~250-350k | ~35-45 min |
| Especialista (sem transferencia) | 3-4 subagents | ~150-200k | ~20-30 min |
| Import | 0 subagents | ~5-10k | ~2 min |

Nota: custo real do Caio (tracking, Mar 2026) foi ~320k tokens / 40 min.
Stage 5 e o mais caro (~100k) quando inclui calibracao bidirecional + atualizacao de colegas.

## Commit automatico

Apos criar TODOS os arquivos do funcionario, fazer commit automatico com:

```
feat(team): contratar {id} como {cargo}

- SKILL.md: {X} linhas ({N} secoes)
- references/: {Y} arquivos ({Z} linhas totais de conhecimento)
- Fontes: {sources_version}, {N} ferramentas, {M} frameworks validados
- Enfase: {enfase inviolavel}
- Tier: {tier} | Seniority: {seniority}
```

Adicionar ao staging APENAS os arquivos criados/modificados:
- `.claude/skills/{id}/SKILL.md`
- `.claude/skills/{id}/references/*.md`
- `.claude/agents/{id}.md`
- `.claude/employees.json`
- Se houve transferencia de dominio: `.claude/skills/{colega-id}/SKILL.md` (atualizado)

NAO usar `git add .` — listar arquivos explicitamente.
Se houve transferencia, incluir no commit message: "Transferencia: {dominio} de {colega} → {novo hire}"

### Campos especiais no employees.json (v5.1.0+, ampliado v5.2.0)

Stage 5 deve inserir os seguintes campos na entry do funcionário quando aplicável:

- **`validate_hire_30d: true`** — se o fundador escolheu modo [3] no Contexto pré-hire. Sinaliza que o agente nasce com workstream extra "validar hipótese da contratação" nos primeiros 30d (auditoria do que foi contratado, reportar gap se houver).
- **`integracoes_disponiveis`** — campo já existente. Em v5.1.0+, deve incluir MCPs sugeridos pelo fundador na pergunta (c+) do Stage SCORE-2 (após validação). Marcar com tag `"source": "user_suggested"` pra distinguir de MCPs descobertos automaticamente pela LIA.

#### v5.2.0+ — `status: trainee` default condicional

**Regra:** se houver **peer humano sênior ATIVO** no domínio do cargo (detectado em
SCORE-0 via `brand/team.md`), o `status` inicial **DEVE ser `trainee`**, não `hired`.

```python
# Lógica Stage 5 (pseudocódigo)
if peer_humano_senior_ativo_no_dominio:
    entry['status'] = 'trainee'
    entry['trainee_rules'] = {
        'autoridade_final': peer_humano_id,    # ex: 'leonardo-martins'
        'modo_operacao': 'READ-ONLY',           # MCPs write desligados
        'saida_decidida_por': 'fundador (após validação peer humano)',
        'rotina': "toda análise/proposta termina em 'Levado pra {peer} aprovar?'",
        'excecoes': 'auditoria read-only (Graph API/MCP search) é livre',
    }
else:
    entry['status'] = 'hired'  # autônomo desde dia 1 (sem peer humano pra validar)
```

**Implicações no SKILL.md gerado:**
- Seção "Status: TRAINEE" no topo (após description)
- Hook SubagentStop com 2 checks: (a) output termina em "Levado pra {peer} aprovar?",
  (b) ZERO write em sistemas de produção (BLOCK se detectar)
- MCPs com modos write desativados por default (ex: `META_ADS_WRITE_MODE` deletado da env)

**Saída do modo trainee:** decisão consciente do fundador via `/matriz:atualizar`
após peer humano validar performance em N tarefas reais. Não é automática.

**Por que (aprendizado dogfood — Renata 2026-04-29):** Renata foi contratada como
`hired` autônoma. Após call Thales × Léo (peer humano), revelou-se que ela deveria
nascer trainee porque (1) Léo é operador real e palavra final, (2) sem operação
real, scorecard tinha entulho, (3) erro destrói (ban Meta). Modo trainee dá ciclo
de validação antes de autonomia plena. Detalhes em `docs/feedback.md`.

#### v5.2.0+ — `peer_humano_no_dominio` (campo novo)

Sempre presente, mesmo quando null:

```json
{
  "peer_humano_no_dominio": "leonardo-martins",  // ou null
  "status": "trainee"
}
```

Permite skill `/matriz:atualizar` re-validar com peer humano periodicamente.

Exemplo de entry com ambos os campos:
```json
{
  "id": "tracking-specialist",
  "name": "TARA",
  "role": "Especialista em Tracking",
  "validate_hire_30d": true,
  "integracoes_disponiveis": {
    "hotmart_mcp": { "source": "auto_discovered", "status": "configured" },
    "gptmaker_mcp": { "source": "user_suggested", "status": "validated_not_installed", "url": "https://github.com/X/Y" }
  }
}
```
