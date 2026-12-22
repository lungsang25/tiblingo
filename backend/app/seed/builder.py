from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import Exercise, Lesson, Letter, Section, Unit, User, Word
from app.seed.content import (
    LESSON_SCRIPTS, NODE_SESSIONS, SECTION_1, SECTION_2, UNIT_NODES,
)
from app.seed.vocab import CONSONANTS, LETTERS, VOCAB, VOWELS, letter_audio
from app.services.league import create_bots

TSHEG = "་"


def _label(english: str) -> str:
    return english[:1].upper() + english[1:]


def _select_image(step: dict) -> tuple[str, str, dict]:
    word = VOCAB[step["word"]]
    choices = [VOCAB[k] for k in step["choices"]]
    assert word in choices, f"{word.key} must be one of its own choices"
    for c in choices:
        assert c.image, f"word {c.key!r} has no image in vocab.py"
    return "select_image", "Select the correct image", {
        "word": word.key,
        "tibetan": word.tibetan + TSHEG,
        "wylie": word.wylie,
        "english": word.english,
        "new_word": step.get("new_word", False),
        "audio": word.key,  # -> assets/audio/words/<key>.mp3
        "options": [
            {"word": c.key, "label": _label(c.english), "image": c.image} for c in choices
        ],
        "answer": _label(word.english),
    }


def _select_translation(step: dict) -> tuple[str, str, dict]:
    word = VOCAB[step["word"]]
    choices = [VOCAB[k] for k in step["choices"]]
    assert word in choices, f"{word.key} must be one of its own choices"
    payload = {
        "english": word.english,
        "options": [{"tibetan": c.tibetan + TSHEG, "word": c.key} for c in choices],
        "answer": word.tibetan + TSHEG,
    }
    if "speaker" in step:  # otherwise the app uses the unit's host
        payload["speaker"] = step["speaker"]
    return "select_translation", "Select the correct translation", payload


def _fill_blank(step: dict) -> tuple[str, str, dict]:
    sentence, blank, choices = step["sentence"], step["blank"], step["choices"]
    assert sentence.count(blank) == 1, "the blank word must be in the sentence once"
    assert blank in choices, "the blank word must be one of the choices"
    i = sentence.index(blank)
    payload = {
        "before": _bo_text(sentence[:i]),  # sentence text before the gap
        "after": _bo_text(sentence[i + 1:]),  # and after it
        "options": [{"tibetan": VOCAB[k].tibetan + TSHEG, "word": k} for k in choices],
        "answer": VOCAB[blank].tibetan + TSHEG,
        "sentence": _bo_text(sentence),  # shown as the correct answer
    }
    if "speaker" in step:  # otherwise the app uses the unit's host
        payload["speaker"] = step["speaker"]
    return "fill_blank", "Fill in the blank", payload


def _bo_text(keys: list[str]) -> str:
    return "".join(VOCAB[k].tibetan + TSHEG for k in keys)


def _match(step: dict) -> tuple[str, str, dict]:
    english, tibetan = step["english"], step["tibetan"]
    assert sorted(english) == sorted(tibetan), "both columns need the same words"
    assert len(set(english)) == len(english), "each word once per column"
    # listen_match: the Tibetan column is played, not shown (audio tiles).
    return step["type"], "Tap the matching pairs", {
        "english": [{"text": VOCAB[k].english, "word": k} for k in english],
        "tibetan": [{"text": VOCAB[k].tibetan + TSHEG, "word": k} for k in tibetan],
        "answer": list(english),  # pairs are matched by word key
    }


def _letter_match(step: dict) -> tuple[str, str, dict]:
    tibetan, wylie = step["tibetan"], step["wylie"]
    assert sorted(tibetan) == sorted(wylie), "both columns need the same letters"
    assert len(set(tibetan)) == len(tibetan), "each letter once per column"
    # Same payload as match; "english" is the Wylie column. "word" only pairs
    # the tiles here: a letter's recording is its "audio".
    return "letter_match", "Tap the matching pairs", {
        "english": [{"text": k, "word": k} for k in wylie],
        "tibetan": [
            {"text": LETTERS[k] + TSHEG, "word": k, "audio": letter_audio(k)} for k in tibetan
        ],
        "answer": list(wylie),
    }


def _listen_select(step: dict) -> tuple[str, str, dict]:
    letter, letters = step["letter"], step["letters"]
    assert letter in letters, f"{letter} must be one of its own boxes"
    assert len(set(letters)) == len(letters), "each letter once"
    # The speaker plays a word's recording when one is given (e.g. རེད་ for
    # "re"); the answer's box then says the same.
    sound = f"words/{VOCAB[step['word']].key}" if "word" in step else letter_audio(letter)
    return "listen_select", "What do you hear?", {
        "audio": sound,
        "options": [
            {"label": k, "audio": sound if k == letter else letter_audio(k)} for k in letters
        ],
        "answer": letter,
    }


def sentence_key(word_keys: list[str]) -> str:
    """Audio name for a sentence: its word keys joined, e.g. dpe_deb_de."""
    return "_".join(word_keys)


def _listen_tap(step: dict) -> tuple[str, str, dict]:
    sentence = [VOCAB[k] for k in step["sentence"]]
    bank = [VOCAB[k] for k in step["bank"]]
    assert all(w in bank for w in sentence), "every sentence word must be in the bank"
    payload = {
        "audio": sentence_key(step["sentence"]),  # -> assets/audio/sentences/<key>.mp3
        "english": step["english"],
        "tokens": [{"text": w.tibetan + TSHEG, "word": w.key} for w in bank],
        "answer": [w.tibetan + TSHEG for w in sentence],
    }
    if "speaker" in step:  # otherwise the app uses the unit's host
        payload["speaker"] = step["speaker"]
    if step.get("new_word"):
        payload["new_word"] = True
    if "tap_hint" in step:  # app spotlights this tile when the page opens
        key = step["tap_hint"]
        assert key in step["bank"], "tap_hint must be a bank word"
        payload["tap_hint_token"] = step["bank"].index(key)
        payload["tap_hint_meaning"] = step.get("tap_hint_meaning", VOCAB[key].english)
    return "listen_tap", "Tap what you hear", payload


def _translate_tap(step: dict) -> tuple[str, str, dict]:
    sentence = [VOCAB[k] for k in step["sentence"]]
    hints = step["hints"]
    assert all(w.key in hints for w in sentence), "every sentence word needs its meaning"
    # One meaning per word: the one it has in this sentence.
    assert all(isinstance(h, str) for h in hints.values()), "hints are one meaning each"
    answer = step["answer"]
    assert all(a in step["bank"] for a in answer), "every answer word must be in the bank"
    payload = {
        "audio": sentence_key(step["sentence"]),
        "words": [
            {"text": w.tibetan + TSHEG, "word": w.key, "hints": [hints[w.key]]}
            for w in sentence
        ],
        "tokens": list(step["bank"]),
        "answer": list(answer),
    }
    if step.get("new_word"):
        payload["new_word"] = True
    if "tap_hint" in step:  # app spotlights this word when the page opens
        payload["tap_hint_word"] = step["sentence"].index(step["tap_hint"])
    return "translate_tap", "Translate this sentence", payload


def _translate_to_bo(step: dict) -> tuple[str, str, dict]:
    answer, bank = step["answer"], step["bank"]
    assert all(bank.count(k) >= answer.count(k) for k in answer), "bank must cover the answer"
    payload = {
        "words": [
            # One meaning per word: a single word key.
            {"text": text, "hints": [VOCAB[key].tibetan + TSHEG]}
            for text, key in step["english"]
        ],
        "tokens": [{"text": VOCAB[k].tibetan + TSHEG, "word": k} for k in bank],
        "answer": [VOCAB[k].tibetan + TSHEG for k in answer],
    }
    for field in ("hard", "speaker", "pose"):
        if field in step:
            payload[field] = step[field]
    return "translate_to_bo", "Translate this sentence", payload


_SCRIPTED = {
    "select_image": _select_image,
    "select_translation": _select_translation,
    "fill_blank": _fill_blank,
    "match": _match,
    "listen_match": _match,
    "letter_match": _letter_match,
    "listen_select": _listen_select,
    "listen_tap": _listen_tap,
    "translate_tap": _translate_tap,
    "translate_to_bo": _translate_to_bo,
}


def hard_positions(steps: list[dict]) -> list[tuple[int, int] | None]:
    """For each step of one session: (n, total) among its hard pages, else None."""
    total = sum(1 for s in steps if s.get("hard"))
    out, n = [], 0
    for step in steps:
        if step.get("hard"):
            n += 1
            out.append((n, total))
        else:
            out.append(None)
    return out


def build_scripted(steps: list[dict]) -> list[tuple[str, str, dict]]:
    out = []
    for step, hard_pos in zip(steps, hard_positions(steps)):
        etype, prompt, payload = _SCRIPTED[step["type"]](step)
        prompt = step.get("prompt", prompt)
        if hard_pos:  # app shows "HARD EXERCISE (n/total)"
            payload["hard_index"], payload["hard_total"] = hard_pos
        if step.get("fix_mistakes_after"):  # app re-asks earlier misses here
            payload["fix_mistakes_after"] = True
        # The yak says this on its own page, before or after this one.
        for field in ("cheer_before", "cheer_after", "cheer_pose"):
            if field in step:
                payload[field] = step[field]
        out.append((etype, prompt, payload))
    return out


def resolve_words(unit_data: dict) -> dict:
    """Swap a unit's word keys for (tibetan, wylie, english) tuples."""
    return {**unit_data, "words": [VOCAB[k].as_tuple() for k in unit_data["words"]]}


def _guidebook(unit_data: dict) -> list[dict]:
    phrases = [
        {"tibetan": "".join(t), "wylie": None, "english": en} for t, en in unit_data["sentences"]
    ]
    vocab = [{"tibetan": bo, "wylie": wy, "english": en} for bo, wy, en in unit_data["words"]]
    return [{"title": "Key phrases", "items": phrases}, {"title": "Vocabulary", "items": vocab}]


async def seed_content(session: AsyncSession, reset: bool = False) -> bool:
    """Insert course content, letters and bots. Returns False if already seeded."""
    if reset:
        for model in (Exercise, Word, Lesson, Unit, Section, Letter):
            await session.execute(delete(model))
    elif await session.scalar(select(func.count()).select_from(Section)):
        return False

    for s_order, sdata in enumerate([SECTION_1, SECTION_2], start=1):
        section = Section(order=s_order, title=sdata["title"], description=sdata["description"])
        session.add(section)
        await session.flush()
        for u_order, udata in enumerate(sdata["units"], start=1):
            has_content = "words" in udata
            if has_content:
                udata = resolve_words(udata)
            unit = Unit(
                section_id=section.id, order=u_order, title=udata["title"],
                color=udata["color"], character_key=udata["character_key"],
                guidebook=_guidebook(udata) if has_content else [],
            )
            session.add(unit)
            await session.flush()
            if not has_content:
                continue
            for bo, wy, en in udata["words"]:
                session.add(Word(unit_id=unit.id, tibetan=bo, wylie=wy, english=en))
            for n_index, (kind, title, xp) in enumerate(UNIT_NODES):
                lesson = Lesson(
                    unit_id=unit.id, order=n_index + 1, kind=kind, title=title, xp_reward=xp,
                    sessions=NODE_SESSIONS.get(kind, 1),
                )
                session.add(lesson)
                await session.flush()
                scripts = {
                    number: build_scripted(steps)
                    for (u, n, number), steps in LESSON_SCRIPTS.items()
                    if s_order == 1 and (u, n) == (u_order - 1, n_index)
                }
                # A lesson is exactly its hand-written scripts, one per written
                # session. One with none yet has no pages: the app shows
                # "Lesson coming up" for it.
                for number, exercises in sorted(scripts.items()):
                    for e_order, (etype, prompt, payload) in enumerate(exercises, start=1):
                        session.add(Exercise(
                            lesson_id=lesson.id, session=number, order=e_order,
                            type=etype, prompt=prompt, payload=payload,
                        ))

    for i, (char, wylie) in enumerate(CONSONANTS, start=1):
        session.add(Letter(char=char, wylie=wylie, category="consonant", order=i))
    for i, (char, wylie) in enumerate(VOWELS, start=len(CONSONANTS) + 1):
        session.add(Letter(char=char, wylie=wylie, category="vowel", order=i))

    bots = await session.scalar(select(func.count()).select_from(User).where(User.is_bot))
    if not bots:
        await create_bots(session, 60)
    await session.commit()
    return True
