# Integração do `internet-skill-finder` (Manus) no /matriz:contratar

**Data:** 2026-04-22
**Status:** feat pendente em DEV (não commitado, ainda refinável)
**Versão do plugin alvo:** 3.21 (minor bump quando integrar no fluxo real)

## O que foi feito

1. **`scripts/fetch-external-skills.py`** — adaptado de `internet-skill-finder/scripts/fetch_skills.py` (Manus AI, jan/2026). Único ajuste: path do cache (`skills_cache.json` → `external-skills-cache.json`). Crédito preservado no header.

2. **`references/external-skills-cache.json`** — 100KB, seed com 285 skills indexadas de 7 repos canônicos do ecossistema Claude:
   - anthropics/skills (⭐122k, 16 skills oficiais)
   - obra/superpowers (⭐33k, 14 skills)
   - ComposioHQ/awesome-claude-skills (⭐55k, 28)
   - vercel-labs/agent-skills (⭐25k, 2)
   - K-Dense-AI/claude-scientific-skills (⭐19k, 138 científicas)
   - travisvn/awesome-claude-skills (⭐11k, curated)
   - BehiSecc/awesome-claude-skills (⭐8k, curated)

3. **`scripts/scorecard-filter.py`** — wrapper NOVO que:
   - Aceita scorecard via YAML ou CSV inline
   - Calcula coverage_score por skill (phrase match + token overlap ≥50%)
   - Ranking híbrido: 0.50 × coverage + 0.30 × authority (stars) + 0.20 × recency
   - Output JSON estruturado (pronto pro subagent #4 agregar na main session)

## Como usar (smoke test rápido)

```bash
# Listar skills matching keyword simples
python3 scripts/fetch-external-skills.py --search "brand"

# Ranking via scorecard (CSV inline, sem PyYAML)
python3 scripts/scorecard-filter.py \
  --scorecard-items "brand guidelines,landing page,email" \
  --top 10 --markdown

# Ranking via YAML (requer `pip install pyyaml`)
python3 scripts/scorecard-filter.py \
  --scorecard /path/to/scorecard.yaml \
  --top 20
```

## Limitação conhecida — cache raso

Pros 5 repos de `type: skills`, o cache tem apenas o NOME da skill
(description vazia). Match só pelo nome. Pra matching semântico pleno:

```bash
# Refresh com deep-dive (busca SKILL.md completo de cada skill)
python3 scripts/fetch-external-skills.py --online

# Ou deep-dive sob demanda pra top candidates identificadas
python3 scripts/fetch-external-skills.py \
  --deep-dive anthropics/skills brand-guidelines --json
```

**Mitigação no pipeline futuro**: na Fase A (descoberta), usar matching leve
do nome. Na Fase C (scoring), deep-dive APENAS dos top 5-10 pra enriquecer
descriptions e recalcular coverage refinada. Evita pagar deep-dive em todas
as 285 skills.

## Integração no fluxo /contratar (quando for formalizar)

Este é o **subagent #4 (external-registries-scanner)** do pipeline proposto
em /matriz:feedback (2026-04-22). Ordem de invocação:

```
1. Scorecard inference (subagents 1-3)
2. User valida scorecard
3. Fan-out 9 subagents paralelos:
   ...
   Subagent #4 (external-registries-scanner):
     Entrada: scorecard.yaml
     Executa: python3 scripts/scorecard-filter.py --scorecard X.yaml --top 20
     Saída: JSON ~3k com top 20 ranqueado
   ...
4. Agregação na main + dedup + scoring híbrido cross-scanner
5. Apresentação user com coverage % e herança proposta
```

## Gaps desta integração (pra futuras iterações)

1. **aiskillstore.io / agentskill.sh / aiagentsdirectory** — não cobertos
   pelo internet-skill-finder (só GitHub repos). Adicionar em subagent
   separado ou expandir este script.

2. **Dedup cross-repo** — mesma skill (ex: brand-guidelines) aparece em 4
   repos. Hoje retorna 4 entries. Precisa hash de conteúdo ou match de
   nome+descrição pra colapsar em 1 entry com metadata agregado.

3. **Recency score** — hoje hardcoded 0.5. Precisa parsear `last_commit`
   de cada skill (via `gh api repos/.../commits?path=...`) e normalizar.

4. **Cache refresh automation** — seed de jan/2026 pode ficar defasado.
   Agendar refresh semanal via `/loop 7d` ou cron.

5. **False positives de matching** — "close management" matcheou "close
   cards" (prepaid virtual cards). Refinar stopwords ou adicionar blacklist
   de termos ambíguos por domain.

## Por que NÃO commitar ainda

Conforme CLAUDE.md §1 do plugin: "`feat:` pode ficar uncommitted em DEV
até fundador decidir publicar via `/matriz:feedback` → 'Publicar feat
pendente'." Dá janela pra refinar antes de gravar no histórico.

Tudo pronto em DEV. Quando `/matriz:contratar` for refatorado pra
adotar o pipeline scorecard-first (provavelmente v4.0 com mudança
estrutural grande), esses scripts entram no commit junto.
