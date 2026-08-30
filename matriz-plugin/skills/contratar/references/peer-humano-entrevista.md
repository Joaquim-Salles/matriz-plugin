# Entrevista de peer humano sênior — operacional v5.2.0+

> Detalhamento da regra inviolável "entrevistar peer humano antes de inferir scorecard".
> Origem: dogfood Renata 2026-04-29 — ver `docs/feedback.md` da mesma data.

## Por que existe

`/matriz:contratar` v5.1.0 entrevistou apenas **agentes IA peer** no SCORE-0 (Caio +
CLARA na contratação da Renata). Não entrevistou Léo Martins (humano sênior, gestor
de tráfego operador real do domínio). Resultado:

- Scorecard puxou **frameworks históricos** ingeridos do WhatsApp do Léo (corredor
  polonês jul/24, escala lateral mar/25, LEADSCORE 4 faixas) como se fossem CANÔNICOS
- Léo havia ABANDONADO ou usado esses em contexto crítico — não doutrina ativa
- Renata nasceu treinada em entulho (~30% do scorecard core)

A correção: entrevistar peer humano sênior ATIVO no SCORE-0 é **inviolável** quando
detectado.

## Detecção automática

1. Ler `brand/team.md` da empresa
2. Cruzar função humana com domínio do cargo:

| Domínio do cargo | Funções humanas-match |
|---|---|
| Tráfego pago / ads / mídia | "Gestor de Tráfego", "Performance Marketing", "Mídia paga" |
| Copy / conteúdo / criativo | "Copywriter", "Conteúdo", "Editor", "Social media" |
| Tracking / data / analytics | "Tracking specialist", "Data engineer", "Analista BI", "Analytics" |
| Operações / ops | "COO", "Diretor de Operações", "Ops" |
| Comercial / vendas | "Comercial", "SDR", "Closer", "CS" |
| Suporte / atendimento | "Suporte", "CS", "Atendimento" |
| Estratégia / produto | "CEO", "Estrategista", "Product manager" |
| Financeiro / fiscal | "Controller", "Financeiro", "Tesouraria" |

3. Filtrar por status ATIVO (não em `ex-time`/`fired`/`saiu`)
4. Se ≥1 match → entrevista OBRIGATÓRIA antes de inferir scorecard

## As 4 perguntas-chave (cargo direcionado)

Pra peer humano sênior, perguntas são DIFERENTES das do colega lateral. Foco
em **separar ativo de histórico**, **filtrar entulho**, e **capturar anti-padrões**.

### 1. Frameworks ATIVOS

> "Quais frameworks/táticas você USA HOJE — não usou um dia, mas USA na
> operação atual?"

- Resposta esperada: lista curta (2-5 itens) do que tá em produção
- Calibra o **scorecard core**

### 2. Frameworks ABANDONADOS

> "Quais você usou no passado e PAROU? Por quê?
> (Importante: brand/ pode ter capturado frases suas em chat de quando ainda
> usava — quero filtrar entulho.)"

- Resposta esperada: lista de frameworks históricos com motivo do abandono
- **Cada item aqui vira `[deprecated_by: {nome}, {data}]` em `brand/`**
- Reduz drift de conhecimento herdado

### 3. Mínimo viável de conhecimento

> "O que esse(a) agente PRECISA SABER pra trabalhar com você sem te atrapalhar?
> E o que ele(a) NÃO PRECISA saber (territory seu, não dele/dela)?"

- Resposta esperada: 2 listas — INCLUI / EXCLUI
- Calibra escopo + constraints do SKILL.md
- Evita "agente que sabe demais" e atropela o operador

### 4. Anti-padrões

> "Que erros recorrentes você vê em juniors do domínio?
> O agente NÃO PODE cometer esses erros."

- Resposta esperada: 3-5 anti-padrões específicos do domínio
- Cada item entra em `constraints` ou `❌ NÃO faz` do SKILL.md

## Output esperado

```yaml
peer_humano_entrevistado: leonardo-martins
data_entrevista: 2026-04-29
respostas:
  frameworks_ativos:
    - "Andromeda+GEM mentalidade"
    - "Cruzamento multicanal Hotmart×Meta×GA4×Clarity"
    - "Diversificação criativa por placement"
  frameworks_abandonados:
    - "Corredor polonês 50/30/20 (usei jul/24, parei)"
    - "Escala lateral (Mar/25, contexto crise específica)"
    - "LEADSCORE 4 faixas A/B/C/D rígido (operacional não usa mais)"
    - "Otimização intra-day (pre-Andromeda, não faz mais sentido)"
  minimo_viavel_conhecimento:
    inclui:
      - Andromeda+GEM stack
      - Sensitive Category Financial compliance
      - Marketing API v25.0 cutoff
      - Diff Meta×Hotmart estrutural
    exclui:
      - Configuração de Pixel/CAPI (territory Caio)
      - Decisão de fonte da verdade (territory Caio)
  anti_padroes:
    - "Cortar criativo por número intra-day Meta"
    - "Criar campanha sem UTM padronizado"
    - "Confiar em ROAS plataforma sem reconciliar Hotmart"
    - "Ativar features Advantage sem auditoria"
```

## Aplicação no scorecard

Após receber respostas:

1. **Itens em `frameworks_ativos`** → ENTRADA do scorecard core (skills C1-C6)
2. **Itens em `frameworks_abandonados`** → marcar em `brand/{file}.md` com tag
   `[deprecated_by: {nome}, {data}]` e EXCLUIR do scorecard
3. **`minimo_viavel_conhecimento.inclui`** → forma a estrutura de workstreams
4. **`minimo_viavel_conhecimento.exclui`** → vai pra "Constraints — o que NÃO faz"
5. **`anti_padroes`** → entram em "❌ NÃO faz" e em hooks SubagentStop

## Quando peer humano DISCORDA do agente IA peer

Se Caio (agente IA) sugere uma coisa e Léo (humano sênior) sugere outra:
- **Léo (humano operador real) tem precedência**
- Caio pode ter informação atualizada de fonte oficial Meta, mas **operação real
  é o teste final**
- Apresentar conflito ao fundador via `AskUserQuestion` pra decidir caso-a-caso

## Quando NÃO há peer humano sênior ativo

Se `brand/team.md` não tem humano-match no domínio (ex: contratando 1ª agente IA
pro domínio inteiro):
- Pular esta etapa
- Manter SCORE-0 com apenas agentes IA peer + scorecard inferido
- Adicionar nota no employees.json: `peer_humano_no_dominio: null`
- **Aplicar `status: trainee` mesmo assim (regra v5.2.0)** — sem operador real
  pra validar, agente nasce em modo trainee até fundador validar empiricamente
