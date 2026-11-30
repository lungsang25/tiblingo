"""Phase 1 sample course content.

Intentionally light: a handful of words and sentences per unit, turned into simple
exercises. Phase 2 replaces this with the full teaching method.

Words are keys into the catalog in vocab.py. Sentences are (tibetan tokens, english).
"""

SECTION_1 = {
    "title": "Section 1",
    "description": "Rookie · Start speaking Tibetan",
    "units": [
        {
            "title": "Form basic sentences",
            "color": "#D4823C",
            "character_key": "host1",
            "words": [
                "nga",
                "khyed_rang",
                "kho",
                "mo",
                "slob_phrug",
                "dge_rgan",
                "bkra_shis_bde_legs",
                "thugs_rje_che",
                "yin",
            ],
            "sentences": [
                (["ང་", "སློབ་ཕྲུག་", "ཡིན།"], "I am a student"),
                (["ཁོ་", "དགེ་རྒན་", "རེད།"], "He is a teacher"),
                (["མོ་", "སློབ་ཕྲུག་", "རེད།"], "She is a student"),
                (["ང་", "དགེ་རྒན་", "ཡིན།"], "I am a teacher"),
                (["ཁྱེད་རང་", "སློབ་ཕྲུག་", "ཡིན་པས།"], "Are you a student?"),
            ],
        },
        {
            "title": "Talk about food",
            "color": "#CE82FF",
            "character_key": "host2",
            "words": [
                "kha_lag",
                "ja",
                "chu",
                "sha",
                "bag_leb",
                "thug_pa",
                "mog_mog",
                "rtsam_pa",
                "zhim_po",
            ],
            "sentences": [
                (["ང་", "ཇ་", "འཐུང་གི་ཡོད།"], "I drink tea"),
                (["ང་", "མོག་མོག་", "ཟ་གི་ཡོད།"], "I eat momo"),
                (["ཁ་ལག་", "ཞིམ་པོ་", "འདུག།"], "The food is delicious"),
                (["ཁོ་", "ཆུ་", "འཐུང་གི་འདུག།"], "He drinks water"),
                (["མོ་", "ཐུག་པ་", "ཟ་གི་འདུག།"], "She eats noodle soup"),
            ],
        },
        {
            "title": "Form the plural",
            "color": "#1CB0F6",
            "character_key": "host3",
            "words": [
                "nga_tsho",
                "khyed_rang_tsho",
                "khong_tsho",
                "grogs_po",
                "grogs_po_tsho",
                "slob_phrug_tsho",
                "dge_rgan_tsho",
                "tsho",
            ],
            "sentences": [
                (["ང་ཚོ་", "སློབ་ཕྲུག་", "ཡིན།"], "We are students"),
                (["ཁོང་ཚོ་", "དགེ་རྒན་", "རེད།"], "They are teachers"),
                (["ཁོང་ཚོ་", "ངའི་", "གྲོགས་པོ་", "རེད།"], "They are my friends"),
                (["ཁྱེད་རང་ཚོ་", "སློབ་ཕྲུག་", "ཡིན་པས།"], "Are you all students?"),
            ],
        },
        {
            "title": "Introduce people",
            "color": "#FF9600",
            "character_key": "host4",
            "words": [
                "ming",
                "di",
                "nga_i",
                "khyed_rang_gi",
                "ga_re",
                "ga_nas",
                "bod",
                "zer",
            ],
            "sentences": [
                (["ངའི་", "མིང་ལ་", "བསྟན་འཛིན་", "ཟེར།"], "My name is Tenzin"),
                (["ཁྱེད་རང་གི་", "མིང་ལ་", "ག་རེ་", "ཟེར།"], "What is your name?"),
                (["འདི་", "ངའི་", "གྲོགས་པོ་", "རེད།"], "This is my friend"),
                (["ང་", "བོད་", "ནས་", "ཡིན།"], "I am from Tibet"),
                (["ཁྱེད་རང་", "ག་ནས་", "ཡིན།"], "Where are you from?"),
            ],
        },
        {
            "title": "Describe your family",
            "color": "#FF4B4B",
            "character_key": "host5",
            "words": [
                "khyim_tshang",
                "a_ma",
                "a_pha",
                "a_cag",
                "jo_lags",
                "nu_bo",
                "nu_mo",
                "mo_lags",
                "po_lags",
            ],
            "sentences": [
                (["འདི་", "ངའི་", "ཨ་མ་", "རེད།"], "This is my mother"),
                (["འདི་", "ངའི་", "ཨ་ཕ་", "རེད།"], "This is my father"),
                (["ངའི་", "ཁྱིམ་ཚང་ལ་", "མི་", "ལྔ་", "ཡོད།"], "There are five people in my family"),
                (["ངའི་", "ནུ་མོ་", "སློབ་ཕྲུག་", "རེད།"], "My younger sister is a student"),
                (["ངའི་", "ཇོ་ལགས་", "དགེ་རྒན་", "རེད།"], "My older brother is a teacher"),
            ],
        },
    ],
}

SECTION_2 = {
    "title": "Section 2",
    "description": "Learn words, phrases, and grammar concepts for basic interactions",
    "units": [
        {"title": "Order at a restaurant", "color": "#00CD9C", "character_key": "host1"},
        {"title": "Talk about your day", "color": "#2B70C9", "character_key": "host2"},
        {"title": "Count to ten", "color": "#FFC800", "character_key": "host3"},
        {"title": "Ask for directions", "color": "#CE82FF", "character_key": "host4"},
    ],
}

# Hand-authored exercises, keyed by (unit index in SECTION_1, node index in
# UNIT_NODES, part). A lesson circle is played NODE_PARTS times ("Lesson 3 of
# 4"); part is which of those plays the script is for, counting from 1. A play
# with no script of its own replays the last written part before it (part 2
# replays part 1 until part 2 is written). A lesson listed here is exactly
# these pages (no generated drills); after the last one come any mistakes,
# then "Lesson complete!".
# Lessons are being written one exercise at a time. Words are vocab.py keys;
# text, pictures and audio are filled in from the catalog by the builder.
#
#   select_image  word, choices (all need an image), new_word
#   listen_tap    sentence (word keys in order), speaker (optional character
#                 key; defaults to the unit's host),
#                 english (its meaning), bank (word keys shown as tiles,
#                 in display order)
#   translate_tap sentence (word keys in order; shown as Tibetan, each word
#                 tappable for hints), hints ({word key: [meanings shown on
#                 tap]}), answer (English words in order), bank (English
#                 tiles shown, in display order), new_word (optional),
#                 tap_hint (optional word key from the sentence; spotlighted
#                 with "Tap on a word to see its meaning!" when the page opens)
#   translate_to_bo  english ([(English word, [word keys shown as its hints])]),
#                 answer (word keys in order), bank (word keys shown as Tibetan
#                 tiles, in display order), hard (optional HARD EXERCISE tag),
#                 speaker (optional character key), pose (optional pose name)
#
# Any step can also set "fix_mistakes_after": True. After that page, if the
# learner missed anything so far, the app shows "Let's fix some mistakes" and
# re-asks those pages before going on.
#
# Any step can also set "cheer_after": "text". After that page (and any
# mistakes being fixed), the yak says the text on its own page with CONTINUE.
LESSON_SCRIPTS = {
    (0, 0, 1): [  # Unit 1 · circle 1 · Lesson 1 of 4
        {
            "type": "select_image",
            "word": "dpe_deb",
            "choices": ["ku_shu", "dpe_deb", "bu_mo", "bu"],
            "new_word": True,
        },
        {
            "type": "listen_tap",
            "sentence": ["dpe_deb", "de"],
            "english": "that book",
            "bank": ["dpe_deb", "di", "de", "ku_shu"],
        },
        {
            "type": "select_image",
            "word": "ku_shu",
            "choices": ["bu_mo", "bu", "dpe_deb", "ku_shu"],
            "new_word": True,
        },
        {
            "type": "listen_tap",
            "sentence": ["ku_shu", "gcig"],
            "english": "an apple",
            "bank": ["gcig", "dpe_deb", "di", "ku_shu"],
        },
        {
            "type": "select_image",
            "word": "bu",
            "choices": ["dpe_deb", "bu_mo", "ku_shu", "bu"],
            "new_word": True,
        },
        {
            "type": "translate_tap",
            "sentence": ["bu", "di"],
            "hints": {"bu": ["boy", "a boy", "the boy"], "di": ["this", "she", "her"]},
            "answer": ["This", "boy"],
            "bank": ["Tashi", "This", "boy"],
        },
        {
            "type": "select_image",
            "word": "bu_mo",
            "choices": ["bu", "ku_shu", "bu_mo", "dpe_deb"],
            "new_word": True,
        },
        {
            "type": "translate_tap",
            "sentence": ["bu_mo", "de"],
            "hints": {"bu_mo": ["girl", "a girl", "the girl"], "de": ["that", "it", "those"]},
            "answer": ["That", "girl"],
            "bank": ["Tashi", "That", "girl"],
            "fix_mistakes_after": True,
        },
        {
            "type": "translate_tap",
            "sentence": ["dpe_deb"],
            "hints": {"dpe_deb": ["book", "a book", "the book"]},
            "answer": ["book"],
            "bank": ["apple", "book", "girl"],
        },
        {
            "type": "translate_tap",
            "sentence": ["ku_shu"],
            "hints": {"ku_shu": ["apple", "an apple", "the apple"]},
            "answer": ["apple"],
            "bank": ["boy", "book", "apple"],
        },
        {
            "type": "translate_tap",
            "sentence": ["dpe_deb", "dang", "ku_shu"],
            "hints": {
                "dpe_deb": ["book", "a book", "the book"],
                "dang": ["and", "with"],
                "ku_shu": ["apple", "an apple", "the apple"],
            },
            "answer": ["Book", "and", "apple"],
            "bank": ["and", "apple", "Book", "boy"],
            "new_word": True,
            "tap_hint": "dang",
        },
        {
            "type": "listen_tap",
            "sentence": ["dpe_deb", "gcig", "dang", "ku_shu", "gcig"],
            "english": "a book and an apple",
            "bank": ["gcig", "gcig", "dang", "dpe_deb", "yin", "ku_shu"],
            "cheer_after": "You're ready for hard mode!\nLet's goooo!",
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("A", ["gcig"]),
                ("boy", ["bu"]),
                ("and", ["dang"]),
                ("a", ["gcig"]),
                ("girl", ["bu_mo"]),
            ],
            "answer": ["bu", "gcig", "dang", "bu_mo", "gcig"],
            "bank": ["bu", "gcig", "gcig", "dang", "bu_mo", "gnyis"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("A", ["gcig"]),
                ("book", ["dpe_deb"]),
                ("and", ["dang"]),
                ("an", ["gcig"]),
                ("apple", ["ku_shu"]),
            ],
            "answer": ["dpe_deb", "gcig", "dang", "ku_shu", "gcig"],
            "bank": ["gcig", "gcig", "dang", "dpe_deb", "de", "ku_shu"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("That", ["de"]),
                ("boy", ["bu"]),
                ("and", ["dang"]),
                ("this", ["di"]),
                ("girl", ["bu_mo"]),
            ],
            "answer": ["bu", "de", "dang", "bu_mo", "di"],
            "bank": ["bu", "dang", "bu_mo", "gnam_gru", "di", "de"],
            "hard": True,
        },
    ],
    (0, 0, 3): [  # Unit 1 · circle 1 · Lesson 3 of 4
        {
            "type": "select_image",
            "word": "mi",
            "choices": ["ku_shu", "dpe_deb", "mi", "sems_can"],
            "new_word": True,
        },
    ],
}

# Finished pages kept for later, keyed like LESSON_SCRIPTS. Nothing reads this,
# so they are not shown in the app; move a step into LESSON_SCRIPTS to use it.
PARKED_STEPS = {
    (0, 0, 1): [  # Unit 1 · circle 1 · Lesson 1 of 4
        {
            "type": "translate_tap",
            "sentence": ["ku_shu", "gcig"],
            "hints": {"ku_shu": ["apple", "an apple", "the apple"], "gcig": ["an", "a", "one"]},
            "answer": ["An", "apple"],
            "bank": ["Tashi", "An", "apple"],
        },
        {
            "type": "translate_tap",
            "sentence": ["dpe_deb", "de"],
            "hints": {"dpe_deb": ["book", "a book", "the book"], "de": ["that", "it", "those"]},
            "answer": ["That", "book"],
            "bank": ["Tashi", "That", "book"],
        },
    ],
}

# Node layout per unit, like Duolingo: lessons, a practice node, a chest and a unit review.
UNIT_NODES = [
    ("lesson", "Lesson 1", 10),
    ("lesson", "Lesson 2", 10),
    ("practice", "Practice", 10),
    ("chest", "Treasure", 0),
    ("lesson", "Lesson 3", 10),
    ("review", "Unit review", 20),
]

# How many times each kind of node is played before it's done. Duolingo's
# lesson circles fill a quarter of their ring per pass ("Lesson 1 of 4").
NODE_PARTS = {"lesson": 4}

CONSONANTS = [
    ("ཀ", "ka"), ("ཁ", "kha"), ("ག", "ga"), ("ང", "nga"),
    ("ཅ", "ca"), ("ཆ", "cha"), ("ཇ", "ja"), ("ཉ", "nya"),
    ("ཏ", "ta"), ("ཐ", "tha"), ("ད", "da"), ("ན", "na"),
    ("པ", "pa"), ("ཕ", "pha"), ("བ", "ba"), ("མ", "ma"),
    ("ཙ", "tsa"), ("ཚ", "tsha"), ("ཛ", "dza"), ("ཝ", "wa"),
    ("ཞ", "zha"), ("ཟ", "za"), ("འ", "'a"), ("ཡ", "ya"),
    ("ར", "ra"), ("ལ", "la"), ("ཤ", "sha"), ("ས", "sa"),
    ("ཧ", "ha"), ("ཨ", "a"),
]

VOWELS = [("ཨི", "i"), ("ཨུ", "u"), ("ཨེ", "e"), ("ཨོ", "o")]
