"""Page numbers for the hand-written lesson pages, and a listing of them.

A page's number is its place in the course: pages are counted 1, 2, 3... in
play order through every session of every lesson in LESSON_SCRIPTS. Nothing
stores the numbers, so adding, removing or moving a page renumbers the pages
after it.

    python -m app.seed.pages        list every page with its number
"""

from app.seed.content import LESSON_SCRIPTS, NODE_SESSIONS, SECTION_1, UNIT_NODES
from app.seed.vocab import VOCAB

TSHEG = "་"

Key = tuple[int, int, int]  # (unit index, node index, session), as in LESSON_SCRIPTS


def numbered_pages() -> list[tuple[int, Key, dict]]:
    """Every scripted page as (number, script key, step), in play order."""
    ordered = [(key, step) for key in sorted(LESSON_SCRIPTS) for step in LESSON_SCRIPTS[key]]
    return [(n, key, step) for n, (key, step) in enumerate(ordered, start=1)]


def _bo(keys: list[str]) -> str:
    return "".join(VOCAB[k].tibetan + TSHEG for k in keys)


def _en(key: str) -> str:
    return VOCAB[key].english


def describe(step: dict) -> str:
    """One line saying what the page asks and its answer."""
    t = step["type"]
    if t == "select_image":
        line = f"Select the correct image: {_bo([step['word']])} -> {_en(step['word'])}"
    elif t == "listen_tap":
        line = f"Tap what you hear: {_bo(step['sentence'])} ({step['english']})"
    elif t == "translate_tap":
        line = f"Translate: {_bo(step['sentence'])} -> {' '.join(step['answer'])}"
    elif t == "translate_to_bo":
        english = " ".join(word for word, _ in step["english"])
        line = f"Translate: {english} -> {_bo(step['answer'])}"
    elif t == "select_translation":
        line = f"Select the correct translation: {_en(step['word'])} -> {_bo([step['word']])}"
    elif t == "match":
        line = "Tap the matching pairs: " + ", ".join(
            f"{_en(k)}={_bo([k])}" for k in step["english"]
        )
    else:
        line = t
    tags = [
        label
        for field, label in (
            ("new_word", "NEW WORD"),
            ("hard", "HARD"),
            ("fix_mistakes_after", "then fix mistakes"),
            ("cheer_after", "then cheer"),
        )
        if step.get(field)
    ]
    if "cheer_before" in step:
        line = f"(yak: {step['cheer_before']!r}) " + line
    return line + (f"  [{', '.join(tags)}]" if tags else "")


def main() -> None:
    current = None
    for n, (unit, node, session), step in numbered_pages():
        if (unit, node, session) != current:
            current = (unit, node, session)
            unit_title = SECTION_1["units"][unit]["title"]
            node_title = UNIT_NODES[node][1]
            total = NODE_SESSIONS.get(UNIT_NODES[node][0], 1)
            print(f"\nUnit {unit + 1} ({unit_title}) · {node_title} · Session {session} of {total}")
        print(f"  #{n:<3} {describe(step)}")


if __name__ == "__main__":
    main()
