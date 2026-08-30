# Onboarding — Step 6: Research Pipeline (Validacao de Conhecimento)

Valida que frameworks, benchmarks e thresholds do SKILL.md estao atualizados.
3 stages progressivos: varredura rapida → analise → deep dive.

## Stage 1 — Varredura (perplexity_search)

Gerar 20+ queries cobrindo TODOS os conceitos do SKILL.md e references/.

**Grupos obrigatorios:**

| Grupo | Cobertura | Min queries |
|-------|-----------|-------------|
| A: Thresholds | Kill/scale, budget, frequency, benchmarks, conversoes | 12+ |
| B: Mecanicas | Learning phase, Breakdown Effect, Overlap, Pacing | 8+ |
| C: Constraints | API deprecations, metricas deprecated, attribution | 5+ |
| D: Negativas | "is X still available?", "is Y outdated?" | 3+ |

**Padrao:** `"{conceito} {plataforma} {ano} {contexto}"`

Exemplos:
- A: `"Meta Ads kill threshold CPA 2026 when to pause underperforming ads"`
- B: `"Meta Ads learning phase exit threshold 2026 how many conversions"`
- C: `"Meta Marketing API v25.0 ASC AAC deprecation status March 2026"`
- D: `"is CBO still available Meta Ads 2026 or fully replaced by Advantage+"`

**Regras:**
- Cobrir TODOS os frameworks numerados do SKILL.md
- Cobrir TODOS os thresholds com valores especificos
- Queries em ingles (mais resultados)
- Cada query inclui o ano atual

**Output:** classificar cada sinal como Confirmado / Divergente / Inconclusivo

## Stage 2 — Analise (perplexity_reason)

Para CADA Divergente ou Inconclusivo:

```
"Analyze whether {nosso valor/pratica} is still recommended for {plataforma}
in {mes/ano}. Consider: platform docs, practitioner consensus, recent changes.
Cite sources."
```

Classificar: **Ajustar** (3+ fontes independentes) / **Manter** / **Investigar**

## Stage 3 — Deep dive (perplexity_reason)

Para sinais que permaneceram "Investigar":

```
"Deep research: {tema} in {ano}.
1. {pergunta 1}
2. {pergunta 2}
3. {pergunta 3}
4. What does official docs say?
5. What do practitioners recommend?
Cite sources."
```

Decisao final obrigatoria: Ajustar ou Manter (sem mais "Investigar").

Fallback: se perplexity_reason falhar, usar perplexity_reason com query mais detalhada.

## Apresentar resultados

Via AskUserQuestion:

```
VALIDACAO — {nome} | Queries: {N} | {N} confirmados | {N} ajustados

AJUSTES:
1. {framework}: {atual} → {novo} | Fonte: {resumo}
2. ...

CONFIRMADOS: {lista resumida}

Aplicar ajustes? (Todos / Escolher / Pular)
```

Aprovado → aplicar no SKILL.md/references, atualizar `last_updated`.
