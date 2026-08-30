#!/usr/bin/env python3
"""Resolve a empresa ativa per Claude Code session.

Estratégia: subir cadeia de PPIDs até achar processo `claude`, descobrir cwd
via lsof, slugificar pra mapear ~/.claude/projects/<slug>/, pegar UUID do
jsonl mais-recente. Fallback degradado se algo falhar.

Por que não usar PPID direto: PPID quebra em vários cenários reais (tmux
teammate mode, Task subagents, MCP crashes com reparenting pra PID 1).
Issues anthropics/claude-code#52139, #28126, #51860, #33947 documentam.
A chave estável é o UUID que o Claude Code já gera e escreve em
~/.claude/projects/<slug>/<uuid>.jsonl a cada turno.
"""
from __future__ import annotations

import os
import pathlib
import subprocess
import time


def _ps_field(pid: int, field: str) -> str:
    try:
        out = subprocess.check_output(
            ["ps", "-o", f"{field}=", "-p", str(pid)],
            text=True,
            stderr=subprocess.DEVNULL,
        )
        return out.strip()
    except Exception:
        return ""


def _find_claude_pid() -> int | None:
    """Sobe a cadeia de PPIDs até achar o processo `claude` raiz.

    Continua subindo mesmo após match — pega o claude MAIS ALTO na hierarquia,
    pra evitar falso positivo em wrappers (zsh shell-snapshot tem 'claude' no
    path do snapshot file).
    """
    pid = os.getpid()
    claude_pid: int | None = None
    for _ in range(8):
        ppid_str = _ps_field(pid, "ppid")
        if not ppid_str or ppid_str in ("0", "1"):
            break
        try:
            pid = int(ppid_str)
        except ValueError:
            break
        cmd = _ps_field(pid, "command")
        if not cmd:
            continue
        argv0 = cmd.split()[0] if cmd.split() else ""
        exe_base = os.path.basename(argv0)
        # Match estrito: basename do executável == "claude" exato.
        if exe_base == "claude":
            claude_pid = pid
        # Cobre `node /path/to/claude.js` (improvável mas defensivo).
        elif exe_base == "node" and "/claude" in cmd:
            claude_pid = pid
    return claude_pid


def _claude_cwd(claude_pid: int) -> pathlib.Path | None:
    try:
        out = subprocess.check_output(
            ["lsof", "-p", str(claude_pid)],
            text=True,
            stderr=subprocess.DEVNULL,
        )
    except Exception:
        return None
    for line in out.splitlines():
        parts = line.split()
        # lsof linha de cwd: COMMAND PID USER FD TYPE DEVICE SIZE/OFF NODE NAME
        # FD field (índice 3) == "cwd"
        if len(parts) >= 9 and parts[3] == "cwd":
            return pathlib.Path(parts[-1])
    return None


def session_key() -> str:
    """Retorna chave da sessão. UUID estável se possível, fallback degradado caso contrário.

    Fallback formato `fallback-<motivo>-<discriminator>` — único por sessão
    mesmo no degradado, suficiente pra evitar colisão entre sessões paralelas
    (com leve risco de PID reuse pós-reboot que `cleanup_orphans` mitiga).
    """
    claude_pid = _find_claude_pid()
    if claude_pid is None:
        return f"fallback-noclaude-{os.getpid()}-{int(time.time())}"

    cwd = _claude_cwd(claude_pid)
    if cwd is None:
        return f"fallback-nocwd-{claude_pid}"

    slug = str(cwd).replace("/", "-")
    proj_dir = pathlib.Path.home() / ".claude" / "projects" / slug
    if not proj_dir.is_dir():
        return f"fallback-noproj-{claude_pid}"

    jsonls = sorted(
        proj_dir.glob("*.jsonl"),
        key=lambda p: p.stat().st_mtime,
        reverse=True,
    )
    if not jsonls:
        return f"fallback-empty-{claude_pid}"

    return jsonls[0].stem


def active_company_path() -> pathlib.Path | None:
    """Lê path da empresa ativa. Tenta per-session primeiro, fallback pro legado."""
    home = pathlib.Path.home()
    key = session_key()
    per_session = home / ".claude" / "empresa-ativa.d" / key
    if per_session.exists():
        return pathlib.Path(per_session.read_text().strip())

    legacy = home / ".claude" / "empresa-ativa"
    if legacy.exists():
        return pathlib.Path(legacy.read_text().strip())

    return None


if __name__ == "__main__":
    # Modo CLI pra debug: imprime a chave + path resolvido
    import json
    key = session_key()
    path = active_company_path()
    print(json.dumps({
        "session_key": key,
        "active_company_path": str(path) if path else None,
    }, indent=2, ensure_ascii=False))
