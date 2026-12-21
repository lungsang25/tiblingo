"""List course words, sentences and all letters still missing audio or pictures.

    python -m app.seed.media_report               # print a summary
    python -m app.seed.media_report --csv out.csv # recording checklist for a speaker
"""

import argparse
import csv

from app.seed.media import (
    ASSETS,
    course_sentence_keys,
    course_word_keys,
    letter_audio_path,
    missing_letter_audio,
    missing_media,
    missing_sentence_audio,
    sentence_audio_path,
    word_audio_path,
)
from app.seed.vocab import LETTERS


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--csv", help="write the words that need recording to this CSV file")
    args = parser.parse_args()
    if not ASSETS.exists():
        raise SystemExit(f"App assets not found at {ASSETS} (run from a full repo checkout).")

    no_audio, no_image = missing_media()
    total = len(course_word_keys())
    print(f"{total} words in the course · {total - len(no_audio)} recorded · {len(no_audio)} need audio")
    for w in no_image:
        print(f"  MISSING PICTURE  images/{w.image}.png  (for {w.key}: {w.english})")
    for w in no_audio:
        print(f"  needs audio      audio/words/{w.key}.mp3  {w.tibetan}  ({w.wylie} · {w.english})")
    no_sentence = missing_sentence_audio()
    print(f"{len(course_sentence_keys())} spoken sentences · {len(no_sentence)} need audio")
    for key, bo in no_sentence:
        print(f"  needs audio      audio/sentences/{key}.mp3  {bo}")
    no_letter = missing_letter_audio()
    print(f"{len(LETTERS)} letters and syllables · {len(no_letter)} need audio")
    for key, bo in no_letter:
        print(f"  needs audio      {letter_audio_path(key).relative_to(ASSETS)}  {bo}")
    if args.csv:
        with open(args.csv, "w", newline="", encoding="utf-8") as f:
            out = csv.writer(f)
            out.writerow(["file", "tibetan", "wylie", "english"])
            for w in no_audio:
                out.writerow([f"words/{word_audio_path(w.key).name}", w.tibetan, w.wylie, w.english])
            for key, bo in no_sentence:
                out.writerow([f"sentences/{sentence_audio_path(key).name}", bo, key.replace("_", " "), ""])
            for key, bo in no_letter:
                out.writerow([f"letters/{letter_audio_path(key).name}", bo, key, ""])
        print(f"Wrote {len(no_audio) + len(no_sentence) + len(no_letter)} rows to {args.csv}")


if __name__ == "__main__":
    main()
