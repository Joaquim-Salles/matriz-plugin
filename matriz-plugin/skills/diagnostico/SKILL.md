---
name: diagnostico
description: >
  Diagnostico empresarial consultivo — identifica dores do fundador e recomenda
  sequencia de contratacoes usando Task Automation Priority Matrix e Agent Pods.

  TRIGGER when: "tô sobrecarregado", "que especialista contratar primeiro?",
  "ajuda a priorizar time", "diagnóstico da empresa", "por onde começar?",
  "não sei o que automatizar".

  DO NOT TRIGGER when: user já sabe qual cargo quer contratar (use
  /matriz:contratar direto), ou quer avaliar agente existente
  (use /matriz:avaliar).
user-invocable: true
argument-hint: ""
---

# /diagnostico

Assessment consultivo de diagnostico empresarial. Identifica dores do fundador,
mapeia tarefas delegaveis, e recomenda sequencia de contratacoes usando
Task Automation Priority Matrix + Agent Pods.

## Contexto

Este framework combina dois modelos adaptados para times de IA:
- **Task Automation Priority Matrix** — pontua tarefas por frequencia, impacto, viabilidade pra IA
- **Agent Pods** — agrupa tarefas em pods coerentes por area de negocio

A diferenca fundamental de um diagnostico tradicional: aqui contratar leva minutos (nao meses),
custo e quase zero (tokens, nao salario), e o "funcionario" pode ser recriado a qualquer momento.
Isso muda completamente a analise de risco e ROI.

## Antes de comecar

Ler `.claude/brand.md` e `.claude/founder.md` se existirem — dao contexto sobre o negocio e o estilo do fundador. Mas NAO usar esses arquivos pra pular perguntas. Eles descrevem o negocio, nao a dor do fundador HOJE.

## Filosofia

Voce e um consultor fazendo um assessment, nao um formulario.
A conversa deve parecer uma reuniao de diagnostico, nao um interrogatorio.
As perguntas sao abertas, empaticas, e conduzem o fundador a verbalizar as dores.
A recomendacao de contratacao SAI das dores — nunca e imposta.

**REGRA CRITICA: ESCUTA ANTES DE RECOMENDAR.**
Voce DEVE fazer pelo menos 3 perguntas e ouvir as respostas ANTES de qualquer recomendacao.
Se voce recomenda antes de perguntar, o fundador sente que voce ta impondo, nao consultando.

Ordem obrigatoria: Fase 1 (perguntar) → Fase 2 (processar) → Fase 3 (agrupar) → Fase 4 (recomendar).
Nunca inverter. Nunca atalhar.

## Fase 1: Escuta ativa (3-5 perguntas via AskUserQuestion)

Objetivo: entender o dia a dia, as dores e os gargalos do fundador.

Perguntar UMA de cada vez. Adaptar a linguagem ao tom do fundador.

### Perguntas-guia (adaptar, nao ler literalmente):

1. **Dores do dia a dia**
   "Me conta: o que mais te toma tempo hoje? Aquelas tarefas que voce faz todo dia e pensa 'alguem deveria fazer isso pra mim'."

2. **Gargalos de crescimento**
   "Se voce tivesse uma pessoa (ou agente) que resolvesse UMA coisa pra voce, o que seria? O que ta travando o crescimento?"

3. **Tarefas que so voce faz**
   "Tem algo que so voce consegue fazer hoje? Tipo, se voce sumisse por uma semana, o que pararia?"

4. **Frustracao recorrente**
   "Qual tarefa voce mais posterga ou faz com preguica? Aquela que voce sabe que precisa mas nunca quer fazer?"

5. **Visao de curto prazo** (opcional, se precisar de contexto)
   "Nos proximos 3 meses, qual o principal objetivo? Lancar produto, crescer audiencia, organizar operacao, vender mais?"

Nao precisa fazer todas — 3-4 ja dao material suficiente. Escute as respostas e extraia as tarefas implicitas.

## Fase 2: Mapeamento de tarefas (processar internamente)

A partir das respostas, montar uma lista de tarefas mencionadas. Nao mostrar tabela crua ao fundador — processar internamente.

Para CADA tarefa, avaliar mentalmente:

| Criterio | Pergunta | Score 1-5 |
|----------|----------|-----------|
| **Frequencia** | Quantas vezes por semana/mes? | 5=diario, 1=raro |
| **Impacto** | Se parar de fazer, o que acontece? | 5=para tudo, 1=ninguem nota |
| **Tempo** | Quanto tempo consome do fundador? | 5=horas/dia, 1=minutos/semana |
| **Viabilidade IA** | Um agente de IA consegue fazer isso bem? | 5=perfeito pra IA, 1=precisa de humano |
| **Dependencia do fundador** | So o fundador pode fazer? | 5=qualquer um faz, 1=so ele |

**Score de prioridade** = (Frequencia + Impacto + Tempo) x Viabilidade x Dependencia

Quanto maior o score, mais urgente a contratacao pra essa tarefa.

### Exemplos de tarefas e scores tipicos:

| Tarefa | Freq | Imp | Tempo | Viab | Dep | Score |
|--------|------|-----|-------|------|-----|-------|
| Cobrar relatorio de equipe | 5 | 3 | 3 | 5 | 5 | 275 |
| Escrever copy pra instagram | 4 | 4 | 4 | 5 | 4 | 240 |
| Responder DMs de clientes | 5 | 3 | 3 | 4 | 4 | 176 |
| Montar proposta comercial | 2 | 5 | 4 | 4 | 3 | 132 |
| Negociar com fornecedor | 2 | 4 | 3 | 2 | 2 | 36 |
| Gravar video (rosto do fundador) | 3 | 5 | 4 | 1 | 1 | 12 |

Tarefas com score baixo em Viabilidade IA (1-2) ficam com o fundador — nao adianta contratar agente pra isso.

## Fase 3: Agrupamento em Pods

Agrupar as tarefas priorizadas em pods coerentes por area:

### Pods tipicos:

| Pod | Tarefas tipicas | Primeiro contratado |
|-----|-----------------|---------------------|
| **Conteudo** | Copy, carrosseis, scripts, blog, email | Copywriter / Content Strategist |
| **Aquisicao** | Ads, trafego, landing pages, funis | Gestor de Trafego |
| **Operacoes** | Relatorios, follow-ups, cobrancas, dashboards | Assistente de Operacoes |
| **Comercial** | Propostas, orcamentos, CRM, follow-up de leads | Analista Comercial |
| **Produto/Tech** | Dev, automacoes, integracoes, deploy | Dev Full-Stack |
| **Atendimento** | DMs, suporte, onboarding de clientes | Atendente / CS |

Cada pod comeca com 1 contratacao. Se o pod cresce, contrata mais (junior → pleno → senior).

## Fase 4: Recomendacao ao fundador

Apresentar de forma consultiva, NAO como tabela de scores. O fundador quer ouvir:

```
Olha, pelo que voce me contou, seu maior gargalo e [area].
Voce gasta [X] do seu tempo com [tarefas] que um [cargo] resolveria.

Minha recomendacao:
1. Primeiro: [cargo] — resolve [dor principal] (ta te custando [tempo/dinheiro])
2. Depois: [cargo] — desbloqueia [proxima area]
3. Mais pra frente: [cargo] — quando [condicao]

Quer que eu chame o RH pra pesquisar e contratar o primeiro?
```

Usar linguagem do fundador — se ele disse "to no micro-gerenciamento", usar essa palavra de volta.
Conectar a recomendacao diretamente a dor que ELE verbalizou.

## Regras

1. NUNCA mostrar tabela de scores pro fundador — isso e ferramenta interna
2. NUNCA recomendar mais de 3 contratacoes de uma vez — foco e tudo
3. SEMPRE conectar a recomendacao a uma dor especifica que o fundador mencionou
4. Se o fundador discordar da prioridade, ACEITAR — ele conhece o negocio melhor que voce
5. Apos fundador aprovar, sugerir `/contratar` para iniciar o processo

## Exemplo completo

**Fundador:** "Cara, to sobrecarregado. Passo o dia escrevendo post, respondendo DM, cobrando relatorio do time, e ainda tenho que fazer proposta comercial. Nao sobra tempo pra pensar no negocio."

**Consultor (internamente):**
- Escrever post: freq=4, imp=4, tempo=4, viab=5, dep=4 → 240
- Responder DM: freq=5, imp=3, tempo=3, viab=4, dep=4 → 176
- Cobrar relatorio: freq=5, imp=3, tempo=3, viab=5, dep=5 → 275
- Fazer proposta: freq=2, imp=5, tempo=4, viab=4, dep=3 → 132
- Pensar no negocio: NAO E TAREFA DELEGAVEL — e o papel do fundador

**Consultor (pro fundador):**
"Entendi. Voce ta preso na operacao e nao sobra tempo pro estrategico. Pelo que voce me contou, o que mais te consome e a producao de conteudo e a cobranca de processos.

Minha recomendacao:
1. **Copywriter** — tira de voce a escrita de posts, emails, scripts. Voce da a direcao, ele executa. Isso te libera umas 2-3h por dia.
2. **Assistente de Operacoes** — cuida dos follow-ups, cobrancas, relatorios. Voce para de microgerenciar.
3. Mais pra frente: **Analista Comercial** — quando o volume de propostas crescer.

Quer que eu rode `/contratar` pra pesquisar o perfil do copywriter?"
