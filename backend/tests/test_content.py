"""Course content integrity: every word key resolves and every picture exists."""

import pytest

from app.seed.builder import build_scripted
from app.seed.content import LESSON_SCRIPTS, NODE_SESSIONS, SECTION_1, UNIT_NODES
from app.seed.media import ASSETS, missing_media
from app.seed.vocab import VOCAB


def test_unit_words_are_in_catalog():
    for unit in SECTION_1["units"]:
        unknown = [k for k in unit["words"] if k not in VOCAB]
        assert not unknown, f"{unit['title']}: unknown word keys {unknown}"


def test_lesson_scripts_build():
    for (u_index, node_index, session), steps in LESSON_SCRIPTS.items():
        assert u_index < len(SECTION_1["units"]) and node_index < len(UNIT_NODES)
        assert 1 <= session <= NODE_SESSIONS.get(UNIT_NODES[node_index][0], 1)
        assert steps, f"{(u_index, node_index, session)} has no pages"
        for etype, prompt, payload in build_scripted(steps):
            assert prompt and payload["answer"]
            if etype == "listen_tap":
                texts = [t["text"] for t in payload["tokens"]]
                assert all(a in texts for a in payload["answer"])
            if etype == "translate_tap":
                assert all(a in payload["tokens"] for a in payload["answer"])


@pytest.mark.skipif(not ASSETS.exists(), reason="app assets not in this checkout")
def test_pictures_exist():
    _, no_image = missing_media()
    assert not no_image, f"missing pictures: {[w.image for w in no_image]}"



def test_pages_are_numbered_in_play_order():
    from app.seed.pages import numbered_pages

    pages = numbered_pages()
    assert [n for n, *_ in pages] == list(range(1, len(pages) + 1))
    in_order = [step for key in sorted(LESSON_SCRIPTS) for step in LESSON_SCRIPTS[key]]
    assert [step for *_, step in pages] == in_order


def test_tapped_words_show_one_meaning():
    for (u_index, node_index, session), steps in LESSON_SCRIPTS.items():
        for etype, _, payload in build_scripted(steps):
            for word in payload.get("words", []):
                assert len(word["hints"]) == 1, (
                    f"{(u_index, node_index, session)} {etype}: {word['text']} "
                    f"shows {word['hints']}; give it the one meaning it has here"
                )


def test_lesson_pages_file_is_current():
    from app.seed.pages import LIST_FILE, markdown

    assert LIST_FILE.exists() and LIST_FILE.read_text(encoding="utf-8") == markdown(), (
        "LESSON_PAGES.md is out of date: run `python -m app.seed.pages --write` from backend/"
    )


def test_letter_pages():
    (_, _, match), (etype, prompt, pick) = build_scripted([
        {"type": "letter_match", "tibetan": ["nga", "ku"], "wylie": ["ku", "nga"]},
        {"type": "listen_select", "letter": "re", "letters": ["ra", "re"]},
    ])
    # The alphabet's recordings are in letters/, even for a letter that is also a word.
    assert match["tibetan"] == [
        {"text": "ང་", "word": "nga", "audio": "letters/nga"},
        {"text": "ཀུ་", "word": "ku", "audio": "letters/ku"},
    ]
    assert [t["text"] for t in match["english"]] == ["ku", "nga"]
    assert (etype, prompt, pick["answer"]) == ("listen_select", "What do you hear?", "re")
    assert pick["audio"] == "letters/re"
    assert pick["options"][0] == {"label": "ra", "audio": "letters/ra"}


def test_listen_select_can_play_a_word():
    [(_, _, pick)] = build_scripted([
        {"type": "listen_select", "letter": "re", "word": "red", "letters": ["ra", "re", "gi"]},
    ])
    assert (pick["audio"], pick["answer"]) == ("words/red", "re")
    assert [o["audio"] for o in pick["options"]] == ["letters/ra", "words/red", "letters/gi"]


def test_recordings_named_by_letter_are_matched():
    from app.seed.import_audio import build_index, normalize

    index = build_index()
    assert index[normalize("ཀུ་")].parts[-2:] == ("letters", "ku.mp3")
    assert index[normalize("མོ་")].parts[-2:] == ("words", "mo.mp3")  # also a word


def test_every_alphabet_letter_has_its_own_recording():
    from app.seed.import_audio import build_letter_index, normalize
    from app.seed.vocab import CONSONANTS, VOWELS

    index = build_letter_index()
    files = [index[normalize(bo)][0] for bo, _ in CONSONANTS + VOWELS]
    assert len(set(files)) == 34
    assert {f.parent.name for f in files} == {"letters"}


def test_letter_recordings_are_also_used_for_the_word(tmp_path, monkeypatch):
    from app.seed import import_audio

    copied = []
    monkeypatch.setattr(import_audio, "INBOX", tmp_path)
    monkeypatch.setattr(import_audio, "convert", lambda src, dest: copied.append(dest.parts[-2:]))
    folder = tmp_path / "letters"
    folder.mkdir()
    for name in ("ང་.wav", "ཀ.m4a", "དཔེ་དེབ་.wav"):
        (folder / name).touch()

    assert import_audio.import_folder(folder) == (2, ["དཔེ་དེབ་.wav"])
    assert sorted(copied) == [("letters", "ka.mp3"), ("letters", "nga.mp3"), ("words", "nga.mp3")]
    assert (tmp_path / "imported" / "letters" / "ང་.wav").exists()
