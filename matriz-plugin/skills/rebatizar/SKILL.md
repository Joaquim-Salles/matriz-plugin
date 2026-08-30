---
name: rebatizar
description: >
  Skill TEMPORÁRIA E AUTODESTRUTIVA pra renomear o plugin de "empresa" pra "matriz"
  na versão v5.0.0 (breaking change major bump). Executa a migração atômica:
  metadata, todas as 20 skills, references, hooks, scripts, docs, CHANGELOG, estado
  runtime do fundador (~/.claude/empresa-ativa → matriz-ativa com symlink de
  compatibilidade), workspaces existentes, memórias, GitHub repo rename. Use UMA
  VEZ. Após validação, a skill se autodestrói.

  TRIGGER when: "rebatizar plugin", "fazer o rename empresa pra matriz", "aplicar
  migração v5", "migrar pra matriz", "executar o rename do plugin", "publicar feat
  pendente do rename", "começar a migração do nome do plugin".

  DO NOT TRIGGER when: o rename já foi aplicado (a skill se autodestruiu); o
  fundador ainda está no brainstorm de naming (use /pesquisa); ou ele quer só ver
  o plano sem executar (read references/passos-detalhados.md).
user-invocable: true
disable-model-invocation: true
argument-hint: "[dry-run | execute | rollback]"
---

# /matriz:rebatizar

**ATENÇÃO: skill ONE-SHOT autodestrutiva.** Executa o rename `empresa → matriz` no plugin todo (v4.6.0 → v5.0.0). Após validação bem-sucedida, deleta a si mesma. **Não roda evals automatizados** — o "teste" é o fundador validar `/matriz:admin` funcionando depois do rename.

## Pré-requisitos

- Working tree limpo no repo `/Users/thaleslaray/code/projetos/plugins/matriz/`
- Decisão registrada em `docs/feedback.md` entry com status 🔜 (verificável via `grep "🔜.*[Mm]atriz" docs/feedback.md`)
- Fundador disponível pra responder 4-5 AskUserQuestions ao longo do fluxo (não dá pra automatizar 100%)

## Paths fixos

```
PLUGIN_REPO   = /Users/thaleslaray/code/projetos/plugins/matriz/
PLUGIN_DEV    = ${PLUGIN_REPO}/matriz-plugin/
RUNTIME       = ~/.claude/
WORKSPACES    = ~/workspace/companies/ + ~/workspace/personal/
MEMORY        = ~/.claude/projects/-Users-thaleslaray-code-projetos/memory/
```

---

## Fase 1 — Pré-flight check + confirmação

### 1a. Validar pré-requisitos

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz

# 1. Working tree limpo?
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "❌ Working tree sujo. Commite ou stashe antes de rebatizar."
  git status --short
  exit 1
fi

# 2. Em master?
BRANCH=$(git rev-parse --abbrev-ref HEAD)
if [ "$BRANCH" != "master" ]; then
  echo "⚠️ Você está em '$BRANCH'. Rebatizar deve ser em master. Trocar?"
  # AskUserQuestion: trocar pra master / continuar mesmo assim / cancelar
fi

# 3. Decisão registrada em feedback.md?
if ! grep -q "🔜.*[Mm]atriz\|🔜.*[Rr]ename" matriz-plugin/docs/feedback.md; then
  echo "❌ Não achei entry 🔜 sobre rename em feedback.md."
  echo "Rode /matriz:feedback primeiro pra registrar a decisão."
  exit 1
fi

# 4. Versão atual = 4.6.0 (esperada)?
CURR_VERSION=$(jq -r .version matriz-plugin/.claude-plugin/plugin.json)
if [ "$CURR_VERSION" != "4.6.0" ]; then
  echo "⚠️ Esperado plugin em v4.6.0. Encontrado: $CURR_VERSION"
  # AskUserQuestion: continuar mesmo assim / cancelar
fi
```

### 1b. Inventário do escopo

Antes de mostrar a confirmação, calcular contagens reais (não estimativas):

```bash
COUNTS_SKILLS=$(find matriz-plugin/skills -maxdepth 2 -name "SKILL.md" | wc -l | tr -d ' ')
COUNTS_REFS=$(find matriz-plugin/skills -name "*.md" -path "*/references/*" | wc -l | tr -d ' ')
COUNTS_HOOKS=$(find matriz-plugin/hooks -name "*.json" 2>/dev/null | wc -l | tr -d ' ')
COUNTS_SCRIPTS=$(find matriz-plugin -name "*.sh" -o -name "*.py" 2>/dev/null | wc -l | tr -d ' ')
GREP_EMPRESA_NS=$(grep -r "empresa:" matriz-plugin/ --include="*.md" --include="*.json" --include="*.sh" -l | wc -l | tr -d ' ')
GREP_MARKETPLACE=$(grep -r "thaleslaray-matriz" matriz-plugin/ -l 2>/dev/null | wc -l | tr -d ' ')
WORKSPACES_COUNT=$(ls -d ~/workspace/companies/*/ ~/workspace/personal/*/ 2>/dev/null | wc -l | tr -d ' ')

echo "
🔄 PLANO DE REBATIZAMENTO empresa → matriz (v4.6.0 → v5.0.0)

Plugin DEV:
  • Skills: $COUNTS_SKILLS arquivos SKILL.md
  • References: $COUNTS_REFS arquivos
  • Hooks: $COUNTS_HOOKS arquivos
  • Scripts: $COUNTS_SCRIPTS arquivos
  • Arquivos com namespace 'empresa:': $GREP_EMPRESA_NS
  • Arquivos com 'thaleslaray-matriz': $GREP_MARKETPLACE

Estado runtime do fundador:
  • ~/.claude/empresa-ativa  $([ -e ~/.claude/empresa-ativa ] && echo '✓ existe' || echo '— ausente')
  • ~/.claude/empresa-ativa.d/  $([ -d ~/.claude/empresa-ativa.d ] && echo '✓ existe' || echo '— ausente')

Workspaces existentes: $WORKSPACES_COUNT (companies + personal)
Memórias do fundador: ~/.claude/projects/.../memory/MEMORY.md

Etapas: 1.pre-flight 2.código 3.versão 4.runtime 5.workspaces 6.memórias 7.github 8.commit 9.sync 10.comunicação

⚠️ Mudança breaking. Após push, todos usuários do plugin precisarão rodar
   '/plugin marketplace update' + '/reload-plugins'.
"
```

### 1c. Backup automático

```bash
git checkout -b backup/pre-matriz-rename-$(date +%Y%m%d-%H%M%S)
git checkout master
echo "✓ Branch de backup criado. Pra reverter ANTES do push: git reset --hard <branch>"
```

### 1d. Confirmação final

`AskUserQuestion`:

```
Confirma rename empresa → matriz? Isso é IRREVERSÍVEL após push.
  1. Sim, executar agora — todas as 10 fases em sequência (Recommended)
  2. Dry-run primeiro — mostrar o que seria mudado, sem aplicar
  3. Só fases 2-3 (código + versão) — eu valido manualmente antes de runtime/workspaces
  4. Cancelar
```

- **Opção 2 (dry-run)**: rodar substituições com `--dry-run` (sed -n para preview), gerar relatório, NÃO aplicar nada. Volta pra confirmação no fim.
- **Opção 3 (parcial)**: pula Fases 4-9, faz só código + bump. Útil pra teste local antes de comprometer com runtime/git.
- **Opção 4**: limpar backup branch, encerrar.

---

## Fase 2 — Substituições no código

### 2a. Padrões de substituição

3 padrões SEGUROS (preservam o conceito "empresa" como vocabulário):

| Padrão antigo | Padrão novo | Onde aplicar | Justificativa |
|---|---|---|---|
| `name: empresa` (em plugin.json) | `name: matriz` | `.claude-plugin/plugin.json` | Identificador do plugin |
| `/matriz:` | `/matriz:` | TODOS arquivos `.md`, `.json`, `.sh`, `.py` em `matriz-plugin/` | Slash commands |
| `thaleslaray-matriz` | `thaleslaray-matriz` | TODOS arquivos | Marketplace ID |
| `cache/thaleslaray-matriz` | `cache/thaleslaray-matriz` | scripts internos | Path do cache |

3 padrões que **NÃO devem** ser substituídos (preservam significado):

| Padrão | Razão |
|---|---|
| `"uma empresa"`, `"uma EUpresa"`, `"a empresa"` | Conceito, não namespace |
| `"empresas comerciais"`, `"empresas de IA"` | Conceito de negócio |
| `criar-empresa` (nome de skill) | É o nome literal da skill — vira `/matriz:criar-empresa`, mas o slug `criar-empresa` permanece |

### 2b. Aplicar substituições

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz

# Plugin metadata
jq '.name = "matriz"' matriz-plugin/.claude-plugin/plugin.json > /tmp/pj.json && \
  mv /tmp/pj.json matriz-plugin/.claude-plugin/plugin.json

# Substituições em massa nos arquivos .md, .json, .sh, .py
find matriz-plugin -type f \( -name "*.md" -o -name "*.json" -o -name "*.sh" -o -name "*.py" \) | while read f; do
  # macOS sed precisa do '' depois do -i
  sed -i '' \
    -e 's|/matriz:|/matriz:|g' \
    -e 's|thaleslaray-matriz|thaleslaray-matriz|g' \
    -e 's|cache/thaleslaray-matriz|cache/thaleslaray-matriz|g' \
    "$f"
done
```

### 2c. Marketplace JSON do repo pai

Verificar se existe `.claude-plugin/marketplace.json` no repo pai e atualizar:

```bash
if [ -f .claude-plugin/marketplace.json ]; then
  jq '.id = "thaleslaray-matriz"' .claude-plugin/marketplace.json > /tmp/mp.json && \
    mv /tmp/mp.json .claude-plugin/marketplace.json
  # Se tem nome do plugin no JSON: atualizar também
  jq 'if .plugins then .plugins |= map(if .name == "empresa" then .name = "matriz" else . end) else . end' \
    .claude-plugin/marketplace.json > /tmp/mp2.json && mv /tmp/mp2.json .claude-plugin/marketplace.json
fi
```

### 2d. Diff resumido

```bash
echo "📊 Diff resumo:"
git diff --stat matriz-plugin/ | tail -1
echo ""
echo "Arquivos modificados:"
git diff --name-only matriz-plugin/ | head -30
```

`AskUserQuestion`: prosseguir / revisar diff completo / abortar.

---

## Fase 3 — Versionamento

### 3a. Bump major 4.6.0 → 5.0.0

```bash
jq '.version = "5.0.0"' matriz-plugin/.claude-plugin/plugin.json > /tmp/pj.json && \
  mv /tmp/pj.json matriz-plugin/.claude-plugin/plugin.json
```

### 3b. Adicionar entry no CHANGELOG.md

Inserir nova seção após o cabeçalho introdutório, antes de `[4.6.0]`:

```markdown
## [5.0.0] — 2026-04-29

### 🔄 BREAKING — Rename empresa → matriz

O plugin foi renomeado de `empresa` pra `matriz`. Razão: o nome `empresa` ficou apertado pro escopo atual (cobre EUpresas pessoais + empresas comerciais), e `matriz` captura simultaneamente portfólio, comando central e estrutura organizacional.

**Mudanças visíveis:**
- Slash commands: `/matriz:X` → `/matriz:X` (todas as 20 skills)
- Marketplace ID: `thaleslaray-matriz` → `thaleslaray-matriz`
- Plugin name (em `plugin.json`): `empresa` → `matriz`

**Migration guide pra usuários existentes:**
1. `/plugin marketplace update thaleslaray-matriz`
2. `/reload-plugins` (ou reiniciar Claude Code)
3. Comandos antigos `/matriz:X` deixam de funcionar — usar `/matriz:X`
4. **Compat 30 dias:** `~/.claude/empresa-ativa` mantido como symlink pra `matriz-ativa` até 2026-05-29; sessões antigas continuam abrindo a empresa correta

**O que NÃO mudou:**
- Estrutura interna das empresas (`~/workspace/companies/X/.claude/`) permanece
- Nome `criar-empresa` da skill permanece (vira `/matriz:criar-empresa`)
- Conceito de "empresa" no vocabulário do plugin (uma empresa de IA, EUpresa pessoal, etc.) — só o namespace mudou

Decisão registrada em `docs/feedback.md` entry de 2026-04-29 09:55. Análise completa em `~/pesquisas/pesquisa-rename-plugin-empresa-matriz-2026-04-29.md`.

Skill `rebatizar` (que executou esta migração) será autodestruída após validação em produção pelo fundador.

Commit: ([{HASH_PLACEHOLDER}])
```

### 3c. Atualizar entry de feedback.md

Trocar status `🔜` → `✅` na entry do rename:

```bash
sed -i '' 's|^## 🔜 2026-04-29 09:55 \[thales\] /empresa (META)|## ✅ 2026-04-29 09:55 [thales] /empresa (META)|' \
  matriz-plugin/docs/feedback.md
```

Adicionar campo `**Resolução:**` antes do `---` da entry:

```bash
# Inserir antes do --- final da entry específica
python3 -c "
import re
path = 'matriz-plugin/docs/feedback.md'
c = open(path).read()
c = c.replace(
    '**Status:** Aguardando sessão dedicada pra aplicar rename completo. Provavelmente major bump (v5.0.0) com guia de migração no CHANGELOG. Rename não foi aplicado em DEV — apenas decidido.',
    '**Status:** ✅ Aplicado em 2026-04-29 via /matriz:rebatizar. v5.0.0 publicada.\n**Resolução:** commit {HASH_PLACEHOLDER} — rename empresa → matriz aplicado em todo o plugin'
)
open(path, 'w').write(c)
"
```

---

## Fase 4-7 — Estado runtime, workspaces, memórias, GitHub

Estas fases têm fluxos detalhados em arquivos separados pra manter este SKILL.md enxuto:

- **Fase 4 — Estado runtime do fundador:** `references/runtime-state.md`
  - Move `~/.claude/empresa-ativa` → `matriz-ativa`
  - Cria symlink de compat 30 dias
  - Atualiza variáveis em scripts internos

- **Fase 5 — Workspaces existentes:** `references/workspace-update.md`
  - Lista todos workspaces (~/workspace/companies/* + personal/*)
  - Grep `/matriz:` e atualiza pra `/matriz:` em CLAUDE.md de cada um
  - HITL: confirmar antes de aplicar em massa

- **Fase 6 — Memórias do fundador:** `references/memorias-update.md`
  - Update entries em MEMORY.md e arquivos individuais
  - Substituições contextuais (preserva conceito, troca namespace)

- **Fase 7 — GitHub:** `references/github-rename.md`
  - 3 opções: rename via `gh`, criar repo novo, pular
  - Cuida de remote URL update local

**Ler cada reference quando entrar na fase correspondente.** Não carregar tudo de uma vez.

---

## Fase 8 — Commit e push (padrão A+B do plugin)

Seguir o padrão de commits atômicos descrito em `skills/feedback/SKILL.md` § 4e-4i:

### 8a. Commit A — código + CHANGELOG com placeholder

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz

# Adicionar todos os arquivos modificados
git add matriz-plugin/.claude-plugin/plugin.json
git add matriz-plugin/CHANGELOG.md
git add matriz-plugin/docs/feedback.md
git add matriz-plugin/skills/   # todas as skills modificadas
git add matriz-plugin/CLAUDE.md
git add matriz-plugin/ARCHITECTURE.md
git add matriz-plugin/README.md
git add matriz-plugin/CONNECTORS.md
git add matriz-plugin/hooks/    # se houve mudança
git add matriz-plugin/scripts/  # se houve mudança
git add .claude-plugin/marketplace.json   # se existe
git add README.md                          # do repo pai

# Commit A
git commit -m "$(cat <<'EOF'
feat!(rename): empresa → matriz (v5.0.0 BREAKING)

Plugin renomeado pra capturar melhor o escopo atual: portfólio empresarial
(comerciais + EUpresas) + comando central + estrutura corporativa.

Mudanças:
- name: empresa → matriz em plugin.json
- 20 skills: /matriz:X → /matriz:X
- marketplace ID: thaleslaray-matriz → thaleslaray-matriz
- Versão: 4.6.0 → 5.0.0 (major, breaking)
- Compat: ~/.claude/empresa-ativa mantido como symlink por 30 dias

Decisão registrada em docs/feedback.md entry 2026-04-29 09:55.
Análise: ~/pesquisas/pesquisa-rename-plugin-empresa-matriz-2026-04-29.md

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
EOF
)"
```

### 8b. Capturar hash + substituir placeholder

```bash
HASH_A=$(git rev-parse --short HEAD)

sed -i '' "s|{HASH_PLACEHOLDER}|$HASH_A|g" \
  matriz-plugin/CHANGELOG.md \
  matriz-plugin/docs/feedback.md
```

### 8c. Commit B — substituição

```bash
git add matriz-plugin/CHANGELOG.md matriz-plugin/docs/feedback.md
git commit -m "$(cat <<EOF
chore(changelog): substitute hash placeholder for $HASH_A

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
EOF
)"
```

### 8d. Push

```bash
git push origin master
```

---

## Fase 9 — Sync local + validação

```
✅ Migração committada (Commit A: $HASH_A | Commit B: chore changelog)

⚠️ Agora rode ESTES 2 COMANDOS no Claude Code:

  /plugin marketplace update thaleslaray-matriz
  /reload-plugins

(Ou reinicia o Claude Code — efeito equivalente.)

Quando tiver feito, me avise pra validarmos com /matriz:admin.
```

Após confirmação:

```
Teste agora:

  /matriz:admin

Deve listar suas empresas+EUpresas exatamente como /matriz:admin antes.

✅ Funcionou? Confirme pra a skill se autodestruir.
❌ Quebrou? Posso analisar o erro ou fazer rollback completo (git revert).
```

---

## Fase 10 — Comunicação aos alunos

Ver `references/comunicacao-alunos.md` pro template e fluxo de envio. Resumo:

1. Gerar mensagem em `~/Downloads/comunicado-matriz-2026-04-29.txt`
2. Sugerir copy curto pra WhatsApp do grupo do Programa de Aceleração
3. NÃO enviar automaticamente — fundador valida e envia manualmente

---

## Fase 11 — Auto-destruição

Após validação positiva do fundador (Fase 9 confirmada com sucesso):

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz

git rm -r matriz-plugin/skills/rebatizar/

git commit -m "$(cat <<'EOF'
chore(rebatizar): self-destruct após migração bem-sucedida

Skill /matriz:rebatizar cumpriu seu papel one-shot. Removida do plugin
pra não poluir versões futuras. Pode ser ressuscitada do git history
caso precise rodar de novo (improvável — migração já aplicada e validada).

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
EOF
)"

git push origin master
```

Reportar:

```
🎉 Rebatizamento completo. Plugin agora é 'matriz' v5.0.0.

  • Skill /matriz:rebatizar autodestruída (commit acima)
  • Symlink ~/.claude/empresa-ativa → matriz-ativa válido até 2026-05-29
  • Comunicado gerado em ~/Downloads/ pra você revisar e enviar pros alunos
  • Próximo passo: criar matriz.automacao.ai no Cloudflare (opcional)

Bem-vindo à Matriz.
```

---

## Tratamento de erros

### Working tree sujo

Se `git diff --quiet` falhar: encerrar com mensagem clara, listar arquivos pendentes, sugerir `git stash` ou commit antes.

### Decisão não registrada em feedback.md

Encerrar e instruir: `/matriz:feedback` pra registrar decisão de rename antes de rodar `/matriz:rebatizar`.

### Substituição quebrou algo

Backup branch criado em Fase 1c sempre disponível: `git reset --hard backup/pre-matriz-rename-YYYYMMDD-HHMMSS`. Antes do push, é totalmente reversível.

### Push falhou

Reportar erro, **não tentar push --force**. Investigar (conflito? branch errada?). Reverter local com `git reset` se necessário.

### Plugin marketplace update não pega versão nova

```bash
# Verificar hash do DEV vs marketplace local
git -C matriz-plugin log -1 --format=%H
git -C ~/.claude/plugins/marketplaces/thaleslaray-matriz/matriz-plugin log -1 --format=%H 2>/dev/null
```

Se diferentes: instruir rerun de `/plugin marketplace update`. Se iguais mas não atualizou tools: full restart do Claude Code.

### `/matriz:admin` não funciona pós-rename

Possíveis causas:
1. `/reload-plugins` não rodou — instruir
2. Marketplace ainda aponta pra ID antigo — limpar cache em `~/.claude/plugins/cache/thaleslaray-matriz/`
3. Cache versionado tem versões empresa+matriz simultâneas — deletar diretório antigo

---

## Regras de ouro

1. **Backup branch SEMPRE antes de modificar** — Fase 1c é não-negociável
2. **HITL obrigatório em 4 pontos:** confirmação inicial (Fase 1d), pós-substituição (Fase 2d), antes de workspaces (Fase 5), antes de GitHub (Fase 7)
3. **Não tocar em conceitos:** "uma empresa de IA", "empresas comerciais", "criar-empresa" (slug) permanecem
4. **Compat symlink obrigatório** por 30 dias — não quebrar sessões em curso
5. **Auto-destruição só após validação positiva** do fundador (`/matriz:admin` funcionou)
6. **Reversível até push:** branches de backup + git reset funcionam até `git push origin master` da Fase 8d
7. **Idempotência:** se rodada de novo após sucesso, detectar (skill não existe mais, plugin já é matriz) e encerrar com mensagem clara
