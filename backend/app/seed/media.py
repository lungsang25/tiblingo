"""Where course media lives and which files are missing.

Media is bundled in the Flutter app; the naming rules here must match
app/lib/core/media.dart.
"""

from pathlib import Path

from app.seed.content import LESSON_SCRIPTS, SECTION_1
from app.seed.vocab import LETTERS, VOCAB, Word, letter_audio

ASSETS = Path(__file__).resolve().parents[3] / "app" / "assets"


def image_path(name: str) -> Path:
    return ASSETS / "images" / f"{name}.png"


def word_audio_path(key: str) -> Path:
    return ASSETS / "audio" / "words" / f"{key}.mp3"


def sentence_audio_path(key: str) -> Path:
    return ASSETS / "audio" / "sentences" / f"{key}.mp3"


def letter_audio_path(letter: str) -> Path:
    """A letter's recording; a letter that is also a word shares the word's."""
    return ASSETS / "audio" / f"{letter_audio(letter)}.mp3"


def _scripted_steps(u_index: int) -> list[dict]:
    return [s for (u, _, _), steps in sorted(LESSON_SCRIPTS.items()) if u == u_index for s in steps]


def course_sentence_keys() -> list[tuple[str, str]]:
    """(audio key, tibetan text) for every scripted sentence that is spoken."""
    from app.seed.builder import sentence_key

    out = []
    for u_index in range(len(SECTION_1["units"])):
        for step in _scripted_steps(u_index):
            if "sentence" in step:
                words = [VOCAB[k] for k in step["sentence"]]
                out.append((sentence_key(step["sentence"]), "་".join(w.tibetan for w in words) + "་"))
    return list(dict.fromkeys(out))


def course_word_keys() -> list[str]:
    """Every word the course uses, in the order learners meet them."""
    keys: list[str] = []
    for u_index, unit in enumerate(SECTION_1["units"]):
        for step in _scripted_steps(u_index):
            bank = [] if step["type"] == "translate_tap" else step.get("bank", [])  # English tiles
            keys += [k for k in [step.get("word"), *step.get("choices", []), *step.get("sentence", []), *bank] if k]
        keys += unit["words"]
    return list(dict.fromkeys(keys))


def course_letter_keys() -> list[str]:
    """Every letter the letter pages use, in the order learners meet them."""
    keys: list[str] = []
    for u_index in range(len(SECTION_1["units"])):
        for step in _scripted_steps(u_index):
            if step["type"] == "letter_match":
                keys += step["tibetan"]
            elif step["type"] == "listen_select":
                keys += step["letters"]
    return list(dict.fromkeys(keys))


def missing_letter_audio() -> list[tuple[str, str]]:
    """(Wylie, tibetan) of the course's letters without a recording."""
    return [(k, LETTERS[k]) for k in course_letter_keys() if not letter_audio_path(k).exists()]


def missing_media() -> tuple[list[Word], list[Word]]:
    """(words without a recording, words whose picture file is missing)."""
    words = [VOCAB[k] for k in course_word_keys()]
    no_audio = [w for w in words if not word_audio_path(w.key).exists()]
    no_image = [w for w in words if w.image and not image_path(w.image).exists()]
    return no_audio, no_image


def missing_sentence_audio() -> list[tuple[str, str]]:
    return [(k, bo) for k, bo in course_sentence_keys() if not sentence_audio_path(k).exists()]
