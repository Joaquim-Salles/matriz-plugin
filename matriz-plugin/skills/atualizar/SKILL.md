---
name: atualizar
description: >
  Re-valida conhecimento de um funcionario contra fontes oficiais e corrige o que
  mudou. Reciclagem profissional — verifica deprecations, novas versoes de API,
  e praticas atualizadas.

  TRIGGER when: "atualizar renata", "reciclar funcionario", "verificar se o
  conhecimento tá atual", "plataforma X lançou versão nova, minha agent precisa
  saber", "review do funcionario venceu".

  DO NOT TRIGGER when: user quer treinar com material NOVO (use /matriz:treinar),
  contratar funcionário novo (use /matriz:contratar), ou validar qualidade
  estrutural (use /matriz:avaliar).
user-invocable: true
disable-model-invocation: true
argument-hint: "[id-funcionario]"
---

# /atualizar

Re-valida o conhecimento de um funcionario contra fontes oficiais da plataforma.
Equivalente a "reciclagem profissional" — verifica se o que ele sabe ainda e valido.

**Diferente de `/treinar`:** atualizar RE-VALIDA o existente. Treinar ADICIONA novo.
Atualizar e corretivo/defensivo, treinar e aditivo.

## v5.2.0+ — Re-validação com peer humano sênior

**Quando o funcionário tem `peer_humano_no_dominio: {humano-id}` no employees.json**,
`/matriz:atualizar` DEVE incluir uma etapa de re-validação com esse humano —
fontes externas (changelogs Meta, Google Ads etc) capturam mudanças de plataforma,
mas o **operador real** captura mudanças de prática que não estão em doc oficial.

**Como funciona:**

1. Detectar `peer_humano_no_dominio` no employees.json
2. Se presente, antes de fechar a atualização, perguntar ao peer humano (via
   `SendMessage` se for agente, ou via `AskUserQuestion` ao fundador relayar):

```
{Nome} ({cargo} humano), estou re-validando o conhecimento da {agente_id}.

Mudou alguma coisa nos últimos {N} dias na sua operação que ela precisa saber?

Especificamente:
1. Você adotou alguma TÁTICA NOVA que ainda não tá no SKILL.md dela?
2. Algum framework que ela ainda usa virou obsoleto na sua operação?
3. Algum erro recorrente que tá vendo nas análises dela?

Responda direto.
```

3. Aplicar respostas:
   - Tática nova → entry em `learnings.md` da agente
   - Framework obsoleto → marcar `deprecated_by: {humano}, {data}` em `brand/`
     ou em `references/` da skill
   - Erro recorrente → entry em "Anti-padrões" do SKILL.md ou em hook

4. Quando agente nasceu como `status: trainee` (v5.2.0+), `/matriz:atualizar`
   também serve pra **decidir promoção pra `hired`** — peer humano avalia se
   já há base pra autonomia.

**Por que (aprendizado dogfood):** atualizar contra fontes oficiais (Stage 4 da
pesquisa) pega ~70% das mudanças relevantes. O 30% restante vem de prática
operacional do peer humano — calibração de "isso funcionava semana passada,
agora não tá funcionando" só ele tem.

## Quando usar

- Nova versao da API/plataforma foi lancada (ex: Meta API v26.0)
- `next_review` do funcionario passou ou esta proximo
- Fundador reporta warning no onboarding ("atualizacao pendente")
- Fundador quer garantir que o conhecimento esta atual
- Apos mudanca significativa no mercado

## Fluxo

1. **Identificar funcionario**:
   - Se argumento nao veio, mostrar lista de funcionarios ativos com `next_review`
   - Highlight nos que estao vencidos ou proximos de vencer

2. **Ler estado atual**:
   - `.claude/skills/{id}/SKILL.md` — frontmatter (last_updated, sources_version, next_review)
   - `.claude/skills/{id}/references/` — todos os arquivos
   - `.claude/research/{id-do-cargo}/` — pesquisa original (se existir)

3. **Identificar fontes oficiais**:
   - Extrair do `constraints-plataforma.md` as URLs de fontes que foram consultadas
   - Extrair do `estrategico-frameworks.md` as fontes de validacao
   - Se nao houver fontes documentadas, usar perplexity_search para localizar docs oficiais

4. **Raspar fontes atualizadas** (Perplexity → Firecrawl):
   - perplexity_search: "{plataforma} API changelog latest version {ano}"
   - firecrawl_scrape: changelogs, release notes, specs oficiais
   - Comparar versao atual (`sources_version`) vs versao mais recente encontrada

5. **Comparar e classificar mudancas**:

   Para CADA item no SKILL.md e references/:

   | Resultado | Acao |
   |-----------|------|
   | **Sem mudanca** | Manter como esta |
   | **Atualizado** | Corrigir com informacao nova |
   | **Deprecated** | Marcar como obsoleto, documentar substituto |
   | **Removido** | Remover do SKILL.md, documentar por que |
   | **Novo** | Adicionar (feature/pratica nova da plataforma) |

6. **Gerar relatorio de atualizacao**:

   SALVAR em `.claude/research/{id-do-cargo}/atualizacao-{data}.md`:
   ```
   # Atualizacao — {nome} ({cargo})
   > Data: {data}
   > Versao anterior: {sources_version anterior}
   > Versao nova: {versao encontrada}
   > Fontes raspadas: {URLs}

   ## Mudancas Encontradas

   ### Sem mudanca (X items)
   - {item} — continua valido

   ### Atualizados (X items)
   - {item} — {o que mudou}

   ### Deprecated (X items)
   - {item} — {por que} → {substituto}

   ### Removidos (X items)
   - {item} — {por que foi removido}

   ### Novos (X items)
   - {item} — {descricao da nova feature/pratica}
   ```

7. **Apresentar ao fundador** via AskUserQuestion:
   ```
   ATUALIZACAO — {nome} ({cargo})

   Versao: {anterior} → {nova}
   Fontes: {X paginas raspadas}

   SEM MUDANCA: {X items}
   ATUALIZADOS: {X items}
   - {resumo das mudancas mais criticas}

   DEPRECATED: {X items}
   - {o que foi deprecated e por que}

   NOVOS: {X items}
   - {novas features/praticas descobertas}

   Aplicar atualizacoes? (Sim / Ajustar / Cancelar)
   ```

8. **Se aprovado, aplicar**:
   - Atualizar references/ com correcoes
   - Atualizar SKILL.md se mudancas afetam o fluxo de trabalho
   - Atualizar frontmatter:
     - `last_updated` → data de hoje
     - `sources_version` → versao nova
     - `next_review` → proximo review sugerido
     - `review_reason` → motivo do proximo review
   - Manter historico: o relatorio fica salvo em `.claude/research/{id}/`

9. **Confirmar**:
   ```
   {Nome} atualizado com sucesso!

   Versao: {anterior} → {nova}
   Itens atualizados: {X}
   Itens deprecated: {X}
   Novas praticas adicionadas: {X}
   Proximo review: {next_review} ({review_reason})
   ```

## Modo batch (opcional)

Se chamado sem argumento e houver multiplos funcionarios com review vencido:

```
/atualizar
```

→ Lista todos com `next_review` vencido:
```
FUNCIONARIOS COM ATUALIZACAO PENDENTE:

1. renata-ads — vencido desde 01/Set (Meta API v26.0)
2. diego-copy — vencido desde 15/Ago (Google Ads mudancas)

Atualizar todos, ou escolher um?
```

Pode rodar para cada um sequencialmente.

## Ferramentas

Ver `CONNECTORS.md` para mapeamento completo.

- **~~quick-research** — localizar URLs de docs oficiais atualizados
- **~~scrape** — raspar conteudo real das fontes (OBRIGATORIO para constraints)
- **~~fetch** — fallback se ~~scrape nao estiver disponivel

**Regra de fonte primaria:** NUNCA confiar apenas em ~~quick-research para numeros,
deprecations, rate limits. Confirmar via ~~scrape na fonte oficial.

## Regras

1. NUNCA atualizar sem mostrar as mudancas ao fundador primeiro
2. NUNCA remover conhecimento sem documentar por que
3. SEMPRE raspar fonte oficial via Firecrawl (nao confiar so no Perplexity)
4. SEMPRE manter historico do que mudou (relatorio em .claude/research/)
5. SEMPRE atualizar frontmatter (last_updated, sources_version, next_review)
6. Se >50% do conteudo esta deprecated, sugerir re-contratacao em vez de atualizacao
7. Frameworks validados como "NAO VERIFICAVEL" devem ser re-verificados a cada atualizacao
8. SEMPRE fazer commit automatico apos atualizacao (ver abaixo)

## Commit automatico

Apos aplicar as atualizacoes, fazer commit com:

```
fix(team): atualizar {id} para {nova sources_version}

Atualizado: {X} items
- {item} — {o que mudou}

Deprecated: {X} items
- {item} — {motivo}

Adicionado: {X} items
- {item} — {nova feature/pratica}

Removido: {X} items
- {item} — {motivo}

Versao: {anterior} → {nova}
Proximo review: {next_review}
```

Adicionar ao staging APENAS os arquivos modificados:
- `.claude/skills/{id}/SKILL.md`
- `.claude/skills/{id}/references/*.md` (os que mudaram)
- `.claude/research/{id-do-cargo}/atualizacao-{data}.md` (relatorio)

NAO usar `git add .` — listar arquivos explicitamente.
