"""Course content integrity: every word key resolves and every picture exists."""

import random

import pytest

from app.seed.builder import build_exercises, build_scripted, resolve_words
from app.seed.content import LESSON_SCRIPTS, NODE_PARTS, SECTION_1, UNIT_NODES
from app.seed.media import ASSETS, missing_media
from app.seed.vocab import VOCAB


def test_unit_words_are_in_catalog():
    for unit in SECTION_1["units"]:
        unknown = [k for k in unit["words"] if k not in VOCAB]
        assert not unknown, f"{unit['title']}: unknown word keys {unknown}"


def test_lesson_scripts_build():
    for (u_index, node_index, part), steps in LESSON_SCRIPTS.items():
        assert u_index < len(SECTION_1["units"]) and node_index < len(UNIT_NODES)
        assert 1 <= part <= NODE_PARTS.get(UNIT_NODES[node_index][0], 1)
        assert steps, f"{(u_index, node_index, part)} has no pages"
        for etype, prompt, payload in build_scripted(steps):
            assert prompt and payload["answer"]
            if etype == "listen_tap":
                texts = [t["text"] for t in payload["tokens"]]
                assert all(a in texts for a in payload["answer"])
            if etype == "translate_tap":
                assert all(a in payload["tokens"] for a in payload["answer"])


def test_generated_lessons_build():
    rng = random.Random(0)
    for unit in SECTION_1["units"]:
        for n in range(len(UNIT_NODES)):
            build_exercises(resolve_words(unit), n, rng)


@pytest.mark.skipif(not ASSETS.exists(), reason="app assets not in this checkout")
def test_pictures_exist():
    _, no_image = missing_media()
    assert not no_image, f"missing pictures: {[w.image for w in no_image]}"
