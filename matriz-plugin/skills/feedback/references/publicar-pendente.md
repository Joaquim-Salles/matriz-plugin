## Publicar feat pendente

Acessada via Fase 0 (modo hub, opção 2).

### P1. Identificar feats pendentes

```bash
grep -n "^## 🔜" ${FEEDBACK_FILE}
```

Extrair título de cada entry pra usar no menu.

### P2. Escolher qual publicar

`AskUserQuestion` com lista das pendentes:

```
Qual feat publicar?
  1. {título da entry 1} (aplicada em {data})
  2. {título da entry 2} (aplicada em {data})
  ...
  99. Cancelar
```

### P3. Localizar arquivos modificados da feat

As mudanças da feat estão como **uncommitted changes** no DEV. Usar:

```bash
cd /Users/thaleslaray/code/projetos/plugins/matriz
git diff --name-only
```

Se houver múltiplas feats pending ao mesmo tempo, pode ser difícil distinguir
quais arquivos pertencem a qual feat. Nesse caso, perguntar ao usuário via
`AskUserQuestion` quais arquivos pertencem à feat selecionada.

### P4. Aplicar fluxo normal de versionamento

A partir daqui, é exatamente o fluxo das Fases 4a em diante:

- Determinar bump (feat → minor)
- Atualizar plugin.json
- Adicionar entry no CHANGELOG com `{HASH_PLACEHOLDER}`
- Atualizar feedback.md: 🔜 → ✅ + **Resolução:** commit `{HASH_PLACEHOLDER}` + **Versão:** `{NEW_VERSION}`
- Commit A (arquivos da feat + CHANGELOG + feedback.md + plugin.json)
- Capturar `HASH_A`
- Substituir `{HASH_PLACEHOLDER}` nos dois arquivos
- Commit B (changelog + feedback)
- Push

### P5. Sync & test

Mesmo da Fase 5 normal — instruir usuário a rodar `/plugin marketplace update` + `/reload-plugins`.

---

