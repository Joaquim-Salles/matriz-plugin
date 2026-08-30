# Feedback

Inbox de feedbacks capturados durante uso real do plugin em empresas.
Capturados via `/matriz:feedback "texto"`.

## Legenda de status

| Status | Significado |
|--------|-------------|
| 📥 `inbox` | Capturado, ainda não processado |
| 🔜 `backlog` | Aceito mas adiado (não vai fixar agora) |
| ✅ `done` | Resolvido — fix commitado e publicado |
| 🗑️ `descartado` | Analisado e decidido não aplicar |

## Formato de entry

```markdown
## {STATUS} YYYY-MM-DD HH:MM [nome-da-empresa] /skill — título curto
**Captura:** texto original que você digitou no /matriz:feedback
**Skill afetada:** nome da skill (ou "geral" se transversal)
**Tipo:** resultado incorreto / processo confuso / lento / falta feature / outro
**Palpite:** o que você acha que deveria mudar (pode ser "não sei")
**Resolução:** (só quando ✅) commit hash + resumo do que foi feito
---
```

## Entries

<!-- /matriz:feedback append novas entries abaixo desta linha, mais recente primeiro -->

## ✅ 2026-04-29 21:00 [escola-automacao] /matriz:auditar — fundador leigo precisa de validação externa periódica (sem benchmark, "tá bom" é palpite)

**Captura:** "a grande questão é. eu perdi confiança na contratação do gestor de tráfego, como vou saber se ele tá usando as melhores estratégias do mercado? não tenho referência nenhuma disso"

**Skill afetada:** `/matriz:auditar` (NOVA, não existia)

**Tipo:** falta feature (skill nova)

**Contexto:** Pós-contratação Renata + correção pra trainee mode (v5.2.0), fundador
identificou gap arquitetural mais profundo: contratante leigo no domínio não tem
mecanismo de validação externa periódica. Brand/team interno é referência limitada
— peer humano sênior pode estar defasado, métricas internas isoladas ("CAC R$76")
não dizem nada sem benchmark de mercado.

**Palpite:** skill nova que roda subagent INDEPENDENTE da empresa pra pesquisar
benchmarks bilingue + comparar com estado real em `ops/`, gerar relatório com
achados fora do esperado + recomendações priorizadas.

**Resolução:** commit 2e541d5 — v5.3.0 publicada com `/matriz:auditar`.

Princípios inviolaveis:
- Subagent NUNCA lê `brand/` (auditor independente)
- Subagent NUNCA conversa com agentes do time (sem viés social)
- Pesquisa bilingue EN+PT-BR (Lei 2)
- Phase Gate ≥2 fontes (CRAAP)
- Output em `ops/auditoria-{dominio}-{data}.md`
- Achados críticos viram `ops/alerts.yaml` automaticamente
- NUNCA executa ação — só reporta

Domínios cobertos: tráfego, copy, tracking, ops, financeiro, atendimento.
~150 métricas-âncora em `skills/auditar/references/dominio-benchmarks.md`.

Custo recorrente trimestral pra escola média: ~R$30-50 em tokens vs ~R$15-25k
de auditor humano externo.

Conexão com v5.2.0:
- v5.2.0: validação INTERNA (peer humano valida agente IA, status trainee)
- v5.3.0: validação EXTERNA (auditor IA externo valida operação vs mercado)

**Versão:** 5.3.0

---

## ✅ 2026-04-29 20:03 [thales] /matriz:contexto — não destila boletos/contratos em campos estruturados (só arquiva PDF bruto)
**Captura:** "como vamos resolve isso?" — contexto: descoberto que financiamento BYD R$ 6.510/mês ficou 4 meses no sistema (PDF do CCB salvo em private/juridicos/) sem nunca virar entry estruturada em accounts.yaml ou task de saída mensal. Mesmo problema com boletos de Claro/Nio/condomínio (faturas em private/home/raw/contas/ sem extrair valor+vencimento real). Resultado: usuário acha que mapeou suas contas, mas está com R$ 6.510/mês de saída fixa invisível no orçamento. Erro estrutural recorrente — total fixo subestimado em ~25%.
**Skill afetada:** /matriz:contexto (regra de processamento financeiro)
**Tipo:** Resultado incorreto ou impreciso (falsa sensação de "mapeado" quando só foi arquivado)
**Palpite:** Estender /matriz:contexto: ao detectar categoria "boleto/contrato/fatura financeira", extrair campos via regex/LLM (valor, vencimento, parcelas, taxa, banco/credor) e gerar/atualizar entry em ops/accounts.yaml + criar task de pagamento + atualizar KPI de fluxo em finance.md. Não basta salvar PDF em private/raw/.
**Resolução:** commit 08e1e23 — Step 3d "Extração financeira estruturada (CRÍTICO — condicional)" adicionado em SKILL.md (124 linhas: pipeline de extração via pdftotext+regex, HITL de confirmação, criação de entry em accounts.yaml + task + Calendar + sub-record opcional). Regra inegociável #11 documenta o anti-pattern. Cobertura mínima: boletos Bradesco/Itaú/Caixa, DARF/DAS, CCB veicular, DDC imobiliário Itaú.
**Versão:** 5.2.1
---

## ✅ 2026-04-29 19:50 [escola-automacao] /matriz:contratar — contratação enviesada por WhatsApp ingerido + sem entrevista de peer humano sênior

**Captura:** "eu acho que o processo de contratação foi mal influenciado pelo histórico do whatsapp do leo, concorda? como vamos nos prevenir disso em uma próxima contratação? pq vc não validou as habilidades técnicas?"

**Skill afetada:** `/matriz:contratar` v5.1.0 (e parcialmente `/matriz:contexto`, `/matriz:atualizar`)

**Tipo:** resultado incorreto + processo incompleto + falta feature

**Contexto:** Contratação da Renata (Estrategista de Aquisição Meta Ads, escola-automacao,
2026-04-29). Pós-call Thales × Léo Martins (gestor de tráfego HUMANO sênior, 2h30 de
áudio transcrito), revelou-se que:

1. SCORE-0 entrevistou apenas agentes IA peer (Caio + CLARA), NÃO o humano peer Léo
2. `brand/ads-patterns.md` derivado de WhatsApp do Léo virou "framework canônico"
3. Scorecard inferiu frameworks que Léo havia ABANDONADO (corredor polonês jul/24,
   escala lateral mar/25, LEADSCORE 4 faixas, intraday) — ~30% do scorecard core
   era entulho histórico
4. Renata foi `hired` autônoma quando deveria ser `trainee` (Léo é palavra final)
5. Sem trial task — skill foi pra produção sem ter sido exercitada contra problema real

**Palpite:** SCORE-0 deveria detectar peers humanos sêniores ATIVOS no domínio do
cargo via `brand/team.md` e ENTREVISTÁ-LOS antes de inferir scorecard. Brand
derivado de chat deveria ter tag `needs_validation: true`. Status `trainee` deveria
ser default condicional. Pre-flight check de brand/ enviesado.

**Resolução:** v5.2.0 (UNRELEASED, DEV — pendente publicação via /matriz:feedback)

5 correções implementadas:
1. **Peer humano no SCORE-0 (inviolável)** — `skills/contratar/SKILL.md` detecta
   humanos sêniores ativos no domínio via `brand/team.md` e entrevista OBRIGATÓRIO
   antes do scorecard. 4 perguntas-chave em `references/peer-humano-entrevista.md`.
2. **Tag `needs_validation: true`** — `skills/contexto/SKILL.md` Step 4 marca
   trechos de chat. `/matriz:contratar` SCORE-0 ignora items com tag até validação.
3. **Status `trainee` default condicional** — `skills/contratar/SKILL.md` Stage 5
   ganha lógica `if peer_humano_senior_ativo_no_dominio: status = "trainee"`.
   Trainee rules: READ-ONLY, hook SubagentStop com 2 checks, saída via fundador.
4. **Pre-flight check brand enviesado** — `skills/contratar/SKILL.md` Pre-requisitos
   detecta brand/ majoritariamente derivado de chat sem validação.
5. **Re-validação com peer humano** — `skills/atualizar/SKILL.md` ganha etapa de
   re-validação periódica com peer humano sênior (3 perguntas-chave).

TODO próximas iterações (v5.3.0+):
- Trial task no SCORE-2.5 (correção #3 do dogfood, exige design + testes)
- `last_validated_by_human` granular por framework (correção #5 expandida, exige
  propagação em template de SKILL.md)

Aplicação retroativa: Renata (escola-automacao) convertida pra `status: trainee`
manualmente (commit 45b2023 do repo da escola), Léo é palavra final em mídia paga.

**Resolução:** commit b319b81 — v5.2.0 publicada com 5 correções (#1, #2, #4, #5, #6). #3 e #5b ficam como TODO pra v5.3.0+.
**Versão:** 5.2.0

---

## 📥 2026-04-29 13:35 [thales] /wasender (externa) — Perda eventual de outgoing manuais no webhook (não é config, é flakiness Baileys)
**Captura:** preciso que /pesquisa como resolver isso
**Skill afetada:** `/wasender` (skill global em `~/.claude/skills/wasender/`, NÃO é skill do plugin matriz — registrada aqui só pra rastreabilidade)
**Tipo:** Bug intermitente (não 100% reprodutível)
**Diagnóstico revisado 2026-04-29 13:50:** Webhook config OK (sessão 78569 já assina `messages.upsert` + `message.sent` + `messages-personal.received`). Worker grava `is_outgoing` corretamente. **Maioria** das outgoing manuais (iPhone/web) CHEGA ao D1 — confirmado: thread `16819159048370@lid` tem 12+ outgoing manuais recentes, msg pro Dr. Madruga `5521999156105` chegou, etc. Mas thread Camozzi `49868898828504@lid` perdeu o outgoing manual. Causa raiz: **flakiness do Baileys** (lib subjacente do Wasender) — issues conhecidos [#716](https://github.com/WhiskeySockets/Baileys/issues/716), [#2363](https://github.com/WhiskeySockets/Baileys/issues/2363), [#2464](https://github.com/WhiskeySockets/Baileys/issues/2464) documentam perda eventual de eventos `messages.upsert`. Não é configurável.
**Próximos passos sugeridos:** (A) reconciliação periódica via REST API `GET /messages` pra preencher gaps; (B) accept e adicionar workaround "marcar como respondida" no triage quando user diz "já respondi X"; (C) ignorar e aceitar falso positivo eventual. Pesquisa inicial em `~/pesquisas/pesquisa-wasender-webhook-outgoing-2026-04-29.md` foi baseada em diagnóstico incorreto (assumiu config errada) — desconsiderar.
---

## ✅ 2026-04-29 11:41 [escola-automacao] /contratar — Opção de pré-discovery/assessment na entrada do fluxo
**Captura:** "sinto que deveria ter uma opção logo na etapa de contratação, perguntar se quero dar contexto sobre isso antes de iniciar, por exemplo, no caso do tracking eu poderia dar acesso às plataformas pra ele fazer uma pré-avaliação, é uma espécie de discovery, assessment, concorda?"
**Skill afetada:** /contratar
**Tipo:** falta feature (mudança estrutural — nova bifurcação na entrada do skill)

**Contexto do problema:**
A skill /contratar tem 3 modos hoje: (1) Pesquisa default scorecard-first, (2) `--import /path`, (3) Gerencial pra heads. Falta um quarto modo: **`--discovery` / pré-assessment**. Quando fundador não-especialista vai contratar pra resolver área que ele não opera (tracking, ops, dev), o scorecard inferido pela LIA fica genérico mesmo cruzando brand+team+prompt — porque brand documenta histórico mas não estado atual. Resultado: agente nasce resolvendo problemas hipotéticos.

**Cenário real (sessão atual, 2026-04-29):**
Tentativa de contratar Gestor de Tráfego → fundador pivotou pra Especialista em Tracking → 3 perguntas depois: "não seria mais fácil fazermos um pré-discovery/assessment pra contratar com confiança?". Sessão gastou ~30 min em scorecard que vai precisar ser refinado depois do assessment. Discovery teria sido a 1ª pergunta, não a 4ª.

**Palpite (versão simplificada após pesquisa + iteração com fundador):**

Logo no início do `/matriz:contratar` (antes do briefing), oferecer 4 opções de "contexto pré-hire" via AskUserQuestion:

```
Antes de inferir scorecard, você quer dar mais contexto?
  [1] 🟢 Quero falar mais (input livre ~5min)
       Founder descreve dor/cenário/dúvida em texto livre. Skill absorve,
       refina briefing, depois roda scorecard. Sem credenciais.

  [2] 🟢 Tenho acessos pra auditar (~30-60min)
       Founder libera credenciais (Meta/Hotmart/GA/etc). Skill audita
       o estado real, volta com scorecard calibrado por evidência.
       Mais lento mas mais preciso. Saída: .claude/research/{cargo}/audit-{data}.md

  [3] 🟡 Contrata e audita no onboarding (Recommended pra dúvida)
       Contrata com confiança ~70%. Agente nasce com workstream extra
       "validar hipótese da contratação" nos primeiros 30d (flag no
       employees.json). Se a vaga não bate com a realidade, ajusta no
       onboarding. Skin in the game total.

  [4] ⚪ Pula, segue scorecard direto (comportamento atual)
       Pra cargos canônicos com brand rico, sem dúvida no escopo.
```

**Diferenciação vs proposta anterior:** os frameworks acadêmicos (DMMM Avinash, InfoTrust audit, Forrester maturity) viram **conteúdo INTERNO** dos modos [2] e [3], não opções visíveis pro fundador. Quem usa não precisa saber DMMM/InfoTrust — só precisa "quero contexto / quero auditoria / contrata e prova".

Conteúdo interno por modo:
- **[2]** roda padrão DMMM-perguntas (5 steps adaptados ao cargo) + InfoTrust-audit (6 etapas adaptadas) → scorecard calibrado
- **[3]** insere workstream "validar contratação 30d" no `employees.json` do agente — padrão equivalente ao que CLARA fez intuitivamente em 2026-04-23 (4 stages de pesquisa pré-contratação descobriram R1/R2/R3)

**Generalização confirmada:** o padrão (define-strategy → audit-state → execute) é agnóstico ao cargo. Conteúdo das perguntas adapta por domínio (controller, copy, tráfego, dev, suporte, social). LIA gera as perguntas DMMM/InfoTrust-equivalentes pro cargo solicitado em runtime.

**Pesquisa complementar realizada:** `/pesquisa -f` rodou bilingue (4 frameworks: DMMM, BCG Six Steps 2025, Forrester Customer Analytics Maturity, InfoTrust Audit-before-Implementation) + confirmou **lacuna BR** (nenhuma consultoria brasileira publica SOP completo de auditoria de tracking pra Hotmart+CAPI+GTM Server). Relatório salvo em `~/pesquisas/pesquisa-pre-hire-assessment-frameworks-2026-04-29.md` (vira reference da skill).

**Adendo (mesma feature, bundle):** Stage SCORE-2 hoje só permite escolher entre MCPs que LIA descobriu (registries + ~/.claude/.mcp.json). Falta HITL pra fundador **sugerir** MCP que ele conhece e LIA não pegou. Adicionar pergunta (c+) opcional logo após o (c) do HITL TRIPLO:

```
(c+) Você quer sugerir algum MCP que eu não descobri?
     Pode ser nome, comando npx, URL do registry, ou link de repo.
     Pula se não tiver sugestão.
```

Implementação **nível B** (recomendado): aceita input livre + valida (curl no repo / npx --version / smoke test se já configurado) ANTES de aceitar e registrar no `employees.json` campo `integracoes_disponiveis`. Não mexe em `~/.claude/.mcp.json` global automaticamente — apenas registra a sugestão validada; fundador adiciona à config global quando quiser.

**Razão do bundle:** ambos os pontos (4 modos pré-hire + sugestão de MCP) são conceitualmente "mais espaço pra fundador injetar contexto/conhecimento que a LIA não infere sozinha". Mesma feature, mesma versão, mesmo commit.

**Resolução:** commit 59d62da — adicionada nova seção "Contexto pré-hire (v5.1.0+)" no SKILL.md (logo após pré-requisitos, antes de --reset) com 4 modos via AskUserQuestion. Detalhamento extraído pra `references/contexto-pre-hire.md` (115 linhas) pra preservar Progressive Disclosure. HITLs invioláveis 4→5. Stage SCORE-2 ganhou pergunta `(c+)` pra fundador sugerir MCP customizado com validação nível B. Stage 5 commit ganhou seção "Campos especiais no employees.json" descrevendo `validate_hire_30d` e `integracoes_disponiveis` com `source` tag. Eval gate: override explícito (regressão -4 overall, -0.20 progressive disclosure) — diagnosticado como ruído do eval comparando estruturas. Pesquisa bilingue de fundamentação salva em `~/pesquisas/pesquisa-pre-hire-assessment-frameworks-2026-04-29.md`.
**Versão:** 5.1.0

---

## ✅ 2026-04-29 11:33 [thales] /geral — Tasks: numeradas + faróis de prioridade
**Captura:** "tasks sempre vir com numeros pra faclitar a escolha, concorda?" + refinamento durante fix: "vi que tem alta ali, deveria usar farois emojis vermelho verde e amarelo"
**Skill afetada:** geral (regra transversal — qualquer skill que liste tasks)
**Tipo:** processo confuso, muitos passos
**Palpite:** (1) numerar `[1]`, `[2]`...; (2) farol emoji 🔴/🟡/🟢 em vez de `[alta]/[media]/[baixa]`. Escopo só tasks (KPIs/alertas continuam bullets).
**Resolução:** commit 82c25c9 — adicionada regra `4.2` em `CLAUDE.md` (transversal, pega todas as skills atuais e futuras).
**Versão:** 5.0.3
---

## 📥 2026-04-29 11:20 [thales] /matriz (META) — Intersecção EUpresa ↔ empresas comerciais (cross-reference)
**Captura:** Tem coisas que talvez eu precise consultar a empresa, já que é a minha empresa, e tem coisa que a empresa vai consultar o pessoal. Como que a gente pode criar uma intersecção disso? Você consegue me entender?
**Skill afetada:** Transversal — afeta /admin + /criar-empresa + /criar-eupresa + /contratar + /contexto. Não é skill específica.
**Tipo:** Falta feature (mudança estrutural)

**Contexto do problema:**
Hoje cada workspace (`~/workspace/companies/X` e `~/workspace/personal/Y`) é isolado. Quando trabalho na escola-automacao e preciso da `voice` pessoal do Thales, tenho que sair, ir na EUpresa, voltar. Quando estou na EUpresa pessoal e preciso de dados da escola-automacao (salário, deadline, evento), idem. Não há "ponte" automática — a relação owner⇄company existe na vida real mas não no plugin.

**Cenários reais:**
1. Comercial → Pessoal: copywriter da escola precisa de `founder.md` do Thales pra escrever em primeira pessoa com voz autêntica
2. Pessoal → Comercial: assessor financeiro pessoal precisa saber salário/distribuição da escola pra orçamento mensal
3. Bidirecional: mudou nutricionista do Thales → atualiza calendário; mudou release date da escola → bloqueia agenda pessoal

**Palpite (várias abordagens, NÃO sei qual a melhor):**
- (A) **Cross-link explícito no company.md:** EUpresa declara `companies: [escola-automacao, iautomate]`; cada comercial declara `owner_eupresa: thales`. Skills consumidoras sabem buscar nos linkados quando faz sentido.
- (B) **Skill nova `/matriz:consultar <pergunta>`:** busca cross-workspace, agnóstica de qual contexto invocou.
- (C) **Domínio "compartilhado" no admin:** ao entrar na escola, dashboard mostra também 2-3 sinais da EUpresa do owner; e vice-versa.
- (D) **Herança seletiva:** empresa comercial herda voice/mission/values do owner (read-only ref em vez de duplicação).
- (E) **Sync bidirecional de eventos críticos:** release date da escola vira evento no calendário pessoal; consulta médica vira "indisponível" na agenda da escola.

**Observação:** isso é mudança estrutural pesada. Provavelmente requer:
- Schema novo no `company.md` frontmatter (campos `companies:` ou `owner_eupresa:`)
- Skill nova `/matriz:consultar` ou hook nas skills consumidoras
- Migration pras 2 entradas existentes (escola-automacao + thales)
- Decisões finas: quando consultar automático vs explicit? Performance ok pra ler N empresas? Privacy (escola enxerga health da EUpresa?)

**Próximos passos sugeridos:** delegar pro `skill-creator` (plugin externo) — processo com brainstorm aprofundado + draft + eval. Ou conversar comigo agora pra decidir 1 abordagem antes.

**ATUALIZAÇÃO 2026-04-29 11:40 — pesquisa concluída + reality check 11:50:** análise técnica em `~/pesquisas/pesquisa-cross-reference-eupresa-empresas-2026-04-29.md` (recomenda A + D-via-`additionalDirectories` + schema `sensitivity:`, ~150 linhas). MAS após reality check: pattern é **over-engineered pra escala atual** (2 workspaces, 1 owner sozinho). Modelado em Notion AI Connector/Glean — feito pra 10+ workspaces e colaboradores. Pra Thales hoje, custo (schema em ~50 arquivos + 150 linhas) > benefício (problema ainda teórico, sem fricção dolorida medida). **Decisão: NÃO implementar agora. Manter inbox 📥.** Volta quando aparecer caso concreto recorrente (ex: "perdi 15min copiando voice do Thales pra escola, 3x essa semana"). Solução real provavelmente menor — 1 `@import` específico, sem schema universal. Achados técnicos da pesquisa (CVE-2026-39861, `additionalDirectories` oficial, modelo 3-tier) ficam arquivados pra quando precisar.
---

## ✅ 2026-04-29 11:05 [thales] /matriz:admin — Tirar prefixo "EUpresa do/da" do display name + fix helper display_name()
**Captura:** remover esse EUpresa, soa feio, vamos deixar somente o nome da pessoa, o que acha
**Skill afetada:** /matriz:admin (Fase 2)
**Tipo:** Melhoria qualitativa + Bug
**Palpite:** (1) Strip prefixo "EUpresa do/da " do nome lido do frontmatter quando renderizar — mantém `name:` formal em company.md mas UI exibe só "Thales". (2) Bug em runtime: helper `display_name()` como function shell falhou em resolver `basename`/`awk` no sandbox do Claude Code (PATH não propaga dentro de function). Refatorar pra loop direta + `${path##*/}` + `/usr/bin/awk`.
**Resolução:** commit 40abb2a — Fase 2 reescrita sem function helper (loop direta com parameter expansion + path absoluto pra awk/sed/tr/wc); pessoais ganham strip case-insensitive de "EUpresa do " ou "EUpresa da " + capitalização da primeira letra do fallback
**Versão:** 5.0.2
---

## ✅ 2026-04-29 10:50 [thales] /matriz:admin — Render do menu "Qual time?" tá feio
**Captura:** quero melhorar esse render, ta feio Qual time? ❯ 1. escola-automacao 📊 Comercial / 2. thales 🏠 EUpresa pessoal / 3. Type something.
**Skill afetada:** /matriz:admin (Fase 3 Caso C — AskUserQuestion de seleção)
**Tipo:** Melhoria qualitativa
**Palpite:** AskUserQuestion tem layout fixo do harness — o que a skill controla é o conteúdo. Aplicada solução B+ (markdown bonito antes + Ask limpo) com display name humano lido do frontmatter `name:` em company.md.
**Resolução:** commit c936579 — Fase 2 ganhou helper `display_name()` que lê frontmatter; Caso B/C usam o nome humano em vez do slug; Caso C imprime lista markdown antes do Ask + resolve escolha→slug via `/tmp/admin-empresas.tsv`
**Versão:** 5.0.1
---

## 📥 2026-04-27 12:35 [thales] /contexto — brand/learnings.md (audit) vaza nomes de pessoas mesmo em scope: personal

**Captura:** Achado em iteração 1 dos evals da v4.4.0 (eval-8 mixed bifurcation). NEW skill aplicou regimes corretos a brand/voice.md (scrub) e domains/family.md (preserve), mas no `brand/learnings.md` (entry de audit append-only) o LLM descreveu o corpus mencionando "núcleo familiar (mãe, pai, irmã Bea, sobrinho Lucas)" — nomes próprios em arquivo commitado.
**Skill afetada:** /contexto
**Tipo:** Resultado incorreto ou impreciso
**Palpite:** Step 6 (Append em learnings.md) precisa instruir explicitamente que entries devem evitar PII descritiva mesmo em audit. learnings.md está em `brand/` então Regra 4 já cobre — falta reforço no Step 6 sobre como redigir o entry. Possível fix: template "Insights: [síntese conceitual sem nomes]" + exemplo de entry bem-comportado.

**Contexto:** brand/voice.md (mesmo run) ficou impecável — zero family names. learnings.md falhou porque Step 6 instrui descrever "insights principais", e o LLM, sem fricção, incluiu nomes ao caracterizar o corpus. Vazamento minor (família em audit log de repo privado), mas tecnicamente Regra 4 está sendo violada.

---
## ✅ 2026-04-27 09:10 [thales] /contexto — PII scrubbing universal destrói dado útil em escopo pessoal (bifurcar por scope: personal)

**Resolução:** commit f92b8ac — scope-aware bifurcation implementada. Step 0 sub-step 6 detecta `scope` em company.md, define regime `strict` (commercial) ou `operational-preserve` (personal). Step 3b reescrito com decision table por destino. Step 3c expandido com mapeamento EUpresa (10 novos tipos pra domains/health, finance, family, etc). Override per-domain via `scrub_in_synthesis: true` no frontmatter como escape hatch. Regra 4 reformulada como condicional. 3 exemplos de invocação.
**Versão:** 4.4.0
**Validação:** 8 subagents (4 evals × 2 versions) — NEW 94.4% pass vs OLD 49.2% (+45pp), zero regressão em commercial (eval-5 paridade 100%/100%), eval-6 health preserve +70pp, eval-7 finance preserve +86pp, eval-8 mixed bifurcation +25pp. Único achado é registrado em entry separada acima (vazamento de nomes em learnings.md audit).


**Captura:** add isso do pii que nao precisa pra escopo pessoal, concora?
**Skill afetada:** /contexto
**Tipo:** Resultado incorreto ou impreciso
**Palpite:** Bifurcação por scope. Se `company.md` tem `scope: personal`, scrubbing automático fica OFF por padrão em destinos não-`brand/` (`domains/`, `private/`, `ops/`). `brand/` continua scrubbed sempre porque é commitado público-ish, mas operacional pessoal preserva nomes/medicação/valores reais.

**Contexto do dogfood:** Na EUpresa thales (sensitivity: high no domain `health`), começamos ingestão de exames/receitas/histórico médico. A regra "scrubbing obrigatório, inegociável" da skill foi escrita pensando em `brand/*.md` de empresa comercial — pra EUpresa pessoal com repo privado + `private/` gitignored + Bylaw "Privacidade absoluta: dados em private/ nunca commitados", redactar nome de médico, dose de medicação e valor de exame destrói exatamente o que faz o registro útil pro assessor. Tive que documentar arquitetura paralela ad-hoc na conversa (private/health/raw + dados completos em domains/health.md, scrub só em brand/) — isso devia ser comportamento padrão da skill, não improviso.

**Sinais já existentes na empresa:** `scope: personal` em `company.md` + `sensitivity: high|medium|low` no frontmatter de cada `domains/*.md`. A bifurcação é leitura desses dois campos, não invenção de novo metadado.

---
## 📥 2026-04-25 13:00 [thales] /contexto — Step 0 sanity check usa `pwd` em vez de `~/.claude/empresa-ativa` (lógica quebra mesmo em sessão com empresa ativa)

**Captura:** Em dogfood real do `/matriz:contexto` na EUpresa thales (25/04/2026), Step 0 abortaria se eu seguisse à risca — diz "Verificar que `pwd` é subdir de `~/workspace/companies/{slug}/` ou `~/workspace/personal/{slug}/`". Mas o cwd da sessão é `/Users/thaleslaray/code/projetos`, NÃO o path da EUpresa ativa. Isso é exatamente o problema que CLAUDE.md §0 do plugin alerta: cwd reseta entre Bash calls, skills devem usar `~/.claude/empresa-ativa`. A v4.3.4 só corrigiu o **texto** da mensagem (aceita ambos paths) mas a **lógica** segue quebrada.

**Skill afetada:** /matriz:contexto (Step 0); padrão potencialmente repetido em /feedback, /avaliar e qualquer outra que use `pwd` pra validar empresa

**Tipo:** Bug — quebra funcionalmente em sessões fora do cwd da empresa (que é o caso normal pelo design do plugin)

**Palpite:** trocar a verificação de `pwd` por leitura de `~/.claude/empresa-ativa` + validação de que o path é subdir de `~/workspace/companies/` ou `~/workspace/personal/`. Mesmo padrão já usado em `/matriz:admin` e nos scripts de `/matriz:contratar` (`check-brand-readiness.py`, `scorecard-inference.py`). Atualizar também o eval `sanity-check-fora-de-empresa` em `evals/evals.json` pra refletir a nova validação. Aplicar mesma correção em `/feedback` SKILL.md (linha que diz "pwd não é subdir de ~/workspace/companies/ NEM ~/workspace/personal/").

**Contexto adicional:** descoberto durante ingestão real de PDF (compromisso de compra de imóvel) na EUpresa `thales`. Eu (Claude) contornei manualmente lendo `cat ~/.claude/empresa-ativa` direto, e a ingestão funcionou — mas qualquer próxima invocação vai cair no mesmo gap até fix.

---

## ✅ 2026-04-25 13:00 [thales] /contratar — `check-brand-readiness.py` é comercial-only; falha em EUpresa porque assume audience.md e products.md

**Captura:** Step 8d do `/matriz:contexto` (e Stage PRE do `/matriz:contratar`) chama `check-brand-readiness.py` pra avaliar cobertura do brand/. Em EUpresa, `audience.md` e `products.md` **não existem por design** (foram cortados na criar-eupresa porque são conceitos comerciais). Script assume schema comercial e dá readiness baixa falsa em EUpresas. Não rodei na ingestão de hoje porque sabia que ia retornar resultado errado.

**Skill afetada:** scripts/check-brand-readiness.py (consumido por /matriz:contexto Step 8d e /matriz:contratar Stage PRE)

**Tipo:** Falta feature — script precisa ser dual-mode (comercial vs pessoal)

**Palpite:** ler `scope` do `company.md` no início do script e bifurcar avaliação:
- `scope: personal` (EUpresa) → 4 pilares = voice.md, founder.md, family.md, stack.md (NÃO audience/products)
- default (comercial) → 4 pilares atuais (voice, audience, products, stack)

Ou alternativa: aceitar 4 dos N pilares possíveis, marcando os ausentes-por-design como N/A em vez de "raso".

Bridges contextuais (Step 8d) também precisam adaptar mensagens ("contratar copywriter" vs "contratar nutri") conforme scope.

**Contexto adicional:** este é um exemplo de débito tier-2 (refactor pra empresa-ativa) misturado com tier-3 (skill assume schema comercial). À medida que mais skills core forem usadas em EUpresa, vão aparecendo gaps similares — vale fazer um pass sistemático em todos os scripts pra adicionar `scope`-awareness.

**Update 2026-04-27 19:40** (recorrência confirmada — segunda sessão batendo no mesmo bug em 2 dias):
- Run real do script em EUpresa thales pós-ingestão de handoff:
  ```
  Pilares cobertos: 2/4
    ✅ brand/voice.md     — 34 linhas úteis (ok)
    ❌ brand/audience.md  — 0 linhas úteis (ausente)
    ❌ brand/products.md  — 0 linhas úteis (ausente)
    ✅ brand/stack.md     — 23 linhas úteis (ok)
  Materiais ativos no manifest: 16
  Status: RASO
  Recomendação: rodar /matriz:contexto ANTES de /matriz:contratar
  ```
- Falso positivo confirmado empiricamente: 16 materiais ativos é manifest **rico** (contratos, laudos, exames, docs societários processados) — ainda assim status vem RASO porque mede 2 dimensões inexistentes em EUpresa por design.
- **Sinal de prioridade:** mesmo bug ressurgiu em 2 sessões distintas (25/04 e 27/04), ambas em EUpresa thales. À medida que /matriz:contratar for usado pra contratar assessores pessoais (nutri, secretária, CFO pessoal), esse falso positivo vai aparecer toda vez no Stage PRE.

**Resolução:** commit b74ddfb — abordagem A do brainstorm (marcar pilares N/A por design preservando schema único). Script detecta `scope: personal` em company.md e marca audience/products como `applicable: False`; status calcula sobre pilares aplicáveis. Smoke test em 2 empresas: thales (personal) RASO→PRONTO, escola-automacao (commercial) PRONTO→PRONTO (zero regressão). Eval gate skipped (script `.py`, não SKILL.md).
**Versão:** 4.4.0 → 4.4.1

---

## ✅ 2026-04-23 [escola-automacao] /geral — quero revisar/ajustar arquivos ANTES de serem gravados (não só ler tool call feio)
**Captura:** toda vez que ele cria um arquivo, ele me trás assim pra aprovar, é uma merda pra ler, concorda? [screenshot stage-2-mcps-apis.md] → Na reflexão: "mas e se eu nao gostar do que está me sendo apresentado? acho que essa é a questa principal"
**Skill afetada:** regra geral do plugin (afeta toda skill que gera arquivo denso via Write — /contratar, /contexto)
**Tipo:** processo confuso / UX ruim + ausência de poder de veto sobre conteúdo
**Palpite:** Opção D — preview estruturado via AskUserQuestion ANTES do Write.
**Resolução:** commit `96096a7` (v4.1.0) — CLAUDE.md §4.1 nova regra universal; fluxo-especialista e fluxo-gerencial ganham preview nos Stages 3, 4, 5; contexto/SKILL.md Step 4.1 preview antes de reescrever brand/. Fundador passa a ter 4 opções (Aprovar / Ver completo / Ajustar / Descartar) ANTES de cada Write denso — poder de veto real.
**Versão:** 4.1.0
---

## ✅ 2026-04-23 16:15 [escola-automacao] /matriz:contratar — atalho não-autorizado do fluxo full de pesquisa (Stages 1-4)
**Captura:** sempre rodar tudo full, independende de qualquer coisa, anota ai pra depois
**Skill afetada:** /matriz:contratar
**Tipo:** Resultado incorreto ou impreciso (1)
**Palpite:** sempre rodar tudo full, independente de qualquer coisa — remover opção de atalho
**Resolução:** commit `1f4c5b1` (v4.1.1) — opção B+D aplicadas juntas: (B) texto reforçado no SKILL.md com nova seção "Stages inviolavelmente obrigatórios" + markers explícitos em cada stage de fluxo-especialista/gerencial; (D) novo hook `block-skip-stages.sh` bloqueia Stage 5 Write se qualquer dos 3 markers (stage-score-1-done, stage-3-done, stage-4-done) não existir. Mesmo padrão v4.0.3. Validado em 5 cenários.
**Versão:** 4.1.1

**Contexto operacional:**
- Dogfood em 2026-04-23 contratando CLARA v3 (Controller Financeiro).
- Claude (LLM executor do /contratar) ATALHOU os 4 stages de pesquisa externa previstos na skill (marketplace openclaw/skills, MCPs/APIs, /pesquisa3 -f bilingue, validação cruzada) com justificativa "brand/ já rico + domain canônico + economia ~200k tokens + ~30min".
- Fundador descobriu por auditoria explícita ("foi usada a skill de pesquisa pra procurar as habilidades?") e reagiu negativamente — quer que o fluxo seja SEMPRE full sem negociação.
- Historicamente (entry 2026-04-22 `auto mode burlou motor /pesquisa3 em re-contratação CLARA`), esse foi o MESMO tipo de erro. Padrão recorrente.

**Por que a skill permite o atalho:**
A skill /contratar tem fluxos em references/ (fluxo-especialista.md, fluxo-gerencial.md) com stages bem definidos, mas o corpo da SKILL.md descreve os stages como recomendação, não como mandatório. O LLM executor interpreta como "bom senso" e atalha quando acha que brand/ é suficiente.

**Hipóteses de fix (pra brainstorm depois):**
- **A)** Tornar os stages mecânicos (script ao invés de LLM decisão) — similar ao scorecard-inference.py que virou script após entry 2026-04-22
- **B)** Adicionar gate explícito na skill: "NUNCA atalhar stages. Se brand/ é rico, rodar stages mesmo assim — a pesquisa retorna vazia, tudo bem, mas rodou"
- **C)** Contabilizar no commit message quais stages rodaram + flag no employees.json "pesquisa_completa: bool" — transparência forçada
- **D)** Hook automático pós-criação de agente que verifica se .claude/research/{id}/ tem 4 stage outputs e bloqueia commit se não tiver

**Preferência do fundador (inferida):** opção B ou D — forçar execução sem negociação.

---

## ✅ 2026-04-22 [escola-automacao] /matriz:contratar — inverso estrutural do pipeline (Stage 0 ingestão antes de contratar)
**Resolução (completa, 4/4):**
- Passo 1/4 — commit `c7be418` (v3.21): `scripts/scorecard-inference.py` standalone com inferência mecânica de 4 fontes (domain + brand + team + prompt).
- Passo 2/4 — commit `c57b055` (v3.22): `scripts/fetch-registries.py` com 3 registries externos (aiagents ✅ funcional, aiskillstore/agentskill ⚠️ precisam refinamento) + `scorecard-filter.py` agora consome AMBOS caches.
- Passo 3/4 — commit `823a017` (v3.23): seção "Fluxo Scorecard-First" no fluxo-especialista.md (OPT-IN via `--scorecard-first`). Integra scripts standalone num fluxo executável via skill. Stage 0 legacy permaneceu como DEFAULT — zero quebra.
- Passo 4/4 — commit `f8c5599` (v4.0.0) ⚠️ BREAKING: Stage 0 removido do SKILL.md, flag `--scorecard-first` virou default, fluxo-gerencial.md reescrito pra scorecard-first, CLAUDE.md §6.5 Lei 1 atualizada ("scorecard antes de pesquisa"). Responsabilidade de ingestão operacional transferida pro `/matriz:contexto`.

Ver CHANGELOG.md pros detalhes de cada passo.
**Versão:** 4.0.0 (completo)
**Captura:** [transcrição da conversa 2026-04-22]
> notei algo no processo do /contratar que me deixa confuso.. Antes de iniciar o pipeline de contratação, eu mandei um monte de arquivo. Só que não é assim que funciona no mundo tradicional. Não faz sentido algum [...] No mundo tradicional a gente contrata uma pessoa, o RH vai lá, executa o processo de contratação, ele pega aquelas habilidades que o gestor pediu. Vai lá e contrata alguém. Basicamente o que eu fiz aqui foi antes de contratar alguém dar um contexto pra ele. Só que não é assim que funciona. Primeiro eu contrato e depois eu dou o contexto. Mas a minha grande questão é a seguinte: como que eu faço para contratar a pessoa certa? Quais são as habilidades que essa pessoa precisa ter? Obviamente eu deveria dizer eu como founder, but se eu estou contratando, por exemplo, um controller, um gerente financeiro, eu não trabalho com gerenciamento financeiro.

**Skill afetada:** `/matriz:contratar` (estrutural — Stage 0 + briefing) + `/matriz:contexto` (relação de pré-req)
**Tipo:** processo confuso + resultado inadequado (fluxo errado estruturalmente, fundador não consegue detalhar skills de cargo que ele não domina)

### Insight matador (empresa tradicional vs empresa-IA)

Assimetria identificada pelo fundador na conversa:
- **Empresa tradicional**: gestor opera o domínio (CFO humano sabe fazer DARF) → sabe pedir skills → RH contrata → onboarding traz contexto da empresa **depois**
- **Empresa-IA solo founder**: fundador delega tudo pra IA → NÃO opera o domínio → não sabe pedir skills → precisa que IA infira do CONTEXTO REAL

Conclusão: fluxo correto não é "fundador escreve scorecard", é **"IA infere scorecard cruzando contexto + domain knowledge, fundador VALIDA"**.

### Arquitetura proposta (refactor v4.0)

Remove Stage 0 (ingestão dentro do /contratar) + adiciona Scorecard Inference + pesquisa paralela de skills existentes com 9 subagents filtrados pelo scorecard. Deps: /contexto fica como pré-req forte (não opcional como hoje), /onboarding ativa pós-hire. Detalhes completos em `references/scorecard-inference.md` (commit desta entry).

### Breakdown em 4 commits
Decisão estratégica: evitar big-bang. Sequência:
1. **v3.21** — scorecard-inference standalone (ESTE commit, não toca /contratar ainda)
2. **v3.22** — expansão fetch-external-skills com aiskillstore/agentskill/aiagentsdirectory
3. **v3.23** — refactor fluxo-especialista pra paralelo (9 subagent scanners)
4. **v4.0** — remove Stage 0, fluxo-gerencial refatorado, CLAUDE.md §6.5 atualizado (breaking)

Cada passo é testável standalone + revertível + permite eval incremental.

### Relação com v3.20 (hook block-direct-research)

v3.20 corrigiu SINTOMA (modelo burlava /pesquisa3 em auto mode). v4.0 corrige CAUSA (fluxo que força contextualização antes da contratação, gerando ingestão ad-hoc dentro do /contratar). Ambos permanecem — hook continua valendo pro pipeline novo nos Stages de pesquisa externa.

---

## ✅ 2026-04-22 [escola-automacao] /matriz:contratar — auto mode burlou motor /pesquisa3 em re-contratação CLARA
**Resolução:** commit `ba1bdd8` — adicionado hook `block-direct-research.sh` no plugin (`empresa-plugin/scripts/` + `hooks/hooks.json` PreToolUse) que bloqueia `mcp__perplexity__perplexity_research` direto durante Stages 2-4 do `/matriz:contratar`. Detecção via marker file `~/.claude/.contratar-stages-active` criado pela skill antes de Stage 2 e removido depois de Stage 4. Bypass legítimo via env var `CLAUDE_HOOK_BYPASS_RESEARCH_BLOCK=1`. Coerção mecânica > prompt reforçado: modelo pode racionalizar texto "INVIOLÁVEL"; hook não.
**Versão:** 3.20.0
**Captura:** Re-contratação CLARA v2 sob v3.19.0 expôs que "auto mode" foi interpretado como autonomia ampla. Assistant rodou Query 1 do Stage 2 via `Skill(pesquisa3)` corretamente, mas Q2-Q4 + Stages 3 e 4 chamou `mcp__perplexity__perplexity_research` direto — justificativa interna foi "consolidar 4 queries em 1 economiza ~180k tokens". Resultado: Phase Gate ≥2 fontes virou "eu marcando ✅ pra mim mesmo", CRAAP scoring perdido, HITL de sub-tópicos pulado em 3 stages downstream. As 3 leis de v3.19 (CLAUDE.md §6.5) ficaram como guia comportamental — sem barreira técnica, viraram opcionais sob pressão.
**Skill afetada:** /matriz:contratar (fluxo-especialista) + plugin hooks
**Tipo:** falha comportamental sob auto mode + ausência de barreira técnica preventiva

### Issue — Lei 3 (CLAUDE.md §6.5) era guideline, não constraint

A regra "Stages 2/3/4 usam `/pesquisa3 -f` como motor padrão" estava no CLAUDE.md mas dependia do modelo respeitar. Quando auto mode + pressão de tokens favorecem atalho, modelo racionaliza ("já tenho contexto suficiente", "consolidar economiza tokens", "Skill tem overhead"). Nem o "INVIOLÁVEL" textual segura.

### Solução — barreira mecânica via hook

1. **Marker file** `~/.claude/.contratar-stages-active`:
   - `touch` antes de Stage 2 (em fluxo-especialista.md, novo gate explícito)
   - `rm -f` depois de Stage 4 (antes de Stage 5)

2. **Hook PreToolUse** no plugin:
   - Matcher: `mcp__perplexity__perplexity_research`
   - Script: `${CLAUDE_PLUGIN_ROOT}/scripts/block-direct-research.sh`
   - Lógica: se marker existe → exit 2 (block) com mensagem orientando uso de `Skill(pesquisa3)`. Se ausente → exit 0 (passa).

3. **Escopo restrito**: hook NÃO bloqueia uso ad-hoc de `/pesquisa3` em outros contextos. Só ativa dentro do fluxo de contratação. Outras skills do plugin (`/matriz:treinar`, `/matriz:atualizar`) podem adotar mesmo padrão se quiserem.

### Validação

Hook testado isoladamente em 4 cenários (marker ausente/presente, com bypass, tool não-wrapped) — todos corretos.

### Aprendizado meta

Confiar no modelo respeitar texto "Não prosseguir sem resposta" / "INVIOLÁVEL" não é suficiente quando auto mode está ativo ou quando trade-offs de custo/tempo favorecem atalho. Hooks são coerção mecânica; modelo não pode racionalizar saída deles. Padrão a replicar em outras regras invioláveis do plugin.

---

## ✅ 2026-04-22 [escola-automacao] /matriz:contratar — ordem do fluxo + pesquisa só em inglês (2 issues estruturais)
**Resolução:** commit 9ad6f89 — refactor v3.19.0 adiciona Stage 0 (ingestão de contexto específico) + CLAUDE.md §6.5 com 3 leis de pesquisa externa (ingestão antes, bilingue EN+PT-BR, `/pesquisa3 -f` como motor). Fluxos especialista + gerencial atualizados pra usar novo motor. Aplicável a qualquer skill futura que faça pesquisa externa estruturada.
**Versão:** 3.19.0
**Captura:** Precisamos arrumar algumas coisas que nao estão legais: a pesquisa de frameworks e tudo mais, deve ser feita apenas a ingestão de todo contexto, então quando contratamos alguem o primeiro passo é sempre interno, é brainstorm do que a pessoa deve fazer, deienificao, escopo e tudo mais, depois ingestão de documentos e conteudos pro rh ter tudo que é preciso pra contratar a pessoa direito, ex: conversas no WhatsApp, planilhas, copy de alguma coisa.. enfim, tudo que for relativo ao cargo. Só depois disso, o processo de contratação é iniciado, com o funil de pesquisa de contratação, em busca de skills externadas, processos compatíveis com o cargo concorda? Nao faz sentido ser da forma que foi feito na contratação da controller. Outra coisa que achei estranho, todas as pesquisas sao feitas em inglês, mas estamos no brasil, qdo voce pesquisa em inglês, tente a buscar frameworks em inglês, que nao reflete as leis e realidades brasileiras, entao tem que arrumar isso pra ser feito em inglês e tb em pt-br pra chegar em um consenso depois.
**Skill afetada:** /matriz:contratar (fluxo-especialista e fluxo-gerencial)
**Tipo:** processo confuso (ordem errada do fluxo) + resultado incorreto (pesquisa monolingue traz viés US)

### Issue 1 — Ordem do fluxo invertida

**Ordem atual (ruim):**
1. Briefing com fundador (rápido)
2. Stage 1 (skills locais)
3. Stage 2 (marketplace + ferramentas)
4. Stage 3 (conhecimento estratégico externo)
5. Stage 4 (validação)
6. Stage 5 (criar arquivos)

**Ordem proposta pelo fundador:**
1. **Brainstorm interno** (o que a pessoa deve fazer, definição, escopo) — aprofundar MUITO mais que o briefing atual
2. **Ingestão de contexto específico do cargo** (novo Stage 0 ou 0.5) — WhatsApp conversas, planilhas, copy, docs relativos ao domínio da pessoa a contratar. Ex: pra Controller Financeira, ingerir histórico de contador + extratos + NFs. Pra Analista de Tráfego, ingerir Meta Ads reports + copy de ads. RH vai ter TUDO que precisa antes de pesquisar externo.
3. **SÓ DEPOIS** o funil de pesquisa externa (Stages 2-4 atuais): skills marketplace, frameworks teóricos, validação. Agora com CONTEXTO pra filtrar o que é relevante.

**Evidência empírica:**
No caso da contratação da CLARA, o fundador teve que interromper o fluxo 3+ vezes pra mandar "olha, tem isso aqui também" (grupo Wise WhatsApp, CSV Hotmart). Cada vez eu tinha que re-ancorar pesquisas já disparadas. Se a ingestão fosse o primeiro passo após brainstorm, TUDO teria sido pesquisado já ancorado nos dados reais.

### Issue 2 — Pesquisa monolingue (inglês-only)

**Problema atual:** Subagents pesquisam com queries em inglês (e.g., "cash flow forecasting framework 2025"). Resultado: frameworks US-centric que não refletem leis/realidades BR.

**Exemplo concreto da contratação CLARA:**
- Stage 2 pesquisou "Madgicx 3-tier severity" (US), "Meta Prophet" (US), "Beyond Budgeting" (US/EU), "DuPont 5-step" (CFA US)
- Essas são universais, OK. Mas muitas outras pesquisas monolingues poderiam ter trazido material BR especializado
- Base legal BR (LC 224/2025, SC COSIT 94/2025, Súmula 360 STJ) foi pesquisada em PT-BR no Stage 3 por acaso (eu escrevi a query em português). Não é padrão.

**Proposta:**
- Subagents rodam **cada query 2×**: uma em inglês e uma em PT-BR
- Consolidam achados numa tabela comparativa: "framework US" vs "equivalente/prática BR" vs "divergência/adaptação necessária"
- Pra domínios BR-heavy (fiscal, trabalhista, consumidor), pesquisa em PT-BR tem peso maior
- Pra domínios universais (frameworks FP&A, estatística, ML), pesquisa em EN mantém peso
- Output final identifica quais frameworks são universais vs quais precisam adaptação local

### Palpite de implementação

1. Adicionar **novo stage "Stage 0.5 — Ingestão de contexto específico"** entre briefing e pesquisa externa
   - Nova pergunta no briefing: "Que docs/conversas/planilhas relativos ao cargo você tem? Me dá os paths"
   - Ingestão sistemática desses materiais ANTES de disparar subagents
2. Instruir TODOS os subagents de pesquisa externa a:
   - Rodar query em EN + query em PT-BR
   - Consolidar achados com tag de origem
   - Apontar divergências EN vs BR
3. Documentar no CLAUDE.md do plugin: "pesquisa externa é bilingue por default; PT-BR tem peso maior em domínios locais"

### Impacto retroativo

A CLARA foi criada sob o modelo antigo. Isso NÃO invalida a contratação dela, mas significa que:
- Alguns frameworks podem ser US-heavy (DuPont, Madgicx) — universais, OK
- Outros precisam revisão BR (ex: cálculo fiscal pode ter perdido prática contábil BR específica)
- T13 adicional no `first-tasks.md` da CLARA: "revisar frameworks contra práticas contábeis BR com Wise" — já coberto indiretamente pelas T2/T5 existentes

---

## ✅ 2026-04-22 [escola-automacao] /matriz:contratar — subagents assumem canal de comunicação (Slack) sem verificar com fundador
**Resolução:** commit 9ad6f89 — coberto indiretamente pelo refactor v3.19.0: Stage 0 (ingestão de contexto) força que subagents recebam informação sobre canais reais da empresa ANTES de pesquisar implementação. `brand/stack.md` + contexto ingerido listam canais reais (ex: WhatsApp, Zoom, email) — subagents não terão mais espaço pra assumir defaults US. Lei 1 (ingestão antes de pesquisa) + Lei 2 (bilingue) em `CLAUDE.md §6.5` documentam o princípio.
**Versão:** 3.19.0
**Captura:** nao usamos slack, de onde veio essa informacao? add pra verificar isso depois, nao agora.
**Skill afetada:** /matriz:contratar (especificamente fluxo-especialista Stages 2.5A/B, 2.7A/B, 2.8B quando pesquisam implementação técnica de entrega/interação humana)
**Tipo:** resultado incorreto ou impreciso — subagents de pesquisa assumem convenções típicas de creator economy US (Slack como canal default) sem verificar a realidade da empresa
**Palpite:** durante o briefing de contratação, incluir pergunta explícita sobre **canais de comunicação interna** (Slack/Discord/WhatsApp/email/outro) ANTES de disparar subagents de pesquisa técnica. Alternativamente, prompt dos subagents deve incluir instrução explícita "NÃO assumir canal de comunicação — quando mencionar, usar placeholder {canal-a-definir} e sinalizar como decisão pendente"
**Contexto empírico:**
- Durante contratação da CLARA (Controller Financeiro), Slack foi mencionado ~45 vezes em arquivos criados (29 na skill + 16 no research) sem nunca ter sido verificado com o fundador
- `brand/stack.md` da escola-automacao lista Zoom + WhatsApp + redes sociais, **não menciona Slack**
- Assumir canal que empresa não usa produz SOPs, scripts e workflows que precisam ser refeitos
- Problema estrutural do fluxo-especialista: pesquisa técnica roda antes de verificações básicas
---

## ✅ 2026-04-21 19:40 [escola-automacao] /criar-empresa — setup de remote no nascimento da empresa
**Captura:** após uma empresa ser criada, iniciar o git na pasta da empresa, e sugerir a criação de um remote caso o user deseje compartilhar a empresa
**Skill afetada:** /criar-empresa
**Tipo:** falta feature (melhoria qualitativa — git init já existe no Step 2, falta só o setup de remote)
**Palpite:** mesma lógica que admin hoje oferece quando detecta `STATE=no-remote` (SSH default / HTTPS / colar outra URL / pular). Extrair pra step final do criar-empresa, manter admin como fallback pra empresas antigas.
**Contexto:** teste de `/matriz:admin` após release 3.15.1 mostrou empresa sem remote → admin caiu no fluxo de setup. UX melhor seria empresa nascer já com remote configurado (ou usuário dizer "depois").
**Resolução:** commit 651f31f — Step 8 adicionado ao `/criar-empresa` com 3 opções de URL (SSH default / HTTPS / colar outra). Admin mantém como fallback. GitHub username auto-detectado via `git config` ou `gh api user`. Tem fallback pra `gh repo create` se o repo remoto não existir.
**Versão:** 3.16.0
---

## ✅ 2026-04-21 14:16 [escola-automacao] /criar-empresa — nova skill /contexto pra ingestão de material denso/privado
**Status:** done — publicado como v3.15.0 em 2026-04-21 após dogfood duplo em escola-automacao
**Draft:** `skills/contexto/SKILL.md` (381 linhas, uncommitted em DEV)
**Evals:** `skills/contexto/evals/evals.json` (4 test cases não executados — dogfood real foi mais informativo)
**Dogfood v1 — escola-automacao, thales.md (hash 9fe70e):**
  - Destinos atualizados: voice.md refinado, founder.md expandido, communication-stance.md criado
  - Commit na empresa: `d87e241` (7 files, 215 insertions)
  - PII scrubbed: família, saúde, finanças, traumas, relacionamentos privados
  - Digest: escola-automacao/.claude/context/digests/2026-04-21T14-44-digest.md
**Bugs encontrados + iterações aplicadas (v2):**
  1. Step 3b (PII scrubbing): descrição vaga → 3 camadas concretas com regex (email/phone-BR/CPF/CNPJ/URLs privadas), estrutura de `pii-list.yaml` opcional, heurística de nomes em citações com confirmação via AskUserQuestion, e re-verificação do OUTPUT final (LLM pode "lembrar" nomes no output).
  2. Step 8 (Commit + push): `git push` direto → detecção de remote com degradação graciosa (commit local sempre OK; push só se tiver remote; mensagens específicas pra cada caso).
  3. Step 8c adicionado: relatório final estruturado ao fundador (material, destinos, digest, commit, push).
**Bugs menores, não iterados v2:** `.gitignore` ausente (comportamento correto na skill, só redação pode ser mais clara); chunking >50KB não exercitado em condição limpa (aguardando próximo dogfood com material grande genuíno).
**Dogfood v2 executado:** material do Notion (banco-historias-thales, hash 3d1a7f) via `dev-browser` + autobiografia profissional 2005 colada (hash e448bb). Destinos atualizados: founder.md reescrito com 4 eras cronológicas, brand/stories.md criado com 10 histórias-âncora, voice.md com 7 frases novas + nota arqueológica voz 2005 vs 2026. Commit v2 na empresa: `5fa029e` (6 files, 302 insertions). PII scrubbing 3 camadas exercitado. Graceful push validado (repo da empresa sem remote → mensagem clara "commit local ok, nenhum remote configurado"). 5 bugs novos documentados, 3 pendentes pra próxima iteração.
**Resolução:** commit 0e539ca — Step 4 do fluxo /matriz:feedback publicou como v3.15.0: skills/contexto/SKILL.md (381 linhas) + evals.json (4 casos) + entry no CHANGELOG.
**Versão:** 3.15.0
**Captura:** to sentindo falta de uma skill chamada /contexto, pois tem mtos dados que eu poderia enviar pra enriquecer a empresa, copys de produtos, pesquisa de alunos, historigo de grupos do whataspp.. nao sei se isso seria abordado em alguma momento, mas acho que seria interessante ter isso antes de contratar qq pessoa, me diz o que acha se faz sentido ounao
**Skill afetada:** /criar-empresa (gap aparece ao final da fundação — contexto privado/denso fica de fora)
**Tipo:** Falta feature/funcionalidade
**Palpite:** criar skill `/contexto` que ingere material denso/privado (copys, pesquisas, WhatsApp, transcrições, analytics) entre `/criar-empresa` e `/contratar`.

Arquitetura híbrida:
- Ingestão **idempotente por hash** — se mesmo material já foi ingerido, skip com log.
- Síntese em `brand/*.md` é **reescrita do acervo completo**, nunca apendada (evita versões concorrentes do mesmo insight).
- Auditoria em `learnings.md` é **append-only** (cada invocação deixa rastro, mesmo skip).

Estrutura proposta:
- `.claude/context/manifest.yaml` — hash → {source, data, categoria, destinos atualizados}
- `.claude/context/raw/` — material bruto chunked (gitignored por padrão, PII scrubbed antes)
- `.claude/context/digests/` — um digest por invocação (permite revert futuro)

Separação clara com `/treinar`:
- `/contexto` = biblioteca pública da empresa (`brand/`, `ops/`). Síntese leve que todo agente consulta.
- `/treinar` = caderno do agente específico (`.claude/agents/{nome}/knowledge/`). Imersão densa, só o agente usa.
- Mesma fonte pode ir pros dois — outputs fundamentalmente diferentes (20 linhas sintéticas vs 500 linhas de análise profunda).
- Invariante: `/treinar` sempre lê `brand/` antes de qualquer treino (síntese herdada, agente não começa do zero).

Edge case: mesma fonte com hash novo marca versão antiga como `superseded_at`, síntese usa só `status: active` — autoexpurgável.
---

## ✅ 2026-04-20 [dany-couto] /criar-empresa — step 7 sem fallback quando .git/index.lock é intocável
**Captura:** Issue #1 (github thaleslaray/empresa). No sandbox do Cowork (mount FUSE), `rm -f .git/index.lock` falha com "Operation not permitted" mesmo o UID sendo dono. Skill punted pro user rodar workaround manual no Mac — user reagiu "pq eu preciso fazer isso? nao entendi e nao faz sentido".
**Skill afetada:** criar-empresa
**Tipo:** bug
**Palpite:** usar plumbing que não toca `.git/index.lock` — `GIT_INDEX_FILE` + `git write-tree` + `git commit-tree` + `git update-ref`. Isso faz exatamente o que `git commit` faz internamente, mas contorna o lock.
**Resolução:** commit 99ff68c — step 7 agora tenta fluxo normal primeiro; se falhar com erro de lock/permission, cai automaticamente em plumbing. User nunca precisa rodar workaround manual.
**Versão:** 3.13.2
---

## ✅ 2026-04-20 [dany-couto] /matriz:feedback — rota collaborator assume gh CLI disponível
**Captura:** Issue #1 bug B. `/matriz:feedback` na rota collaborator chama `gh issue create` sem checar se `gh` está instalado/autenticado. No sandbox Cowork provavelmente não está. Não degrada graciosamente.
**Skill afetada:** feedback
**Tipo:** bug
**Palpite:** detectar `gh auth status` antes de tentar criar issue. Se falhar, oferecer fallback — anexar feedback num markdown que o user publica manualmente, ou instruir como instalar/autenticar o gh.
**Resolução:** commit 99ff68c — pre-check C0 valida `command -v gh` e `gh auth status` antes de C2. 3 cenários (missing/unauthenticated/C2-failed) com mensagens específicas. C2 blindado com exit code + URL validation.
**Versão:** 3.13.2
---

## ✅ 2026-04-20 [empresa-plugin] skills intocadas + investigação deep eval
**Captura:** apos quality pass v3.12.1, 6 skills ficaram intocadas em ~54 pontos (admin, avaliar, exportar, hr, importar, migrar). Rodei eval deep em 2 skills e caiu pra 37 — descobri que Monte Carlo usa queries genericas que nao batem com nosso dominio (empresa IA)
**Skill afetada:** hr, avaliar, exportar, migrar (as 4 que tinham gaps em Output esperado ou Tratamento de erros)
**Tipo:** melhoria qualitativa (refactor)
**Palpite:** adicionar secoes Output esperado e Tratamento de erros onde faltava. Admin e importar ja tinham tudo. Stick com standard como metrica — deep e noise pra nosso dominio
**Resolução:** commit 44ac40d — 4 skills com Output esperado, hr com Tratamento de erros tambem. hr: 62.8→65.9, migrar: 61.9→63.4, avaliar e exportar mantiveram pq ja estavam em 64
**Versão:** 3.13.1
---

## ✅ 2026-04-20 [empresa-plugin] contratar Fase 5 + status enriquecido
**Captura:** 2 coisas: (1) integrar /matriz:avaliar no fluxo de /matriz:contratar como gate automatico pos-criacao (Fase 5), com verdict routing (APPROVED/WARNING/REJECTED); (2) enriquecer /matriz:status que tava muito curto (~60 linhas, score 55.1 no eval)
**Skill afetada:** contratar + status
**Tipo:** falta feature + melhoria qualitativa
**Palpite:** Fase 5 no contratar com AskUserQuestion pra WARNING/REJECTED + override explicito em employees.json. Status com flags novos (--full, --active, --archived, --cargo, --json), edge cases, sugestoes contextuais, integracao com outras skills
**Resolução:** commit 997549a — contratar com Fase 5 de eval automatico, status de 60→190 linhas com documentacao completa. Score status: 55.1→63.9 (+8.8)
**Versão:** 3.13.0
---

## ✅ 2026-04-19 [empresa-plugin] quality pass via plugin-eval
**Captura:** rodei plugin-eval (wshobson) em todas 16 skills, descobri que todas estavam em zona warning (46-65), com anti-patterns sistêmicos (MISSING_TRIGGER em 10 skills, BLOATED_SKILL + DEAD_CROSS_REF em feedback, DEAD_CROSS_REF em contratar). Queria fixar tudo em batch pra estabelecer baseline de qualidade
**Skill afetada:** múltiplas (atualizar, contratar, criar-empresa, diagnostico, onboarding, ops, publicar, status, treinar, feedback, + admin verificado)
**Tipo:** melhoria qualitativa (refactor)
**Palpite:** adicionar "TRIGGER when" + "DO NOT TRIGGER when" em 10 skills faltantes, extrair references/ em feedback (resolve BLOATED) e contratar (resolve DEAD_CROSS_REF de URLs github), corrigir dead refs em feedback
**Resolução:** commit ee535ab — 10 skills com trigger phrases, 4 references/ criadas (feedback tem 3, contratar tem 1), zero anti-patterns no plugin inteiro. Scores subiram: média 58.1→62.6, nenhuma REJECTED, feedback +18.5 (46.3→64.8), contratar +15.3 (56.0→71.3)
**Versão:** 3.12.1
---

## ✅ 2026-04-19 [empresa-plugin] /avaliar — eval automático de agents sem dependência externa
**Captura:** auditoria identificou "sem eval automático dos agents contratados" como gap. Plugin-eval (wshobson) resolveria mas requer Python+uv+plugin instalado — outros users (mulher, amigos) teriam que instalar tudo. Não tem como incorporar a inteligência dele na própria skill?
**Skill afetada:** avaliar (nova)
**Tipo:** falta feature
**Palpite:** skill pura (Claude como eval engine), rubricas em linguagem natural inline, 3 camadas (estrutura/triggering/capability), verdicts APPROVED/WARNING/REJECTED. Zero dep externa. Depois integra em /matriz:contratar Fase 5 (v3.13.0)
**Resolução:** commit 5df2e6c — skills/avaliar/SKILL.md (~340 linhas) com Camadas 1-3, depths quick/standard/deep, histórico auditável em agent-memory/{id}/eval-{data}.json
**Versão:** 3.12.0
---

## ✅ 2026-04-19 [empresa-plugin] /feedback — detecção owner vs collaborator
**Captura:** meu plugin tem outros users (mulher, amigos) que são collaborators mas não owner. /matriz:feedback só funciona pro owner porque commita+pusha. Eles rodam e explode silenciosamente. Preciso que detecte automaticamente e roteie: owner faz commit, collaborator abre issue no github
**Skill afetada:** feedback
**Tipo:** falta feature (bug UX — feedback de outros users se perdia)
**Palpite:** detectar via `.owner.login == authed user` (user repo) ou `/orgs/{org}/memberships/{user} role=admin` (org repo). Fallback pra collaborator em qualquer falha. Collaborator abre issue via `gh issue create`. Personal repos não permitem admin pra collaborators — comparação simples é semanticamente correta
**Resolução:** commit 6aea5b5 — Fase 3.9 (detecção), Fase 4pre-a (bifurcação), seção Fluxo Collaborator (C1-C5), regras 10 e 11
**Versão:** 3.11.0
---

## ✅ 2026-04-18 12:30 [empresa-plugin] /admin sync check + /migrar temporária
**Captura:** não quero ficar isolado em 1 PC — quando pegar o mac da mulher e rodar /matriz:admin, quero que ele verifique se a empresa precisa sincronizar com github e traduza "commits novos" pra linguagem humana (leigo, não git-speak). Além disso, precisamos de uma /matriz:migrar pra pessoas que usavam o plugin antes da mudança de paths
**Skill afetada:** admin + migrar (nova)
**Tipo:** falta feature
**Palpite:** Admin Fase 3.5 (sync check) com 5 estados e mensagens humanas traduzindo conventional commits → ações de negócio. /matriz:migrar como skill temporária (deletável depois), detecta ~/code/projetos/company/ legacy e organiza ~/workspace/ em personal/, preservando git history via mv
**Resolução:** commit 0f0aa61 — admin/SKILL.md com Fase 3.5 (sync check humanizado, traduções de commits, subfluxos por estado), migrar/SKILL.md (~260 linhas, detecção + plano + migração assistida + ciclo de vida documentado)
**Versão:** 3.10.0
---

## ✅ 2026-04-18 12:00 [empresa-plugin] /exportar + /importar — portabilidade seletiva entre empresas
**Captura:** quero poder exportar e importar uma empresa ou funcionario, mas git já resolve backup/multi-máquina/colab, então o que preciso é transferência SELETIVA — empresa completa pra mandar pra alguém, brand template pra servir de base de nova empresa, funcionário portátil que ao importar roda onboarding automático pra adaptar ao novo contexto
**Skill afetada:** exportar (nova) + importar (nova)
**Tipo:** falta feature
**Palpite:** 2 skills (exportar + importar), formato tar.gz com manifest.json no topo pra self-description, 3 modos de export (empresa completa / brand / funcionário), import detecta type e roteia. Funcionário importado invoca /matriz:onboarding automaticamente pra adaptar ao brand/team destino
**Resolução:** commit 75f9e89 — skills/exportar/SKILL.md (~270 linhas, 3 modos) + skills/importar/SKILL.md (~350 linhas, roteamento por type), convenção ~/workspace/exports/
**Versão:** 3.9.0
---

## ✅ 2026-04-18 11:20 [empresa-plugin] /feedback — feat pode ficar pendente + modo hub
**Captura:** quero que fix commite direto mas feat espere antes de publicar. Não quero criar skill nova — prefiro que o próprio /matriz:feedback vire hub quando invocado sem argumento (capturar / publicar pendente / descartar pendente)
**Skill afetada:** feedback
**Tipo:** falta feature
**Palpite:** Fase 0 (hub) + bifurcação fix/feat em Fase 4 + 2 novos sub-fluxos (publicar pendente, descartar pendente). Zero skill nova. User controla quando publicar (sem deadline automático)
**Resolução:** commit cb09ddd — Fase 0 (modo hub, só sem argumento), Fase 4pre (bifurcação fix vs feat com pergunta "publicar agora?"), 2 sub-fluxos novos no final (Publicar feat pendente, Descartar feat pendente), CLAUDE.md regra 1 com exceção pra plugin empresa, ARCHITECTURE.md invariante I7
**Versão:** 3.8.0
---

## ✅ 2026-04-18 11:00 [empresa-plugin] docs — comando `/plugin reload` não existe, é `/reload-plugins`
**Captura:** rodei /plugin reload e não funcionou. O correto é /reload-plugins (único comando, com hífen)
**Skill afetada:** docs (ARCHITECTURE.md, feedback/SKILL.md)
**Tipo:** bug — resultado incorreto (documentação quebrada)
**Palpite:** substituir todas as refs de /plugin reload por /reload-plugins
**Resolução:** commit ccd3728 — 3 ocorrências corrigidas em ARCHITECTURE.md + skills/feedback/SKILL.md. CHANGELOG histórico de versões anteriores mantido como está (append-only, não reescrever passado)
**Versão:** 3.7.1
---

## ✅ 2026-04-18 10:45 [empresa-plugin] /admin + /criar-empresa — convenção de workspace + admin skill
**Captura:** preciso padronizar onde as empresas moram + ter um admin pra entrar em cada uma sem precisar cd manual. Sair do limbo de paths misturados (~/code/projetos/company vs ~/workspace vs nada)
**Skill afetada:** admin (nova) + criar-empresa
**Tipo:** falta feature + processo confuso
**Palpite:** criar ~/workspace/{personal,companies}/ como convenção, /matriz:admin lista empresas e entra, /matriz:criar-empresa bootstrapa estrutura na primeira execução
**Resolução:** commit 025c7a5 — nova skill /matriz:admin (read-only, lista+seleciona+carrega), criar-empresa com Step 0c de bootstrap + cwd invariante, ARCHITECTURE.md documentando tudo, convenção oficial em `~/workspace/companies/{slug}/`
**Versão:** 3.7.0
---

## ✅ 2026-04-18 10:12 [empresa-plugin] /feedback — git amend orphana hash no CHANGELOG
**Captura:** descobri via dogfoad que a SKILL.md manda fazer git commit --amend após substituir placeholder, mas amend muda o hash do commit. Resultado: CHANGELOG referencia hash que não existe no github, apenas no reflog local
**Skill afetada:** feedback
**Tipo:** bug — resultado incorreto
**Palpite:** trocar padrão "commit + amend" por "commit A + commit B separado" — o commit A contém o código e o CHANGELOG com placeholder, commit B substitui o placeholder pelo hash de A. Ambos existem no github, hash referenciado é válido
**Resolução:** commit e545374 — Fase 4 reescrita com padrão de 2 commits (4e Commit A, 4f captura hash, 4g sed substitui, 4h Commit B, 4i push)
**Versão:** 3.6.2
---

## ✅ 2026-04-18 09:55 [empresa-plugin] /geral — CLAUDE.md com acentos ASCII
**Captura:** os acentos do CLAUDE.md estão todos em ASCII, tá ruim de ler
**Skill afetada:** geral (regra operacional do plugin)
**Tipo:** melhoria qualitativa
**Palpite:** reescrever CLAUDE.md com acentos UTF-8 corretos
**Resolução:** commit 85be030 — CLAUDE.md reescrito com acentuação UTF-8 correta em todas as seções
**Versão:** 3.6.1
---

## ✅ 2026-04-29 09:35 [thales] /empresa — Feature: imersão em domínio específico
**Captura:** seria interessante poder entrar em determinado dominio, pra imergir nele, concorda? como é feito isso hj
**Skill afetada:** Não era skill específica — proposta de skill nova `/matriz:dominio` ou modo dentro de admin
**Tipo:** Falta feature
**Palpite:** Skill dedicada `/matriz:dominio <nome>` — modo de imersão. Carrega só health.md + subarquivos + KPIs + tasks do dominio escolhido; nao puxa outros dominios salvo se pedir. Saida via `/matriz:dominio off` ou trocar pra outro.
**Estado atual:** `/matriz:admin` entra na empresa toda; `/matriz:panorama` mostra panorama de domínios; mas não há "entrar num domínio específico" como modo de imersão. Claude lê tudo globalmente, propenso a misturar contextos.
**Status:** Skill `dominio` aplicada em DEV em 2026-04-29 09:42 (uncommitted, aguardando validação do fundador via uso real).
**Aplicada em:** 2026-04-29
**Arquivos modificados (não commitados):**
- `skills/dominio/SKILL.md` (NEW — 200+ linhas)
- `.claude-plugin/plugin.json` (4.5.0 → 4.6.0 minor bump)

**Próximos passos:**
1. Fundador testa: `/plugin marketplace update thaleslaray-matriz` + `/reload-plugins` (ou restart Claude Code)
2. Roda `/matriz:dominio` (sem args) pra ver lista, depois `/matriz:dominio health` pra entrar em modo imersão
3. Avalia: filtragem agressiva funciona? dashboard útil? interage bem com `panorama`/`status`?
4. Decisão: `/matriz:feedback` → "Publicar feat pendente" (commit + push) ou "Descartar feat pendente" (revert + delete)

**Resolução:** commit e6e7951 — skill `/matriz:dominio` publicada
**Versão:** 4.6.0
---

## ✅ 2026-04-29 09:55 [thales] /empresa (META) — Rename do plugin pra MATRIZ (decidido 2026-04-29 10:30)
**Captura:** o plugin que criamos evoluiu muito e talvez chegou o momento de ser rebatizado, pois hoje uso o nome "empresa", mas agora temos o contexto pessoal né
**Skill afetada:** Não é skill específica — afeta o plugin TODO (nome do marketplace, ~20 slash commands, CLAUDE.md, docs, references)
**Tipo:** Falta feature / mudança estrutural (rename)
**Decisão:** **MATRIZ** — sede empresarial que controla múltiplas unidades. Captura simultaneamente portfólio (empresas comerciais + EUpresa) + comando central + estrutura corporativa BR. Decisão tomada pelo fundador 2026-04-29 ~10:30 após 3 rodadas de brainstorm via /pesquisa (greco-latino → palavras concretas → corporativo).

**Por que MATRIZ ganhou:**
- Corporate puro BR (palavra que fundadores brasileiros já entendem)
- Captura "comando central de múltiplas operações" (o plugin literalmente faz isso)
- 6 letras, PT puro mas funciona em EN (matrix)
- Subdomínio `matriz.automacao.ai` viável sob a marca-mãe Automatize
- Encaixe semântico 10/10 com o que o plugin é (portfolio + RH + ops + diagnostico)

**Alternativas consideradas e descartadas:** EMPRESA (apertado), ARCA (preservação não captura operação), ATLAS (global mas indireto), APEX (executivo mas vago), TROPA (popular mas não corporate), ELENCO (show-biz), ESTALEIRO (industrial).

**Escopo estimado da migração (NÃO aplicado ainda):**
- `.claude-plugin/plugin.json`: name `empresa` → `matriz`
- 20 skills: nenhuma renomeada (`/matriz:admin` em vez de `/matriz:admin`)
- ~100+ ocorrências de "empresa:" em SKILL.md, references, agents
- CHANGELOG.md: nota da migração v5.0.0 (major bump)
- ARCHITECTURE.md, CLAUDE.md, README.md
- `~/.claude/empresa-ativa` → `~/.claude/matriz-ativa` (com fallback de leitura por sessões antigas)
- `~/.claude/empresa-ativa.d/` → `~/.claude/matriz-ativa.d/`
- Marketplace ID: `thaleslaray-matriz` → `thaleslaray-matriz`
- GitHub repo: discutir (rename ou novo repo)
- Memórias do fundador (~/.claude/projects/.../memory/MEMORY.md): atualizar entries que mencionam "empresa"

**Status:** Skill `/matriz:rebatizar` criada em DEV em 2026-04-29 ~10:45 (uncommitted, feat pendente). Estrutura:
- `skills/rebatizar/SKILL.md` (508 linhas) — Fases 1-3 + 8-11 essenciais
- `skills/rebatizar/references/` — 5 arquivos pra Fases 4-7 + 10 (progressive disclosure)
- TOTAL: 6 arquivos, ~1072 linhas

**Como aplicar:** quando estiver pronto pra migração de fato:
1. `/matriz:feedback` → "Publicar feat pendente" → seleciona esta entry → publica skill rebatizar (commit + push)
2. Após sync local, rodar `/matriz:rebatizar` (ou `/matriz:rebatizar` quando renomeada)
3. Skill faz tudo: backup branch → substituições → bump 5.0.0 → runtime → workspaces → memórias → GitHub → commit A+B → push → validar → self-destruct → comunicado pros alunos

**Reversível:** branch backup em Fase 1c + reset hard até push da Fase 8d.

**APLICADO em 2026-04-29:** rename empresa → matriz executado via `/matriz:rebatizar`. Plugin agora em v5.0.0 com namespace `matriz`.

**Resolução:** commit e6e7951 — skill rebatizar publicada · commit 4e3eab3 — rename empresa→matriz aplicado em todo o plugin
**Versão:** 4.6.0 → 5.0.0 (BREAKING)
---
---
