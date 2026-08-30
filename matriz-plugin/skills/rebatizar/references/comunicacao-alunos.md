# Fase 10 — Comunicação aos alunos

Gera template de mensagem pro grupo de alunos do Programa de Aceleração explicando a mudança. **Não envia automaticamente** — fundador valida e envia manualmente (regra: comunicação humana é decisão humana).

## Por que importa

Alunos têm comandos `/matriz:X` na memória muscular. Sem comunicação, vão tentar `/matriz:admin` na próxima sessão e não vai funcionar. Mensagem clara + 2 passos pra resolver evita 20 mensagens individuais "tá quebrado, ajuda".

## Template (padrão)

Salvar em `~/Downloads/comunicado-matriz-2026-04-29.txt`:

```
🔄 Plugin renomeado: /matriz: → /matriz:

Galera, aplicamos uma mudança importante hoje no plugin do Programa de
Aceleração: ele foi renomeado de "empresa" pra "matriz".

POR QUÊ?
O nome "empresa" ficou apertado pro escopo atual — o plugin organiza tanto
empresas comerciais quanto a vida pessoal de cada um (EUpresas). "Matriz"
captura melhor essa ideia de comando central com várias unidades operando
debaixo do mesmo guarda-chuva.

O QUE MUDA NA PRÁTICA?
- Comandos: /matriz:admin → /matriz:admin (todos os 20)
- Marketplace: thaleslaray-matriz → thaleslaray-matriz
- Versão: 4.6.0 → 5.0.0 (major bump por ser breaking)

O QUE EU PRECISO FAZER?
1. /plugin marketplace update thaleslaray-matriz
2. /reload-plugins (ou reinicia o Claude Code)

Pronto. Suas empresas, EUpresas, contratações, ops — tudo continua igual.
Só o NAMESPACE mudou.

DETALHE TÉCNICO IMPORTANTE
Pelos próximos 30 dias, ~/.claude/empresa-ativa funciona como symlink pra
matriz-ativa. Sessões que abriram antes do rename continuam funcionando.

DÚVIDAS?
Manda no grupo. Ou roda /matriz:feedback se achou bug.

Bem-vindos à Matriz. 🎯
```

## Variantes

### Versão curta (WhatsApp/Telegram)

```
🔄 Plugin atualizado: empresa → matriz (v5.0.0)

Rodem:
1. /plugin marketplace update thaleslaray-matriz
2. /reload-plugins

Tudo continua igual, só os comandos viram /matriz:X.
Detalhes completos no e-mail.
```

### Versão técnica (alunos avançados)

```
v5.0.0 BREAKING — namespace rename

- name: empresa → matriz (plugin.json)
- /matriz:* → /matriz:* (20 skills)
- thaleslaray-matriz → thaleslaray-matriz (marketplace ID)
- ~/.claude/empresa-ativa mantido como symlink (compat 30d)

Migration:
$ /plugin marketplace update thaleslaray-matriz
$ /reload-plugins

Changelog completo: github.com/thaleslaray/matriz/blob/master/CHANGELOG.md#500
```

## Fluxo de geração

```bash
cat > ~/Downloads/comunicado-matriz-$(date +%Y-%m-%d).txt <<'EOF'
[template padrão acima]
EOF

cat > ~/Downloads/comunicado-matriz-curto.txt <<'EOF'
[template curto acima]
EOF

echo "✓ Comunicados gerados em ~/Downloads/"
echo ""
echo "Sugestão de envio:"
echo "  1. Email pro Programa: usar versão padrão"
echo "  2. WhatsApp do grupo: versão curta"
echo "  3. Twitter/LinkedIn (se for público): versão padrão adaptada"
```

## HITL

```
✓ Comunicado gerado em ~/Downloads/comunicado-matriz-2026-04-29.txt

Você revisa e envia manualmente. Posso:
  1. Mostrar o texto agora pra você revisar
  2. Abrir o arquivo no editor padrão
  3. Pular — você lida com isso quando tiver tempo
```

## NÃO fazer

- ❌ Enviar automaticamente via WhatsApp MCP — comunicação massiva é decisão humana
- ❌ Postar em redes sociais sem revisão — mesmo motivo
- ❌ Pegar lista de contatos pra mass mail — fundador define audiência

## Quando NÃO gerar comunicado

- Plugin é só pessoal, nenhum aluno usa: pular fase com `--skip-comm` ou similar
- Fundador prefere comunicar do próprio jeito: oferecer skip
- Migração foi feita em horário privado, vai comunicar amanhã: salvar template e parar
