---
name: contexto
description: >
  Ingere material denso e privado da empresa (copys de produtos, pesquisas de
  alunos, histórico de grupos de WhatsApp, transcrições de call, analytics,
  copys de ads que performaram) e destila em brand/ como síntese pública.
  Posiciona-se entre /criar-empresa (fundação com scan público) e /contratar
  (que precisa de contexto rico pros agentes). Idempotente por hash — material
  já ingerido não é reprocessado.

  TRIGGER when: "quero enriquecer a empresa com esse material", "ingerir pesquisa
  de alunos no brand", "processar esse histórico de WhatsApp", "atualizar ICP
  com esses dados reais", "adicionar esse copy que converteu", "o Claude precisa
  conhecer isso sobre a empresa", "tenho transcrições de call pra adicionar",
  "meu brand tá raso, preciso alimentar com dado real".

  DO NOT TRIGGER when: material deve ser absorvido por UM agente específico
  (use /matriz:treinar — caderno privado do funcionário vs biblioteca pública
  da empresa), user quer validar gaps já mapeados no brand/ (use /matriz:onboarding),
  user quer revalidar material já no brand/ contra fontes oficiais
  (use /matriz:atualizar), ou empresa ainda não foi criada (use /matriz:criar-empresa).
user-invocable: true
argument-hint: "[caminho de arquivo, URL, pasta, ou 'colar' pra texto direto]"
---

# /contexto

Ingere material denso/privado da empresa e destila em `brand/*.md` como síntese pública. A empresa fica mais rica a cada lote ingerido, sem poluir o brand com conteúdo bruto.

## Diferenças importantes

**Diferente de `/treinar`:** `/contexto` alimenta a **biblioteca pública** (`brand/`, `ops/`) que todo agente consulta. `/treinar` alimenta o **caderno privado** de um agente específico (`.claude/agents/{nome}/knowledge/`). A mesma fonte pode ir pros dois com outputs fundamentalmente diferentes — síntese leve vs imersão densa. Um copywriter treinado com a mesma pesquisa tem conhecimento profundo (500 linhas de análise); todo agente que consulta `brand/audience.md` tem a síntese (20 linhas).

**Diferente de `/onboarding`:** `/onboarding` valida gaps **já mapeados** (seções "Gaps a confirmar" dos arquivos de brand/). `/contexto` adiciona material **novo** e pode revelar gaps não conhecidos.

**Diferente de `/atualizar`:** `/atualizar` revalida brand/ contra fontes oficiais (docs de plataforma, API refs). `/contexto` adiciona material interno da própria empresa.

## Quando usar

- Fundador tem pesquisa de alunos (CSV, respostas abertas) e quer que o `audience.md` reflita ICP real com citações
- Tem histórico exportado de grupo WhatsApp cheio de objeções e respostas — vira `brand/faq.md` + amostras de voz
- Tem copy de página de vendas antiga — vira amostras em `voice.md` + padrões em novo `brand/copy-patterns.md`
- Tem analytics (GA4, Meta Ads, Hotmart) com números reais — alimenta métricas em `products.md`
- Tem transcrições de call de venda — alimenta objeções em `audience.md` e scripts em `voice.md`
- Tem copy de ads que performou — vira `brand/ads-patterns.md`

## Step 0: Sanity check

Antes de qualquer coisa:

1. Verificar que `pwd` é subdir de `~/workspace/companies/{slug}/` (empresa comercial) OU `~/workspace/personal/{slug}/` (EUpresa). Se não, abortar com: "Rode dentro de uma empresa/EUpresa válida. Use `/matriz:admin` pra navegar."
2. Verificar `.claude/company.md` existe. Se não: "Essa empresa não tem fundação ainda — rode `/matriz:criar-empresa` (comercial) ou `/matriz:criar-eupresa` (pessoal) primeiro."
3. Verificar `.claude/brand/` existe com pelo menos `voice.md` e `founder.md` (em EUpresa, `audience.md` não existe — só `voice.md` e `founder.md` são obrigatórios). Se não: mesmo redirecionamento pra skill de criação correspondente.
4. Criar (se não existem):
   - `.claude/context/manifest.yaml` — começa com `{version: "1.0", materials: []}`
   - `.claude/context/raw/` — diretório
   - `.claude/context/digests/` — diretório
5. Verificar `.gitignore` tem `.claude/context/raw/` listado. Se não tem, adicionar e avisar o fundador: "Adicionei `.claude/context/raw/` ao `.gitignore` — material bruto pode conter PII e não deve entrar no git."
6. **Detectar regime de scrubbing.** Ler campo `scope` no frontmatter de `.claude/company.md`:
   - `scope: commercial` (ou ausente — default histórico) → regime **strict**: scrubbing ativo em todos os destinos
   - `scope: personal` → regime **operational-preserve**: scrubbing ativo apenas em `brand/*.md` e `digests/*`; `domains/*.md`, `private/*` e `ops/*` preservam dados completos

   Armazenar a decisão pra usar no Step 3b. Logar explicitamente ao fundador: `Regime de scrubbing detectado: {regime} (scope: {scope}).`

   **Por que dois regimes:** empresa comercial trata `brand/` como fonte-de-verdade lida por agentes que podem fazer screenshot/exportar — scrubbing em todo lugar é higiene básica mesmo em repo privado. EUpresa pessoal tem repo privado por Bylaw + `private/` gitignored + domínios operacionais (saúde, finanças PJ/PF, família) onde nome de médico, dose de medicação e valor real são exatamente o que faz o registro útil pro assessor — scrubbing em `domains/` apaga utilidade sem ganho real de privacidade.

## Step 1: Identificar material

O argumento determina o tipo:

| Tipo de argumento | Como processar |
|---|---|
| Caminho de arquivo local (`.md`, `.txt`, `.csv`, `.pdf`, `.json`, `.yaml`, `.xlsx`) | `Read` direto. Para PDF >10 páginas, `Read` com parâmetro `pages` em chunks. |
| URL de site público | `~~scrape` (fallback: `~~fetch`) |
| URL de rede social | `~~browse` (fallback: `~~quick-research`, fallback: pedir colar) |
| Caminho de pasta | Listar arquivos compatíveis e processar um a um em sequência |
| String `colar` | Perguntar ao fundador pra colar o texto no chat |
| (argumento vazio) | Perguntar via `AskUserQuestion`: tipo de material + caminho/URL/conteúdo |

## Step 2: Hash check (idempotência)

Para cada item de material:

1. Calcular **hash SHA-256** do conteúdo bruto (shell: `sha256sum <path>` ou `shasum -a 256 <path>` no macOS).
2. Derivar `source_id` — nome lógico normalizado. Ex:
   - `/Users/.../pesquisa-alunos.csv` → `pesquisa-alunos.csv`
   - `https://docs.example.com/page` → `docs.example.com-page`
3. Ler `.claude/context/manifest.yaml`.
4. Bifurcar:
   - **Hash existe no manifest (qualquer status)** → **skip**. Registrar em `learnings.md`: "rerun de /contexto, material {source_id} hash {short} já ingerido em {data original}. Nada a processar."
   - **Hash novo, mas source_id existe com outro hash** → marcar versão anterior como `status: superseded`, adicionar `superseded_at: {hoje}` e `superseded_by: {novo_hash}`. Continuar processando o material novo como ativo.
   - **Hash e source_id novos** → processar normalmente.

## Step 3: Extrair, limpar e categorizar

### 3a. Extrair conteúdo

Por tipo:
- **Texto puro** (`.md`, `.txt`, colado): usa direto.
- **CSV/Excel**: parsear; descrever colunas, contar respostas, extrair respostas abertas como citações.
- **PDF**: `Read` com `pages`. Se >10 páginas, processar em chunks de 10.
- **JSON/YAML**: parsear, extrair campos relevantes pro objetivo.
- **URL scraped**: usar o markdown retornado.

Se o conteúdo bruto ultrapassar ~50KB, **chunkar** em blocos de ~30KB. Processar cada bloco gerando síntese parcial; no final, consolidar as sínteses num todo coerente.

### 3b. PII scrubbing (condicional por scope)

**Antes de qualquer escrita pública, decidir se scrubbing aplica neste destino. Em destinos onde aplica, rodar scrubbing em três camadas: regex (automática), lista explícita (opcional do fundador), nomes próprios em citações (heurística + confirmação).**

#### Decision: scrubbing aplica neste destino?

Usar o `SCRUB_REGIME` detectado em Step 0.6 + tipo de destino:

| Regime | Destino | Scrubbing |
|---|---|---|
| strict (`scope: commercial` ou ausente) | qualquer | **ATIVO** — todas as 3 camadas |
| operational-preserve (`scope: personal`) | `brand/*.md`, `digests/*` | **ATIVO** — todas as 3 camadas |
| operational-preserve (`scope: personal`) | `domains/*.md`, `private/*`, `ops/*` | **INATIVO** — preservar dados completos (nomes de médicos, doses, valores, datas, identificadores reais) |

**Override per-domain (escape hatch):** adicionar `scrub_in_synthesis: true` no frontmatter de `domains/{name}.md` força scrubbing nesse domínio mesmo em regime operational-preserve. Útil pra `friends.md` ou outros casos onde o domínio mistura terceiros não-consentidos. Sem o flag (default), `scope: personal` preserva.

Se scrubbing **INATIVO** pro destino: pular Camadas 1, 2, 3 abaixo. Material vai cru pra síntese — apenas a "Verificação final antes de escrever" continua valendo (consistência LLM, não privacidade).

Se scrubbing **ATIVO**: aplicar as três camadas a seguir.

#### Camada 1 — Regex automáticas

Aplicar esses padrões no conteúdo antes de sintetizar. Use `sed`, Python, ou regex equivalente na sua linguagem de preferência:

| Tipo | Regex | Placeholder |
|---|---|---|
| Email | `\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b` | `[email-redacted]` |
| Telefone BR | `(?:\+?55\s?)?\(?\d{2}\)?[\s-]?9?\d{4}[\s-]?\d{4}` | `[phone-redacted]` |
| CPF | `\b\d{3}\.?\d{3}\.?\d{3}-?\d{2}\b` | `[cpf-redacted]` |
| CNPJ | `\b\d{2}\.?\d{3}\.?\d{3}/?\d{4}-?\d{2}\b` | `[cnpj-redacted]` |
| URL de grupo privado | `(?:chat\.whatsapp\.com/)[A-Za-z0-9]+` | `[whatsapp-group-redacted]` |
| Link de doc privado | `(?:docs\.google\.com/document/d/|drive\.google\.com/file/d/)[A-Za-z0-9_-]+` | `[private-doc-redacted]` |

Exemplo Python inline (≈10 linhas):

```python
import re
PATTERNS = {
    "[email-redacted]": r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b",
    "[phone-redacted]": r"(?:\+?55\s?)?\(?\d{2}\)?[\s-]?9?\d{4}[\s-]?\d{4}",
    "[cpf-redacted]":   r"\b\d{3}\.?\d{3}\.?\d{3}-?\d{2}\b",
    "[cnpj-redacted]":  r"\b\d{2}\.?\d{3}\.?\d{3}/?\d{4}-?\d{2}\b",
    "[whatsapp-group-redacted]": r"chat\.whatsapp\.com/[A-Za-z0-9]+",
    "[private-doc-redacted]":    r"(?:docs\.google\.com/document/d/|drive\.google\.com/file/d/)[A-Za-z0-9_-]+",
}
for placeholder, pattern in PATTERNS.items():
    content = re.sub(pattern, placeholder, content)
```

#### Camada 2 — Lista explícita do fundador (opcional, mas fortemente recomendada)

Ler `.claude/context/pii-list.yaml` se existir:

```yaml
version: "1.0"
# Nomes de pessoas privadas (família, amigos, alunos específicos)
names:
  - "Dany Couto"
  - "Flor"
# Termos sensíveis adicionais a redactar
custom:
  - match: "CPF do sócio"
    replace: "[cpf-redacted]"
# Padrões regex customizados
patterns:
  - regex: "meu endereço é [^.]+"
    replace: "[address-redacted]"
```

Aplicar após a Camada 1 — substituir ocorrências exatas de `names` por `[nome-redacted]`, aplicar `custom` e `patterns` sequencialmente.

**Se `pii-list.yaml` não existe**, a skill pergunta via `AskUserQuestion` na primeira invocação: "Quer criar um `pii-list.yaml` agora pra proteção extra, ou confiar só no scrubbing automático?" Criar o arquivo base (vazio) se o fundador escolher criar, e sugerir exemplos específicos pro contexto da empresa.

#### Camada 3 — Nomes próprios em citações (heurística + confirmação)

Regex e listas não detectam todos os nomes. Pra citações extraídas (respostas abertas de pesquisa, transcrições de call), procurar padrões:

- `"[Nome Sobrenome] disse:"` ou `— [Nome Sobrenome]`
- Atribuições em depoimentos: `"(...)" — [Nome Sobrenome], [cargo]`

Detectar substrings com 2 palavras capitalizadas seguidas em contexto de citação → substituir por `[aluno-anonimizado]` e **confirmar ao fundador via AskUserQuestion** se o nome detectado é mesmo privado (pode ser aluno conhecido com consentimento público — nesse caso o fundador autoriza manter).

Exemplo:
- Bruto: `"Comprei porque a Karen Bartels, da Galeria Holding, me indicou."`
- Limpo: `"Comprei porque uma empresária da área me indicou."`

#### Verificação final antes de escrever

Antes de gravar síntese em `brand/*.md`, fazer **última passada de regex** sobre o texto final gerado. Síntese LLM às vezes introduz nomes que estavam no contexto mas foram "lembrados" no output — por isso a re-verificação sobre a saída final, não só sobre a entrada.

**NUNCA escrever conteúdo bruto em brand/ — só síntese pós-scrubbing.** O bruto (com ou sem PII) fica em `.claude/context/raw/{hash-curto}-{source_id}` apenas pra rastreabilidade, e esse diretório é gitignored.

### 3c. Classificar destinos

Mapeamento padrão por tipo de material. Mesmo material pode ter destinos diferentes conforme o regime detectado em Step 0.6.

**Empresa comercial (regime strict) — material toca `brand/*` que é a biblioteca pública:**

| Tipo de material | Destinos prováveis |
|---|---|
| Copy de produto/página de venda antiga | `brand/voice.md` (amostras), `brand/copy-patterns.md` (novo, se não existir) |
| Pesquisa de alunos (survey, CSV) | `brand/audience.md` (ICP com citações literais), `brand/faq.md` (novo) |
| Histórico de grupo WhatsApp | `brand/faq.md`, `brand/voice.md` (tom de atendimento real) |
| Transcrição de call de venda | `brand/audience.md` (objeções reais), `brand/voice.md` (scripts que funcionam) |
| Analytics / dashboard | `brand/products.md` (métricas reais substituindo gaps), `brand/learnings.md` (insight de performance) |
| Copy de ads vencedor | `brand/ads-patterns.md` (novo) |
| Doc de estratégia interno | `brand/founder.md` (posicionamento), `brand/learnings.md` (decisão histórica) |
| Entrevista com cliente | `brand/audience.md`, `brand/faq.md` |
| Print/export de painel de ferramenta (Hotmart, Meta Ads, GA4, Cloudflare, etc) | `brand/stack.md` (gateway de vendas, canal principal, tracking, infra), eventualmente `brand/products.md` (métricas) |
| Fatura/contrato de SaaS da stack (OFX, invoice) | `brand/stack.md` (ferramentas conectadas + custo/status), `brand/learnings.md` |
| Screenshot de conta/setup de plataforma | `brand/stack.md` (estado real da conexão — ex: "Meta Ads pago via cartão PF") |

**EUpresa pessoal (regime operational-preserve) — material tipicamente toca `domains/*` (operacional, dados completos) + opcionalmente `brand/*` (síntese alto nível, scrubbed):**

| Tipo de material | Destinos prováveis |
|---|---|
| Exame/laudo médico (PDF) | `domains/health.md` (síntese operacional com nomes de médicos/valores reais), `domains/health/exams/{slug}.md`, `private/health/raw/{hash}-{name}.pdf` |
| Receita médica / parecer de psiquiatra/neuro | `domains/health.md` (medicação, dose, indicação — completo), `domains/health/reports/` |
| Histórico de consulta (transcrição/notas) | `domains/health/consultations/`, eventualmente `brand/founder.md` (só padrão comportamental, scrubbed) |
| Extrato bancário / fatura cartão | `domains/finance.md` (saldo, transações categorizadas), `domains/finance/statements/` |
| Boleto/contrato/escritura (imóvel, escola, plano de saúde) | `domains/home.md` ou `domains/finance.md` ou `domains/family.md` conforme escopo, `private/{domain}/raw/` pro PDF |
| Anotações pessoais (diário, MCS, journaling) | `domains/identity.md` (perfil cognitivo completo), eventualmente `brand/founder.md` (síntese pública alto nível, scrubbed) |
| Histórico de viagem / itinerário | `domains/travel.md` |
| Comunicação familiar (WhatsApp família, atestado escolar) | `domains/family.md` (nomes reais, contexto completo) |
| Anotações de treino (CrossFit, frequência, lesões) | `domains/health.md` (atividade física), eventualmente `domains/agenda.md` |

**Apresentar ao fundador via `AskUserQuestion`** os destinos propostos antes de escrever — dá chance de corrigir roteamento errado. Confirmação custa 10 segundos; destino errado custa um revert.

Se um destino ainda não existe (`faq.md`, `copy-patterns.md`, `ads-patterns.md`), a skill cria o arquivo com frontmatter padrão (`sources:`, `generated_at:`) e seção inicial.

### 3d. Extração financeira estruturada (CRÍTICO — condicional)

**Quando o material classificado em 3c for financeiro recorrente, NÃO basta arquivar o PDF em `private/`. É obrigatório extrair os campos estruturados antes de seguir pra Step 4.**

#### Por quê

Sem essa etapa, surge um anti-pattern recorrente (aprendizado dogfood 2026-04-29): o usuário compartilha CCB do financiamento do carro / boleto recorrente / contrato de plano de saúde. A skill arquiva o PDF em `private/.../raw/` e gera um digest narrativo. **Mas o passivo / saída mensal / vencimento nunca vira entry estruturada em `ops/accounts.yaml` nem task de pagamento em `tasks.yaml`.** Resultado: usuário acha que mapeou suas contas, mas tem R$ 6k+/mês de saída fixa invisível no orçamento. Falsa sensação de "mapeado" quando só foi arquivado.

#### Categorias que disparam essa etapa

Se o material classificado em 3c se enquadra em uma destas categorias, 3d é obrigatório:

| Categoria | Exemplos |
|---|---|
| `boleto-recorrente` | Boleto plano de saúde, condomínio, IPTU mensal, mensalidade escolar |
| `contrato-financiamento` | CCB de financiamento veicular, contrato imobiliário (Itaú/Bradesco/Caixa), DDC bancário |
| `fatura-recorrente` | Fatura de internet, telefone, gás, energia, streaming |
| `comprovante-pagamento-divida` | DARF de parcelamento PGFN, comprovante de prestação |
| `extrato-de-divida-parcelada` | Tela de consulta sisparnet, demonstrativo de parcelamento |

Se for material financeiro NÃO-recorrente (ex: nota fiscal de compra única, cupom de mercado), pode pular 3d.

#### Pipeline de extração

**Para cada PDF que entrou em 3a:**

1. **Extrair texto via `pdftotext`** (já vem instalado em macOS via Homebrew/poppler). Resultado em buffer.
2. **Identificar tipo via padrões textuais:**
   - Boleto: presença de "linha digitável" (formato `XXXXX.XXXXX XXXXX.XXXXXX XXXXX.XXXXXX X XXXXXXXXXXXXXX`) + "vencimento" + "valor"
   - CCB veicular: presença de "CÉDULA DE CRÉDITO BANCÁRIO" + "Veículo Financiado" + "Chassi"
   - DDC imobiliário: presença de "Demonstrativo Descritivo de Crédito" + "Modalidade da Carteira" + "Sistema de amortização"
   - Comprovante DARF: presença de "Documento de Arrecadação" + "Período de Apuração"
3. **Aplicar regex/parsing por tipo** pra extrair campos canônicos:
   - `valor_total` (do documento)
   - `vencimento` (data ou dia do mês)
   - `parcela_numero` (se parcelado: 8/24, etc.)
   - `parcela_total` (24, 60, 420, etc.)
   - `taxa_juros_mes` / `taxa_juros_ano`
   - `banco_credor` / `operadora` / `concessionária`
   - `apolice` / `contrato` / `referencia`
   - `pagador` / `titular`
   - `linha_digitavel` (pra boletos)
4. **Se regex falhar** (formato novo, scan ruim): fallback pra prompt LLM extraindo os mesmos campos do texto bruto. SEMPRE preservar o texto bruto extraído pra rastreabilidade.

#### HITL de confirmação ANTES de gravar

**Apresentar tabela dos campos extraídos via `AskUserQuestion`** ANTES de criar/atualizar accounts.yaml. Formato:

```
📊 Campos extraídos do {tipo}:

| Campo | Valor extraído |
|---|---|
| Valor mensal | R$ 6.510,07 |
| Quantidade parcelas | 24 |
| Parcelas pagas | 16 (estimado por data atual vs início) |
| Vencimento | dia 23 |
| Última parcela | 23/12/2026 |
| Taxa | 1,90%/mês = 25,34%/ano |
| Banco/Credor | Banco Volkswagen S.A. |

Posso criar entry em ops/accounts.yaml + task de pagamento + Calendar reminder mensal?
  1. Sim, está correto — gravar
  2. Ajustar antes — eu corrijo {campo errado}
  3. Não criar estrutura agora — só arquivar PDF (vai pro raw/ sem destilação)
```

Opção 3 existe pra casos onde o usuário não quer estrutura (ex: contrato pontual já encerrado, registro só-arquivamento). Default deve ser opção 1.

#### Após confirmação — criar/atualizar 4 destinos

1. **`ops/accounts.yaml`** — criar nova entry ou atualizar existente. ID padrão: `{slug-banco}-{tipo}-{slug-objeto}` (ex: `carbank-volks-financiamento-byd`, `bradesco-saude-familia`). Campos canônicos no schema:
   ```yaml
   - id: <slug>
     name: <descrição humana>
     type: financiamento | plano-de-saude | divida-fiscal-parcelada | concessionaria | assinatura
     owner: thales | dany | marilia | ...
     domain: finance | family | home | health
     status: ativo | encerrado | atrasado
     valor_mensal: <number>
     vencimento_dia: <1-31>
     parcelas_pagas: <int>
     parcelas_restantes: <int>
     ultima_parcela: <YYYY-MM-DD>
     pagador_operacional: <quem efetivamente paga, pode diferir do titular legal>
     nota: <contexto curto + path do PDF original>
   ```

2. **`tasks.yaml`** — criar task de pagamento da próxima parcela (priority alta, due = próximo vencimento). Não criar tasks pras parcelas futuras — Apple Calendar cobre recorrência.

3. **`domains/finance.md`** — atualizar:
   - Adicionar account ID no campo `accounts:` do frontmatter
   - Se for passivo significativo (>R$ 10k saldo total), adicionar KPI `passivo_<slug>` com valor + projeção
   - Atualizar KPI agregado `fluxo_fixo_mensal_mapeado` somando o novo valor

4. **Apple Calendar (calendário "Casa")** — criar evento recorrente mensal no dia do vencimento, com alarme imediato + 2 dias antes. Frequência: mensal até a `ultima_parcela` (UNTIL=YYYYMMDDHHMMSSZ). Descrição com info essencial pra pagar (linha digitável, valor, contato do credor).

5. **Sub-record opcional** se passivo é complexo (parcelamento >12 meses, múltiplas frentes, taxas variáveis): criar `domains/finance/<slug>.md` com timeline de pagamentos, projeção, riscos, cross-refs. Aplicar pra: financiamentos longos, dívidas fiscais, parcelamentos PGFN/REFIS.

#### Bibliotecas e ferramentas

- **`pdftotext`** (Poppler) — extração de texto. Disponível via `brew install poppler` (macOS).
- **Regex Python** pra padrões reconhecíveis. Manter snippets reutilizáveis em `skills/contexto/scripts/extract_financial.py` (futuro).
- **Bibliotecas BR específicas** (futuro): `brutils-python` (validação CPF/CNPJ), `boleto-utils` (parsing de linha digitável). Considerar adicionar quando o volume justificar.

#### Cobertura mínima esperada

A skill deve conseguir extrair com sucesso **sem fallback LLM** os seguintes formatos comuns no Brasil:

- Boleto Bradesco (banco 237) — apólice de saúde, financiamento PF
- Boleto Itaú (banco 341) — financiamento, fatura cartão
- Boleto Caixa (banco 104) — IPTU, financiamento Caixa
- DARF/DAS Receita Federal — formato padrão de "Documento de Arrecadação"
- CCB (Cédula de Crédito Bancário) — financiamentos veiculares Banco Volkswagen, Banco Stellantis, etc.
- DDC (Demonstrativo Descritivo de Crédito) Itaú — imobiliário SAC

Se aparecer formato novo desconhecido, preservar PDF + dump do texto bruto em `private/.../raw/` e marcar entry no manifest como `extracao_pendente: true` pra revisitar depois.

#### Quando 3d NÃO se aplica

- Material já categorizado em 3c como `pesquisa-alunos`, `WhatsApp histórico`, `transcrição call`, etc — pula 3d.
- Material financeiro de uso ÚNICO (ex: nota fiscal de uma compra de R$200) — não vai virar conta a pagar recorrente, pode pular 3d.
- Material já estruturado anteriormente (idempotência via hash) — atualiza apenas `last_seen` e contagem de parcelas.

## Step 4: Sintetizar em destinos confirmados (regra crítica)

**Síntese é sempre REESCRITA do acervo completo de materiais ativos — nunca apêndice.** Aplica tanto a destinos `brand/*.md` (síntese pública pós-scrubbing) quanto `domains/*.md` (registro operacional, dados completos em regime operational-preserve).

### v5.2.0+ — Marcar trechos derivados de chat como `needs_validation`

**Regra inviolável v5.2.0:** quando o material ingerido é **chat** (WhatsApp, Slack,
Discord, Telegram), trechos extraídos que viram "framework", "regra", "padrão"
ou "tática nominal" no destino devem ser marcados com `[needs_validation: true]`
até peer humano validar.

**Por que (aprendizado dogfood — Renata 2026-04-29):** ingestão do WhatsApp do
Léo Martins (gestor de tráfego ativo) extraiu frases como "corredor polonês 50/30/20"
e "escala lateral" e populou `brand/ads-patterns.md` como **frameworks canônicos**.
Léo havia ABANDONADO ou usado em contexto crítico — não doutrina ativa. Quando
`/matriz:contratar` leu o brand/, herdou entulho como scorecard core. Detalhes em
`docs/feedback.md`.

**Como aplicar:**

1. Pra cada trecho extraído de material `category: whatsapp` (ou similar chat) que
   vai pra um destino `brand/*.md`:
   - Se for **citação literal** (frase exata atribuída a um nome) → marcar com tag
   - Se for **síntese conceitual** (extraída de várias falas ao longo do tempo) → tag não obrigatória
2. Tag formato:

```markdown
### Corredor Polonês 50/30/20
[source: whatsapp 14/07/2024 — leonardo-martins]
[needs_validation: true]
[validated_by: null]

- 50% atração / 30% fase 1 / 20% fase 2 (CITAÇÃO LITERAL — VALIDAR)
- R$0,50-0,95/seguidor (CITAÇÃO LITERAL — VALIDAR)

⚠️ NÃO citar como framework canônico até peer humano validar.
```

3. Quando peer humano valida (via `/matriz:contratar` SCORE-0 entrevista
   inviolável v5.2.0 com peer humano sênior):
   - Se confirmar como FRAMEWORK ATIVO: `validated_by: leonardo-martins, 2026-04-29`
   - Se identificar como ABANDONADO: `deprecated_by: leonardo-martins, 2026-04-29`
     + adicionar `motivo_abandono: "{texto curto}"`
   - Tag `needs_validation` é REMOVIDA após decisão

**Skill `/matriz:contratar` v5.2.0+ deve IGNORAR items com `needs_validation: true`
no scorecard inferido SCORE-0** — só usa items sem tag ou com `validated_by`.

**Regra prática:** chat captura **realidade operacional**, mas também captura
**frases ditas em momento específico**. A tag distingue o que sobreviveu como
prática viva do que era anedota crítica.

**Regra de fidelidade por destino:**
- `brand/*.md`: síntese conceitual sempre — padrões, ICP, voz, posicionamento. Nomes próprios e identificadores só sobrevivem ao scrubbing se passarem pelos 3 filtros.
- `domains/*.md` (regime operational-preserve): preservar dados completos relevantes pra operação do assessor. Médico que prescreveu, dose exata, valor, data, identificador real. O domain é o registro-fonte do assessor — síntese aqui significa "consolidar entradas em estrutura coerente", não "anonimizar".
- `private/*`: arquivo bruto preservado integralmente (gitignored).

Para cada destino afetado:

1. Ler TODAS as entradas do `manifest.yaml` com `status: active` que apontam pra esse destino.
2. Reunir as sínteses parciais de cada material ativo (guardadas no campo `insights_resumo` do manifest + possivelmente no digest histórico).
3. **Reescrever o arquivo de brand/** integrando todas as fontes ativas numa síntese coerente.
4. Atualizar o frontmatter:
   - `sources:` lista todos os hashes curtos ativos que contribuíram (ex: `sources: [a7f3c1, b2e891]`)
   - `generated_at:` vira a data da invocação atual
5. Preservar o esqueleto estrutural do arquivo (seções, ordem). Se o arquivo original tem "## ICP", "## Segmentos", "## Jornada" — manter. Só o conteúdo dentro é atualizado.

Por que reescrita e não append:
- Append gera 3 versões ligeiramente diferentes do mesmo ICP ao longo do tempo. Ilegível.
- Reescrita garante que `brand/*.md` é sempre a síntese coerente do estado atual.
- Marcar material como `superseded` automaticamente atualiza a síntese — zero trabalho manual.

### 4.1 Preview antes de reescrever (OBRIGATÓRIO em arquivos densos)

Ver CLAUDE.md §4.1. Reescrita de `brand/*.md` é particularmente crítica — arquivos já têm autoridade consolidada de sessões anteriores, uma reescrita ruim destroi contexto útil. ANTES de cada `Write` em `.claude/brand/*.md` >40 linhas, apresentar preview estruturado via `AskUserQuestion`:

```
📄 Vou reescrever: .claude/brand/{arquivo}.md

O que MUDA vs versão atual:
- {diff conceitual — ex: "ICP passa de 'empresário solo' pra 'empresário solo ou team <5'"}
- {nova seção — ex: "FAQ adiciona 5 perguntas do corpus WhatsApp ingerido hoje"}
- {remoção — ex: "Seção 'Jornada simplificada' removida porque conflitava com nova pesquisa"}

O que MANTÉM:
- {seções preservadas}
- {insights consolidados de sessões anteriores}

Conflitos identificados:
- {conflito 1 — ex: "ICP antigo dizia 30-40 anos, novo pesquisa mostra 40-55. Qual prevalece?"}

Tamanho: ~{N} linhas (de {M} anteriores)

Aprova / Ver completo / Ajustar / Descartar?
```

Se "Ajustar": mudança pontual aplicada e re-preview. Loop.
Se "Descartar": material ingerido fica em `raw/` com status `pending`, digest criado mas brand/ NÃO é alterado. Fundador decide depois.

**Diferença crítica vs /contratar:** aqui "Descartar" é pesado — perde a síntese recém-gerada. Fundador deve ser avisado explicitamente: "Descartar vai manter brand/{arquivo}.md exatamente como está. Material ingerido ficará disponível em raw/ mas não entra em nenhum arquivo público."

## Step 5: Digest da invocação

Salvar `.claude/context/digests/{YYYY-MM-DDThh-mm}-digest.md`:

```markdown
# Digest — 2026-04-21T14-30

## Material ingerido
- hash: a7f3c1d4... (a7f3c1 curto)
- source_id: pesquisa-alunos-q1-2026
- categoria: pesquisa-alunos
- tamanho: 47KB (cru) / 12KB (pós-scrubbing)

## O que descobri de NOVO
- ICP tem dor latente de "ansiedade de deadline" que não aparecia no audience.md antes
- 62% dos respondentes menciona "medo de ficar pra trás" (framework FOMO potencial)

## O que CONFIRMOU o que já estava
- Perfil "empresário solo" é o mais representado (63%) — consistente com audience.md

## Conflitos encontrados
- audience.md dizia "ICP tem 30-40 anos"; pesquisa mostra pico em 40-55. Atualizado.

## Destinos atualizados
- brand/audience.md — ICP reescrito, 8 citações literais adicionadas
- brand/faq.md — CRIADO com 23 pares pergunta/resposta derivados das respostas abertas
```

O digest é permanente — cada invocação gera um. Serve pra auditar "o que essa ingestão específica mudou" e permite revert futuro (remover o hash do manifest como `superseded` e regenerar síntese do acervo restante).

## Step 6: Append em `learnings.md`

Adicionar no `.claude/brand/learnings.md`:

```markdown
- [{YYYY-MM-DD}] **/contexto — {source_id}** (hash {short}): ingerido. Insights principais: {1-2 frases do que mudou}. Destinos: {lista}. Digest: `context/digests/{timestamp}-digest.md`.
```

Se foi skip:
```markdown
- [{YYYY-MM-DD}] **/contexto — {source_id}** (hash {short}): rerun, material já ingerido em {data-original}. Skip por idempotência.
```

Append-only. Nunca sobrescrever entries anteriores.

## Step 7: Atualizar `manifest.yaml`

```yaml
version: "1.0"
materials:
  - hash: a7f3c1d4e5...
    source_id: pesquisa-alunos-q1-2026
    categoria: pesquisa-alunos
    ingested_at: 2026-04-21T14:30
    status: active
    destinos: [audience.md, faq.md]
    insights_resumo: "ICP confirma perfil solo (63%). Descobre dor latente de ansiedade de deadline e medo FOMO."
    digest: 2026-04-21T14-30-digest.md

  - hash: b2e891f6a1...
    source_id: pesquisa-alunos-q1-2026
    categoria: pesquisa-alunos
    ingested_at: 2026-03-15T10:00
    status: superseded
    superseded_at: 2026-04-21
    superseded_by: a7f3c1d4e5...
```

Materiais `superseded` nunca são deletados — só deixam de contribuir pra síntese. Preserva histórico.

## Step 8: Commit (e push se houver remote)

Seguindo a regra "toda alteração em `.claude/` termina com commit". Push é condicional — degrada gracisamente se o repo local ainda não tem remote configurado (comum em primeiro uso).

### 8a. Commit local (sempre)

```bash
# Stagear destinos públicos (sempre presentes em qualquer empresa) +
# operacionais (existem só em EUpresa). Paths inexistentes em `git add`
# falham silenciosamente em algumas versões — usar listagem condicional.
git add .gitignore .claude/context/manifest.yaml .claude/context/digests/
[ -d .claude/brand ]   && git add .claude/brand/
[ -d .claude/domains ] && git add .claude/domains/
[ -d .claude/ops ]     && git add .claude/ops/

# IMPORTANTE: private/ e .claude/context/raw/ são gitignored — `git add` não
# vai stageá-los mesmo se passados explicitamente. Nada de PII bruta entra
# no git por essa via.

git commit -m "$(cat <<EOF
feat(contexto): ingerir {source_id}

Hash: {short}
Categoria: {categoria}
Destinos: {lista separada por vírgula}

Insights principais:
- {insight 1}
- {insight 2}

Digest completo: .claude/context/digests/{timestamp}-digest.md
EOF
)"
```

### 8b. Push condicional (só se tiver remote)

```bash
if [ -n "$(git remote)" ]; then
  if git push 2>/dev/null; then
    echo "✅ Push concluído — remote sincronizado"
  else
    echo "⚠️ Commit local OK, mas push falhou. Possíveis causas: conflito, rebase pendente, credenciais. Rode 'git pull --rebase && git push' manualmente pra resolver."
  fi
else
  echo "ℹ️ Commit local concluído. Nenhum remote configurado — sincronização com repositório central não foi feita."
  echo "   Pra configurar remote depois: git remote add origin <url> && git push -u origin main"
fi
```

**Atenção:** o diretório `.claude/context/raw/` está no `.gitignore` — material bruto NUNCA entra no git (pode conter PII e pode ser grande). Se a skill detectar que `raw/` não está no `.gitignore`, ela adiciona (Step 0) antes de qualquer cópia.

### 8c. Relatar estado final ao fundador

Independente do resultado do push, mostrar ao fundador:

```
✅ /contexto concluído
  Material: {source_id} (hash {short})
  Destinos atualizados: {lista}
  Digest: context/digests/{timestamp}-digest.md
  Commit: {hash curto do commit}
  Push: {ok | não-executado-sem-remote | falhou-manual-needed}
```

### 8d. Sinal de readiness pra contratação

Depois do relatório, avaliar cobertura do `brand/` via script canônico de readiness (v4.2.1+):

```bash
python3 ${CLAUDE_PLUGIN_ROOT}/skills/contratar/scripts/check-brand-readiness.py --markdown
```

**Por que script separado:** heurística única compartilhada entre `/matriz:contexto` (aqui, pós-ingestão) e `/matriz:contratar` (Stage PRE, pré-contratação). Fonte única da regra — se mudar o threshold de linhas, 1 arquivo só. Também usável standalone pra auditoria manual (`check-brand-readiness.py --markdown` em qualquer empresa).

O script retorna:
- Status: `pronto` / `quase` / `raso` (exit codes 0/1/2 respectivamente)
- Pilares cobertos: X/4 (voice, audience, products, stack)
- Materiais ativos no manifest

**Apresentar ao fundador:**

Exibir o output markdown do script direto no chat. Depois, **bridge contextual**:

- **Status = pronto** (🎯): sugerir próximos comandos:
  ```
  Próximos comandos sugeridos:
    /matriz:contratar <cargo>     — contratar especialista (scorecard-first funcionará bem)
    /matriz:diagnostico           — identificar gaps estruturais do time
  ```

- **Status = quase** (⚠️): incentivar mais ingestão específica, mas não bloqueia contratação:
  ```
  ⚠️ Pilar faltando: {X}. Pra enriquecer:
    /matriz:contexto <material de {X}>  — recomendado antes de contratar cargo que depende de {X}

  Pra cargos genéricos, /matriz:contratar já funciona mas scorecard terá gaps.
  ```

- **Status = raso** (🚨): sugestão forte de continuar ingerindo:
  ```
  🚨 Brand/ ainda raso ({N}/4 pilares). Mais ingestão necessária antes de /matriz:contratar.

  Próximas ingestões sugeridas pra fechar pilares faltantes:
    - voice.md: copy de landing, copy de ads, transcrições de fala do fundador
    - audience.md: pesquisa de alunos, export WhatsApp de clientes, entrevistas
    - products.md: landing de cada oferta, preço, funil
    - stack.md: prints de painéis, faturas SaaS, lista de ferramentas ativas
  ```

## Regras inegociáveis

1. **Idempotência por hash.** Material com hash já conhecido nunca é reprocessado. Log do skip em `learnings.md` é obrigatório — rastreabilidade acima de economia de linhas.
2. **Síntese reescrita, nunca apendada.** `brand/*.md` é sempre a síntese coerente do acervo ativo atual. Sem versões concorrentes do mesmo insight.
3. **Auditoria append-only.** `learnings.md` e `digests/` nunca perdem registros. Uma pergunta futura tipo "quando a empresa soube disso?" tem resposta exata.
4. **PII scrubbing condicional por scope, mas inegociável onde aplica.** Em `brand/*.md` e `digests/*` o scrubbing é sempre ativo, qualquer scope — esses arquivos têm vocação pública (lidos por agentes, candidatos a screenshot/exportação). Em `domains/*.md`, `private/*` e `ops/*` o scrubbing fica inativo quando `scope: personal` (registros operacionais precisam de verdade pra serem úteis pro assessor) e ativo quando `scope: commercial`. Override per-domain via `scrub_in_synthesis: true` no frontmatter força scrub mesmo em personal. Material bruto sempre fica em `.claude/context/raw/` ou `private/*` (ambos gitignored), independente de scope.
5. **`.gitignore` protege `raw/`.** A skill adiciona a regra se não existir. Material bruto fora do git, síntese dentro.
6. **Separação com `/treinar`.** `/contexto` só mexe em `.claude/brand/` e `.claude/ops/`. NUNCA toca em `.claude/agents/`. Material pode ir pro agente via `/treinar` separadamente.
7. **Confirmação de destinos antes de escrever.** `AskUserQuestion` com roteamento proposto é obrigatório — evita destino errado.
8. **Materiais `superseded` determinam corte, não deleção.** Status controla a síntese; histórico permanece.
9. **Chunking pra materiais grandes.** >50KB vira blocos de ~30KB pra preservar coerência de síntese sem estourar contexto.
10. **Corpus histórico ≠ uso atual.** Quando o material ingerido é corpus histórico (export WhatsApp, transcrição de call antiga, planilha de 2024), menções a ferramentas/plataformas **NÃO** viram automaticamente entries confirmadas em `stack.md`. Uma conversa de 2024 pode mencionar ActiveCampaign porque a empresa testou e abandonou — escrever como "em uso" é dado falso. Regra: ferramentas extraídas de corpus histórico vão em **seção separada** do `stack.md` marcada como "Stack revelada pelo corpus (não confirmada em uso atual)", com instrução explícita de `/onboarding` pra confirmar cada item. A parte "Plataformas em uso" (topo do stack.md) só recebe ferramentas que o fundador confirmou diretamente na sessão atual ou que estão ativas em fontes oficiais (landing page, docs, company.md).

11. **Boleto/contrato/fatura financeira recorrente NÃO é só arquivo bruto — é estrutura.** Material das categorias `boleto-recorrente`, `contrato-financiamento`, `fatura-recorrente`, `comprovante-pagamento-divida` ou `extrato-de-divida-parcelada` DEVE passar por Step 3d (extração financeira estruturada) antes de Step 4. Sem isso, surge anti-pattern de "falsa sensação de mapeado": PDF arquivado em `private/raw/` mas saída mensal nunca vira entry em `accounts.yaml` nem task de pagamento. Aprendizado dogfood 2026-04-29: BYD financiado R$ 6.510/mês ficou 4 meses no sistema invisível ao orçamento.

## Tratamento de erros

- **Material corrompido ou ilegível**: reportar erro específico, pular esse item (se é pasta, continuar com os outros), registrar skip em `learnings.md`.
- **Material vazio pós-scrubbing** (ex: PDF só com imagens de pessoas): reportar "nada aproveitável após PII scrubbing", skip.
- **Conflito não-resolúvel entre material novo e brand/ existente** (ex: ICP velho diz X, novo diz oposto, sem clareza de resolução): PARAR, apresentar conflito ao fundador via `AskUserQuestion` pra decidir.
- **Hash de arquivo inacessível** (sem permissão de leitura): pedir ao fundador colar conteúdo direto no chat.
- **URL retornou erro** (403, 404, 500): tentar fallback (`~~fetch` ao invés de `~~scrape`, ou `~~quick-research`); se tudo falhar, pedir pra colar.
- **Destino proposto rejeitado pelo fundador**: re-perguntar destinos ou deixar material em `raw/` com status `pending: true` no manifest (pode ser reprocessado depois).

## Exemplos de invocação

### Empresa comercial — pesquisa de alunos vai pra brand/

```
/matriz:contexto ~/Downloads/pesquisa-alunos-q1-2026.csv
```

Sequência:
1. Sanity check passa. Step 0.6 detecta `scope: commercial` (ou ausente) → regime **strict**.
2. Hash do CSV: `a7f3c1d4...`. Novo.
3. Classifica: "pesquisa-alunos" → destinos prováveis `brand/audience.md` e novo `brand/faq.md`.
4. `AskUserQuestion`: "Propus `brand/audience.md` (ICP com citações) + novo `brand/faq.md`. Confirma?"
5. Fundador aprova.
6. Step 3b: scrubbing **ATIVO** (regime strict + destino brand/). Aplica regex + lista PII + heurística de citações.
7. Sintetiza pós-scrubbing. Nomes de alunos viram `[aluno-anonimizado]`, emails viram `[email-redacted]`.
8. Reescreve `brand/audience.md`, cria `brand/faq.md`.
9. Gera digest, append em learnings, atualiza manifest, commit + push.

### EUpresa pessoal — laudo de psiquiatra vai pra domains/health

```
/matriz:contexto ~/Downloads/laudo-psiquiatra-tdah-2026-04.pdf
```

Sequência:
1. Sanity check passa. Step 0.6 detecta `scope: personal` em `company.md` → regime **operational-preserve**.
2. Hash do PDF: `c4d8f2a1...`. Novo.
3. Classifica: "parecer de psiquiatra" → destinos prováveis `domains/health.md` (medicação, dose, indicação completas) + `domains/health/reports/{slug}.md` + `private/health/raw/c4d8f2-laudo-psiquiatra-tdah.pdf` (bruto integral, gitignored).
4. `AskUserQuestion`: "Propus `domains/health.md` + report estruturado + raw em `private/`. Confirma?"
5. Fundador aprova.
6. Step 3b: para destinos `domains/*` e `private/*`, scrubbing **INATIVO** (regime operational-preserve, sem override). Para qualquer destino `brand/*` (ex: se ingestão também tocasse `brand/founder.md` com padrões de comportamento), scrubbing seria **ATIVO** mesmo em personal.
7. Sintetiza preservando: nome do psiquiatra, CRM, medicação prescrita (Vyvanse 50mg), data da consulta, valores de testes psicométricos. Esses dados são o registro pro assessor de saúde.
8. Atualiza `domains/health.md`, cria `domains/health/reports/laudo-psiquiatra-2026-04.md`, copia PDF original pra `private/health/raw/`.
9. Gera digest (sem PII — digest é commitado), append em learnings, atualiza manifest, commit + push.

### EUpresa pessoal — override forçando scrub em domínio sensível

Se o fundador adicionar `scrub_in_synthesis: true` no frontmatter de `domains/friends.md`:

```
/matriz:contexto ~/Downloads/whatsapp-amigos-export.txt
```

Detecta `scope: personal` mas o domínio destino tem o flag → trata esse destino como regime strict pontualmente. Útil quando o domínio mistura terceiros não-consentidos (amigos, contatos profissionais) cujos nomes não são pra ficar em registro mesmo que privado.
