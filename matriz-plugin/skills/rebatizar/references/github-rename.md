# Fase 7 — GitHub repo rename

Decisão de design importante. 3 caminhos com trade-offs reais.

## Por que importa

O repo público no GitHub é o que os alunos do Programa de Aceleração instalam via `/plugin marketplace add`. URL de instalação muda → todo mundo precisa reinstalar OU GitHub redireciona.

## 3 opções

### Opção A — Rename `thaleslaray/empresa` → `thaleslaray/matriz`

**Vantagens:**
- GitHub mantém redirects automaticamente por anos (URLs antigas continuam funcionando)
- Histórico, issues, PRs, stars: tudo preservado
- Marketplace local atualiza com `/plugin marketplace update` (depois do rename)

**Desvantagens:**
- URL de clone muda — clones existentes precisam `git remote set-url origin` ou re-clone
- Paths em scripts hardcoded (CI, automações externas) podem quebrar

**Como fazer:**

```bash
gh repo rename matriz --repo thaleslaray/empresa
# ou via UI: github.com/thaleslaray/empresa/settings → Rename
```

Após rename:

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz
git remote set-url origin git@github.com:thaleslaray/matriz.git
# verificar
git remote -v
```

Marketplace local atualiza com:

```bash
# No Claude Code:
/plugin marketplace remove thaleslaray-matriz
/plugin marketplace add thaleslaray/matriz
```

### Opção B — Criar repo novo `thaleslaray/matriz` e arquivar antigo

**Vantagens:**
- Histórico do antigo permanece "congelado" (útil pra arqueologia)
- Repo novo começa "limpo" sem baggage
- Pode rodar em paralelo durante transição

**Desvantagens:**
- Histórico de commits **não migra** (a menos que clone+push, mas perde issues/PRs)
- Stars zeram (alunos precisam re-favoritar)
- Mais trabalho pros usuários

**Como fazer:**

```bash
# Criar repo novo (privado inicial pra testar)
gh repo create thaleslaray/matriz --private --description "Plugin Claude Code pra orquestrar times de agentes IA"

# Push do estado atual (com histórico completo)
cd /Users/thaleslaray/code/projetos/plugins/matriz
git remote add matriz git@github.com:thaleslaray/matriz.git
git push matriz master --tags

# Tornar público quando pronto
gh repo edit thaleslaray/matriz --visibility public

# Arquivar antigo
gh repo archive thaleslaray/empresa
```

### Opção C — Pular GitHub agora

**Vantagens:**
- Foco em fazer migração local funcionar primeiro, GitHub depois
- Permite testar tudo localmente antes de comprometer com URL pública

**Desvantagens:**
- Marketplace local fica desincronizado com remote (até resolver)
- Alunos não recebem update via `/plugin marketplace update` enquanto não publicar

**Quando usar:** se você quer aplicar a v5.0.0 só no seu Claude Code primeiro (validar 1-2 dias) e só depois publicar pros alunos.

## Recomendação por contexto

| Contexto | Recomendação |
|---|---|
| Quer publicar HOJE pros alunos sem dor | **Opção A** (rename — GitHub redirects salvam) |
| Quer recomeçar narrativa do projeto | Opção B (repo novo, ficar com `matriz` clean) |
| Quer testar primeiro, decidir depois | **Opção C** (skip, decidir em outra sessão) |

## Fluxo no Claude Code

`AskUserQuestion`:

```
Como prosseguir com GitHub?
  1. Rename thaleslaray/empresa → thaleslaray/matriz (Recommended se publica hoje)
  2. Criar repo novo + arquivar antigo (recomeçar narrativa)
  3. Pular agora — decido depois (só sync local)
```

## Pré-requisitos

```bash
# gh CLI instalado e autenticado
gh auth status
# Se não autenticado:
gh auth login
```

Se `gh` não disponível: instruir manualmente via UI do GitHub e marcar fase como skip-manual.

## Edge cases

### gh CLI não disponível

Reportar e instruir manualmente:
- UI: github.com/thaleslaray/empresa/settings → Rename
- Após: `git remote set-url origin git@github.com:thaleslaray/matriz.git`

### Push falha após rename

Pode ser cache de auth. Tentar:

```bash
git remote -v  # confirmar URL nova
ssh -T git@github.com  # testar conectividade
```
