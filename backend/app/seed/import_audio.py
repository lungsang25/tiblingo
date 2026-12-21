"""Import recordings named by their Tibetan text into the app.

Drop audio files named after what is said (e.g. "དཔེ་དེབ་.wav", "དཔེ་དེབ་དེ་.m4a")
into audio_inbox/ at the repo root, then run from backend/:

    python -m app.seed.import_audio              # import everything in audio_inbox/
                                                 # and audio_inbox/letters/
    python -m app.seed.import_audio some/folder  # or from another folder
    python -m app.seed.import_audio --dry-run    # show what would happen

Each file is matched against the words and letters in vocab.py and the course's
spoken sentences, trimmed of leading/trailing silence, converted to mp3 with
ffmpeg and saved under its key:

    words      app/assets/audio/words/<key>.mp3
    sentences  app/assets/audio/sentences/<key>.mp3
    letters    app/assets/audio/letters/<wylie>.mp3

Put alphabet recordings (e.g. "ཀ.wav") in audio_inbox/letters/. Files in a folder
named "letters" are matched against the letters only. A letter that is also a
word (ང "I", ཇ "tea", ཤ "meat") is saved for the word too, replacing its recording.

Originals are moved to audio_inbox/imported/ (letters to imported/letters/; re-run on that folder to
re-convert them, e.g. after changing TRIM). Files that match nothing are
left in place; add the word to vocab.py (or the sentence to a lesson) first.
"""

import argparse
import shutil
import subprocess
import unicodedata
from pathlib import Path

from app.seed.media import (
    ASSETS, course_sentence_keys, letter_audio_path, sentence_audio_path, word_audio_path,
)
from app.seed.vocab import LETTERS, VOCAB, words_written

REPO = ASSETS.parents[1]
INBOX = REPO / "audio_inbox"
LETTERS_FOLDER = "letters"
AUDIO_EXTS = {".wav", ".mp3", ".m4a", ".aac", ".ogg", ".opus", ".flac", ".webm", ".mp4", ".amr"}


def normalize(text: str) -> str:
    """Compare Tibetan ignoring tsheg/shad punctuation and spacing."""
    text = unicodedata.normalize("NFC", text)
    return "".join(ch for ch in text if ch not in "་།༌  _-")


def build_index() -> dict[str, Path]:
    """Normalised Tibetan text -> destination mp3 path."""
    index: dict[str, Path] = {}
    for key, bo in LETTERS.items():
        index[normalize(bo)] = letter_audio_path(key)
    for key, bo in course_sentence_keys():
        index[normalize(bo)] = sentence_audio_path(key)
    for word in VOCAB.values():  # words win if a sentence is a single word
        index[normalize(word.tibetan)] = word_audio_path(word.key)
    return index


def build_letter_index() -> dict[str, list[Path]]:
    """Normalised letter -> its mp3 path, and that of any word spelled the same."""
    return {
        normalize(bo): list(dict.fromkeys(
            [letter_audio_path(key), *(word_audio_path(w.key) for w in words_written(bo))]
        ))
        for key, bo in LETTERS.items()
    }


# Cut silence before and after the speech so playback starts the moment the
# learner taps (keeps 30 ms of lead-in and 120 ms of tail).
TRIM = (
    "silenceremove=start_periods=1:start_threshold=-60dB:start_silence=0.03,"
    "areverse,"
    "silenceremove=start_periods=1:start_threshold=-60dB:start_silence=0.12,"
    "areverse"
)


def convert(src: Path, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(src), "-af", TRIM,
         "-ac", "1", "-codec:a", "libmp3lame", "-q:a", "3", str(dest)],
        check=True,
    )


def import_folder(folder: Path, *, dry_run: bool = False) -> tuple[int, list[str]]:
    """Import every recording in `folder`: (files matched, names that match nothing)."""
    done_dir = INBOX / "imported"
    if folder.name == LETTERS_FOLDER:
        index = build_letter_index()
        done_dir /= LETTERS_FOLDER
    else:
        index = {text: [dest] for text, dest in build_index().items()}
    files = sorted(p for p in folder.iterdir() if p.is_file() and p.suffix.lower() in AUDIO_EXTS)
    matched, unmatched = 0, []
    for src in files:
        dests = index.get(normalize(src.stem))
        if dests is None:
            unmatched.append(src.name)
            continue
        matched += 1
        print(f"  {src.name}  ->  {', '.join(str(d.relative_to(ASSETS)) for d in dests)}")
        if dry_run:
            continue
        for dest in dests:
            convert(src, dest)
        done_dir.mkdir(parents=True, exist_ok=True)
        if src.parent.resolve() != done_dir.resolve():
            shutil.move(str(src), done_dir / src.name)
    return matched, unmatched


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", nargs="?", type=Path, help="default: audio_inbox/ and audio_inbox/letters/")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if shutil.which("ffmpeg") is None:
        raise SystemExit("ffmpeg is required (sudo apt install ffmpeg).")
    if args.folder:
        folders = [args.folder.resolve()]
        if not folders[0].is_dir():
            raise SystemExit(f"No such folder: {folders[0]}")
    else:  # letters last, so they win for a word that is also a letter
        folders = [f for f in (INBOX, INBOX / LETTERS_FOLDER) if f.is_dir()]

    total, unmatched = 0, []
    for folder in folders:
        matched, names = import_folder(folder, dry_run=args.dry_run)
        total += matched
        reason = (
            "not a letter in vocab.py" if folder.name == LETTERS_FOLDER
            else "not in vocab.py or any lesson sentence"
        )
        unmatched += [f"  NO MATCH  {name}  ({reason}; left in place)" for name in names]

    print(f"{'Would import' if args.dry_run else 'Imported'} {total} file(s).")
    for line in unmatched:
        print(line)


if __name__ == "__main__":
    main()
