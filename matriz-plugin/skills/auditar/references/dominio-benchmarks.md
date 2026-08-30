# Métricas-âncora por domínio — operacional v5.3.0+

> Lista de métricas-âncora por domínio que `/matriz:auditar` checa contra
> benchmarks de mercado externos. Cada item tem: métrica + range esperado +
> fonte sugerida pra Stage 3 da pesquisa.

> **Importante:** ranges abaixo são REFERÊNCIA PROVÁVEL pra infoproduto BR
> de porte pequeno-médio. Stage 3 de pesquisa atualiza com benchmarks reais
> via Phase Gate ≥2 fontes. Não usar este reference como fonte da verdade —
> usar pra estruturar a pesquisa.

---

## Tráfego pago (Meta Ads / Google Ads)

```yaml
metricas_ancora_trafego:
  
  # Custos
  - cpm_meta_br_infoproduto:
      faixa_provavel: ["R$30", "R$80"]
      criterio: "fora se < R$25 ou > R$100"
      contexto_nicho:
        # Calibração empírica pós-auditoria Escola de Automação 2026-04-30:
        # nicho IA/automação BR é 1,5-3x acima do infoproduto educação genérico
        infoproduto_generico_br: ["R$15", "R$25"]
        nicho_ia_automacao_br: ["R$30", "R$80"]
      por_placement_br_2026:
        instagram_stories: ["R$30", "R$50"]
        instagram_reels: ["R$35", "R$50"]
        instagram_feed: ["R$50", "R$70"]   # placement intrinsecamente caro BR
        facebook_feed: ["R$20", "R$40"]
        facebook_stories: ["R$45", "R$60"]
      fontes: ["AdWeek 2026", "Meta For Business reports", "audit empírico Escola de Automação 2026-04-30"]

  - cpc_meta_br:
      faixa_provavel: ["R$0,50", "R$5,00"]
      criterio: "depende de objetivo (LEAD vs SALES)"

  - cpl_frio_br_infoproduto:
      faixa_provavel: ["R$6", "R$30"]
      criterio: ">R$30 = público quente baixo"

  - cac_tripwire_baixo_ticket:
      faixa_provavel: ["R$50", "R$120"]
      criterio: "tripwire R$49-99 esperado custar 1-2x o ticket"

  - cac_product_medio_ticket:
      faixa_provavel: ["R$300", "R$800"]
      criterio: "produto R$2k-5k esperado CAC 10-25% do ticket"

  - cac_high_ticket_mentoria:
      faixa_provavel: ["R$2.000", "R$5.000"]
      criterio: "mentoria R$25k+ esperado CAC 8-20% do ticket"

  # Engagement
  - ctr_meta_br_infoproduto:
      faixa_provavel: ["1.0%", "3.5%"]
      criterio: "<0.8% provável fadiga, >4% suspeito (target audience pequena)"

  - frequencia_meta:
      faixa_provavel: ["1.5", "3.0"]
      criterio: ">3.5 = saturação iminente"

  # Atribuição
  - roas_plataforma_vs_realizado_diff:
      faixa_provavel: ["10%", "25%"]
      criterio: ">25% atenção, >50% crítico (overshoot Meta sobre Hotmart)"
      fontes: ["benchmarks Meta CAPI maturity", "casos com Pixel + CAPI maduros"]

  # Compliance
  - sensitive_category_financial_compliance:
      target: "100% sem pac_relaxation OPT_IN"
      criterio: "qualquer ad com pac_relaxation OPT_IN = risco ban"

  - utm_padronizacao:
      target: "100% padrão definido (THALES_X_Y_NN ou WSIA_MMAA_TIPO_NN)"
      criterio: "<90% = quebra reconciliação"

  - v25_compliance_201005_2026:
      target: "100% campanhas em ASC v25.0+ até 2026-05-19"
      criterio: "qualquer ASC/AAC API legada após cutoff = campanha quebra"

  # Estrutura Andromeda+GEM
  - audiencias_broad:
      target: "≥80% campanhas com targeting broad (BR + idade ampla, sem interests)"
      criterio: "lookalikes manuais excessivos = pré-Andromeda"

  - learning_phase_age_estavel:
      target: "≥80% ad sets com >14d de age (estabilizados)"
      criterio: "muitos ad sets <7d = micro-otimização (anti-padrão)"

  - swap_total_criativo_30d:
      target: "<3 swaps totais por ad set por mês"
      criterio: ">5 swaps = reseta learning, anti-padrão Andromeda+GEM"
```

---

## Copy / criativo

```yaml
metricas_ancora_copy:

  - ctr_criativo_imagem:
      faixa_provavel: ["0.8%", "2.5%"]

  - ctr_criativo_video:
      faixa_provavel: ["1.0%", "4.0%"]

  - cr_landing_page_tripwire:
      faixa_provavel: ["3%", "10%"]
      criterio: "<2% LP fraca, >12% suspeito (público muito quente)"

  - cr_landing_page_high_ticket:
      faixa_provavel: ["1%", "5%"]

  - brand_voice_consistency:
      target: "100% copies passam por revisão voice.md"
      criterio: "criativo aprovado sem brand-fit check = drift"

  - hook_variants_per_creative:
      target: "≥3 variants por criativo principal"
      criterio: "1 variant = falta diversificação Andromeda"

  - asset_feed_spec_audited:
      target: "100% creatives DCO com asset_feed_spec auditado"
      criterio: "DCO sem audit = bloco de risco compliance"
```

---

## Tracking / analytics

```yaml
metricas_ancora_tracking:

  - emq_meta_capi:
      faixa_provavel: ["8.0", "10.0"]
      target: "≥8.0 (Great)"
      criterio: "<7.0 perde precisão de modelo"

  - dedup_event_id_funcional:
      target: "100% events com event_id único cross-platform (Pixel + CAPI)"

  - cobertura_capi_server_side:
      target: "≥85% events Purchase via CAPI (vs Pixel client-side)"

  - reconciliacao_diaria_diff:
      faixa_provavel: ["<10%", "<25%"]
      criterio: ">25% diff diário Meta×Hotmart = problema estrutural"

  - utm_completude:
      target: "100% leads/sales com UTM populado em todos os 5 campos"

  - cookie_consent_compliance:
      target: "100% rotas com banner CMP funcional"
```

---

## Operações / SLA

```yaml
metricas_ancora_ops:

  - sla_atendimento_tempo_resposta_p1:
      faixa_provavel: ["<1h", "<4h"]
      criterio: ">8h = SLA fora de mercado em produto pago"

  - sla_atendimento_resolucao:
      faixa_provavel: ["<24h", "<48h"]

  - taxa_reembolso_infoproduto:
      faixa_provavel: ["<5%", "<8%"]
      criterio: ">10% = problema sério (produto, expectativa, ou pagamento)"

  - bug_to_prod_time_critical:
      faixa_provavel: ["<2h", "<24h"]
      criterio: "mais de 24h pra fix de bug crítico = ops fraca"

  - incident_count_30d:
      target: "<3 incidentes severidade ≥média/mês"
      criterio: ">5 = sinal de drift operacional"
```

---

## Financeiro / fiscal

```yaml
metricas_ancora_financeiro:

  - prazo_fechamento_mensal:
      faixa_provavel: ["<10 dias", "<15 dias"]
      criterio: ">20 dias = controller atrasada"

  - reconciliacao_3_fontes_match:
      target: "100% match Hotmart × banco × DRE"
      criterio: "qualquer diff >5% = investigar"

  - shadow_tax_brasil_compliance:
      target: "0 exposição importação serviços não-resolvida"
      criterio: "valor anual >R$50k via cartão PF não-reembolsado = risco"

  - cash_runway_meses:
      faixa_provavel: ["≥3 meses", "≥6 meses"]
      criterio: "<3 meses = T2/T3 LARF, atenção crítica"

  - variance_receita_30d_vs_forecast:
      faixa_provavel: ["<10%", "<20%"]
      criterio: ">20% = forecast quebrado ou evento extraordinário"
```

---

## Atendimento / suporte

```yaml
metricas_ancora_atendimento:

  - nps_aluno_p30d:
      faixa_provavel: ["≥7.5", "≥8.5"]
      criterio: "<7.0 = problema sério com produto ou SLA"

  - first_contact_resolution_rate:
      faixa_provavel: ["≥60%", "≥75%"]

  - escalation_rate_para_thales:
      target: "<10% tickets escalam pro fundador"
      criterio: ">15% = atendimento sem autonomia, gargalo no fundador"

  - tempo_medio_atendimento:
      faixa_provavel: ["<5 min/ticket", "<15 min/ticket"]

  - csat_pos_atendimento:
      faixa_provavel: ["≥85%", "≥90%"]
```

---

## Como Stage 3 da pesquisa usa este reference

1. Auditor lê `domain` (recebido como argumento)
2. Pega lista de métricas-âncora correspondente desta reference
3. Pra cada métrica:
   - Pesquisa via `mcp__perplexity__perplexity_research` queries específicas
   - Bilingue EN+PT-BR (Lei 2 do plugin)
   - Phase Gate ≥2 fontes
   - CRAAP score nas fontes
4. Atualiza ranges com benchmarks reais encontrados (este reference é referência
   provável, pesquisa atualiza com dado fresco)
5. Reporta no relatório final fontes consultadas + score

## Atualização periódica

Este reference deve ser atualizado quando:
- Mudança de plataforma significativa (ex: Meta lança feature nova que vira
  benchmark de mercado)
- Aprendizado de auditoria revela métrica importante não listada
- Mudança regulatória relevante (ex: novo cutoff Marketing API)

Última atualização: 2026-04-29 (criação inicial v5.3.0).
