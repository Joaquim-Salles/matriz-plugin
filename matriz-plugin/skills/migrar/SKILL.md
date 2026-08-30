---
name: migrar
description: >
  Skill TEMPORÁRIA pra migrar empresas e dados pessoais da estrutura antiga do
  plugin (pré v3.7.0) pra nova convenção ~/workspace/. Detecta automaticamente
  o que precisa migrar, mostra plano, pede confirmação, move (preservando git
  history de empresas). Use UMA VEZ após atualizar o plugin. Após todos os users
  migrarem, esta skill pode ser deletada.

  TRIGGER when: "migrar plugin matriz", "atualizei o plugin e minha empresa sumiu",
  "estrutura antiga", "plugin pediu pra eu rodar /matriz:migrar".

  DO NOT TRIGGER when: user é novo no plugin (sem estrutura antiga) — ele cria
  empresa via /matriz:criar-empresa direto. User já migrou antes — rodar de
  novo não faz nada útil.
user-invocable: true
disable-model-invocation: true
argument-hint: ""
---

# /matriz:migrar

Migração assistida da estrutura antiga pra nova convenção do plugin matriz.

## Quando usar

- Você usava o plugin antes da v3.7.0 (quando empresas ficavam em `/code/projetos/company/`)
- `/matriz:admin` te avisou "detectei estrutura antiga, rode /matriz:migrar"
- Você tem arquivos soltos em `~/workspace/` (brand, feedback, perfil, etc.) que deveriam estar em `~/workspace/personal/`

## Quando NÃO usar

- Você é novo no plugin (primeira vez usando) — vai direto em `/matriz:criar-empresa`
- Já rodou migração antes — não tem nada pra migrar
- Quer backup de empresa — isso é `/matriz:exportar`, não migração

## Ciclo de vida desta skill

**Esta skill é temporária.** Uma vez que todos os users migrem, o maintainer do
plugin pode deletar `skills/migrar/` sem ônus. Por isso ela não tem dependências
de outras skills e não cria estado permanente no plugin.

## Paths que a migração trata

### Estrutura antiga (detectada e migrada)

```
~/code/projetos/company/               ← empresas viviam aqui
├── iautomate/
├── consultoria-xyz/
└── ...

~/workspace/                           ← pessoal misturado na raiz
├── brand/
├── feedback/
├── learnings/
├── perfil/                            ← nome pt-br
├── products/
├── propostas/                         ← nome pt-br
└── protocol.md
```

### Estrutura nova (destino)

```
~/workspace/
├── personal/                          ← área pessoal consolidada
│   ├── brand/
│   ├── feedback/
│   ├── learnings/
│   ├── profile/                       ← renomeado
│   ├── products/
│   ├── proposals/                     ← renomeado
│   └── protocol.md
└── companies/                         ← empresas consolidadas
    ├── iautomate/
    ├── consultoria-xyz/
    └── ...
```

---

## Fluxo

### Fase 1 — Detectar o que precisa migrar

```bash
# Detectar empresas em local antigo
LEGACY_COMPANIES_DIR=~/code/projetos/company
LEGACY_COMPANIES=()
if [ -d "$LEGACY_COMPANIES_DIR" ]; then
  for dir in "$LEGACY_COMPANIES_DIR"/*/; do
    [ -d "$dir" ] && LEGACY_COMPANIES+=("$(basename "$dir")")
  done
fi

# Detectar pessoal solto (existe mas não em personal/)
LEGACY_PERSONAL_ITEMS=()
for item in brand feedback learnings perfil products propostas protocol.md profile proposals; do
  if [ -e ~/workspace/$item ] && [ ! -e ~/workspace/personal/$item ]; then
    LEGACY_PERSONAL_ITEMS+=("$item")
  fi
done
```

### Fase 2 — Apresentar o plano

Se ambos vazios:

```
✅ Nada pra migrar. Sua estrutura já está no padrão novo.

Se achava que tinha dados antigos, verifique manualmente em:
  ~/code/projetos/company/
  ~/workspace/

Caso veja algo relevante que a skill não detectou, rode /matriz:feedback
pra reportar.
```

Encerrar.

Se houver algo a migrar:

```
🔍 Detectei estrutura antiga:

{se legacy_companies não vazio:}
  📋 Empresas em local antigo ({N}):
    • iautomate   → vai pra ~/workspace/companies/iautomate
    • consultoria-xyz → vai pra ~/workspace/companies/consultoria-xyz
    • ...

{se legacy_personal não vazio:}
  👤 Itens pessoais fora do lugar ({N}):
    • ~/workspace/brand       → ~/workspace/personal/brand
    • ~/workspace/perfil      → ~/workspace/personal/profile (renomeado)
    • ~/workspace/propostas   → ~/workspace/personal/proposals (renomeado)
    • ...

Importante:
  - Empresas preservam git history (uso `mv`, não cópia)
  - Nada é deletado — só movido pra pasta certa
  - Posso fazer por você agora?
```

### Fase 3 — Escolher escopo

`AskUserQuestion`:

```
O que migrar?
  1. Tudo (recomendado)
  2. Só as empresas (deixa pessoal como tá)
  3. Só o pessoal (deixa empresas como tão)
  4. Escolher empresa por empresa
  5. Cancelar — quero fazer manualmente
```

Se **5**: mostrar os comandos manuais que fariam o equivalente, pra user rodar sozinho. Encerrar.

### Fase 4 — Confirmação final

Antes de mover qualquer coisa, listar AÇÃO EXATA:

```
⚠️ Vou executar:

  mkdir -p ~/workspace/companies
  mkdir -p ~/workspace/personal
  
  mv ~/code/projetos/company/iautomate       ~/workspace/companies/iautomate
  mv ~/code/projetos/company/consultoria-xyz ~/workspace/companies/consultoria-xyz
  
  mv ~/workspace/brand    ~/workspace/personal/brand
  mv ~/workspace/perfil   ~/workspace/personal/profile  (renomeia também)
  mv ~/workspace/propostas ~/workspace/personal/proposals  (renomeia também)
  mv ~/workspace/protocol.md ~/workspace/personal/protocol.md

Se deu algo errado no meio, dá pra reverter manualmente (basta mover de volta).
Confirma?
  1. Sim, executa
  2. Cancelar
```

### Fase 5 — Executar migração

```bash
# Criar diretórios base
mkdir -p ~/workspace/companies
mkdir -p ~/workspace/personal

# Mover empresas (preserva .git/)
for empresa in ${empresas_a_migrar[@]}; do
  mv ~/code/projetos/company/$empresa ~/workspace/companies/$empresa
done

# Mover pessoal com renames
declare -A RENAMES=(
  ["perfil"]="profile"
  ["propostas"]="proposals"
)

for item in ${pessoal_a_migrar[@]}; do
  NEW_NAME="${RENAMES[$item]:-$item}"  # usa rename se houver, senão mantém nome
  mv ~/workspace/$item ~/workspace/personal/$NEW_NAME
done

# Limpar diretório antigo SE estiver vazio
if [ -d ~/code/projetos/company ] && [ -z "$(ls -A ~/code/projetos/company)" ]; then
  rmdir ~/code/projetos/company
fi
```

### Fase 6 — Verificar + reportar

```bash
# Verificar que tudo foi movido
for empresa in ${empresas_migradas[@]}; do
  if [ -d ~/workspace/companies/$empresa ]; then
    echo "  ✅ $empresa"
  else
    echo "  ❌ $empresa — FALHOU, verifique manualmente"
  fi
done
```

Reportar ao usuário:

```
✅ Migração concluída!

  Empresas migradas: {N}
    ✅ iautomate
    ✅ consultoria-xyz
    ...

  Pessoal organizado: {N}
    ✅ brand       → personal/brand
    ✅ perfil      → personal/profile  (renomeado)
    ✅ propostas   → personal/proposals (renomeado)
    ...

  Diretório antigo (~/code/projetos/company/) removido: {sim/não (não vazio)}

Próximos passos:
  • Abra uma empresa: /matriz:admin
  • A estrutura agora está no padrão do plugin (v3.7.0+)

Se algo parece faltando ou errado, rode /matriz:feedback pra reportar.
```

---

## Tratamento de erros

### Conflito — destino já existe

Se ao mover `~/code/projetos/company/iautomate`, já existir
`~/workspace/companies/iautomate`:

```
⚠️ Conflito: ~/workspace/companies/iautomate já existe.

O que fazer?
  1. Pular esta empresa (deixa a antiga em ~/code/projetos/company/iautomate)
  2. Renomear a antiga (ex: iautomate-legacy) e mover
  3. Sobrescrever (move a nova pra ~/workspace/companies/iautomate-backup-{data})
  4. Cancelar migração inteira
```

### Permissão negada

Se `mv` falhar por permissão:

```
⚠️ Sem permissão pra mover ~/code/projetos/company/{empresa}.

Verifique permissões com:
  ls -la ~/code/projetos/company/{empresa}
  ls -la ~/workspace/companies/

Se o problema persistir, rode /matriz:feedback.
```

### Git repo com trabalho não commitado

Se ao mover empresa, `.git/` tem uncommitted changes:

```
⚠️ ~/code/projetos/company/{empresa} tem mudanças não commitadas.

Migração vai mover os arquivos como estão (incluindo as mudanças).
Continuar?
  1. Sim, move como está
  2. Abortar, vou commitar primeiro e rodar /matriz:migrar de novo
```

---

## Regras de ouro

1. **Sempre `mv`, nunca `cp` + `rm`** — preserva git history e é atômico
2. **Nunca deletar fora do antigo companies dir** — `rmdir` só se ficou vazio
3. **Mostrar plano antes de executar** — user nunca é surpreendido
4. **Skip graciosamente se destino existe** — nunca sobrescrever sem perguntar
5. **Skill é removível** — não cria estado global, não tem hooks permanentes
6. **Zero dependency em outras skills** — funciona mesmo se user não instalou o resto

---

## Como o maintainer remove essa skill depois

Quando todo mundo migrou:

```bash
cd ~/code/projetos/plugins/matriz/matriz-plugin
rm -rf skills/migrar/

# Commit
git add -A
git commit -m "chore: remove /matriz:migrar — migração completa, skill obsoleta"

# Bump versão
# (decisão: patch ou minor — remoção de skill é breaking? só se alguém dependia dela)
```

Após commit + push + marketplace update, a skill some do plugin ativo.

## Output esperado

Apos migracao bem-sucedida:

```
✅ Migração concluída!

  Empresas migradas ({N}):
    ✅ iautomate   → ~/workspace/companies/iautomate/
    ✅ consultoria-xyz → ~/workspace/companies/consultoria-xyz/
    ...

  Pessoal organizado ({M} items):
    ✅ brand        → ~/workspace/personal/brand/
    ✅ perfil       → ~/workspace/personal/profile/   (renomeado)
    ✅ propostas    → ~/workspace/personal/proposals/ (renomeado)
    ✅ protocol.md  → ~/workspace/personal/protocol.md
    ...

  Diretório antigo removido: ~/code/projetos/company/ (estava vazio após migração)

Próximos passos:
  • Abrir uma empresa: /matriz:admin
  • Estrutura agora segue padrão v3.7.0+ do plugin

Se algo parece faltando ou errado, rode /matriz:feedback para reportar.
```

### Casos parciais

**Migração só de empresas (opção 2 escolhida):**
```
✅ 4 empresas migradas. Pessoal nao mexido (opcao 2).
```

**Migração só do pessoal (opção 3):**
```
✅ 6 itens do pessoal organizados em personal/. Empresas nao mexidas (opcao 3).
```

**Migração parcial por conflito:**
```
⚠️ Migração parcial:
  ✅ 3 empresas migradas
  ⏭️  1 empresa pulada: iautomate (destino ja existe em workspace/companies/)

Pra resolver o conflito, escolha:
  /matriz:migrar novamente → reapresenta o dialogo de conflito
  git status → ver se destino atual tem mudanças
```

### Invariantes pós-migração

Apos a skill terminar com sucesso:
- `~/workspace/companies/` existe e contem N empresas migradas
- `~/workspace/personal/` existe e contem itens pessoais renomeados
- `~/code/projetos/company/` nao existe mais (ou contem apenas itens nao migraveis)
- Git history de cada empresa preservado (usamos `mv`, nao `cp`)
- Nenhum dado perdido — user pode rodar git log dentro de cada empresa pra confirmar

### Nao termina com

- Restart do Claude Code (nao necessario)
- Commit de algum .claude/ (migracao nao mexe em repos individuais)
- Edit de employees.json, company.md, etc (empresas vao como estao)
