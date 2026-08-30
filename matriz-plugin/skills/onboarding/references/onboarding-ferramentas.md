# Onboarding — Steps 2-5: Ferramentas (so tool-heavy)

## Step 2: Carregar checklist

Ler `.claude/research/{id-do-cargo}/onboarding-checklist.json`:
- Lista estruturada de ferramentas com tipo, URL, tier, install, status "pending"

Fallback se checklist nao existir:
1. Ler `.claude/research/{id-do-cargo}/scan-operacional.md`
2. Extrair ferramentas recomendadas (Tier 1, 2, 3)
3. Se nenhum existir: ler SKILL.md e extrair ferramentas
4. Perguntar ao fundador se quer pesquisar adicionais

## Step 3: Apresentar plano

Via AskUserQuestion — unica pergunta permitida neste step:

```
ONBOARDING — {nome} ({cargo})

TIER 1 (essencial):
1. {ferramenta} — {tipo} — {o que faz}

TIER 2 (complementar):
2. {ferramenta} — {tipo} — {o que faz}

TIER 3 (futuro):
3. {ferramenta} — {tipo} — {o que faz}

Iniciar com quais? (Todos / Tier 1 e 2 / Escolher / Cancelar)
```

## Step 4: Instalar e testar — UMA POR UMA

Para CADA ferramenta aprovada:

### 4a. Instalar

| Tipo | Acao |
|------|------|
| **MCP (npm)** | Adicionar ao `.mcp.json`. Testar com `npx`/`uvx` |
| **MCP (pip)** | Adicionar ao `.mcp.json`. Testar com `python -m` |
| **Skill (OpenClaw/GitHub)** | Ler conteudo, extrair conhecimento, integrar no SKILL.md/references. NAO instalar como skill separada. |
| **API direta** | Verificar SDK/wrapper. Documentar endpoints. |
| **Plataforma externa** | Informar fundador que precisa setup manual |

### 4b. Testar (read-only)

| Tipo | Teste |
|------|-------|
| MCP de ads | Listar contas de anuncio |
| MCP de analytics | Puxar metricas ultimos 7d |
| Skill de diagnostico | Rodar 1 framework em dados reais |

Falhou? Tentar fix simples (auth, config). 2 tentativas max, depois marcar [FALHOU].

### 4c. Analisar sobreposicao

| Resultado | Acao |
|-----------|------|
| Complementa | Manter ambas. Documentar |
| Sobrepoe parcial | Perguntar fundador |
| Sobrepoe total | Recomendar remover a mais fraca |
| Conflita | PARAR. Perguntar fundador |

### 4d. Apresentar ao fundador (UMA POR VEZ)

```
FERRAMENTA {N}/{total} — {nome}
Tipo: {MCP/Skill/API} | Status: {OK/FALHOU/EXTERNA}
Teste: {resultado}
Sobreposicao: {analise}
Recomendacao: {manter/remover/substituir}
Aprovar? (Sim / Remover / Ajustar)
```

## Step 5: Relatorio final

```
FERRAMENTAS — {nome}

[OK] {ferramenta} — {tipo} — {funcao}
[--] {removida} — {motivo}
[??] {pendente} — {o que fundador precisa fazer}

Resultado: {N} ativas | {N} removidas | {N} pendentes
```
