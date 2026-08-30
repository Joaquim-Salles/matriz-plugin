#!/usr/bin/env python3
"""
Gera draft de scorecard pra um cargo, extraindo fatos mecânicos do brand/
+ employees.json + prompt, e deixando slots [INFER] pro LLM completar
a inferência semântica no pipeline de /matriz:contratar.

Uso standalone (pra testar sem rodar /contratar inteiro):

  scorecard-inference.py --cargo controller
  scorecard-inference.py --cargo copywriter --prompt "copy senior pra tripwire"
  scorecard-inference.py --cargo analista-trafego --yaml

Inputs (todos opcionais exceto --cargo):
  --cargo       nome/ID do cargo (obrigatório)
  --prompt      texto que o fundador escreveu (hints extras)
  --empresa     path da empresa (default: ~/.claude/empresa-ativa)
  --json        output JSON (default)
  --yaml        output YAML (precisa pyyaml)
  --verbose     imprime debug em stderr

Output: draft YAML/JSON com seções:
  identificacao     — cargo, slug, timestamp
  fontes_lidas      — quais arquivos foram parseados
  company_profile   — fatos mecânicos de brand/ + company.md
  team_state        — agentes existentes + skills cobertas
  prompt_hints      — keywords e ênfase explícita do user
  scorecard_draft   — YAML estruturado com [INFER] nos slots semânticos

Philosophy:
  Este script NÃO faz inferência semântica (qual skills um controller
  precisa). Isso é trabalho do LLM no pipeline. O script cuida da parte
  MECÂNICA: ler arquivos, extrair estruturas conhecidas, organizar em
  template pronto pra LLM completar.

  Isso mantém o script testável, reproduzível, sem dependência de API key.
"""

import argparse
import json
import os
import re
import sys
from pathlib import Path

# Helper per-sessão (v4.5.0+) — _session_helper.py vive no mesmo dir.
sys.path.insert(0, str(Path(__file__).parent))
try:
    from _session_helper import active_company_path  # noqa: E402
except Exception:
    active_company_path = None  # type: ignore[assignment]

HOME = Path.home()

INFER_PLACEHOLDER = "[INFER_LLM]"


def log(msg: str, verbose: bool = False):
    if verbose:
        print(f"  [scorecard] {msg}", file=sys.stderr)


def resolve_empresa(arg_path: str | None, verbose: bool = False) -> Path | None:
    """Path da empresa: arg explícito → helper per-sessão → fallback legado → None."""
    if arg_path:
        p = Path(arg_path).expanduser().resolve()
        if p.exists():
            return p
        log(f"--empresa path inválido: {arg_path}", verbose)
        return None

    # Helper resolve chave per-sessão (UUID Claude Code) com fallback pro legado
    if active_company_path is not None:
        p = active_company_path()
        if p is not None and p.exists():
            log(f"empresa ativa: {p}", verbose)
            return p
    return None


def read_md_section(md_path: Path, section_regex: str) -> str:
    """Retorna o conteúdo de uma seção Markdown (busca heading regex)."""
    if not md_path.exists():
        return ""
    content = md_path.read_text(encoding="utf-8", errors="ignore")
    match = re.search(rf"^##+\s*{section_regex}.*?$(.*?)(?=^##+\s|\Z)", content, re.MULTILINE | re.DOTALL)
    return match.group(1).strip() if match else ""


def extract_company_profile(empresa: Path, verbose: bool = False) -> dict:
    """Extrai fatos de brand/*.md + company.md."""
    profile = {}
    brand_dir = empresa / ".claude" / "brand"
    company_md = empresa / ".claude" / "company.md"

    if company_md.exists():
        content = company_md.read_text(encoding="utf-8", errors="ignore")
        # frontmatter básico
        fm_match = re.search(r"^---\n(.*?)\n---", content, re.DOTALL)
        if fm_match:
            for line in fm_match.group(1).split("\n"):
                if ":" in line:
                    k, v = line.split(":", 1)
                    profile[f"company.{k.strip()}"] = v.strip().strip('"\'')
        log(f"company.md: {len(profile)} campos extraídos", verbose)

    if brand_dir.exists():
        brand_files = list(brand_dir.glob("*.md"))
        profile["brand_files_found"] = [f.name for f in brand_files]
        # Extrai chaves comuns
        stack_md = brand_dir / "stack.md"
        if stack_md.exists():
            stack_text = stack_md.read_text(encoding="utf-8", errors="ignore")
            # Extrai apenas primeira coluna de tabelas "oficiais" (seção Plataformas
            # em uso no topo). Ignora seções de legado, corpus histórico e migrações
            # — essas podem listar ferramentas que já não são usadas (corpus mentions
            # ≠ in-use). Exemplo: stack.md pode citar ActiveCampaign em "corpus interno"
            # mas a empresa nunca confirmou uso — escrever como plataforma ativa polui
            # o scorecard.
            LEGACY_MARKERS = ("legad", "corpus", "migração", "migracao", "descontinua",
                              "abandonad", "revelada pelo corpus", "histórico", "historico")
            platforms = []
            in_legacy_section = False
            for line in stack_text.splitlines():
                stripped = line.strip().lower()
                # Detecta heading — reset flag
                if stripped.startswith("## ") or stripped.startswith("### "):
                    in_legacy_section = any(mark in stripped for mark in LEGACY_MARKERS)
                    continue
                if in_legacy_section:
                    continue
                # Só captura primeira coluna de linhas de tabela (entre 1º e 2º `|`)
                if not line.lstrip().startswith("|"):
                    continue
                cells = [c.strip() for c in line.split("|")]
                if len(cells) < 3:  # linha mal-formada
                    continue
                first = cells[1].strip("*").strip()
                # Ignora separadores (linha de headers ---, headers da tabela)
                if not first or first.startswith("-") or first.startswith(":"):
                    continue
                if first.lower() in {"plataforma", "função", "status", "dono", "tool",
                                     "ferramenta", "data", "decisão", "de → para",
                                     "problema", "frequência"}:
                    continue
                if len(first) < 3:
                    continue
                # Primeira célula deve começar com letra (filtra ruído tipo ":---")
                if not re.match(r"[A-Za-z]", first):
                    continue
                platforms.append(first)
            profile["platforms_detected"] = list(dict.fromkeys(platforms))[:20]  # dedup preservando ordem, top 20

        # company.md section regimes/funil
        if company_md.exists():
            mission = read_md_section(company_md, "Missão|Mission|Propósito")
            if mission:
                profile["mission_hint"] = mission[:300]

    return profile


def extract_team_state(empresa: Path, verbose: bool = False) -> dict:
    """Lê employees.json + skills/*/SKILL.md pra mapear time + coverage atual."""
    state = {"employees": [], "skills_with_descriptions": []}
    employees_file = empresa / ".claude" / "employees.json"
    skills_dir = empresa / ".claude" / "skills"

    if employees_file.exists():
        try:
            data = json.loads(employees_file.read_text(encoding="utf-8"))
            for emp in data.get("employees", []):
                state["employees"].append({
                    "id": emp.get("id"),
                    "name": emp.get("name"),
                    "role": emp.get("role"),
                    "specialty": emp.get("specialty"),
                    "tier": emp.get("tier"),
                    "status": emp.get("status"),
                })
            log(f"employees.json: {len(state['employees'])} agentes", verbose)
        except json.JSONDecodeError as e:
            log(f"employees.json inválido: {e}", verbose)

    if skills_dir.exists():
        for skill_md in skills_dir.glob("*/SKILL.md"):
            content = skill_md.read_text(encoding="utf-8", errors="ignore")
            fm_match = re.search(r"^---\n(.*?)\n---", content, re.DOTALL)
            if fm_match:
                fm = fm_match.group(1)
                name_m = re.search(r"^name:\s*(.+)$", fm, re.MULTILINE)
                desc_m = re.search(r"^description:\s*>?\s*\n?([\s\S]*?)(?=^\w+:|\Z)", fm, re.MULTILINE)
                state["skills_with_descriptions"].append({
                    "name": name_m.group(1).strip() if name_m else skill_md.parent.name,
                    "description_summary": (desc_m.group(1).strip()[:200] if desc_m else ""),
                    "path": str(skill_md.relative_to(empresa)),
                })
        log(f"skills/: {len(state['skills_with_descriptions'])} SKILL.md lidos", verbose)

    return state


def extract_prompt_hints(prompt: str | None) -> dict:
    """Parse básico do prompt do user pra extrair ênfase, constraints."""
    if not prompt:
        return {"raw": None, "keywords": [], "priorities": [], "constraints": []}

    keywords = re.findall(r"\b[A-Za-záàâãéèêíïóôõöúüçñ]{4,}\b", prompt.lower())
    # filtra stopwords BR/EN básicas
    stopwords = {"para", "sobre", "muito", "pouco", "mais", "menos", "porque",
                 "quero", "preciso", "tenho", "algum", "alguma", "sendo",
                 "essa", "esse", "isso", "aqui", "onde", "como", "when", "what",
                 "that", "this", "with", "from", "have", "want", "need"}
    kw = [w for w in keywords if w not in stopwords]
    kw_unique = list(dict.fromkeys(kw))[:20]

    priority_patterns = [r"prioridade\s+(?:é|seria|=)\s*([^.,]+)",
                         r"foco\s+(?:em|seria)\s*([^.,]+)",
                         r"principal(?:mente)?\s+([^.,]+)"]
    priorities = []
    for pattern in priority_patterns:
        priorities += [m.strip()[:80] for m in re.findall(pattern, prompt, re.IGNORECASE)]

    constraint_patterns = [r"(?:não|nao)\s+(?:deve|pode|faz)\s+([^.,]+)",
                           r"evitar\s+([^.,]+)",
                           r"sem\s+([^.,]+)"]
    constraints = []
    for pattern in constraint_patterns:
        constraints += [m.strip()[:80] for m in re.findall(pattern, prompt, re.IGNORECASE)]

    return {
        "raw": prompt[:500],
        "keywords": kw_unique,
        "priorities": priorities[:5],
        "constraints": constraints[:5],
    }


def build_scorecard_draft(cargo: str, company: dict, team: dict, hints: dict) -> dict:
    """Monta o draft YAML com slots [INFER] pros componentes semânticos."""
    from datetime import datetime

    # Gaps vs team: lista de skills que EXISTEM hoje (LLM decide o que falta)
    existing_skill_names = [s["name"] for s in team.get("skills_with_descriptions", [])]

    return {
        "meta": {
            "cargo": cargo,
            "cargo_slug": re.sub(r"\s+", "-", cargo.lower().strip()),
            "timestamp": datetime.now().isoformat(timespec="seconds"),
            "inference_version": "3.21.0",
        },
        "sources_read": {
            "brand_files": company.get("brand_files_found", []),
            "employees_count": len(team.get("employees", [])),
            "skills_count": len(team.get("skills_with_descriptions", [])),
            "prompt_provided": hints.get("raw") is not None,
        },
        "company_profile_mechanical": company,
        "team_state_mechanical": {
            "current_agents": team.get("employees", []),
            "existing_skill_names": existing_skill_names,
        },
        "prompt_analysis_mechanical": hints,
        "scorecard_draft": {
            "_instructions": (
                "Este é um DRAFT mecânico. Slots [INFER_LLM] devem ser completados "
                "pelo LLM no pipeline de /contratar com base nas fontes acima + "
                "domain knowledge do cargo + pesquisa externa opcional."
            ),
            "core_skills": INFER_PLACEHOLDER,
            "core_skills_instructions": (
                f"LLM: liste 5-8 core skills universais do cargo '{cargo}', "
                "filtradas pelo regime/porte/setor no company_profile_mechanical. "
                "Exemplo pra controller BR Lucro Presumido: 'fechamento mensal', "
                "'DARFs trimestrais', 'eSocial + DCTFWeb', 'CPC 47 / LALUR'."
            ),
            "filtered_by_context": INFER_PLACEHOLDER,
            "filtered_by_context_instructions": (
                "LLM: extraia do company_profile_mechanical os filtros que afetam "
                "este cargo (regime tributário, porte, setor, stack, país)."
            ),
            "priority_items_from_brand": INFER_PLACEHOLDER,
            "priority_items_instructions": (
                f"LLM: lendo os brand_files listados acima, extraia 3-6 specifics "
                f"relevantes pro cargo '{cargo}' que viram priority items. "
                "Ex: 'regularizar Meta Ads cartão PF' (alerta em stack.md). "
                "Cada item: { skill, source_file, severidade, tipo }."
            ),
            "gaps_vs_team": INFER_PLACEHOLDER,
            "gaps_vs_team_instructions": (
                f"LLM: cruze as skills que um '{cargo}' precisa (derivadas acima) "
                f"contra existing_skill_names. Marque cada uma como: "
                f"'herança forte' (>70% coverage) | 'complemento' (30-70%) | "
                f"'gap' (não coberto). Liste items gap que vão pra pesquisa externa."
            ),
            "confidence": INFER_PLACEHOLDER,
            "confidence_instructions": (
                "LLM: HIGH se company_profile_mechanical rico + domain knowledge "
                "do cargo é canonical; MEDIUM se faltam brand_files ou cargo é "
                "nicho; LOW se ambos."
            ),
            "questions_for_founder": INFER_PLACEHOLDER,
            "questions_for_founder_instructions": (
                "LLM: 2-3 perguntas pro fundador VALIDAR o scorecard. "
                "Não são perguntas abertas ('o que você quer?'). "
                "São trade-offs concretos: 'prioridade #1 é X ou Y?', "
                "'tier best ou standard?', 'foco fiscal ou FP&A?'."
            ),
        },
    }


def main():
    parser = argparse.ArgumentParser(description="Scorecard inference draft")
    parser.add_argument("--cargo", required=True, help="Nome/ID do cargo (ex: controller)")
    parser.add_argument("--prompt", help="Texto do prompt original do fundador")
    parser.add_argument("--empresa", help="Path da empresa (default: ~/.claude/empresa-ativa)")
    parser.add_argument("--json", action="store_true", help="Output JSON (default)")
    parser.add_argument("--yaml", action="store_true", help="Output YAML (requer pyyaml)")
    parser.add_argument("--verbose", "-v", action="store_true")
    args = parser.parse_args()

    empresa = resolve_empresa(args.empresa, args.verbose)

    if empresa is None:
        log("aviso: nenhuma empresa ativa — company_profile vai vazio", args.verbose)
        company = {}
        team = {"employees": [], "skills_with_descriptions": []}
    else:
        log(f"empresa: {empresa}", args.verbose)
        company = extract_company_profile(empresa, args.verbose)
        team = extract_team_state(empresa, args.verbose)

    hints = extract_prompt_hints(args.prompt)
    draft = build_scorecard_draft(args.cargo, company, team, hints)

    if args.yaml:
        try:
            import yaml
            print(yaml.safe_dump(draft, allow_unicode=True, sort_keys=False))
        except ImportError:
            print("ERROR: pyyaml não instalado. Use --json ou instale pyyaml.", file=sys.stderr)
            sys.exit(2)
    else:
        print(json.dumps(draft, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
