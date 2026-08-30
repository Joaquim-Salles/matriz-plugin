#!/usr/bin/env python3
"""
Checa se brand/ da empresa ativa está rico o suficiente pra sustentar uma
contratação scorecard-first. Fonte única da heurística de readiness.

Usado por:
- /matriz:contexto Step 8d (pós-ingestão, sinaliza readiness)
- /matriz:contratar Stage PRE (checa antes do briefing, sugere /contexto se raso)
- Futuramente: /matriz:diagnostico, /matriz:status

Heurística (pilares aplicáveis + materiais):
- Pilares totais: voice.md, audience.md, products.md, stack.md
- Em `scope: personal` (EUpresa), audience e products são marcados N/A por design
  (EUpresa não vende, não tem oferta — esses pilares não fazem sentido).
- Pilar "coberto" = arquivo existe + conteúdo ≥10 linhas úteis (descontando frontmatter)
- Materiais ativos = entries com `status: active` no manifest.yaml do /contexto

Status de readiness (calculado sobre pilares APLICÁVEIS):
- pronto   — todos os pilares aplicáveis cobertos + ≥2 materiais ativos
- quase    — N-1 pilares aplicáveis cobertos OU (todos + <2 materiais)
- raso     — <N-1 pilares aplicáveis cobertos
  (onde N = pilares aplicáveis: 4 em commercial, 2 em personal)

Recomendação varia por caller:
- /contexto: mostra status pós-ingestão + bridge pro /contratar se "pronto"
- /contratar: se "raso", sugerir /contexto ANTES; se "quase", avisa gap; se "pronto", segue

Uso standalone:
  check-brand-readiness.py                        # empresa ativa via ~/.claude/empresa-ativa
  check-brand-readiness.py --empresa /path/to/co  # explicita empresa
  check-brand-readiness.py --json                 # JSON (default)
  check-brand-readiness.py --markdown             # human-readable

Output JSON schema:
  {
    "empresa_path": str,
    "scope": "commercial" | "personal",
    "pilares": {
      "voice":    {"exists": bool, "lines_useful": int, "ok": bool, "applicable": bool},
      "audience": {"exists": bool, "lines_useful": int, "ok": bool, "applicable": bool},
      "products": {"exists": bool, "lines_useful": int, "ok": bool, "applicable": bool},
      "stack":    {"exists": bool, "lines_useful": int, "ok": bool, "applicable": bool}
    },
    "pilares_ok": int,            # cobertos entre os aplicáveis
    "pilares_aplicaveis": int,    # 4 em commercial, 2 em personal
    "pilares_total": 4,           # mantido pra compatibilidade
    "materiais_ativos": int,
    "status": "pronto" | "quase" | "raso",
    "recommendation": str,
    "missing_or_thin": [str]      # lista de pilares aplicáveis faltando/rasos
  }
"""

import argparse
import json
import sys
from pathlib import Path

# Helper per-sessão (v4.5.0+) — _session_helper.py vive no mesmo dir.
sys.path.insert(0, str(Path(__file__).parent))
try:
    from _session_helper import active_company_path  # noqa: E402
except Exception:
    active_company_path = None  # type: ignore[assignment]

HOME = Path.home()

PILARES = ["voice", "audience", "products", "stack"]
MIN_LINES_USEFUL = 10  # linhas descontando frontmatter/linhas vazias

# Pilares marcados N/A por scope (não fazem sentido naquele modelo de empresa).
# Personal (EUpresa): audience e products são conceitos comerciais — EUpresa
# não vende nem tem oferta. Marcados N/A em vez de "faltando".
NA_BY_SCOPE = {
    "personal": {"audience", "products"},
    "commercial": set(),
}


def resolve_empresa(explicit: str | None) -> Path:
    """Resolve path da empresa ativa. explicit > helper per-sessão > fallback legado."""
    if explicit:
        p = Path(explicit).expanduser().resolve()
        if not p.exists():
            print(f"ERROR: path não existe: {p}", file=sys.stderr)
            sys.exit(2)
        return p

    if active_company_path is None:
        print(
            "ERROR: _session_helper indisponível. Use /matriz:admin pra setar empresa ativa.",
            file=sys.stderr,
        )
        sys.exit(2)

    p = active_company_path()
    if p is None:
        print(
            "ERROR: nenhuma empresa ativa encontrada (per-sessão nem legado). Use /matriz:admin.",
            file=sys.stderr,
        )
        sys.exit(2)

    p = p.expanduser().resolve()
    if not p.exists():
        print(f"ERROR: empresa ativa aponta pra path inexistente: {p}", file=sys.stderr)
        sys.exit(2)
    return p


def detect_scope(empresa_path: Path) -> str:
    """Lê `scope` do frontmatter de .claude/company.md. Default: commercial.

    Regex simples evita dependência em PyYAML. Procura linha tipo `scope: personal`
    dentro do frontmatter (entre os dois `---`). Qualquer valor != "personal"
    (incluindo ausência ou frontmatter mal-formado) cai pra "commercial".
    """
    company_md = empresa_path / ".claude" / "company.md"
    if not company_md.exists():
        return "commercial"
    try:
        content = company_md.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return "commercial"

    lines = content.splitlines()
    if not lines or lines[0].strip() != "---":
        return "commercial"

    # Lê até o segundo --- ou EOF
    for line in lines[1:]:
        stripped = line.strip()
        if stripped == "---":
            break
        if stripped.startswith("scope:"):
            value = stripped.split(":", 1)[1].strip().strip('"').strip("'")
            if value == "personal":
                return "personal"
            return "commercial"
    return "commercial"


def count_useful_lines(path: Path) -> int:
    """Conta linhas do arquivo descontando frontmatter YAML e linhas vazias."""
    if not path.exists():
        return 0
    try:
        content = path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return 0

    lines = content.splitlines()

    # Pula frontmatter YAML (entre dois ---)
    if lines and lines[0].strip() == "---":
        try:
            end_idx = next(i for i in range(1, len(lines)) if lines[i].strip() == "---")
            lines = lines[end_idx + 1:]
        except StopIteration:
            pass  # frontmatter mal-formado, mantém tudo

    # Conta só linhas não-vazias e não-apenas-comentário
    useful = [l for l in lines if l.strip() and not l.strip().startswith("<!--")]
    return len(useful)


def check_pilar(brand_dir: Path, nome: str, applicable: bool) -> dict:
    """Retorna estado do pilar individual.

    `applicable=False` indica pilar marcado N/A pelo scope (ex: audience/products
    em scope: personal). Pilar N/A é avaliado normalmente (existe? quantas linhas?)
    mas NÃO conta como faltando — `ok` fica False mas `applicable` sinaliza que
    isso é por design, não por gap.
    """
    path = brand_dir / f"{nome}.md"
    exists = path.exists()
    lines = count_useful_lines(path) if exists else 0
    return {
        "exists": exists,
        "lines_useful": lines,
        "ok": exists and lines >= MIN_LINES_USEFUL,
        "applicable": applicable,
    }


def count_active_materials(context_dir: Path) -> int:
    """Conta entries com status: active em manifest.yaml do /contexto."""
    manifest = context_dir / "manifest.yaml"
    if not manifest.exists():
        return 0
    try:
        content = manifest.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return 0
    # Contagem simples por grep — evita dependência em PyYAML.
    return content.count("status: active")


def classify(pilares_ok: int, pilares_aplicaveis: int, materiais: int) -> tuple[str, str]:
    """Retorna (status, recommendation), calculado sobre pilares APLICÁVEIS.

    Em commercial, pilares_aplicaveis = 4 (lógica original preservada).
    Em personal, pilares_aplicaveis = 2 (voice + stack — audience/products N/A).
    """
    if pilares_ok == pilares_aplicaveis and materiais >= 2:
        return (
            "pronto",
            f"Brand/ cobre os {pilares_aplicaveis} pilares aplicáveis com materiais ativos. "
            "Pronto pra /matriz:contratar — scorecard-inference vai produzir output específico da empresa."
        )
    if pilares_ok >= max(pilares_aplicaveis - 1, 1):
        return (
            "quase",
            f"Brand/ cobre {pilares_ok}/{pilares_aplicaveis} pilares aplicáveis mas pode sair incompleto. "
            "Considere rodar /matriz:contexto com material relevante antes de contratar, "
            "especialmente se o cargo novo depende do pilar faltando."
        )
    return (
        "raso",
        f"Brand/ está raso demais ({pilares_ok}/{pilares_aplicaveis}) pra sustentar scorecard-first. "
        "RECOMENDADO rodar /matriz:contexto ANTES de /matriz:contratar — caso contrário "
        "o scorecard-inference vai produzir output genérico e a contratação vai inventar "
        "contexto que não existe."
    )


def run(empresa_path: Path) -> dict:
    brand_dir = empresa_path / ".claude" / "brand"
    context_dir = empresa_path / ".claude" / "context"

    scope = detect_scope(empresa_path)
    na_set = NA_BY_SCOPE.get(scope, set())

    pilares_result = {
        nome: check_pilar(brand_dir, nome, applicable=(nome not in na_set))
        for nome in PILARES
    }
    pilares_aplicaveis = sum(1 for p in pilares_result.values() if p["applicable"])
    pilares_ok = sum(1 for p in pilares_result.values() if p["applicable"] and p["ok"])
    materiais = count_active_materials(context_dir)

    status, recommendation = classify(pilares_ok, pilares_aplicaveis, materiais)

    missing_or_thin = [
        nome for nome, info in pilares_result.items()
        if info["applicable"] and not info["ok"]
    ]

    return {
        "empresa_path": str(empresa_path),
        "scope": scope,
        "pilares": pilares_result,
        "pilares_ok": pilares_ok,
        "pilares_aplicaveis": pilares_aplicaveis,
        "pilares_total": len(PILARES),
        "materiais_ativos": materiais,
        "status": status,
        "recommendation": recommendation,
        "missing_or_thin": missing_or_thin,
    }


def main():
    parser = argparse.ArgumentParser(description="Check brand/ readiness pra contratação")
    parser.add_argument("--empresa", help="Path da empresa (default: ~/.claude/empresa-ativa)")
    parser.add_argument("--json", action="store_true", help="Output JSON (default)")
    parser.add_argument("--markdown", action="store_true", help="Output markdown human-readable")
    args = parser.parse_args()

    empresa_path = resolve_empresa(args.empresa)
    result = run(empresa_path)

    if args.markdown:
        status_icon = {"pronto": "🎯", "quase": "⚠️", "raso": "🚨"}[result["status"]]
        print(f"## {status_icon} Brand/ readiness: **{result['status'].upper()}**\n")
        print(f"Empresa: `{result['empresa_path']}`")
        print(f"Scope: `{result['scope']}`\n")
        print(
            f"**Pilares cobertos:** {result['pilares_ok']}/{result['pilares_aplicaveis']} "
            f"aplicáveis (de {result['pilares_total']} totais)"
        )
        for nome, info in result["pilares"].items():
            if not info["applicable"]:
                icon = "ℹ️"
                status = f"n/a por design (scope: {result['scope']})"
            elif info["ok"]:
                icon = "✅"
                status = "ok"
            elif info["exists"]:
                icon = "⚠️"
                status = "raso"
            else:
                icon = "❌"
                status = "ausente"
            print(f"  {icon} `brand/{nome}.md` — {info['lines_useful']} linhas úteis ({status})")
        print(f"\n**Materiais ativos no manifest:** {result['materiais_ativos']}")
        print(f"\n**Recomendação:** {result['recommendation']}")
    else:
        print(json.dumps(result, indent=2, ensure_ascii=False))

    # Exit code semântico: 0 = pronto, 1 = quase, 2 = raso
    # Shell scripts podem usar `if check-brand-readiness.py; then ...`
    exit_code = {"pronto": 0, "quase": 1, "raso": 2}[result["status"]]
    sys.exit(exit_code)


if __name__ == "__main__":
    main()
