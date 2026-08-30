# Onboarding — Step 8: Discovery do Dominio

O funcionario audita o estado atual do seu dominio, conversa com teammates,
faz curadoria de frameworks contra a visao do fundador, e entrega diagnostico.

## Fase 1 — Vasculhar o projeto (leitura)

| Cargo | O que ler |
|-------|-----------|
| Estrategista MKT | `brand/` (voice, products, audience), `docs/`, pesquisas, ICP docs |
| Gestor de trafego | `.mcp.json`, campanhas ativas (via MCP read-only), pixel/CAPI status |
| Copywriter | `brand/voice.md`, copies existentes, emails, LPs, scripts |
| Developer | Codebase, stack, infra, CI/CD, docs tecnicos |
| Designer | Brand guidelines, assets, style guides |

Regra: APENAS dentro do dominio do cargo.

## Fase 2 — Conversar com teammates

**Via Agent Teams (preferido):**
1. TeamCreate: `discovery-{id}`, incluir funcionario + colegas "hired"
2. Spawnar funcionario com prompt de discovery
3. Funcionario envia max 3 perguntas objetivas por colega via SendMessage
4. Colegas respondem com dados reais (read-only)
5. Encerrar team apos diagnostico pronto

**Exemplos de perguntas:**
- Gestor de trafego: campanhas rodando? CPA/ROAS atual? pixel/CAPI OK?
- Copywriter: copies ativas? A/B test? qual angle performa?
- Estrategista: ICP definido? funil mapeado? positioning formal?

**Regras:** perguntas curtas, so o que nao da pra achar nos arquivos, nao insistir se nao souber.

**Fallback (sem Agent Teams):**
1. Roteador faz perguntas em nome do funcionario
2. Spawna cada colega via Agent tool individualmente
3. Marcar no discovery: "via fallback, sem conversa direta"

## Fase 3 — Diagnostico com o fundador (OBRIGATORIA)

Voce leu os arquivos. Agora USE seus frameworks como lentes de diagnostico.
Chegar preparado — com hipoteses do que leu — e confirmar, corrigir, aprofundar.

### Como funciona

0. **Pedir dados existentes** ANTES de perguntar. O fundador pode ter material
   que nao esta no projeto: pesquisa de usuario, entrevistas com clientes,
   NPS/CSAT, analytics exports, planilhas de vendas, pesquisa de concorrencia,
   gravacoes de calls, etc. Perguntar via AskUserQuestion:
   "Antes de comecar o diagnostico — voce tem algum material que eu deveria
   analisar? Pesquisa de usuario, entrevistas, dados de vendas, analytics,
   qualquer coisa. Se tiver, me envia que eu leio antes de perguntar."
   Se receber: ler e incorporar nas hipoteses. Se nao tiver: prosseguir.

1. **Formar hipoteses** a partir da Fase 1. Exemplo:
   - "Pelo brand/ parece que o ICP e X — confirmar"
   - "Nao achei funil documentado — gap?"
   - "Products.md lista 3 produtos mas nao tem tripwire claro"

2. **Perguntar via AskUserQuestion, UMA POR VEZ.** Cada pergunta deve:
   - Mostrar o que voce ja sabe ("Li que...")
   - Pedir confirmacao ou correcao
   - Aprofundar com follow-up se a resposta revelar gaps

3. **Usar cada framework ativo do SKILL.md como lente.** Exemplos:
   - JTBD: "Qual job o cliente contrata seu produto pra resolver?"
   - VPC: "Qual o ganho principal? Qual a dor que mais pesa?"
   - Positioning: "Quem sao os 3 concorrentes que o cliente considera?"
   - Funil: "Tem tripwire? Qual? Conversao pro core?"
   - Metricas: "CAC atual? LTV? Margem no tripwire?"

4. **Perguntar o que NAO achou nos arquivos:**
   - Dados que so o fundador tem (metricas, custos, margens)
   - O que ja tentou que NAO funcionou
   - Qual o gargalo principal hoje
   - Prioridade dos proximos 90 dias

**Regra:** voce e senior. Conduza como consultoria, nao como formulario.
Minimo 5 perguntas, sem maximo. Parar quando tiver dados suficientes
pra montar o diagnostico.

## Fase 4 — Curadoria de frameworks

Com as respostas do fundador, classificar CADA framework do SKILL.md:

| Status | Criterio | Exemplo |
|--------|----------|---------|
| **ATIVO** | Cruza com prioridade do fundador | JTBD + VPC se "definir ICP" |
| **DEPOIS** | Valido mas depende de algo que nao existe | Content Pillars depende de ICP |
| **N/A** | Nao faz sentido pro contexto | Framework B2B em empresa B2C |
| **OVERLAP** | Dois frameworks resolvem o mesmo problema | Recomendar qual manter |

Regra: >6 "ATIVO" = foco excessivo. Max 3-5 por ciclo de 90 dias.

## Fase 5 — Montar diagnostico

Salvar em `.claude/agent-memory/{id}/discovery.md`:

```markdown
# Discovery — {nome} ({cargo})
Data: {data}

## Estado atual
[OK] {o que existe e esta bom}
[!!] {precisa de atencao}
[--] {faltando — gap critico}

## Curadoria de frameworks
Prioridade do fundador (90 dias): {resposta}

| Framework | Status | Motivo |
|-----------|--------|--------|
| {framework} | ATIVO | {por que agora} |
| {framework} | DEPOIS | depende de: {pre-requisito} |
| {framework} | N/A | {por que nao se aplica} |

Kit operacional (90 dias): {3-5 frameworks ativos}

## Dados coletados
### De arquivos (hipoteses formadas)
- {dado} — fonte: {arquivo} — status: confirmado/corrigido/gap
### De teammates
- {dado} — fonte: {colega}
### Do fundador (diagnostico)
- {pergunta} → {resposta} — insight: {o que isso muda}

## Gaps
- {gap} — impacto: alto/medio/baixo

## Plano de primeiros passos
1. {acao 1} — prioridade alta
2. {acao 2} — prioridade media
3. {acao 3} — prioridade baixa

## Perguntas pendentes
- {pergunta nao respondida}
```

## Apresentar ao fundador

Via AskUserQuestion:
```
DISCOVERY CONCLUIDO — {nome}
{diagnostico resumido}
Quer comecar pelo passo 1? (Sim / Ajustar / Depois)
```

**Regra sessoes futuras:** funcionario lê discovery.md no inicio. Se existir, NAO repetir — ser proativo com o plano.
