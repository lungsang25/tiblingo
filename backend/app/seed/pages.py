"""Page numbers for the hand-written lesson pages, and a listing of them.

A page's number is its place in the course: pages are counted 1, 2, 3... in
play order through every session of every lesson in LESSON_SCRIPTS. Nothing
stores the numbers, so adding, removing or moving a page renumbers the pages
after it.

    python -m app.seed.pages          list every page with its number
    python -m app.seed.pages --write  also rewrite LESSON_PAGES.md (the same list,
                                      for reading in the editor; a test fails
                                      when it is out of date)
"""

from pathlib import Path

from app.seed.builder import hard_positions
from app.seed.content import LESSON_SCRIPTS, NODE_SESSIONS, SECTION_1, UNIT_NODES
from app.seed.vocab import LETTERS, VOCAB

TSHEG = "་"

Key = tuple[int, int, int]  # (unit index, node index, session), as in LESSON_SCRIPTS


def numbered_pages() -> list[tuple[int, Key, dict]]:
    """Every scripted page as (number, script key, step), in play order."""
    ordered = [(key, step) for key in sorted(LESSON_SCRIPTS) for step in LESSON_SCRIPTS[key]]
    return [(n, key, step) for n, (key, step) in enumerate(ordered, start=1)]


def _hard_pos(key: Key, step: dict) -> tuple[int, int] | None:
    steps = LESSON_SCRIPTS[key]
    return hard_positions(steps)[next(i for i, s in enumerate(steps) if s is step)]


def _bo(keys: list[str]) -> str:
    return "".join(VOCAB[k].tibetan + TSHEG for k in keys)


def _en(key: str) -> str:
    return VOCAB[key].english


def describe(step: dict, hard_pos: tuple[int, int] | None = None) -> str:
    """One line saying what the page asks and its answer.

    hard_pos is (n, total) among the session's hard pages, shown as "HARD n/total".
    """
    t = step["type"]
    if t == "select_image":
        line = f"Select the correct image: {_bo([step['word']])} -> {_en(step['word'])}"
    elif t == "listen_tap":
        line = f"Tap what you hear: {_bo(step['sentence'])} ({step['english']})"
    elif t == "translate_tap":
        line = f"Translate: {_bo(step['sentence'])} -> {' '.join(step['answer'])}"
    elif t == "translate_to_bo":
        english = " ".join(word for word, _ in step["english"])
        title = step.get("prompt", "Translate:")
        line = f"{title} {english} -> {_bo(step['answer'])}"
    elif t == "fill_blank":
        gapped = ["___" if k == step["blank"] else _bo([k]) for k in step["sentence"]]
        line = f"Fill in the blank: {''.join(gapped)} -> {_bo([step['blank']])}"
    elif t == "select_translation":
        line = f"Select the correct translation: {_en(step['word'])} -> {_bo([step['word']])}"
    elif t == "match":
        line = "Tap the matching pairs: " + ", ".join(
            f"{_en(k)}={_bo([k])}" for k in step["english"]
        )
    elif t == "listen_match":
        line = "Tap the matching pairs (audio): " + ", ".join(
            f"{_bo([k])}={_en(k)}" for k in step["tibetan"]
        )
    elif t == "letter_match":
        line = "Tap the matching pairs (letters): " + ", ".join(
            f"{LETTERS[k]}{TSHEG}={k}" for k in step["tibetan"]
        )
    elif t == "listen_select":
        letter = step["letter"]
        heard = _bo([step["word"]]) if "word" in step else LETTERS[letter] + TSHEG
        line = f"What do you hear? {heard} -> {letter}"
    else:
        line = t
    tags = [
        label
        for field, label in (
            ("new_word", "NEW WORD"),
            ("hard", f"HARD {hard_pos[0]}/{hard_pos[1]}" if hard_pos else "HARD"),
            ("fix_mistakes_after", "then fix mistakes"),
            ("cheer_after", f"then cheer: {step.get('cheer_after', '').splitlines()[0]}"
             if step.get("cheer_after") else ""),
        )
        if step.get(field)
    ]
    if "cheer_before" in step:
        line = f"(yak: {step['cheer_before']!r}) " + line
    return line + (f"  [{', '.join(tags)}]" if tags else "")


LIST_FILE = Path(__file__).resolve().parents[3] / "LESSON_PAGES.md"


def markdown() -> str:
    """The page list as a markdown document, grouped by session."""
    lines = [
        "# Lesson pages",
        "",
        "Generated from `backend/app/seed/content.py`: do not edit by hand. After changing",
        "lesson pages, refresh it with `python -m app.seed.pages --write` (from `backend/`).",
        "Page numbers count 1, 2, 3... in play order across all sessions, so adding,",
        "removing or moving a page renumbers the pages after it.",
    ]
    current = None
    for n, (unit, node, session), step in numbered_pages():
        if (unit, node, session) != current:
            current = (unit, node, session)
            total = NODE_SESSIONS.get(UNIT_NODES[node][0], 1)
            lines += [
                "",
                f"## Unit {unit + 1} ({SECTION_1['units'][unit]['title']}) · "
                f"{UNIT_NODES[node][1]} · Session {session} of {total}",
                "",
                "| # | Page |",
                "|---|---|",
            ]
        lines.append(f"| {n} | {describe(step, _hard_pos((unit, node, session), step)).replace('|', '/')} |")
    lines += ["", "Lessons not listed have no pages yet and show \"Lesson coming up\".", ""]
    return "\n".join(lines)


def main() -> None:
    import sys

    if "--write" in sys.argv[1:]:
        LIST_FILE.write_text(markdown(), encoding="utf-8")
        print(f"wrote {LIST_FILE}")
    current = None
    for n, (unit, node, session), step in numbered_pages():
        if (unit, node, session) != current:
            current = (unit, node, session)
            unit_title = SECTION_1["units"][unit]["title"]
            node_title = UNIT_NODES[node][1]
            total = NODE_SESSIONS.get(UNIT_NODES[node][0], 1)
            print(f"\nUnit {unit + 1} ({unit_title}) · {node_title} · Session {session} of {total}")
        print(f"  #{n:<3} {describe(step, _hard_pos((unit, node, session), step))}")


if __name__ == "__main__":
    main()
