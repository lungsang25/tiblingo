"""Import recordings named by their Tibetan text into the app.

Drop audio files named after what is said (e.g. "དཔེ་དེབ་.wav", "དཔེ་དེབ་དེ་.m4a")
into audio_inbox/ at the repo root, then run from backend/:

    python -m app.seed.import_audio              # import everything in audio_inbox/
    python -m app.seed.import_audio some/folder  # or from another folder
    python -m app.seed.import_audio --dry-run    # show what would happen

Each file is matched against the words and letters in vocab.py and the course's
spoken sentences, trimmed of leading/trailing silence, converted to mp3 with
ffmpeg and saved under its key:

    words      app/assets/audio/words/<key>.mp3
    sentences  app/assets/audio/sentences/<key>.mp3
    letters    app/assets/audio/letters/<wylie>.mp3

Originals are moved to audio_inbox/imported/ (re-run on that folder to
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
from app.seed.vocab import LETTERS, VOCAB

REPO = ASSETS.parents[1]
INBOX = REPO / "audio_inbox"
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


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", nargs="?", type=Path, default=INBOX)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if shutil.which("ffmpeg") is None:
        raise SystemExit("ffmpeg is required (sudo apt install ffmpeg).")
    folder = args.folder.resolve()
    if not folder.is_dir():
        raise SystemExit(f"No such folder: {folder}")

    index = build_index()
    done_dir = INBOX / "imported"
    files = sorted(p for p in folder.iterdir() if p.is_file() and p.suffix.lower() in AUDIO_EXTS)
    imported, unmatched = 0, []
    for src in files:
        dest = index.get(normalize(src.stem))
        if dest is None:
            unmatched.append(src.name)
            continue
        rel = dest.relative_to(ASSETS)
        print(f"  {src.name}  ->  {rel}")
        if args.dry_run:
            continue
        convert(src, dest)
        done_dir.mkdir(parents=True, exist_ok=True)
        if src.parent.resolve() != done_dir.resolve():
            shutil.move(str(src), done_dir / src.name)
        imported += 1

    verb = "Would import" if args.dry_run else "Imported"
    print(f"{verb} {imported if not args.dry_run else len(files) - len(unmatched)} file(s).")
    for name in unmatched:
        print(f"  NO MATCH  {name}  (not in vocab.py or any lesson sentence; left in place)")


if __name__ == "__main__":
    main()
