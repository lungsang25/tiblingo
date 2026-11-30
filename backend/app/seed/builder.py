import random
import re

from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import Exercise, Lesson, Letter, Section, Unit, User, Word
from app.seed.content import (
    CONSONANTS, LESSON_SCRIPTS, NODE_PARTS, SECTION_1, SECTION_2, UNIT_NODES, VOWELS,
)
from app.seed.vocab import VOCAB
from app.services.league import create_bots

TSHEG = "་"


def _en_tokens(sentence: str) -> list[str]:
    return re.sub(r"[?.!,]", "", sentence).split()


def _select_meaning(word, pool, rng) -> tuple[str, str, dict]:
    bo, wylie, en = word
    others = [w[2] for w in pool if w[2] != en]
    options = [en] + rng.sample(others, k=min(3, len(others)))
    rng.shuffle(options)
    return "select_meaning", "What does this mean?", {
        "tibetan": bo, "wylie": wylie, "options": options, "answer": en,
    }


def _select_tibetan(word, pool, rng) -> tuple[str, str, dict]:
    bo, wylie, en = word
    others = [w for w in pool if w[0] != bo]
    picks = [word] + rng.sample(others, k=min(2, len(others)))
    rng.shuffle(picks)
    return "select_tibetan", f"Which one of these is “{en}”?", {
        "english": en,
        "options": [{"tibetan": p[0], "wylie": p[1]} for p in picks],
        "answer": bo,
    }


def _translate(sentence, all_sentences, words, direction, rng) -> tuple[str, str, dict]:
    bo_tokens, en = sentence
    if direction == "bo_en":
        answer = _en_tokens(en)
        extra = {t for s in all_sentences for t in _en_tokens(s[1])} - set(answer)
        tokens = answer + rng.sample(sorted(extra), k=min(3, len(extra)))
        rng.shuffle(tokens)
        return "translate", "Write this in English", {
            "direction": "bo_en", "source": "".join(bo_tokens),
            "tokens": tokens, "answer": answer,
        }
    answer = list(bo_tokens)
    extra = sorted({w[0] + TSHEG for w in words} - set(answer))
    tokens = answer + rng.sample(extra, k=min(2, len(extra)))
    rng.shuffle(tokens)
    return "translate", "Write this in Tibetan", {
        "direction": "en_bo", "source": en, "tokens": tokens, "answer": answer,
    }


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
    return "listen_tap", "Tap what you hear", payload


def _translate_tap(step: dict) -> tuple[str, str, dict]:
    sentence = [VOCAB[k] for k in step["sentence"]]
    hints = step["hints"]
    assert all(w.key in hints for w in sentence), "every sentence word needs hints"
    answer = step["answer"]
    assert all(a in step["bank"] for a in answer), "every answer word must be in the bank"
    payload = {
        "audio": sentence_key(step["sentence"]),
        "words": [
            {"text": w.tibetan + TSHEG, "word": w.key, "hints": hints[w.key]} for w in sentence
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
            {"text": text, "hints": [VOCAB[k].tibetan + TSHEG for k in hint_keys]}
            for text, hint_keys in step["english"]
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
    "listen_tap": _listen_tap,
    "translate_tap": _translate_tap,
    "translate_to_bo": _translate_to_bo,
}


def build_scripted(steps: list[dict]) -> list[tuple[str, str, dict]]:
    out = []
    for step in steps:
        etype, prompt, payload = _SCRIPTED[step["type"]](step)
        if step.get("fix_mistakes_after"):  # app re-asks earlier misses here
            payload["fix_mistakes_after"] = True
        if "cheer_after" in step:  # app shows the yak saying this next
            payload["cheer_after"] = step["cheer_after"]
        out.append((etype, prompt, payload))
    return out


def resolve_words(unit_data: dict) -> dict:
    """Swap a unit's word keys for (tibetan, wylie, english) tuples."""
    return {**unit_data, "words": [VOCAB[k].as_tuple() for k in unit_data["words"]]}


def build_exercises(unit_data: dict, node_index: int, rng: random.Random) -> list[tuple[str, str, dict]]:
    words = unit_data["words"]
    sentences = unit_data["sentences"]
    kind = UNIT_NODES[node_index][0]
    lesson_nodes = [i for i, n in enumerate(UNIT_NODES) if n[0] == "lesson"]
    out = []
    if kind == "lesson":
        k = lesson_nodes.index(node_index)
        group = words[k * 3:(k + 1) * 3] or words[:3]
        for w in group:
            out.append(_select_meaning(w, words, rng))
        out.append(_select_tibetan(group[0], words, rng))
        out.append(_translate(sentences[k % len(sentences)], sentences, words, "bo_en", rng))
        out.append(_translate(sentences[(k + 1) % len(sentences)], sentences, words, "en_bo", rng))
    elif kind == "practice":
        for w in rng.sample(words, k=2):
            out.append(_select_meaning(w, words, rng))
        out.append(_select_tibetan(rng.choice(words), words, rng))
        s1, s2 = rng.sample(sentences, k=2)
        out.append(_translate(s1, sentences, words, "bo_en", rng))
        out.append(_translate(s2, sentences, words, "en_bo", rng))
    elif kind == "review":
        for w in rng.sample(words, k=3):
            out.append(_select_meaning(w, words, rng))
        for w in rng.sample(words, k=2):
            out.append(_select_tibetan(w, words, rng))
        for i, s in enumerate(sentences[:3]):
            out.append(_translate(s, sentences, words, "bo_en" if i % 2 == 0 else "en_bo", rng))
    return out  # chest: no exercises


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

    rng = random.Random(42)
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
                    parts=NODE_PARTS.get(kind, 1),
                )
                session.add(lesson)
                await session.flush()
                scripts = {
                    part: build_scripted(steps)
                    for (u, n, part), steps in LESSON_SCRIPTS.items()
                    if s_order == 1 and (u, n) == (u_order - 1, n_index)
                }
                # A hand-written lesson is exactly its scripts, one per written
                # part; the rest get generated drills until they are written.
                generated = build_exercises(udata, n_index, rng)
                for part, exercises in sorted((scripts or {1: generated}).items()):
                    for e_order, (etype, prompt, payload) in enumerate(exercises, start=1):
                        session.add(Exercise(
                            lesson_id=lesson.id, part=part, order=e_order,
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
