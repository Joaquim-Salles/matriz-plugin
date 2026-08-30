---
name: publicar
description: >
  Publica uma skill do projeto atual no catalogo do plugin, tornando-a reutilizavel
  para futuras empresas. Despersonaliza, valida qualidade e copia pro plugin.

  TRIGGER when: "publicar essa skill no plugin", "tornar reutilizável em outras
  empresas", "promover skill pro catálogo", "compartilhar especialista entre
  empresas".

  DO NOT TRIGGER when: user quer exportar empresa inteira (use /matriz:exportar),
  compartilhar conhecimento de funcionário (use /matriz:exportar --funcionario),
  ou apenas criar skill local (edit direto).
user-invocable: true
disable-model-invocation: true
argument-hint: "[id da skill]"
---

# /publicar

Voce esta promovendo uma skill criada neste projeto para o catalogo do plugin. Isso torna a skill disponivel para todas as futuras empresas.

## Pre-requisitos

Verificar que:
1. `.claude/employees.json` existe (para encontrar a skill)
2. A skill mencionada existe em `.claude/skills/{id}/SKILL.md`
3. O plugin esta carregado (verificar que `${CLAUDE_PLUGIN_ROOT}` resolve)

Se algum faltar, informar o usuario.

## Fluxo

### Step 1: Identificar a skill

Se o argumento foi passado (ex: `/publicar social-media`):
- Verificar se `.claude/skills/{id}/SKILL.md` existe
- Se nao existir: listar skills disponiveis e perguntar qual

Se nao foi passado argumento:
- Ler `.claude/employees.json` e listar todas as skills do time
- Perguntar via AskUserQuestion: "Qual skill voce quer publicar no catalogo?"

### Step 2: Verificar qualidade

Ler o SKILL.md da skill e verificar:

| Criterio | Minimo | Como checar |
|----------|--------|-------------|
| Tamanho | 100+ linhas | Contar linhas |
| Frontmatter | name, description, disable-model-invocation | Verificar YAML |
| Trigger phrases | TRIGGER when / DO NOT TRIGGER when | Verificar description |
| Secoes | Dominio tecnico, Como trabalha, Regras | Verificar headers |
| Nomes proprios | Nenhum no corpo da skill | Buscar por nomes do employees.json |

Mostrar resultado:

```
Auditoria de qualidade — skill "{id}":
  [OK] 187 linhas (minimo: 100)
  [OK] Frontmatter completo
  [!!] Falta trigger phrases na description
  [!!] Nome "Renata" encontrado na linha 42 — precisa despersonalizar
  [OK] Secoes obrigatorias presentes
```

Se houver problemas:
- Perguntar via AskUserQuestion: "Encontrei {N} problemas. Quer que eu corrija automaticamente antes de publicar?"
- Se sim: corrigir (adicionar trigger phrases, remover nomes proprios, adicionar disable-model-invocation)
- Se nao: avisar que a skill sera publicada como esta

### Step 3: Despersonalizar

Criar uma COPIA da skill (nunca alterar o original do cliente):

1. Remover secao "Quem voce e" (nome, personalidade) — isso fica no agent
2. Remover referencias a nomes proprios de colegas (ex: "Reportar ao Carlos" → "Reportar ao fundador")
3. Remover referencias especificas da empresa do cliente
4. Garantir que a description tem TRIGGER when / DO NOT TRIGGER when
5. Adicionar `disable-model-invocation: true` no frontmatter se nao tiver

### Step 4: Copiar pro plugin

Usar `${CLAUDE_PLUGIN_ROOT}` para resolver o caminho do plugin:

1. Verificar se ja existe `${CLAUDE_PLUGIN_ROOT}/skills/{id}/`
   - Se sim: perguntar via AskUserQuestion: "Skill '{id}' ja existe no catalogo. Quer sobrescrever?"
2. Criar diretorio: `${CLAUDE_PLUGIN_ROOT}/skills/{id}/`
3. Copiar SKILL.md despersonalizado
4. Se a skill tiver arquivos em `references/`: copiar tambem

### Step 5: Verificar se tem references pra extrair

Se o SKILL.md tem mais de 200 linhas, sugerir via AskUserQuestion:
"A skill tem {N} linhas. Quer que eu extraia o conteudo detalhado para references/ (progressive disclosure)? Isso deixa o SKILL.md mais leve (~150 linhas) e move detalhes para arquivos de referencia."

Se sim:
- Identificar secoes grandes (>30 linhas de conteudo tecnico)
- Mover para `references/{topico}.md`
- No SKILL.md, substituir por: "Para detalhes, leia `references/{topico}.md`."

### Step 6: Confirmar

```
Skill "{id}" publicada no catalogo!

Arquivos criados:
  - {CLAUDE_PLUGIN_ROOT}/skills/{id}/SKILL.md
  - {CLAUDE_PLUGIN_ROOT}/skills/{id}/references/{arquivo}.md (se extraido)

Mudancas feitas:
  - Despersonalizado (nomes removidos)
  - Trigger phrases adicionadas
  - disable-model-invocation: true

Agora quando qualquer empresa usar /contratar {especialidade},
o RH vai encontrar essa skill no catalogo e pode usar direto.
```
