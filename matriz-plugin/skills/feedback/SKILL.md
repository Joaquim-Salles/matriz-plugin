---
name: feedback
description: >
  Captura feedback sobre o plugin durante uso real numa empresa e opcionalmente
  implementa o fix na hora — com brainstorm de alternativas, gate de validação
  via plugin-eval`skill-creator` (plugin externo), commit atômico com changelog e bump de versão.
  Use quando sentir fricção usando alguma skill do plugin, quando tiver ideia
  de melhoria, ou quando quiser registrar um bug do plugin pra corrigir depois.

  TRIGGER when: "feedback sobre o plugin", "essa skill tá ruim", "registra pra eu
  lembrar", "fix isso agora no plugin", "quero melhorar o plugin matriz".

  DO NOT TRIGGER when: feedback é sobre conteúdo da empresa (brand, agente, produto),
  quando é bug de código da empresa e não do plugin, ou quando é discussão teórica
  sem intenção de registrar ação.
user-invocable: true
disable-model-invocation: true
argument-hint: "[o que você sentiu usando o plugin]"
---

# /matriz:feedback

Captura feedback estruturado sobre o plugin `matriz` e, opcionalmente, implementa
o fix imediatamente com validação via evals. Mantém rastreabilidade total via
`docs/feedback.md` (inbox) + `CHANGELOG.md` (histórico) + commits atômicos.

## Quando usar

- Você está trabalhando numa empresa e sente fricção com alguma skill do plugin
- Tem uma ideia de melhoria que vai esquecer se não anotar agora
- Encontrou bug no comportamento de uma skill
- Quer propor mudança estrutural e testar imediatamente

## Paths fixos

Este plugin opera sobre a cópia DEV do plugin (não a marketplace):

```
PLUGIN_DEV      = /Users/thaleslaray/code/projetos/plugins/matriz/matriz-plugin
FEEDBACK_FILE   = ${PLUGIN_DEV}/docs/feedback.md
CHANGELOG_FILE  = ${PLUGIN_DEV}/CHANGELOG.md
PLUGIN_JSON     = ${PLUGIN_DEV}/.claude-plugin/plugin.json
PLUGIN_EVAL_DIR = /Users/thaleslaray/.claude/plugins/cache/claude-code-workflows/plugin-eval/0.1.0
```

Repo git: a raiz é `/Users/thaleslaray/code/projetos/plugins/matriz/` (pai de `matriz-plugin/`).

---

## Fluxo completo

### Fase 0 — MODO HUB (só quando invocado sem argumento)

Se `/matriz:feedback` for invocado **sem argumento**, entrar em modo hub — um menu
que permite tanto capturar feedback novo quanto gerenciar pendências.

```bash
# Detectar feats pendentes
PENDING_COUNT=$(grep -c "^## 🔜" ${FEEDBACK_FILE} 2>/dev/null || echo 0)
```

`AskUserQuestion` com opções dinâmicas:

```
O que quer fazer?
  1. Capturar novo feedback  (sempre aparece)
  2. Publicar feat pendente  (só se PENDING_COUNT ≥ 1)
  3. Descartar feat pendente (só se PENDING_COUNT ≥ 1)
```

Baseado na resposta:
- **1** → Pedir ao usuário: "Qual o feedback?" (texto livre) → segue pra Fase 1
- **2** → Pular pra seção [Publicar feat pendente](#publicar-feat-pendente)
- **3** → Pular pra seção [Descartar feat pendente](#descartar-feat-pendente)

**Se invocado COM argumento** (ex: `/matriz:feedback "método tá ruim"`), pular
a Fase 0 e ir direto pra Fase 1. O argumento é o texto da captura inicial.

---

### Fase 1 — CAPTURA (sempre)

Analisar o argumento passado (texto livre). Em seguida, 3 perguntas via
`AskUserQuestion`:

#### Pergunta 1 — Qual skill do plugin?

Auto-sugerir as últimas skills usadas no contexto da conversa se houver indício
claro. Senão, listar as principais skills do plugin.

```
Qual skill tava rolando quando você sentiu isso?
  1. /criar-empresa
  2. /contratar
  3. /treinar
  4. /atualizar
  5. /diagnostico
  6. /publicar
  7. /status
  8. /ops
  9. /onboarding
  10. /feedback (sim, este)
  11. Não era skill específica (regra geral, CLAUDE.md, etc.)
  12. Outra — eu escrevo
```

#### Pergunta 2 — Tipo de problema

```
O que exatamente estava ruim?
  1. Resultado incorreto ou impreciso
  2. Processo confuso, muitos passos
  3. Lento, demorou demais
  4. Falta feature/funcionalidade
  5. Bug — quebrou em algum ponto
  6. Só melhoria qualitativa (não é problema)
  7. Outro — eu descrevo
```

#### Pergunta 3 — Palpite de solução

```
Tem palpite de como deveria ser? (Pode ser "não sei", tudo bem.)
```

Aceita texto livre. Se o usuário escrever "não sei" ou equivalente, a Fase 3 vai
fazer brainstorm mais aberto; se deu palpite específico, usa como ponto de partida.

### Anotar em docs/feedback.md

Antes da Fase 2, escrever a entry em `${FEEDBACK_FILE}` com status `📥 inbox`.
Formato:

```markdown
## 📥 YYYY-MM-DD HH:MM [{nome-empresa-atual}] /{skill-afetada} — {título curto gerado a partir da captura inicial}
**Captura:** {texto original do argumento}
**Skill afetada:** {skill da Q1}
**Tipo:** {tipo da Q2}
**Palpite:** {Q3 ou "não sei"}
---
```

O `nome-empresa-atual` é o basename do path em `~/.claude/empresa-ativa` (escrito
por `/matriz:admin` na seleção da empresa ativa). Não usar `pwd` — Claude Code v2.1.x
reseta cwd entre Bash calls, então `pwd` da sessão tipicamente é a raiz, não o path
da empresa. Se `~/.claude/empresa-ativa` não existe, está vazio, ou aponta pra path
inválido (fora de `~/workspace/companies/` ou `~/workspace/personal/`), usar `geral`.

```bash
EMPRESA_ATIVA=$(cat ~/.claude/empresa-ativa 2>/dev/null)
if [ -n "$EMPRESA_ATIVA" ] && [ -d "$EMPRESA_ATIVA" ]; then
  case "$EMPRESA_ATIVA" in
    "$HOME/workspace/companies/"*|"$HOME/workspace/personal/"*)
      NOME_EMPRESA=$(basename "$EMPRESA_ATIVA") ;;
    *) NOME_EMPRESA="geral" ;;
  esac
else
  NOME_EMPRESA="geral"
fi
```

Mostra ao usuário: `📝 Anotado em feedback.md.`

---

### Fase 2 — DECISÃO

`AskUserQuestion`:

```
Quer fixar agora ou só anota?
  1. Fix agora — vamos resolver (com brainstorm + eval)
  2. Só anota — processo depois (fica 📥 inbox)
  3. Full `skill-creator` (plugin externo) — mudança grande, delega pro processo completo
  4. Descartar — na verdade não era um problema real
```

Baseado na resposta:

- **1 (Fix agora)** → Fase 3
- **2 (Só anota)** → Fim. Reportar: `✅ Fica no inbox. Rode /matriz:feedback-review quando quiser processar.`
- **3 (skill-creator)** → Invocar `Skill(skill="skill-creator")`. A entry em feedback.md fica com status 🔜 backlog + nota "delegado para skill-creator".
- **4 (Descartar)** → Editar feedback.md: status 📥 → 🗑️ descartado. Adicionar motivo.

---

### Fase 3 — FIX (se escolheu 1)

#### 3a. Auto-detectar escopo

Analisar a resposta da Q3 (palpite) + Q2 (tipo) pra classificar:

- **Trivial** — typo, rename de variável, ajuste de comentário, formatação
- **Pontual** — muda um passo, adiciona uma pergunta, ajusta uma regra específica
- **Grande** — reescrita de fluxo inteiro, nova feature substancial, refactor estrutural

Se **Grande**, confirmar via `AskUserQuestion`:

```
Isso parece mudança grande. Recomendo delegar pro `skill-creator` (plugin externo) (processo completo
com draft → test → eval → iterate). Quer delegar ou seguir aqui mesmo?
  1. Delegar pro `skill-creator` (plugin externo)
  2. Seguir aqui mesmo (sem o loop iterativo)
```

Se delegar, mesma coisa da Fase 2 opção 3. Senão, continuar.

#### 3b. Brainstorm de alternativas (pula se Trivial)

Gerar N abordagens alternativas de solução baseadas no palpite + contexto da skill:

- **Pontual** → 2 alternativas
- **Grande** → 3 alternativas

Para cada, mostrar:
- **Abordagem** — descrição em 1-2 linhas
- **Prós** — 1-2 pontos
- **Contras** — 1-2 pontos

Exemplo de formato:

```
💡 Brainstorm — 2 abordagens possíveis:

A) Substituir Perplexity por busca site-restricted
   Prós: sinal mais alto, resultados diretos
   Contras: limita fontes emergentes, tunnel vision

B) Busca em 2 fases (descoberta ampla + aprofundamento)
   Prós: captura emergentes + confirma com fontes fortes
   Contras: 2x chamadas, mais lento

Qual seguir?
```

`AskUserQuestion` com as opções + "3. Nenhuma dessas — voltar ao inbox".

Se **Trivial**, pula brainstorm e vai direto pro edit com o palpite como especificação.

#### 3c. Identificar arquivos a editar

Baseado na skill afetada (Q1), localizar:

- `${PLUGIN_DEV}/skills/{nome}/SKILL.md` — o arquivo principal
- Possíveis `${PLUGIN_DEV}/skills/{nome}/references/*.md` — se a skill tem references

Se a mudança for no CLAUDE.md do plugin ou em um agente, ajustar path apropriado.

#### 3d. Backup da versão atual

Antes de editar, preservar versão atual pra comparação posterior:

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz
# Usa git pra obter HEAD do arquivo (versão "antiga")
git show HEAD:matriz-plugin/skills/{nome}/SKILL.md > /tmp/skill-old-${timestamp}.md
```

#### 3e. Aplicar edição

Usar `Edit` ou `Write` conforme apropriado pra modificar o arquivo. Fazer mudança
coerente com a alternativa escolhida no brainstorm.

#### 3f. Mostrar diff

```bash
diff -u /tmp/skill-old-${timestamp}.md ${PLUGIN_DEV}/skills/{nome}/SKILL.md
```

Mostrar o diff formatado ao usuário. Pedir aprovação preliminar:

```
Aprovou o patch? (sim / revisar — eu ajusto)
```

Se revisar, fazer ajustes e mostrar diff de novo. Loop até aprovar.

---

### Fase 3.5 — SMART EVAL GATE

#### 3.5a. Detectar o que mudou

Analisar o diff:

- Mudou **apenas frontmatter `description:` / trigger phrases**? → rodar `skill-creator/run_eval`
- Mudou **apenas corpo da skill** (steps, regras, lógica)? → rodar `plugin-eval/compare`
- Mudou **ambos**? → rodar os dois em sequência
- Mudou **só formatação/typo/comentário**? → pular evals

#### 3.5b. Rodar plugin-eval:compare (se aplicável)

```bash
cd /Users/thaleslaray/.claude/plugins/cache/claude-code-workflows/plugin-eval/0.1.0
uv run plugin-eval compare \
  /tmp/skill-old-${timestamp}.md \
  ${PLUGIN_DEV}/skills/{nome}/SKILL.md
```

Parsear output. Mostrar tabela de scores por dimensão:

```
🔬 plugin-eval:compare (OLD vs NEW)

Dimensão          | OLD | NEW | Δ
------------------+-----+-----+-----
Clareza           |  7  |  7  |  0
Completude        |  6  |  9  | +3
Robustez          |  5  |  8  | +3
Token-eficiência  |  8  |  6  | -2
------------------+-----+-----+-----
Overall           | 6.5 | 7.5 | +1.0 ✅
```

#### 3.5c. Rodar skill-creator run_eval (se aplicável)

Se mudou a `description:`, testar triggering:

```bash
cd /Users/thaleslaray/.claude/plugins/cache/claude-plugins-official`skill-creator` (plugin externo)/unknown/skills`skill-creator` (plugin externo)
python3 scripts/run_eval.py \
  --skill-path ${PLUGIN_DEV}/skills/{nome} \
  --queries {5 queries representativas}
```

Mostrar taxa de trigger (% de queries onde Claude invocou a skill corretamente).

#### 3.5d. Decisão do gate

- **Todos os evals passaram ou melhoraram** → continuar pra Fase 4 (commit)
- **Algum eval piorou** → BLOQUEAR. Mostrar:

```
⚠️ GATE BLOQUEADO

A nova versão pontuou PIOR em:
  - {dimensão} ({old} → {new}, Δ {delta})
  - ...

O que fazer?
  1. Revisar — voltar pro brainstorm com outro approach
  2. Descartar mudança — restaurar versão antiga, status 🗑️
  3. Continuar mesmo assim — aceitar regressão (precisa justificar)
```

Se **3**, pedir via `AskUserQuestion` a justificativa (texto livre) — será anexada
no commit message e na entry do feedback.md.

---

### Fase 3.9 — DETECÇÃO OWNER vs COLLABORATOR

Antes de entrar na Fase 4 (versionar), detectar se o usuário é **owner** do
repositório do plugin ou apenas **collaborator**. Isso determina se o fluxo
commita direto (owner) ou abre uma issue no github (collaborator).

#### Helper: `detect_owner_mode()`

```bash
detect_owner_mode() {
  local REPO="thaleslaray/matriz"

  # Fast path: sem gh CLI → collaborator
  if ! command -v gh &>/dev/null; then
    echo "collaborator"
    return
  fi

  # Sem auth ativa → collaborator
  if ! gh auth status --active &>/dev/null; then
    echo "collaborator"
    return
  fi

  # Busca info do repo (1 API call)
  local repo_json=$(gh api "repos/$REPO" 2>/dev/null)
  if [ -z "$repo_json" ]; then
    echo "collaborator"
    return
  fi

  local owner=$(echo "$repo_json" | jq -r '.owner.login')
  local type=$(echo "$repo_json" | jq -r '.owner.type')
  local authed=$(gh api user --jq '.login' 2>/dev/null)

  if [ "$type" = "User" ] && [ "$owner" = "$authed" ]; then
    echo "owner"
  elif [ "$type" = "Organization" ]; then
    # Se repo tá numa org, owner = org admin
    local role=$(gh api "orgs/$owner/memberships/$authed" --jq '.role' 2>/dev/null)
    if [ "$role" = "admin" ]; then
      echo "owner"
    else
      echo "collaborator"
    fi
  else
    echo "collaborator"
  fi
}
```

#### Por que essa detecção é correta

**Personal repos (user repo):** o github **não permite** dar admin role pra
collaborators. Então só o dono da conta é owner real — comparação direta funciona.
Fonte: [github community 108527](https://github.com/orgs/community/discussions/108527).

**Org repos:** owner = quem tem `role == "admin"` em
`/orgs/{org}/memberships/{user}`. Isso é diferente de "repo admin" (que não
implica org owner).

**Fallback gracioso:** qualquer falha (sem gh CLI, sem auth, API error) →
assume `collaborator` (mais seguro — usuário não tenta operações destrutivas).

#### Executar antes da Fase 4

```bash
MODE=$(detect_owner_mode)
```

Armazenar em variável. Fase 4 usa esse valor pra bifurcar.

---

### Fase 4 — VERSIONAR (só se passou no gate)

#### 4pre-a. Bifurcação primária — owner vs collaborator

**Primeiro:** checar MODE da Fase 3.9.

- **Se MODE = collaborator** → pular pra seção "Fluxo Collaborator" (abre issue no github)
- **Se MODE = owner** → continuar pra 4pre-b (bifurcação fix vs feat)

#### 4pre-b. Bifurcação fix vs feat (só owner)

Antes de versionar, decidir o destino baseado no tipo:

- **Se tipo = fix / refactor / processo confuso / resultado impreciso / melhoria qualitativa**
  → continuar direto pra 4a (commit + push imediato)

- **Se tipo = feat (falta feature)**
  → `AskUserQuestion`:
  ```
  Esta é uma feature nova. Publicar agora ou deixar pendente?
    1. Publicar agora — commit + push imediato
    2. Deixar pendente — a mudança fica em DEV sem commit, pra você
       usar/refinar/descartar depois. Quando quiser publicar, rode
       /matriz:feedback (sem argumento) e escolha "Publicar feat pendente"
  ```
  
  **Se "Publicar agora"** → seguir fluxo normal (4a em diante)
  
  **Se "Deixar pendente"**:
  - Atualizar `${FEEDBACK_FILE}`: status 📥 → 🔜 pending-validation
    + adicionar campo `**Aplicada em:** YYYY-MM-DD` (hoje)
    + NÃO adicionar campo `**Resolução:**` ainda (só quando publicar)
  - **NÃO commitar nada** — nem feedback.md, nem plugin.json, nem arquivos editados
  - Mostrar ao usuário:
    ```
    🔜 Feature aplicada em DEV mas NÃO commitada.
    
    O que fazer:
      - Teste/refine editando os arquivos em DEV
      - Quando quiser publicar: /matriz:feedback → "Publicar feat pendente"
      - Se desistir: /matriz:feedback → "Descartar feat pendente"
    
    Arquivos alterados (não commitados):
      {lista de files modificados — git diff --name-only}
    ```
  - Encerrar skill (não seguir pra Fase 5)

Tudo num commit atômico. A ordem:

#### 4a. Determinar bump de versão

Baseado no tipo da mudança:

- `Tipo Q2 = Bug (5)` → **fix** → patch bump (3.5.0 → 3.5.1)
- `Tipo Q2 = Falta feature (4)` → **feat** → minor bump (3.5.0 → 3.6.0)
- `Tipo Q2 = Processo confuso / Resultado impreciso (1, 2)` → **refactor** → patch bump
- `Tipo Q2 = Melhoria qualitativa (6)` → **refactor** → patch bump
- Outros → perguntar ao usuário

#### 4b. Atualizar `${PLUGIN_JSON}`

Ler `.claude-plugin/plugin.json`, incrementar `version` conforme bump determinado,
escrever de volta.

```python
import json
pj = json.load(open(plugin_json_path))
parts = pj['version'].split('.')
# Para patch: parts[2] += 1
# Para minor: parts[1] += 1; parts[2] = 0
# Para major: parts[0] += 1; parts[1] = 0; parts[2] = 0
pj['version'] = '.'.join(parts)
json.dump(pj, open(plugin_json_path, 'w'), indent=2)
```

#### 4c. Adicionar entry no `${CHANGELOG_FILE}`

Inserir nova seção no topo (após a introdução, antes de `[3.5.0]`):

```markdown
## [{NEW_VERSION}] — YYYY-MM-DD

### {Fixed | Added | Changed | ...}
- {skill}: {descrição curta da mudança} ([{commit-hash-placeholder}])
  - Feedback relacionado: entry de {data} em `docs/feedback.md`
```

O `commit-hash-placeholder` será substituído pelo hash real após o commit (ver 4f).

#### 4d. Atualizar `${FEEDBACK_FILE}`

Trocar status da entry capturada na Fase 1:

```markdown
## 📥 → ## ✅
```

Adicionar ao final da entry (antes do `---`):

```markdown
**Resolução:** commit {hash-placeholder} — {resumo 1-linha da mudança}
**Versão:** {NEW_VERSION}
```

#### 4e. Commit A — código + CHANGELOG com placeholder

Do repo git root (`/Users/thaleslaray/code/projetos/plugins/matriz/`):

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz
git add \
  matriz-plugin/skills/{nome}/SKILL.md \
  matriz-plugin/CHANGELOG.md \
  matriz-plugin/docs/feedback.md \
  matriz-plugin/.claude-plugin/plugin.json

git commit -m "$(cat <<'EOF'
{type}({skill}): {descrição curta}

{descrição detalhada se necessário}

Versão: {OLD} → {NEW}
Feedback: {data} entry em docs/feedback.md
{Se gate foi overridden: "Gate override justificativa: ..."}

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
EOF
)"
```

#### 4f. Capturar hash curto do Commit A

```bash
HASH_A=$(git rev-parse --short HEAD)
echo "Commit A hash: $HASH_A"
```

IMPORTANTE: usar este hash nos próximos passos. Esse é o hash **permanente** do
Commit A — ele vai existir no github e em qualquer clone do repo. **NUNCA usar
`git commit --amend` aqui** — amend muda o hash e deixa o referenciado órfão.

#### 4g. Substituir placeholders pelo hash real

```bash
sed -i.bak "s/{HASH_PLACEHOLDER}/$HASH_A/g" \
  matriz-plugin/CHANGELOG.md \
  matriz-plugin/docs/feedback.md
rm matriz-plugin/CHANGELOG.md.bak matriz-plugin/docs/feedback.md.bak
```

#### 4h. Commit B — chore de substituição

Segundo commit, separado, focado apenas na substituição do placeholder. Isso
garante que o hash referenciado no CHANGELOG seja um commit que realmente existe
no repo (o Commit A).

```bash
git add matriz-plugin/CHANGELOG.md matriz-plugin/docs/feedback.md

git commit -m "$(cat <<'EOF'
chore(changelog): substitute hash placeholder for $HASH_A

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
EOF
)"
```

#### 4i. Push

```bash
git push origin master
```

Dois commits vão pro github: o Commit A (mudança real) e o Commit B (housekeeping).
O CHANGELOG no HEAD referencia o hash de A que **existe** e é clicável.

Se push falhar (ex: conflito), parar e reportar ao usuário.

---

### Fase 5 — SYNC & TEST

Após push bem-sucedido, reportar ao usuário as ações manuais necessárias:

```
✅ Versionado. Commit: {hash-curto}
   Versão: {OLD} → {NEW}

⚠️ Agora rode ESTES 2 COMANDOS (manualmente, eu não consigo invocar):

  /plugin marketplace update thaleslaray-matriz
  /reload-plugins

(Ou reinicia a sessão do Claude Code — mesmo efeito pro reload.)

Me avisa quando terminar pra gente testar.
```

Aguardar confirmação do usuário.

Após confirmação, propor teste prático:

```
Testa a mudança? Sugestão de comando:

  /{skill-afetada} {argumento-de-teste-relevante}

Ou roda do jeito que você usaria normalmente. Me avisa se deu certo ou se precisa
ajustar.
```

Aguardar feedback do teste.

- **Funcionou** → Fim. Reportar: `🎉 Ciclo completo. Commit {hash} está live.`
- **Não funcionou / precisa ajustar** → Voltar pra Fase 3.3 (edit/iterar). Novo brainstorm,
  novo edit, novo eval, novo commit (isso sim será um commit separado). O feedback.md
  ganha nota de "iteração 2".

Se o usuário pedir explicitamente **reverter**:

```bash
git revert HEAD --no-edit
git push origin master
```

Atualizar feedback.md: status ✅ → 🗑️ descartado com nota "revertido após teste".

---

## Fluxo Collaborator (não-owner)

Acessado quando `detect_owner_mode()` retorna "collaborator". Usuário captura
feedback normalmente mas não tem permissão de push. Skill abre github issue.

**Ver detalhes completos em:** `references/fluxo-collaborator.md`

Fluxo resumido (C1-C5):
1. Formata feedback como body de issue
2. Abre issue via `gh issue create`
3. Fallback se gh falhar (salva local + instruções)
4. Reporta URL da issue ao user
5. Atualiza feedback.md local da empresa

## Publicar feat pendente

Acessada via Fase 0 (modo hub, opção 2). Lista feats pendentes (status 🔜 em
feedback.md), usuário escolhe uma, aplica fluxo padrão de versionamento.

**Ver detalhes completos em:** `references/publicar-pendente.md`

Fluxo resumido (P1-P5):
1. Identifica feats pendentes via grep em feedback.md
2. Usuário escolhe qual publicar
3. Localiza arquivos modificados da feat
4. Aplica fluxo padrão de versionamento (Fase 4 normal)
5. Sync & test (mesmo da Fase 5)

## Descartar feat pendente

Acessada via Fase 0 (modo hub, opção 3). Reverte arquivos modificados de uma
feat pendente via `git checkout`, atualiza status pra 🗑️ descartado.

**Ver detalhes completos em:** `references/descartar-pendente.md`

Fluxo resumido (D1-D6):
1. Identifica feats pendentes
2. Usuário escolhe qual descartar
3. Confirma destrutividade (revertir = perder trabalho)
4. Reverte arquivos (`git checkout` seletivo)
5. Atualiza feedback.md status 🔜 → 🗑️
6. Commit do descarte (só feedback.md)

## Tratamento de erros

### Plugin marketplace não sincronizado

Se o usuário reportar que `/plugin marketplace update` falhou ou a mudança não
apareceu, verificar:

```bash
git -C ${PLUGIN_DEV} log -1 --format='%H'
git -C ~/.claude/plugins/marketplaces/thaleslaray-matriz/matriz-plugin log -1 --format='%H'
```

Os dois hashes devem ser iguais. Se não:
- Confirmar push bem-sucedido no DEV
- Sugerir rerun do `/plugin marketplace update`

### Conflito no git push

Se `git push` falhar por conflito (alguém commitou em paralelo):
- `git pull --rebase origin master`
- Resolver conflitos se houver
- `git push origin master` novamente

### Eval tooling indisponível

Se `uv` ou `plugin-eval` não responder:
- Reportar ao usuário: "Eval indisponível, pulando gate."
- NÃO bloquear o fluxo por conta disso
- Marcar no commit message: `[eval-skipped: tooling unavailable]`

### Empresa não detectada

Se `~/.claude/empresa-ativa` não existe, está vazio, ou aponta pra path inválido
(fora de `~/workspace/companies/` ou `~/workspace/personal/`), usar `[geral]` como
nome e reportar na entry do feedback.md. Não usar `pwd` pra essa detecção — o cwd
da sessão tipicamente não reflete a empresa ativa (Claude Code v2.1.x reseta cwd
entre Bash calls). Ver bloco bash em "Anotar em docs/feedback.md" pra a lógica
completa de resolução.

---

## Regras de ouro

1. **Nunca edita a marketplace copy** — sempre opera em `${PLUGIN_DEV}`
2. **Nunca força bypass do gate** — se eval piorou, requer override explícito
3. **Dois commits, nunca amend** — Commit A (mudança + changelog com placeholder) e Commit B (substituição do placeholder). `git commit --amend` orphana o hash referenciado — nunca usar.
4. **Conventional commits** — mensagem sempre começa com `fix(…)`, `feat(…)`, `refactor(…)`, `docs(…)` ou `chore(…)`
5. **Placeholders viram hash real** — CHANGELOG e feedback.md ficam com hash curto do Commit A (que está no github e é clicável)
6. **Usuário faz o sync manual** — skill nunca tenta invocar `/plugin marketplace update` (impossível)
7. **Teste é parte do fluxo** — não marcar como 🎉 até usuário confirmar que testou e funcionou
8. **Fix publica imediato, feat pode esperar** — fix tem commit+push direto. Feat sempre pergunta "publicar agora ou pendente?". Pending fica uncommitted em DEV até o usuário decidir publicar ou descartar
9. **Hub no modo sem argumento** — `/matriz:feedback` sem texto entra em menu de gerenciamento (capturar / publicar pendente / descartar pendente)
10. **Owner vs collaborator detectado via github** — `.owner.login == authed user` pra user repo, `/orgs/{org}/memberships/{user}` role=admin pra org repo. Detecção ANTES da Fase 4. Collaborator abre issue via `gh issue create`, nunca tenta commit direto
11. **Fluxo collaborator preserva local** — feedback sempre salvo em `.claude/feedback-outbox/` da empresa ANTES de tentar enviar, como backup se falhar

---

## Estado final esperado após uso bem-sucedido

```
matriz-plugin/
├── CHANGELOG.md                              # nova seção [X.Y.Z]
├── docs/
│   └── feedback.md                           # entry com status ✅ + commit hash
├── .claude-plugin/
│   └── plugin.json                           # version bumpada
└── skills/{afetada}/
    └── SKILL.md                              # conteúdo atualizado

git log -2 (últimos 2 commits):
  Commit B:  chore(changelog): substitute hash placeholder for <HASH_A>
  Commit A:  {type}({skill}): descrição
             Co-Authored-By: Claude Opus 4.7 ...

Commit A changes: 4 files (skill + changelog + feedback + plugin.json)
Commit B changes: 2 files (changelog + feedback — só substituição de placeholder)
```
