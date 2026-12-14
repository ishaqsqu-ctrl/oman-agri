"""Copy the advisor's system prompt from docs/design_3.3_advisor.md (the one
place the owner reviews it) into supabase/functions/advisor/prompt.json.

    python3 tools/sync_advisor_prompt.py          # write
    python3 tools/sync_advisor_prompt.py --check  # exit 1 if out of sync
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOC = ROOT / "docs" / "design_3.3_advisor.md"
OUT = ROOT / "supabase" / "functions" / "advisor" / "prompt.json"
START, END = "<!-- PROMPT START -->", "<!-- PROMPT END -->"


def prompt_from_doc() -> str:
    text = DOC.read_text(encoding="utf-8")
    return text.split(START, 1)[1].split(END, 1)[0].strip()


def rendered() -> str:
    return json.dumps({"system": prompt_from_doc()}, ensure_ascii=False, indent=2) + "\n"


def main() -> int:
    if "--check" in sys.argv:
        ok = OUT.exists() and OUT.read_text(encoding="utf-8") == rendered()
        print("in sync" if ok else "OUT OF SYNC: run python3 tools/sync_advisor_prompt.py")
        return 0 if ok else 1
    OUT.write_text(rendered(), encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
