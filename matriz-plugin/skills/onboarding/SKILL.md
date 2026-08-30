---
name: onboarding
description: >
  Valida, instala e testa ferramentas de um funcionario recem-contratado antes de
  ativa-lo. Pipeline completo: classificacao, ferramentas, validacao de conhecimento,
  conhecer time, discovery e graduacao.

  TRIGGER when: "fazer onboarding de renata", "ativar funcionário recém-contratado",
  "graduar contratado", "validar ferramentas do novo", "funcionário tá em status
  onboarding".

  DO NOT TRIGGER when: funcionário já está ativo (use /matriz:atualizar pra
  reciclagem), ou quer contratar alguém novo (use /matriz:contratar).
user-invocable: true
disable-model-invocation: true
argument-hint: "[id-funcionario]"
---

# /onboarding

Pipeline sequencial de ambientacao. Sem menus, sem atalhos — executa step por step.

**Quem executa:** RH (Lia)

## Regras inviolaveis

1. **PROGRESS PRIMEIRO.** Sem progress, o LLM repete steps ja feitos em sessoes anteriores. Ler `agent-memory/{id}/onboarding-progress.json` ANTES de qualquer acao. Se existir, retomar do primeiro step "pending". NAO repetir steps "done".
2. **SEM MENUS.** AskUserQuestion para opcoes faz o pipeline parar quando deveria estar executando. Informar o que vai fazer e FAZER. Perguntas permitidas APENAS no checkpoint pos-validacao, na graduacao, e na apresentacao de ferramentas (step 3, tool-heavy).
3. **TODOS OBRIGATORIOS.** Pular steps gera funcionarios mal-preparados. NAO oferecer pular, cancelar ou atalho. Pipeline completo ou nada.
4. **ATUALIZAR PROGRESS.** Sem update, o proximo run repete tudo. Marcar cada step "done" no JSON imediatamente ao concluir.

## Pipeline

```
1. VERIFICAR E CLASSIFICAR
   1a. ler employees.json, checar status
   1b. ler progress.json (retomar se existir)
   1c. ler SKILL.md, definir tool-heavy ou knowledge-heavy
   1d. criar progress.json
   1e. informar pipeline ao fundador (texto puro)
     ↓
2-5. FERRAMENTAS (SKIP se knowledge-heavy)
   Se tool-heavy: ler references/onboarding-ferramentas.md AGORA e executar steps 2-5.
   4b. AUDITORIA DE CONTA (APENAS roles Meta Ads — ver secao Step 4b)
     ↓
6. VALIDAR CONHECIMENTO
   Ler references/onboarding-research-pipeline.md AGORA e executar.
     ↓
6b. CHECKPOINT (step separado — NAO pular)
   AskUserQuestion: "Validacao concluida. Proximo: time + discovery. Continuar?"
     ↓
7. CONHECER TIME → mapear colegas, salvar team.md
     ↓
8. DISCOVERY
   Ler references/onboarding-discovery.md AGORA — contem template obrigatorio e regras de curadoria. NAO improvisar.
     ↓
9. GRADUAR → (requer team.md + discovery.md) AskUserQuestion: "Graduar?"
     ↓
10. CONFIRMAR → commit
```

## Step 1: Verificar e classificar

**1a.** Ler `.claude/employees.json` → confirmar id existe
  - Se "fired" ou inexistente: informar e parar

**1b.** Deteccao de re-contratacao (ANTES de checar status)
  Ler `.claude/agent-memory/{id}/onboarding-progress.json`
  - Se EXISTE:
    - Comparar `hired_at` do employees.json com `started_at` do progress.json
    - Se `hired_at` > `started_at`: o funcionario foi RE-CONTRATADO. Estado antigo e invalido.
      1. Deletar progress.json + team.md + discovery.md + contas-operacionais.md do agent-memory
      2. Se status = "hired": reverter para "onboarding" no employees.json, remover `onboarded_at`
      3. Informar: "Detectado re-contratacao. Onboarding anterior descartado, iniciando do zero."
      4. Continuar pra 1c (pipeline completo).
    - Se `hired_at` <= `started_at`: estado valido.
      - Se status = "hired": modo status (mostrar pendencias)
      - Se status = "onboarding": retomar do primeiro step "pending"
  - Se NAO EXISTE:
    - Se status = "hired": modo status (sem progress, nada a mostrar)
    - Se status = "onboarding": continuar pra 1c

**1c.** Ler `.claude/skills/{id}/SKILL.md` secao "Dominio Operacional"
  - "NAO opera ferramentas diretamente" ou similar → **knowledge-heavy**
  - Tabela de MCPs/APIs que ELE opera → **tool-heavy**
  - Na duvida → knowledge-heavy

**1d.** Criar progress.json (ver `references/onboarding-progress-schema.json`)
  - Knowledge-heavy: steps 2-5 nascem "done" com "skip: knowledge-heavy"

**1e.** Informar pipeline ao fundador (texto puro, NAO menu):
  ```
  ONBOARDING — {nome} ({cargo}) | Tipo: {knowledge-heavy/tool-heavy}
  Pipeline: {lista dos steps que serao executados}
  Iniciando Step {N}...
  ```

## Steps 2-5: Ferramentas (SKIP se knowledge-heavy)

Se tool-heavy: ler `references/onboarding-ferramentas.md` AGORA e seguir as instrucoes la.

Resumo (a referencia tem os detalhes):
- **Step 2:** Carregar checklist de `.claude/research/{cargo}/onboarding-checklist.json`
- **Step 3:** Apresentar plano ao fundador (tiers 1/2/3)
- **Step 4:** Instalar e testar UMA POR UMA (read-only). Analisar sobreposicao. Apresentar cada uma ao fundador.
- **Step 4b:** Auditoria de conta (OBRIGATORIO para roles Meta Ads — ver secao abaixo)
- **Step 5:** Relatorio final de ferramentas

## Step 4b: Auditoria de contas operacionais (condicional)

**Quando executar:** APENAS se o funcionario tem MCPs no SKILL.md com acesso a plataformas externas (ads, gateways, analytics, CRM, etc.). Pular para step 5 se nenhum detectado.

**Objetivo:** Mapear os identificadores criticos de cada plataforma antes de qualquer trabalho operacional. Sem esse mapa o funcionario opera no escuro.

**Principio: PROATIVIDADE MAXIMA.** O funcionario deve esgotar TODAS as APIs e ferramentas disponiveis antes de perguntar ao fundador. Se a API retorna a resposta, NAO perguntar. So escalar ao fundador o que genuinamente nao consegue descobrir via ferramentas. Sempre reportar: o que descobriu, como descobriu, e o que nao conseguiu descobrir (com motivo).

---

### 4b.1 — Detectar MCPs operacionais

Ler SKILL.md, extrair todos os MCPs listados como ferramentas do funcionario.

Para cada MCP, classificar em uma das categorias abaixo — a categoria define quais dimensoes auditar:

| Categoria | Exemplos de MCP | Dimensoes a mapear |
|-----------|----------------|-------------------|
| **Plataforma de Ads** | meta-ads, google-ads, tiktok-ads, linkedin-ads | Conta de anuncios padrao · Pixel/tag de conversao ativo · Campanhas e LPs em uso |
| **Gateway de Pagamento** | hotmart, kiwify, stripe, pagarme | Produtos/planos ativos · Checkouts · Webhooks configurados |
| **Analytics** | google-analytics, mixpanel, amplitude | Propriedade/projeto padrao · Eventos de conversao · Goals ativos |
| **CRM / Email** | hubspot, activecampaign, klaviyo | Conta padrao · Listas principais · Automacoes ativas |
| **Outro** | qualquer outro MCP com acesso a conta externa | Ver protocolo generico |

---

### 4b.2 — Loop de auditoria (executar para cada MCP detectado)

Para cada MCP classificado, executar as etapas abaixo. O conteudo especifico das chamadas varia por plataforma, mas o processo e sempre o mesmo:

**ETAPA A — Descobrir: "O que existe aqui?" (ESGOTAR APIs)**

Usar as ferramentas do MCP para listar TUDO que a plataforma oferece. Nao parar na primeira chamada — ir fundo ate nao ter mais o que descobrir.

- Plataforma de Ads: listar contas de anuncio → listar TODOS os pixels/tags → listar campanhas (ativas E pausadas) → verificar CAPI/server-side events → checar Dataset Quality (EMQ) → listar audiences → verificar billing status
- Gateway: listar produtos → listar planos/ofertas → listar assinaturas ativas → verificar webhooks configurados → checar ultimas transacoes
- Analytics: listar propriedades/projetos → listar eventos de conversao → verificar goals → checar data streams
- CRM: listar contas/espacos de trabalho → listar listas e automacoes ativas → verificar integracoes

**Regra de proatividade:** se a API PODE retornar a informacao, DEVE tentar. Se falhar (permissao, endpoint invalido), documentar o erro exato. So perguntar ao fundador o que a API genuinamente nao consegue responder.

**ETAPA B — Identificar: "Qual e o que esta em uso de verdade?"**

Dentro do que foi encontrado, identificar o que esta ativo vs inativo:
- Ativo = usado recentemente, com movimentacao, com campanhas rodando, com vendas
- Inativo = sem atividade recente, zerado, sandbox, duplicata antiga

Regra: se 2+ entidades parecem ativas, usar a que tem mais atividade recente como padrao provisorio.

**ETAPA C — Confirmar ambiguidades com o fundador**

Se houver ambiguidade genuina (ex: 2 contas de anuncio com volume similar, 3 pixels todos com fires recentes), perguntar via AskUserQuestion UMA pergunta objetiva:

```
Encontrei {N} {entidade} ativos no {MCP}:
1. {nome} — {indicador de atividade}
2. {nome} — {indicador de atividade}

Qual usar como padrao?
```

NAO perguntar se a resposta ja esta nos dados (ex: 1 pixel com fires ontem e outro sem fires ha 13 meses — o operacional e obvio).

**ETAPA D — Registrar alertas**

Se encontrou algo anomalo durante a auditoria, registrar como alerta:
- Pixel/tag cadastrado mas sem fires recentes (risco de conversoes nao rastreadas)
- Conta com status diferente de ATIVO
- Produto sem preco configurado
- Webhook apontando pra URL desconhecida
- Qualquer divergencia entre o que esta configurado e o que parece estar em uso

---

### 4b.3 — Promover dados para ops/ (obrigatorio)

Os dados descobertos NAO ficam apenas no agent-memory. Devem ser promovidos
para `.claude/ops/` como estado operacional compartilhado.

**Passo 1 — Salvar scratchpad individual:**
Criar `.claude/agent-memory/{id}/contas-operacionais.md` com o discovery bruto.

**Passo 2 — Promover para ops/ (OBRIGATORIO):**
Verificar se o funcionario e OWNER de algum arquivo em `.claude/ops/` (ler `ops/README.md`).
Se sim: popular/atualizar o arquivo ops/ com os dados descobertos. Incluir timestamp e source.
Se nao: criar o arquivo ops/ se o dominio justifica (ex: novo dominio sem owner ainda).

Mapeamento de promocao:

| Dominio do funcionario | Arquivo ops/ destino | Dados a promover |
|----------------------|---------------------|-----------------|
| Tracking (CAPI, pixels, GTM) | `tracking.yaml` + `accounts.yaml` | Pixels, EMQ, CAPI status, GTM config, contas |
| Trafego pago (campanhas, ads) | `campaigns.yaml` | Campanhas, metricas, benchmarks, criativos |
| Estrategia (funil, conversoes) | `funnel.yaml` | Produtos, taxas, unit economics |
| Qualquer dominio | `alerts.yaml` | Alertas descobertos durante auditoria |

**Passo 3 — Registrar alertas em ops/alerts.yaml:**
Todo alerta encontrado na Etapa D deve ser adicionado em `alerts.yaml`
com id, severidade, dominio, titulo, descricao, acao, criado_por, criado_em.

O nome dos campos no scratchpad varia por plataforma — o que importa e registrar
os identificadores que o funcionario vai precisar no dia a dia (account IDs, pixel IDs, etc.).
Mas os dados VALIDADOS devem estar em ops/ para que TODO o time tenha acesso.

---

### 4b.4 — Informar ao fundador

Apresentar resumo consolidado de todas as plataformas mapeadas:
- Quantas plataformas auditadas
- Identificadores criticos de cada uma
- Alertas encontrados (se houver)

NAO usar AskUserQuestion nesta etapa (a menos que ainda haja ambiguidade pendente da Etapa C).

Atualizar progress: `4b_auditoria_conta` → "done", `result`: "{N} plataformas mapeadas: {lista}"

---

## Step 6: Validar conhecimento

Ler `references/onboarding-research-pipeline.md` AGORA e seguir as instrucoes la.

Resumo (a referencia tem os detalhes):
1. **Stage 1 (search):** 20+ queries Perplexity cobrindo frameworks, benchmarks, thresholds, mecanicas do SKILL.md. Classificar: confirmado / divergente / inconclusivo.
2. **Stage 2 (reason):** Para cada divergente/inconclusivo, query analitica. Classificar: ajustar / manter / investigar.
3. **Stage 3 (research):** Deep dive nos que permaneceram "investigar". Decisao final obrigatoria.
4. **Apresentar:** Resultado ao fundador via AskUserQuestion (unica pergunta permitida neste step).
5. **Aplicar ajustes** aprovados no SKILL.md/references.
6. **Atualizar progress:** `6_validacao` → "done"

**Quando NAO executar:** fonte oficial confiavel, skill criada do zero pelo RH, ou fundador pede explicitamente.

## Step 6b: Checkpoint obrigatorio

Este e um step SEPARADO — nao parte do Step 6. Serve pra resetar atencao antes dos steps finais.

PARAR e perguntar via AskUserQuestion:

```
VALIDACAO CONCLUIDA — {nome} | {N} confirmados, {N} ajustados

PROXIMO: Conhecer time → Discovery (diagnostico + plano) → Graduacao
Continuar? (Sim / Pausar)
```

## Step 7: Conhecer o time

1. Ler `.claude/agents/*.md` + SKILL.md de cada colega (so resumo, nao references)
2. Montar mapa: colega | cargo | o que faz | quando chamar | como pedir
3. Identificar lacunas (areas sem cobertura)
4. Salvar em `.claude/agent-memory/{id}/team.md`
5. Atualizar progress: `7_team` → "done"

NAO perguntar ao fundador — leitura pura.

## Step 8: Discovery do dominio

Etapa mais importante. O funcionario audita seu dominio, conversa com teammates, faz curadoria de frameworks, e entrega diagnostico com plano de acao.

Ler `references/onboarding-discovery.md` AGORA — contem template obrigatorio do discovery.md e regras de curadoria de frameworks. NAO improvisar o formato.

Apresentar discovery ao fundador. Salvar em `.claude/agent-memory/{id}/discovery.md`.
Atualizar progress: `8_discovery` → "done"

## Step 9: Graduar

**Pre-requisitos (hard block):**
- `agent-memory/{id}/team.md` existe
- `agent-memory/{id}/discovery.md` existe
- Se falta algum: voltar pro step faltante, NAO graduar

**Bloqueio operacional (tool-heavy apenas):**
Se o funcionario e tool-heavy E e owner de algum arquivo ops/:
1. Ler `ops/alerts.yaml` — filtrar alertas do dominio do funcionario
2. Se existem alertas com severidade "critico" que dependem do FUNCIONARIO (nao do fundador):
   - NAO graduar. Listar os alertas pendentes.
   - Instruir: "Resolva esses alertas criticos antes da graduacao."
   - O funcionario deve usar suas ferramentas pra resolver o que puder.
3. Se existem alertas criticos que dependem do FUNDADOR:
   - Apresentar ao fundador com contexto claro do que e necessario.
   - Aguardar resposta. Apos resposta, o funcionario tenta resolver com a nova informacao.
   - Se resolver: graduar. Se nao resolver: informar o que falta e graduar com status parcial.
4. Se nao existem alertas criticos: graduar normalmente.

**Apresentacao ao fundador (sempre incluir estado ops/):**

Perguntar ao fundador via AskUserQuestion:

```
GRADUACAO — {nome} ({cargo})

ESTADO OPERACIONAL:
  ops/ populado: {sim/nao, quais arquivos}
  Alertas criticos restantes: {N} (do fundador: {N}, do funcionario: {N})
  {lista dos alertas criticos se houver}

PRE-REQUISITOS:
  team.md: OK
  discovery.md: OK
  ops/ sem bloqueios criticos: {OK / PENDENTE}

Graduar {nome}?
```

Se aprovado:
1. `employees.json`: status → "hired", adicionar `onboarded_at`
2. SKILL.md: atualizar ferramentas e `last_updated`
3. Progress: `9_graduacao` → "done"

## Step 10: Confirmar e commit

```
{Nome} graduado e ambientado!
Status: onboarding → hired
Conhece o time: {N} colegas | Discovery: {N} gaps, plano de {N} passos
```

Commit com arquivos explicitamente listados (NAO `git add .`):
- `employees.json`, `skills/{id}/SKILL.md`, `skills/{id}/references/*.md`
- `agent-memory/{id}/team.md`, `agent-memory/{id}/discovery.md`
- `agent-memory/{id}/onboarding-progress.json`
- `.claude/ops/*.yaml` (se ops/ foi populado/atualizado)
- `.mcp.json` (se MCPs adicionados)
