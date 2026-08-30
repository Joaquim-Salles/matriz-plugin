# Contexto pré-hire — detalhamento (v5.1.0+)

Detalhamento dos 4 modos de input adicional oferecidos no início do `/matriz:contratar`.
SKILL.md tem a versão curta + AskUserQuestion. Aqui detalha comportamento, custos, e
adaptação por domínio.

## Por que existe

Fundador solo de empresa-IA frequentemente não opera o domínio que vai contratar
(ex: tracking, ops, dev). Sem contexto adicional, o scorecard inferido pela LIA fica
baseado apenas em `brand/` (histórico) sem capturar o **estado atual** ou a **dor
específica recente**. Resultado: agente nasce resolvendo problemas hipotéticos.

A solução: oferecer 4 modos de input adicional ANTES do briefing, deixando o
fundador escolher o nível de profundidade que faz sentido pro caso.

## Comportamento por modo

### Modo [1] — Input livre

**Quando faz sentido:** fundador sente que tem contexto importante que `brand/`
não captura. Ex: dor recente, decisão pendente, hipótese específica sobre o cargo.

**Fluxo:**
- Skill abre input livre: "Tá. Me conta o que tá te incomodando, o que você espera, a história. Pode escrever solto."
- Fundador responde em texto livre.
- Skill absorve como contexto adicional, alimenta a inferência do scorecard no Stage SCORE-0.

**Custo:** ~5min, zero credenciais, ~5k tokens adicionais.

### Modo [2] — Audit com acessos

**Quando faz sentido:** fundador não confia em palpite, quer scorecard calibrado
por evidência. Tem credenciais disponíveis pra liberar.

**Fluxo:**
1. Skill apresenta lista de acessos relevantes pro cargo (varia por domínio — ver
   tabela "Adaptação por cargo" abaixo). Multi-select via `AskUserQuestion`.
2. Fundador autoriza credenciais (1Password ref / env vars / MCP authorization flow).
3. Skill **valida funcionalidade** dos MCPs/APIs necessários (smoke test) — se algo
   não funciona, pede pro fundador resolver antes de continuar.
4. Skill roda audit usando heurísticas internas:
   - Perguntas estratégicas no padrão DMMM (objectives → goals → KPIs → targets → segments)
     adaptadas ao cargo
   - Audit técnico no padrão InfoTrust (requirements → audit → gap analysis →
     specs → QA → monitoring) adaptado ao cargo
5. Output: `.claude/research/{cargo}/audit-{data}.md` com achados estruturados.
   Vira reference da skill final.
6. HITL no fim: skill apresenta achados, fundador valida antes de seguir pro Stage SCORE-0.

**Custo:** ~30-60min, requer credenciais, ~50-80k tokens adicionais.

### Modo [3] — Hire-and-audit no onboarding

**Quando faz sentido:** fundador tem ~70% de confiança no escopo. Não quer travar
contratação esperando assessment. Aceita ajustar via `/matriz:atualizar` se onboarding
revelar gap.

**Fluxo:**
- Skill segue fluxo NORMAL de contratação (sem alteração no SCORE-0/1/2/3/4/5).
- Única mudança técnica: no Stage 5, ao gerar o `employees.json`, adicionar campo
  `validate_hire_30d: true` na entry do funcionário.
- Quando o agente entra em produção, primeira workstream dele é "validar hipótese
  da contratação" — auditar realidade nos primeiros 30d, reportar gap se houver via
  `SendMessage` ao fundador.
- Se gap real, fundador roda `/matriz:atualizar` pra ajustar escopo sem demitir.

**Padrão de origem:** equivalente ao que CLARA fez intuitivamente em 2026-04-23
(4 stages de pesquisa pré-contratação descobriram R1/R2/R3 que mudaram seu escopo).

**Custo:** zero adicional na contratação. Custo aparece no onboarding (que já era
trabalho do agente).

### Modo [4] — Pula

**Quando faz sentido:** cargo canônico (controller, copywriter, gestor de tráfego),
brand/ rico, fundador sem dúvida sobre escopo.

**Fluxo:**
- Comportamento atual sem mudança.
- Default automático em `--import` e `--reset` (esses modos têm caminhos próprios).

## Adaptação por cargo

O conteúdo dos modos [1] e [2] adapta por domínio. LIA gera as perguntas estratégicas
e checklist de audit em runtime baseado no cargo.

| Cargo | "Estratégia" (DMMM-equivalente) | "Audit" (InfoTrust-equivalente) | Acessos típicos pro modo [2] |
|---|---|---|---|
| Tracking | KPIs por funil, fontes da verdade | Tag audit, divergência multi-fonte, UTM mapping | Meta + Hotmart + GA4 + GTM |
| Controller | Workstreams financeiros priorizados | DRE retroativo, status fiscal, contas | Hotmart + banco + portal contador |
| Tráfego | Canais, ROAS alvo, alocação | Audit campanhas, CAC histórico, BMs | Meta + Google Ads |
| Copy | Funis priorizados, voz da marca | Audit peças (CTR, CR, brand fit) | Notion + Drive + landings |
| Suporte | SLAs, canais, escalation | Audit tickets recentes (NPS, FCR) | CRM + WhatsApp logs |
| Dev | Stack alvo, débito tolerável | Audit codebase (deps, coverage, débito) | GitHub + CI/CD |
| Social media | Plataformas, cadência, formatos | Audit últimos 90d (engajamento, alcance) | IG + TikTok + YouTube analytics |

Padrão é genérico (define-strategy → audit-state → execute); conteúdo é específico
do domínio.

## Pesquisa de fundamentação

Frameworks de fundamentação validados em pesquisa bilingue (EN+PT-BR) realizada em
2026-04-29. Ver relatório completo em
`~/pesquisas/pesquisa-pre-hire-assessment-frameworks-2026-04-29.md`.

**Fontes principais:**
- DMMM (Avinash Kaushik) — `kaushik.net/avinash/digital-marketing-and-measurement-model/`
- InfoTrust Audit-before-Implementation — `infotrust.com/articles/what-you-need-to-know-about-an-audit-implementation/`
- BCG "Six Steps to More Effective Marketing Measurement" 2025 — `bcg.com/publications/2025/six-steps-to-more-effective-marketing-measurement`
- Forrester Customer Analytics Maturity — `forrester.com/report/advance-your-customer-analytics-maturity/RES150120`

**Lacuna BR confirmada:** nenhuma consultoria brasileira publica SOP completo de
auditoria de tracking pra Hotmart+CAPI+GTM Server. Operação atual: serviço opaco
ou conteúdo pago em curso.
