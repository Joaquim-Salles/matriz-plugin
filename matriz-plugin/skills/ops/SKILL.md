---
name: ops
description: >
  Painel operacional da empresa — saude do tracking, campanhas, funil e alertas.
  Le .claude/ops/ e apresenta metricas reais com deep dive por dominio.

  TRIGGER when: "como tá a operação?", "ver métricas", "status das campanhas",
  "ROAS", "CPA", "funil", "saúde do tracking", "tem alertas críticos?",
  "painel operacional".

  DO NOT TRIGGER when: user quer ver time/funcionários (use /matriz:status),
  ou configurar tracking inicial (use /matriz:criar-empresa pra setup).
user-invocable: true
argument-hint: "[--alertas | --tracking | --campanhas | --funil | --full]"
---

# /ops

Painel operacional que le `.claude/ops/` e apresenta a saude da empresa.
Sem argumento mostra o resumo executivo. Com flag mostra deep dive de um dominio.

## Pre-requisitos

Verificar que `.claude/ops/` existe e tem arquivos.
Se nao existir: "Nenhum dado operacional. Os especialistas precisam popular ops/ primeiro."

## Fluxo

1. Ler TODOS os arquivos em `.claude/ops/`:
   - `accounts.yaml`
   - `tracking.yaml`
   - `campaigns.yaml`
   - `funnel.yaml`
   - `alerts.yaml`

2. Calcular freshness de cada arquivo pelo campo `# updated:` no header.
   Se um arquivo tem mais de 7 dias sem update, marcar como STALE.

3. Apresentar conforme o modo solicitado.

---

## Modo default (sem argumento): Resumo executivo

Apresentar em formato de painel. Numeros reais, zero enrolacao.

```
PAINEL OPERACIONAL — {data}

SAUDE GERAL: {CRITICO | ATENCAO | SAUDAVEL}

ALERTAS ({N} ativos)
  {icone severidade} {titulo} — {acao pendente}
  ...

TRACKING
  EMQ Purchase: {score ou "DESCONHECIDO"}
  CAPI: {status}
  Pixel split: {sim/nao}
  Freshness: {data do ultimo update}

CAMPANHAS
  Ativas: {N} | Pausadas: {N}
  Spend 7d: R${X} | ROAS 7d: {X}x | CPA 7d: R${X}
  Freshness: {data}

FUNIL
  Tripwire: R${ticket} | Core: R${ticket}
  Conversao Desafio→Escola: {X}%
  Unit economics: {instrumentado | NAO instrumentado}
  Freshness: {data}

ARQUIVOS STALE (>{7d} sem update):
  {arquivo} — owner: {owner} — ultimo update: {data} ({N} dias atras)
```

**Saude geral** se determina assim:
- CRITICO: qualquer alerta com severidade "critico" OU arquivo stale de tracking/campanhas
- ATENCAO: alertas "alto" sem critico OU arquivo stale de funil
- SAUDAVEL: sem alertas criticos/altos, todos os arquivos fresh

Apos apresentar, sugerir proximos passos baseado nos problemas:
- Se tem alertas criticos: "Resolva os alertas criticos primeiro. Spawne {owner} com /contratar ou direto."
- Se tem arquivo stale: "O arquivo {X} esta desatualizado. Spawne {owner} pra atualizar."
- Se tudo saudavel: "Operacao saudavel. Proximo passo natural: otimizar campanhas ou instrumentar unit economics."

---

## Modo `--alertas`: Deep dive em alertas

```
ALERTAS OPERACIONAIS — {data}

CRITICOS ({N}):
  [{id}] {titulo}
    Descricao: {descricao}
    Acao: {acao pendente}
    Criado por: {agente} em {data}
    Idade: {N} dias

ALTOS ({N}):
  ...

MEDIOS ({N}):
  ...

RESOLVIDOS RECENTES ({N}):
  [{id}] {titulo} — resolvido em {data}
```

---

## Modo `--tracking`: Deep dive em tracking

```
TRACKING — {data}

PIXELS:
  | Nome | ID | Status | CAPI | Ad Sets |
  |------|----|--------|------|---------|
  | ... | ... | ... | ... | ... |

PIXEL SPLIT: {status + descricao se critico}
EMQ: {score ou status}
CAPI: {mecanismo + pixel configurado}
GTM: {container + tipo de instalacao}

ACOES PENDENTES:
  - {acao 1}
  - {acao 2}
```

---

## Modo `--campanhas`: Deep dive em campanhas

```
CAMPANHAS — {data}

CONTA: {account_id}

ATIVAS ({N}):
  | Campanha | Objetivo | Pixel | Status |
  |----------|----------|-------|--------|
  | ... | ... | ... | ... |

METRICAS 7D:
  Spend: R${X} | ROAS: {X}x | CPA: R${X}
  Impressoes: {X} | Purchases: {X} | Revenue: R${X}

BENCHMARKS (historico):
  | Metrica | Melhor | Atual | Pior |
  |---------|--------|-------|------|
  | CPA | R${X} (ciclo {N}) | R${X} | R${X} |
  | ROAS frontend | {X}x | {X}x | {X}x |
  | CPM | R${X} | R${X} | R${X} |

CRIATIVOS GANHADORES:
  - {nome} — CPA R${X}, ROAS {X}x

VAZAMENTOS DE FUNIL:
  | Etapa | Taxa | Status |
  |-------|------|--------|
  | Click→LPV | {X}% | {ok/problema} |
  | LPV→Checkout | {X}% | {ok/problema} |
  | Checkout→Purchase | {X}% | {ok/problema} |

REGRAS OPERACIONAIS:
  - {regra 1}
  - {regra 2}
```

---

## Modo `--funil`: Deep dive em funil

```
FUNIL — {data}

ESTRUTURA:
  Tripwire: {produto} — R${ticket}
  Upsells: {lista com take_rate}
  Core: {produto} — R${ticket}
  High-ticket: {produto} — R${ticket}

CONVERSOES:
  Desafio→Escola: {X}% (mediana {N} dias)
  Ciclos do Desafio: {N} total
  Media vendas/ciclo: {N} | Receita media: R${X}
  Melhor ciclo: {qual} ({N} vendas)
  Ciclo atual: {qual} ({N} vendas)

UNIT ECONOMICS:
  Status: {instrumentado | nao_instrumentado}
  CPA Meta: R${X}
  ROAS frontend: {X}x
  ROAS blended estimado: {X}x
  Renewal rate: {X}% ou PENDENTE

  Pendencias:
  - {pendencia 1}
  - {pendencia 2}

AQUISICAO:
  | Canal | % |
  |-------|---|
  | Instagram organico | {X}% |
  | Anuncios | {X}% |
  | Indicacao | {X}% |
  | Outros | {X}% |

REGRA CRITICA: {regra}
```

---

## Modo `--full`: Tudo junto

Apresentar todos os deep dives em sequencia:
1. Resumo executivo (modo default)
2. Tracking
3. Campanhas
4. Funil
5. Alertas

---

## Regras

1. NUNCA inventar dados — se o campo e null ou "desconhecido", mostrar como tal
2. Freshness e critica: arquivo com >7d sem update merece destaque
3. Alertas criticos SEMPRE aparecem no topo, independente do modo
4. Numeros formatados: R$ com separador de milhar, percentuais com 1 decimal
5. Se ops/ esta vazio ou incompleto, informar quais arquivos faltam e quem deveria popular
6. Sugerir acao concreta ao final — nunca terminar com "esta tudo aqui"
