"""The word catalog: every Tibetan word in the course, written once.

Each word's key is derived from its Wylie ("dpe deb" -> "dpe_deb"). Lessons and
units refer to words by key, and media follows the same naming:

    audio  app/assets/audio/words/<key>.mp3     one recording per Tibetan word
    image  app/assets/images/<image>.png        one picture per concept; several
                                                words may share it

Check what is missing with:  python -m app.seed.media_report
"""

import re
from dataclasses import dataclass


def word_key(wylie: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", wylie.lower()).strip("_")


@dataclass(frozen=True)
class Word:
    tibetan: str  # without the final tsheg
    wylie: str
    english: str
    image: str | None = None  # concept picture name, e.g. "book"

    @property
    def key(self) -> str:
        return word_key(self.wylie)

    def as_tuple(self) -> tuple[str, str, str]:
        return self.tibetan, self.wylie, self.english


_WORDS = [
    # Everyday objects and people (picture words)
    Word("དཔེ་དེབ", "dpe deb", "book", image="book"),
    Word("ཀུ་ཤུ", "ku shu", "apple", image="apple"),
    Word("བུ་མོ", "bu mo", "girl", image="girl"),
    Word("བུ", "bu", "boy", image="boy"),
    Word("བུད་མེད", "bud med", "woman"),
    Word("མི", "mi", "person", image="person"),
    Word("སེམས་ཅན", "sems can", "animal", image="animal"),
    Word("དེ", "de", "that"),
    Word("གཅིག", "gcig", "one"),
    Word("དང", "dang", "and"),
    Word("གཉིས", "gnyis", "two"),
    Word("གནམ་གྲུ", "gnam gru", "airplane"),
    Word("སྒྲོལ་མ", "sgrol ma", "Dolma"),
    Word("བསྟན་འཛིན", "bstan 'dzin", "Tenzin"),
    Word("གཡང་འཛོམ", "g.yang 'dzom", "Yangzom"),
    Word("བཀྲ་ཤིས", "bkra shis", "Tashi"),
    Word("ཞིག", "zhig", "a"),
    Word("རེད", "red", "is"),
    Word("འདུག", "'dug", "is (seen)"),
    # Form basic sentences
    Word("ང", "nga", "I"),
    Word("ཁྱེད་རང", "khyed rang", "you"),
    Word("ཁོ", "kho", "he"),
    Word("མོ", "mo", "she"),
    Word("སློབ་ཕྲུག", "slob phrug", "student"),
    Word("དགེ་རྒན", "dge rgan", "teacher"),
    Word("བཀྲ་ཤིས་བདེ་ལེགས", "bkra shis bde legs", "hello"),
    Word("ཐུགས་རྗེ་ཆེ", "thugs rje che", "thank you"),
    Word("ཡིན", "yin", "am (I am)"),
    # Talk about food
    Word("ཁ་ལག", "kha lag", "food"),
    Word("ཇ", "ja", "tea"),
    Word("ཆུ", "chu", "water"),
    Word("ཤ", "sha", "meat"),
    Word("བག་ལེབ", "bag leb", "bread"),
    Word("ཐུག་པ", "thug pa", "noodle soup"),
    Word("མོག་མོག", "mog mog", "momo"),
    Word("རྩམ་པ", "rtsam pa", "tsampa"),
    Word("ཞིམ་པོ", "zhim po", "delicious"),
    # Form the plural
    Word("ང་ཚོ", "nga tsho", "we"),
    Word("ཁྱེད་རང་ཚོ", "khyed rang tsho", "you all"),
    Word("ཁོང་ཚོ", "khong tsho", "they"),
    Word("གྲོགས་པོ", "grogs po", "friend"),
    Word("གྲོགས་པོ་ཚོ", "grogs po tsho", "friends"),
    Word("སློབ་ཕྲུག་ཚོ", "slob phrug tsho", "students"),
    Word("དགེ་རྒན་ཚོ", "dge rgan tsho", "teachers"),
    Word("ཚོ", "tsho", "plural marker"),
    # Introduce people
    Word("མིང", "ming", "name"),
    Word("འདི", "'di", "this"),
    Word("ངའི", "nga'i", "my"),
    Word("ཁྱེད་རང་གི", "khyed rang gi", "your"),
    Word("ག་རེ", "ga re", "what"),
    Word("ག་ནས", "ga nas", "from where"),
    Word("བོད", "bod", "Tibet"),
    Word("ཟེར", "zer", "is called"),
    # Describe your family
    Word("ཁྱིམ་ཚང", "khyim tshang", "family"),
    Word("ཨ་མ", "a ma", "mother"),
    Word("ཨ་ཕ", "a pha", "father"),
    Word("ཨ་ཅག", "a cag", "older sister"),
    Word("ཇོ་ལགས", "jo lags", "older brother"),
    Word("ནུ་བོ", "nu bo", "younger brother"),
    Word("ནུ་མོ", "nu mo", "younger sister"),
    Word("མོ་ལགས", "mo lags", "grandmother"),
    Word("པོ་ལགས", "po lags", "grandfather"),
]

VOCAB: dict[str, Word] = {}
for _w in _WORDS:
    assert _w.key not in VOCAB, f"duplicate word key {_w.key!r}"
    VOCAB[_w.key] = _w


# Letters and letter+vowel syllables taught on the letter pages (letter_match,
# listen_select): Wylie -> Tibetan, without the final tsheg.
LETTERS: dict[str, str] = {
    "ga": "ག",
    "nga": "ང",
    "da": "ད",
    "ku": "ཀུ",
    "ba": "བ",
    "ma": "མ",
    "ra": "ར",
    "re": "རེ",
    "tha": "ཐ",
    "mo": "མོ",
}


def letter_audio(letter: str) -> str:
    """A letter's recording, relative to assets/audio/ and without .mp3.

    A letter that is also a word (ང "I", མོ "she") uses the word's recording.
    """
    tibetan = LETTERS[letter]
    for word in VOCAB.values():
        if word.tibetan == tibetan:
            return f"words/{word.key}"
    return f"letters/{letter}"
