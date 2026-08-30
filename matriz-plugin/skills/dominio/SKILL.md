---
name: dominio
description: >
  Modo de imersão num domínio específico de uma EUpresa (saúde, finanças, família,
  agenda, household, friends, assets). Carrega só os arquivos daquele domínio e
  mantém Claude focado nele — sem misturar contextos de outros domínios. É a
  contraparte de `/matriz:panorama` (visão de cima): aqui você entra DENTRO de UM
  domínio.

  TRIGGER when: o fundador disser "entrar em [dominio]", "vamos focar em saúde",
  "imergir no [dominio]", "trabalhar só no health/finance/family/etc.", "modo de
  imersão", "entra na minha saúde", "foca em finanças", ou quando a conversa começa
  a precisar de profundidade num domínio só (revisão de KPIs de saúde, planejamento
  financeiro mensal, organização de tasks de household, etc.).

  DO NOT TRIGGER when: o fundador quer ver todos os domínios ao mesmo tempo (use
  `/matriz:panorama`), quer entrar numa empresa diferente (use `/matriz:admin`),
  ou está fazendo trabalho cross-domínio que precisa de contexto amplo.
user-invocable: true
disable-model-invocation: true
argument-hint: "[nome-do-dominio | off | vazio pra listar]"
---

# /matriz:dominio

Modo de imersão num domínio. Foco filtrado, sem ruído de outros domínios.

## Quando usar

- Reunião mental focada em UM tema (revisão de saúde, planejamento financeiro do mês, organização da casa)
- Trabalho que vai gerar muitas perguntas/edits no mesmo domínio em sequência
- Quando você sente que Claude está "puxando demais" de outros domínios e atrapalhando o foco

## Paths fixos

```
EMPRESA_ATIVA      = ~/.claude/empresa-ativa     (path absoluto da EUpresa/empresa)
DOMINIO_ATIVO      = ~/.claude/dominio-ativo     (formato: <empresa-path>::<nome-dominio>)
```

`DOMINIO_ATIVO` armazena o domínio focado atual. Skills que leem (`status`, `diagnostico`, `panorama`) podem checar esse arquivo e adaptar comportamento (ex: filtrar dashboard só pelo domínio focado).

## Fluxo

### Fase 1 — Verificar empresa ativa

```bash
EMPRESA_PATH=$(cat ~/.claude/empresa-ativa 2>/dev/null)
if [ -z "$EMPRESA_PATH" ] || [ ! -d "$EMPRESA_PATH/.claude/domains" ]; then
  echo "❌ Nenhuma empresa ativa OU empresa ativa não tem domínios mapeados."
  echo "Rode /matriz:admin pra escolher uma empresa, ou /matriz:criar-eupresa pra criar uma."
  exit 1
fi
```

Se empresa ativa não existe ou não tem `.claude/domains/`, encerra com mensagem clara.

### Fase 2 — Determinar modo baseado no argumento

| Argumento | Ação |
|---|---|
| `off` ou `sair` | Apaga `~/.claude/dominio-ativo`, confirma "Saí do modo de imersão." |
| (vazio) | Lista domínios disponíveis na empresa ativa, oferece menu via `AskUserQuestion` |
| `<nome>` válido | Entra em modo imersão no domínio escolhido |
| `<nome>` inválido | Sugere alternativas via fuzzy match dos domínios reais |

### Fase 3 — Listar domínios (modo sem argumento)

```bash
ls "$EMPRESA_PATH/.claude/domains/"*.md 2>/dev/null | xargs -n1 basename | sed 's/\.md$//'
```

Pra cada domínio achado, ler o frontmatter YAML e extrair (se existir):
- `kpis[*].label` — pra mostrar 1 KPI principal por linha
- `alerts[*]` filtrado por `level: critical` — se houver, marcar com 🚨

Apresentar via `AskUserQuestion` com até 4 opções (1ª = "Ver todos" se >4 domínios). Cada opção mostra: `nome — 1ª linha do contexto + alerta crítico se houver`.

User escolhe → invoca Fase 4 com o domínio escolhido.

### Fase 4 — Entrar em modo imersão

```bash
DOMINIO_NAME=$1   # nome do domínio
DOMINIO_FILE="$EMPRESA_PATH/.claude/domains/${DOMINIO_NAME}.md"
DOMINIO_DIR="$EMPRESA_PATH/.claude/domains/${DOMINIO_NAME}"

# Validação
if [ ! -f "$DOMINIO_FILE" ]; then
  echo "❌ Domínio '$DOMINIO_NAME' não existe nesta empresa."
  echo "Domínios disponíveis:"
  ls "$EMPRESA_PATH/.claude/domains/"*.md | xargs -n1 basename | sed 's/\.md$/  /' | tr -d '\n'
  exit 1
fi

# Persiste estado
echo "${EMPRESA_PATH}::${DOMINIO_NAME}" > ~/.claude/dominio-ativo
```

Depois, Claude lê e mostra:

#### a) Frontmatter parsing (com fallback)

Tentar extrair via `python3 -c "import yaml; ..."`:
- `display_name` — nome amigável
- `kpis[*]` — top 5 com label, value, unit, trend (↑↓→)
- `alerts[*]` — separados por nível (critical, warn, info)
- `last_events[*]` — top 3 mais recentes
- `related_notes[*]` — paths relacionados pra carregar sob demanda

Se YAML mal formado ou frontmatter ausente: mostrar só o body do `.md` com aviso "(este domínio ainda não tem dashboard estruturado — mostrando contexto bruto)".

#### b) Subarquivos relevantes

```bash
[ -d "$DOMINIO_DIR" ] && find "$DOMINIO_DIR" -maxdepth 2 -name "*.md" | head -10
```

Listar até 10 subarquivos como referência pro Claude saber onde aprofundar quando o user perguntar.

#### c) Tasks abertas filtradas pelo domínio

```bash
yq eval ".tasks[] | select(.domain == \"$DOMINIO_NAME\" and .status == \"open\") | {id, title, priority, due}" \
  "$EMPRESA_PATH/.claude/tasks.yaml" 2>/dev/null
```

Se `yq` não disponível, usar Python + PyYAML inline. Se `tasks.yaml` não existe, pular essa seção.

Mostrar até 8 tasks abertas, ordenadas por prioridade (alta > media > baixa) + due date.

### Fase 5 — Mostrar dashboard

Formato:

```
🌊 Modo imersão ativado: <DISPLAY_NAME>
Empresa: <basename empresa> (<path>)

📊 KPIs ({count}):
  - <label>: <value> <unit> <trend> ({nota se houver})
  - ...

🚨 Alertas ({critical}c, {warn}w, {info}i):
  ⚠️ CRÍTICO: <message> ({when})
  ⚠️ WARN: <message>
  ℹ️ INFO: <message>

📋 Tasks abertas ({count}):
  - [<priority>] <title> (due: <due>)
  - ...

📁 Subarquivos disponíveis:
  - <path relativo> ({tipo: "exam" | "report" | "transcricao" | etc.})
  - ...

A partir daqui, foco em <DISPLAY_NAME>. Pergunte o que quiser sobre este domínio.
Pra sair: /matriz:dominio off | Pra trocar: /matriz:dominio <outro>
```

### Fase 6 — Comportamento pós-imersão (Claude)

Uma vez `~/.claude/dominio-ativo` está setado, Claude deve internamente seguir 3 regras:

1. **Filtragem agressiva:** quando o user perguntar algo, ler PRIMEIRO os arquivos do domínio focado (`<dominio>.md` + subpastas relevantes). Só puxar de outros domínios se o user pedir explicitamente OU se houver cross-ref claro nos arquivos do domínio focado.
2. **Mencionar o estado:** em respostas, quando relevante, mencionar "Em modo imersão `<dominio>`" pra reforçar o contexto.
3. **Sugestões filtradas:** ofertas de próximos passos, agendamentos, tasks — todos no escopo do domínio focado, salvo pedido explícito do user pra ampliar.

## Tratamento de erros

### Argumento `<nome>` inválido — fuzzy match

```bash
DOMINIOS_DISPONIVEIS=$(ls "$EMPRESA_PATH/.claude/domains/"*.md 2>/dev/null | xargs -n1 basename | sed 's/\.md$//')
SUGGESTION=$(echo "$DOMINIOS_DISPONIVEIS" | grep -i "^$DOMINIO_NAME" | head -1)
[ -z "$SUGGESTION" ] && SUGGESTION=$(echo "$DOMINIOS_DISPONIVEIS" | grep -i "$DOMINIO_NAME" | head -1)

if [ -n "$SUGGESTION" ]; then
  echo "❌ Domínio '$DOMINIO_NAME' não existe. Quis dizer '$SUGGESTION'?"
else
  echo "❌ Domínio '$DOMINIO_NAME' não existe. Disponíveis: $DOMINIOS_DISPONIVEIS"
fi
```

### Empresa ativa = empresa COMERCIAL (não EUpresa)

EUpresas têm `domains/`. Empresas comerciais têm `team/`, `accounts/`, `ops/` — não usa o conceito de domínio pessoal. Se for o caso:

```
ℹ️ A empresa ativa é comercial ({slug}). O modo de imersão por domínio é pra EUpresas (vida pessoal).

Pra trocar pra uma EUpresa: /matriz:admin
```

### Sair quando não está em modo imersão

`/matriz:dominio off` quando `~/.claude/dominio-ativo` não existe → mensagem amigável "Você já está fora do modo de imersão." e encerra sem erro.

## Integração com outras skills

- `/matriz:status` — quando dominio-ativo está setado, pode mostrar status SÓ desse domínio (KPIs/alerts/tasks filtrados)
- `/matriz:diagnostico` — pode rodar diagnóstico focado no domínio em vez da EUpresa toda
- `/matriz:panorama` — é a contraparte: visão GERAL de todos domínios. Se user já está em imersão e roda panorama, sugerir "saiu da imersão pra ver o panorama; quer voltar pra `<dominio>` depois?"
- `/matriz:admin` — quando muda de empresa ativa, deve apagar `~/.claude/dominio-ativo` (estado de imersão é por-empresa)

## Regras de ouro

1. **Empresa ativa é pré-requisito.** Sem `~/.claude/empresa-ativa` válido, encerrar com mensagem clara apontando pra `/matriz:admin`.
2. **Estado em arquivo, não em sessão.** `~/.claude/dominio-ativo` persiste entre invocações de skills (igual `empresa-ativa`).
3. **Filtragem é a feature principal.** O valor da skill não é mostrar o dashboard — é fazer Claude focar SÓ nesse domínio nos próximos turnos.
4. **Não duplicar `panorama`.** Panorama é amplo, dominio é focado. Se user quer ver tudo, redirecionar.
5. **Multi-sessão como follow-up.** v1 usa arquivo único `~/.claude/dominio-ativo`. v2 pode usar `dominio-ativo.d/<session-uuid>` análogo ao `empresa-ativa.d/` que admin usa em v4.5+. Documentar como roadmap quando alguém pedir.

## Estado final esperado após uso bem-sucedido

```
No filesystem:
  ~/.claude/dominio-ativo  →  <empresa-path>::<dominio-name>

No Claude Code session:
  - Dashboard mostrado uma vez na invocação
  - Próximas perguntas do user filtradas implicitamente pelo domínio
  - Skills downstream (status, diagnostico) detectam dominio-ativo e adaptam

Fora do Claude Code:
  - Nada criado/editado nos arquivos da empresa
```
