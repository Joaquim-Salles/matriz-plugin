## Descartar feat pendente

Acessada via Fase 0 (modo hub, opção 3).

### D1. Identificar feats pendentes

Mesmo que P1.

### D2. Escolher qual descartar

`AskUserQuestion` similar a P2:

```
Qual feat descartar? (vai reverter as mudanças no DEV)
  1. {título da entry 1}
  ...
  99. Cancelar
```

### D3. Confirmar destrutividade

`AskUserQuestion`:

```
⚠️ Vai reverter os arquivos editados dessa feat. Essa ação NÃO tem undo fácil.
Continuar?
  1. Sim, descartar
  2. Não, cancelar
```

### D4. Reverter mudanças

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz
git checkout -- {arquivo1} {arquivo2} ...
```

Usar apenas os arquivos listados pelo usuário (caso múltiplas feats pending
coexistam). Nunca fazer `git checkout .` — pode apagar trabalho legítimo.

### D5. Atualizar feedback.md

- Status 🔜 → 🗑️ descartado
- Adicionar campo `**Motivo:**` com texto livre pedido ao usuário (opcional, pode ser vazio)
- Adicionar `**Descartado em:** {data}`

### D6. Commit do descarte

Só o feedback.md muda (a reversão dos outros arquivos via `git checkout` é a
reversão do próprio working tree — não precisa commitar "nada"; o status fica
igual ao HEAD anterior).

```bash
git add matriz-plugin/docs/feedback.md
git commit -m "$(cat <<'EOF'
chore(feedback): discard pending feat — {título}

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
EOF
)"
git push origin master
```

**Bump de versão:** NÃO bumpar. Descarte não é release.

---

