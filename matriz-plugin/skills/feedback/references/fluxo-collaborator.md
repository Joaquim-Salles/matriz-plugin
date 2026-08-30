## Fluxo Collaborator (não-owner)

Acessado quando `detect_owner_mode()` retorna "collaborator". Usuário capturou
feedback normalmente (Fase 1) mas não tem permissão pra alterar o plugin
diretamente. Envia o feedback como github issue pro owner processar.

### C0. Pre-check do `gh` CLI (OBRIGATÓRIO antes de C2)

Ambientes restritivos (sandbox do Claude Cowork, containers, máquinas sem setup
github) podem não ter `gh` instalado ou autenticado. Detectar ANTES de tentar
criar a issue — isso evita mensagens de erro confusas e já leva direto pro
fallback manual.

```bash
# Check 1: gh está instalado?
if ! command -v gh >/dev/null 2>&1; then
  GH_STATUS="missing"
# Check 2: gh está autenticado?
elif ! gh auth status >/dev/null 2>&1; then
  GH_STATUS="unauthenticated"
else
  GH_STATUS="ok"
fi
```

Roteamento baseado em `$GH_STATUS`:

| Status | O que fazer |
|--------|-------------|
| `ok` | Prosseguir normal: C1 → C2 → C4 |
| `missing` | Pular C2 → ir direto pra C3 com mensagem "gh não instalado" |
| `unauthenticated` | Pular C2 → ir direto pra C3 com mensagem "gh sem login" + instrução `gh auth login` |

Mensagem ao user quando `missing`:
```
⚠️ `gh` CLI não está instalado neste ambiente. Seu feedback vai ser salvo
localmente e você pode enviar manualmente. (Instalação opcional pra próxima
vez: https://cli.github.com/)
```

Mensagem ao user quando `unauthenticated`:
```
⚠️ `gh` CLI está instalado mas sem autenticação. Pra enviar issues automaticamente,
rode `gh auth login` no terminal. Por enquanto, seu feedback fica salvo local
pra envio manual.
```

### C1. Formatar o feedback capturado

Usar os dados da Fase 1 (skill, tipo, palpite, captura original) pra montar o
body da issue:

```markdown
# [feedback] {título curto}

**Capturado em:** YYYY-MM-DD HH:MM
**Empresa de origem:** {nome-empresa-atual}
**Reporter:** {git config user.name ou gh user login}

## Descrição original

{texto livre que o user passou como argumento}

## Análise estruturada

- **Skill afetada:** {resposta Q1}
- **Tipo:** {resposta Q2}
- **Palpite de solução:** {resposta Q3}

---

_Reportado via `/matriz:feedback` em modo collaborator._
```

### C2. Abrir issue via gh CLI

**Só executar se C0 retornou `GH_STATUS=ok`.** Caso contrário, pular pro C3.

```bash
ISSUE_OUTPUT=$(gh issue create \
  --repo thaleslaray/empresa \
  --title "[feedback] $TITULO_CURTO" \
  --body-file /tmp/feedback-body.md \
  --label "user-feedback" 2>&1)
GH_EXIT=$?

# Validar: exit code 0 E output é uma URL github
if [ "$GH_EXIT" -ne 0 ] || ! echo "$ISSUE_OUTPUT" | grep -qE "^https://github.com/"; then
  # Falhou — cair em C3 com a mensagem de erro real
  GH_ERROR="$ISSUE_OUTPUT"
  # prosseguir pra C3
else
  ISSUE_URL="$ISSUE_OUTPUT"
  # prosseguir pra C4
fi
```

Labels úteis:
- `user-feedback` — categoriza todas as issues reportadas
- `fix` ou `feat` — baseado no tipo da Q2
- `{skill-afetada}` — se label existir no repo

Se label não existir, `gh` falha. Cai em fallback sem labels:
```bash
gh issue create --repo thaleslaray/empresa --title "..." --body-file "..."
```

### C3. Fallback se gh CLI falha ou não está disponível

Entra aqui em 3 cenários:
- C0 detectou `gh` ausente (`GH_STATUS=missing`)
- C0 detectou `gh` sem autenticação (`GH_STATUS=unauthenticated`)
- C2 falhou (exit code != 0 ou output não é URL github)

Escolher a mensagem baseado em qual cenário disparou o fallback:

| Cenário | Mensagem de erro a exibir |
|---------|---------------------------|
| `missing` | `gh CLI não está instalado neste ambiente` |
| `unauthenticated` | `gh CLI sem autenticação — rode 'gh auth login' no terminal` |
| C2 falhou | `$GH_ERROR` (mensagem real do gh) |

Template do output:

```
⚠️ Não consegui abrir issue automaticamente. Motivo: {mensagem acima}

Seu feedback foi salvo em: {empresa-ativa}/.claude/feedback-outbox/{timestamp}.md
(onde {empresa-ativa} é o path resolvido via empresa_ativa_get — chave per-sessão
em ~/.claude/empresa-ativa.d/<uuid>; pode estar em ~/workspace/companies/ ou ~/workspace/personal/)

Pra enviar manualmente, você pode:
  1. Abrir https://github.com/thaleslaray/empresa/issues/new no browser
  2. Colar o conteúdo de {arquivo acima}
  3. Ou mandar o arquivo pro Thales via WhatsApp/email

Quer copiar o conteúdo pro clipboard?
  1. Sim (macOS pbcopy / Linux xclip)
  2. Só mostra o texto aqui
```

**Importante:** salvar o feedback em `feedback-outbox/` é o passo crítico — mesmo
sem `gh`, a informação não se perde.

### C4. Reportar ao usuário

```
✅ Feedback enviado!

   Issue: {ISSUE_URL}
   Thales vai revisar e, se for útil, implementar numa próxima versão
   do plugin.

   Seu feedback também fica salvo local em:
   {empresa-ativa}/.claude/feedback-outbox/{timestamp}.md
   (path resolvido via empresa_ativa_get — per-sessão em ~/.claude/empresa-ativa.d/<uuid>)
```

### C5. Atualizar local feedback.md da empresa

Mesmo sendo collaborator, manter registro local na empresa:

```markdown
## ✅ YYYY-MM-DD HH:MM [{empresa}] /{skill} — {título}
**Captura:** ...
**Skill afetada:** ...
**Tipo:** ...
**Palpite:** ...
**Resolução:** reportado como issue {ISSUE_URL} — aguardando processamento do owner
---
```

### Regras do fluxo collaborator

1. **NUNCA tentar commit no repo do plugin** — não tem permissão
2. **NUNCA editar arquivos em `${PLUGIN_DEV}`** — dev copy é do owner
3. **Preservar captura local** em `.claude/feedback-outbox/` como backup
4. **URL da issue sempre no retorno** — user pode acompanhar status depois
5. **Fluxo feat-pendente NÃO se aplica** a collaborator (só owner tem pending)

---

