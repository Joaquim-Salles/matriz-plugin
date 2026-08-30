---
name: auditar
description: >
  Audita operação real de um domínio da empresa (tráfego, copy, financeiro, ops,
  etc) contra benchmarks de mercado externos, sem viés interno. Spawna subagent
  INDEPENDENTE (não lê brand/, não conversa com agentes do time) que pesquisa
  benchmarks bilingue + compara com estado real e gera relatório com achados
  fora do esperado, recomendações priorizadas, e alertas críticos.

  TRIGGER when: "auditar tráfego", "second opinion da operação", "tá tudo bem
  no marketing?", "como sei que CAC tá bom?", "operador interno pode estar
  enviesado", "auditoria periódica", "audit independente".

  DO NOT TRIGGER when: revalidar conhecimento da skill contra docs oficiais
  (use /matriz:atualizar), identificar dores do fundador (use /matriz:diagnostico),
  ou contratar especialista (use /matriz:contratar).
user-invocable: true
disable-model-invocation: true
argument-hint: "[dominio: trafego|copy|tracking|ops|financeiro|atendimento]"
---

# /matriz:auditar

Auditoria de **operação real** de um domínio contra benchmarks de mercado externos.
Reduz risco de "fundador leigo + operador interno enviesado" via second opinion
automatizado.

**Diferente de `/matriz:atualizar`:** atualizar revalida CONHECIMENTO da skill
contra docs oficiais. Auditar valida OPERAÇÃO REAL contra benchmarks de mercado.

**Diferente de `/matriz:diagnostico`:** diagnostico identifica dores do fundador.
Auditar verifica se a execução tá dentro de parâmetros esperados.

## Quando usar

- Fundador é leigo no domínio e perdeu confiança no operador
- Operação rodando há ≥30 dias com agente IA + peer humano (já há dado pra auditar)
- Após incidente operacional grave (ban, perda de receita, bug em produção)
- Trimestral/recorrente como rotina de governança
- Quando métricas internas parecem "ok" mas falta benchmark externo

## Princípios inviolaveis

1. **Independência absoluta do subagent** — auditor não lê `brand/` da empresa
   nem conversa com agentes do time. Só puxa dados de `ops/` (estado real) +
   pesquisa benchmarks externos.
2. **Pesquisa bilingue** — EN + PT-BR (Lei 2 do plugin). Empresas BR têm contexto
   regulatório e nicho específico que pesquisa monolingue não captura.
3. **Output em `ops/`** — auditoria fica auditável, não some em agent-memory.
4. **Alertas críticos viram alert.yaml** — achados fora do benchmark com magnitude
   alta entram em `ops/alerts.yaml` automaticamente.
5. **Nunca prescreve sem comparar** — toda recomendação cita "benchmark de mercado
   diz X, sua operação tá Y, diff Z%". Sem comparação, vira opinião.

## Pré-requisitos

1. Empresa ativa válida (`~/.claude/empresa-ativa.d/{session}` aponta pra empresa)
2. `.claude/ops/` existe com pelo menos 1 arquivo de estado relevante ao domínio
3. Domínio tem pelo menos 1 agente IA hired OU 1 humano ativo no `brand/team.md`

Se faltar pré-req, abortar com mensagem orientando o caminho correto.

---

## Fluxo

### Fase 0 — Identificar domínio

Se argumento não foi passado, perguntar via `AskUserQuestion`:

```
Qual domínio auditar?
  1. Tráfego pago (Meta Ads, Google Ads, etc)
  2. Copy / criativo
  3. Tracking / analytics
  4. Ops / operações
  5. Financeiro / fiscal
  6. Atendimento / suporte
  7. Outro (eu defino)
```

Detalhes operacionais por domínio em `references/dominio-benchmarks.md`.

### Fase 1 — Coletar estado interno (real)

Ler arquivos do `ops/` relevantes ao domínio:

| Domínio | Arquivos a ler |
|---|---|
| Tráfego | `ops/accounts.yaml`, `ops/campaigns.yaml` (se existir), `ops/alerts.yaml` |
| Copy | `ops/accounts.yaml` (LPs, criativos), `ops/alerts.yaml` |
| Tracking | `ops/tracking.yaml`, `ops/alerts.yaml` |
| Ops | `ops/sla.yaml` (se existir), `ops/alerts.yaml` |
| Financeiro | `ops/cashflow.yaml` (se existir), `ops/alerts.yaml` |
| Atendimento | `ops/sla.yaml`, `ops/tickets.yaml` (se existir) |

**Não ler `brand/`** — auditor é independente. Se faltar dado em `ops/`, anotar
como "GAP DE INSTRUMENTAÇÃO" no relatório (não inventar).

Também coletar via APIs read-only se houver MCPs configurados:
- `mcp__meta-ads__*` (tráfego) — listar campaigns ATIVAS, insights last_30d
- `mcp__hotmart__*` (financeiro/atendimento) — vendas, refunds
- `mcp__google-ads__*` (tráfego) se configurado

Output: `/tmp/audit-{dominio}-{empresa}-{data}/estado-atual.json`

### Fase 2 — Definir métricas-âncora a checar

Baseado no domínio + nicho da empresa (extraído de `company.md` — único arquivo
fora de `ops/` que auditor lê, pra calibrar contexto setorial):

```yaml
# Exemplo pra Tráfego em infoproduto BR
metricas_ancora:
  - cac_tripwire:
      faixa: ["R$50", "R$120"]
      fonte: "benchmarks BR infoproduto IA/automação 2026"
  - roas_plataforma_vs_hotmart_diff:
      max_aceitavel: "25%"
      critico: ">50%"
      fonte: "operação típica com Pixel + CAPI maduros"
  - cpl_frio:
      faixa: ["R$6", "R$30"]
  - sensitive_category_financial_compliance:
      target: "100% sem pac_relaxation OPT_IN"
  - utm_padronizacao:
      target: "100% padrão definido"
```

Lista completa em `references/dominio-benchmarks.md` por domínio.

### Fase 3 — Pesquisar benchmarks externos (bilingue, subagent independente)

**Spawn subagent General-purpose** com prompt:

```
Você é auditor INDEPENDENTE da empresa {nome} (nicho: {extraído de company.md}).
NÃO leia brand/ nem conversa com agentes do time. Sua tarefa: pesquisar
benchmarks de mercado pro domínio {dominio} aplicáveis a uma operação
{nicho-empresa} de porte {pequeno/médio/grande, inferido por gasto/funcionários}.

Métricas-âncora a buscar valor de mercado:
{lista da Fase 2}

Use:
- mcp__perplexity__perplexity_research (motor principal, bilingue EN+PT-BR)
- mcp__firecrawl__firecrawl_scrape (fontes primárias quando relevante)

Phase Gate: cada métrica precisa ≥2 fontes independentes.
CRAAP score nas fontes (priorizar Tier 1 oficial).

Output em /tmp/audit-{dominio}-{empresa}-{data}/benchmarks-externos.md
Limite: 100-150 linhas. Foco em RANGE de mercado + outliers, não opinião.
```

### Fase 4 — Comparar interno vs externo

Cruzar `estado-atual.json` (Fase 1) com `benchmarks-externos.md` (Fase 3):

```markdown
## Comparativo

| Métrica | Interno | Benchmark mercado | Δ | Status |
|---|---|---|---|---|
| CAC tripwire | R$76 | R$50-120 BR | dentro | ✅ |
| ROAS plat × Hotmart diff | 53% | <25% normal, >50% crítico | +28pts | 🚨 critico |
| CPL frio | R$7,97 | R$6-30 BR | dentro | ✅ |
| Sensitive Category compliance | EA Lead pac_relaxation OPT_IN | target 100% sem | gap | 🚨 critico |
| UTM padronização | ~70% | target 100% | -30% | ⚠️ aviso |
```

### Fase 5 — Hipóteses + recomendações priorizadas

Pra cada item 🚨 ou ⚠️, gerar:

1. **Hipótese** do porquê tá fora (ex: "ROAS diff 53% pode ser overshoot Meta
   sobre Hotmart por janela atribuição modelada — comum em campanhas estáveis,
   mas magnitude > histórico")
2. **Recomendação** com impacto vs esforço:
   - 🔴 alta: "Reescrever copy EA Lead pra remover Sensitive Category trigger"
   - 🟡 media: "Padronizar UTM em 100% das campanhas novas"
   - 🟢 baixa: "Manter monitoramento ROAS diff; alertar se piorar 7d"
3. **Validação requerida**: peer humano sênior aprova antes de executar?

### Fase 6 — Output (preview obrigatório regra 4.1)

Apresentar preview do relatório via `AskUserQuestion`:

```
📄 Vou gravar: ops/auditoria-{dominio}-{YYYY-MM-DD}.md

Resumo executivo (5-8 linhas):
- N items dentro do benchmark ✅
- N items fora (X críticos, Y avisos)
- Top 3 achados: [...]
- Recomendações priorizadas: [...]

Estrutura:
- TL;DR executivo
- Comparativo Interno × Benchmark
- Hipóteses + recomendações
- Fontes consultadas (CRAAP score)
- Comandos reproduzíveis

Tamanho: ~150-200 linhas

Aprovar / Ver completo / Ajustar / Descartar?
```

Após aprovar, gravar:
- `ops/auditoria-{dominio}-{YYYY-MM-DD}.md` — relatório completo
- Adicionar entries em `ops/alerts.yaml` pra cada achado 🚨 critico
  com prefixo `alt-AUDIT-{NNN}`

### Fase 7 — Schedule próxima auditoria

`AskUserQuestion`:

```
Auditoria deste ciclo concluída. Quando rodar a próxima?
  1. Trimestral (recomendado — daqui 90 dias)
  2. Mensal (mais caro mas pega mais drift)
  3. Semestral (mais barato, drift maior)
  4. Sob demanda apenas (sem schedule)
```

Se 1-3, oferecer criar via `/schedule`:

```
Vou agendar /matriz:auditar {dominio} pra {data} via /schedule.
Confirma? (sim / não)
```

Auto mode: criar direto se trimestral, perguntar se outra periodicidade.

---

## Custo estimado

| Domínio | Tokens | Tempo |
|---|---|---|
| Tráfego (típico) | 60-90k | 20-30 min |
| Copy | 40-60k | 15-20 min |
| Tracking | 30-50k | 10-15 min |
| Financeiro | 40-60k | 15-20 min |

Custo recorrente trimestral pra escola média: ~R$30-50 em tokens (tier opus subagent),
muito mais barato que auditor humano (R$15-25k/trimestre).

## Regras de ouro

1. **Subagent NUNCA lê `brand/`** — auditor é independente. Só `ops/` e
   `company.md` (pra nicho).
2. **Subagent NUNCA conversa com agentes do time** — sem viés social.
3. **Pesquisa bilingue obrigatória** — Lei 2 do plugin, sem exceção.
4. **Phase Gate ≥2 fontes** — cada métrica de benchmark validada por ≥2 fontes
   independentes (CRAAP).
5. **Output em `ops/`** — auditável, parte do estado da empresa.
6. **Alertas críticos automatizam `ops/alerts.yaml`** — achado 🚨 vira alerta sem
   passo manual.
7. **Recomendações citam fonte** — "benchmark X diz Y, você tá Z" — nunca opinião
   solta.
8. **Nunca executa ação operacional** — só reporta. Execução passa por peer
   humano + agente IA do domínio.

## Tratamento de erros

### `ops/` vazio ou ausente
Reportar GAP DE INSTRUMENTAÇÃO no relatório. Sugerir agente IA do domínio popular
`ops/` antes de próxima auditoria. Auditoria parcial mesmo assim, baseada só em
APIs read-only se MCPs configurados.

### Benchmarks externos não encontrados
Se Stage de pesquisa externa retorna vazio (nicho muito específico, mercado novo):
reportar como "GAP DE BENCHMARK PÚBLICO" e sugerir contratação de auditor humano
externo trimestral pra esse domínio.

### Conflito Interno × Benchmark
Se métrica interna está MELHOR que benchmark de mercado: reportar como ✅ mas
investigar — pode ser cherry-picking, atribuição enviesada, ou genuíno outperformance.
Recomendar peer humano cross-checar.

### Domínio sem agente IA nem humano
Auditoria não faz sentido sem operador. Abortar com: "Domínio {X} não tem agente
IA hired nem humano ativo no `brand/team.md`. Audite após contratação."

---

## Estado final esperado

```
.claude/ops/
├── auditoria-{dominio}-2026-04-29.md      # relatório completo
├── alerts.yaml                            # alt-AUDIT-001/002 adicionados (se houver)

/tmp/audit-{dominio}-{empresa}-2026-04-29/
├── estado-atual.json                      # snapshot Fase 1
└── benchmarks-externos.md                 # pesquisa Fase 3 (preservado pra debug)

Schedule criada (se aplicável):
- /schedule trimestral em ~/Library/.../routines/audit-{dominio}-{empresa}.cron
```

Output ao fundador:

```
✅ Auditoria {dominio} concluída.

Comparativo: {N} dentro / {N} fora ({M} críticos, {K} avisos)

Top achados:
  🚨 {achado 1}
  🚨 {achado 2}
  ⚠️ {achado 3}

Recomendações priorizadas:
  🔴 {rec 1} → owner: {nome}
  🟡 {rec 2} → owner: {nome}

Próxima auditoria: {data} (agendada via /schedule)
Relatório completo: .claude/ops/auditoria-{dominio}-{data}.md
```

---

## Histórico de versões

- **v5.3.0 (2026-04-29):** skill criada como resposta ao gap arquitetural
  identificado pelo dogfood Renata — fundador leigo precisa de validação externa
  periódica que NÃO depende de operadores internos (humano ou IA). Detalhes em
  `docs/feedback.md` 2026-04-29 entry "Como saber se gestor de tráfego usa as
  melhores estratégias do mercado?".
