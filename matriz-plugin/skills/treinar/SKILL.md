---
name: treinar
description: >
  Treina um funcionario existente com material externo (URL, PDF, livro, curso).
  Adiciona conhecimento ao SKILL.md com controle de conflitos e credito de fonte.

  TRIGGER when: "treinar renata com esse PDF", "ensinar framework X pro
  copywriter", "adicionar esse artigo ao conhecimento da sofia", "incorporar
  curso Y ao time", "renata precisa aprender sobre Z".

  DO NOT TRIGGER when: user quer revalidar conhecimento existente (use
  /matriz:atualizar), ou contratar funcionário novo (use /matriz:contratar).
user-invocable: true
disable-model-invocation: true
argument-hint: "[id-funcionario] com [url ou caminho do material]"
---

# /treinar

Adiciona conhecimento ao SKILL.md de um funcionario existente a partir de material externo.
Equivalente a "pagar um curso" pro funcionario — ele absorve o conteudo e fica mais especializado.

**Diferente de `/atualizar`:** treinar ADICIONA conhecimento novo. Atualizar RE-VALIDA
o que ja existe contra fontes oficiais. Treinar e aditivo, atualizar e corretivo.

## Quando usar

- Fundador tem um curso/livro/doc que quer que o funcionario aprenda
- Funcionario precisa de conhecimento especifico que nao veio na contratacao
- Novo framework/tecnica surgiu e precisa ser incorporado

## Fluxo

1. **Identificar funcionario e material**:
   - Se o argumento nao veio completo, perguntar via AskUserQuestion:
     - "Qual funcionario quer treinar?" (mostrar lista de ativos)
     - "Qual material? (URL, caminho de arquivo, ou cola o conteudo aqui)"

2. **Verificar funcionario**: ler `.claude/employees.json`, confirmar que existe e esta "hired"

3. **Extrair conteudo do material**:

   **URLs de sites/docs:**
   - ~~scrape — melhor pra SPAs e docs com JS
   - Fallback: ~~fetch

   **URLs de redes sociais (Instagram, LinkedIn, Twitter/X, TikTok):**
   - ~~browse (browser automation)
   - Fallback: ~~quick-research buscando o conteudo
   - Fallback final: pedir ao fundador pra colar o conteudo

   **PDFs:**
   - `Read` com parametro `pages` para PDFs grandes

   **Arquivos locais (.md, .txt, etc):**
   - `Read` direto

   **Texto colado:**
   - Usar direto

4. **Processar conteudo extraido**:
   - Identificar frameworks, estrategias, tecnicas, exemplos
   - Classificar cada item:
     - **Constraints** — regras da plataforma, limites, deprecations
     - **Operacional** — ferramentas, integrações, configs, endpoints
     - **Estrategico** — best practices, frameworks, SOPs, metricas
   - Filtrar: so o que e relevante pro cargo do funcionario
   - Descartar: introducoes genericas, marketing do curso, biografias

5. **Ler SKILL.md atual + references/** do funcionario

6. **Analise de conflitos** (CRITICO):

   Para CADA item novo, comparar com o conhecimento existente:

   | Resultado | Acao |
   |-----------|------|
   | **Complementa** | Adicionar na reference apropriada |
   | **Duplica** | Ignorar (ja tem) |
   | **Contradiz** | PARAR — apresentar conflito ao fundador |

   **Quando contradiz**, apresentar via AskUserQuestion:
   ```
   CONFLITO DETECTADO:

   O material diz: "{afirmacao do material}"
   O SKILL.md atual diz: "{afirmacao existente}"
   Fonte do existente: {fonte da validacao, se houver}

   O que prevalece?
   1. Manter o existente (validado)
   2. Substituir pelo novo
   3. Manter ambos com nota de conflito
   ```

   **Regra:** Conhecimento validado contra fonte oficial (marcado como VALIDADO
   na validacao-estrategica.md) TEM PRIORIDADE sobre material externo.
   Se o fundador quiser sobrescrever mesmo assim, aceitar mas marcar:
   "[sobrescrito pelo fundador em {data} — fonte: {material}]"

7. **Adicionar conhecimento**:
   - Inserir na reference apropriada:
     - Constraints → `references/constraints-plataforma.md`
     - Operacional → `references/operacional-ferramentas.md`
     - Estrategico → `references/estrategico-frameworks.md` ou `estrategico-sops.md`
   - Se nao existir a reference, criar
   - Manter formatacao e estrutura existente
   - Adicionar credito da fonte
   - Atualizar `last_updated` no frontmatter do SKILL.md
   - Se o material traz algo que muda o SKILL.md principal (ex: novo fluxo de trabalho),
     atualizar tambem o SKILL.md — mas so o resumo, detalhe vai na reference

8. **Confirmar ao fundador**:
   ```
   {Nome} treinado com sucesso!

   Material: {nome do material}
   Conhecimento adicionado:
   - {resumo do que foi adicionado, 3-5 bullets}

   Secao atualizada: {constraints/operacional/estrategico}
   Conflitos resolvidos: {X} (ou "nenhum")

   Fonte creditada: {url ou "material fornecido pelo fundador"}
   ```

## Exemplos

**Treinar com URL:**
```
/treinar renata-ads com https://cursodopedrosobral.com/modulo-3
```
→ Raspa o conteudo do modulo 3 → extrai frameworks de escala → verifica conflitos → adiciona no estrategico

**Treinar com PDF:**
```
/treinar renata-ads com ~/downloads/traffic-secrets-brunson.pdf
```
→ Le o PDF → extrai os frameworks principais (Dream Customer, Hook Story Offer, etc) → verifica conflitos → adiciona

**Treinar com doc oficial:**
```
/treinar renata-ads com https://developers.facebook.com/docs/marketing-api/changelog/v26
```
→ Raspa changelog v26 → extrai deprecations e mudancas → atualiza constraints

**Treinar com texto direto:**
```
/treinar renata-ads com "Estrategia de creative testing: rodar 3 hooks diferentes..."
```
→ Verifica se conflita com frameworks existentes → adiciona no estrategico

## Regras

1. NUNCA sobrescrever conhecimento validado sem aprovacao do fundador
2. NUNCA adicionar conteudo irrelevante pro cargo
3. SEMPRE verificar conflitos antes de adicionar
4. SEMPRE creditar a fonte
5. SEMPRE mostrar ao fundador o que foi adicionado
6. Se o material for muito grande (livro inteiro), extrair apenas frameworks e tecnicas — nao copiar
7. Se o material contradiz fonte oficial validada, PARAR e perguntar ao fundador
8. Atualizar `last_updated` no frontmatter apos treinamento
9. SEMPRE fazer commit automatico apos treinamento (ver abaixo)

## Commit automatico

Apos aplicar o treinamento, fazer commit com:

```
feat(team): treinar {id} com {nome-do-material}

Adicionado:
- {item 1} ({secao: constraints/operacional/estrategico})
- {item 2} ({secao})

Conflitos resolvidos: {X} (ou "nenhum")
Fonte: {url ou "material fornecido pelo fundador"}
```

Adicionar ao staging APENAS os arquivos modificados:
- `.claude/skills/{id}/SKILL.md` (se frontmatter mudou)
- `.claude/skills/{id}/references/{arquivo-modificado}.md`

NAO usar `git add .` — listar arquivos explicitamente.
