"""Phase 1 sample course content.

Lessons are hand-written page by page in LESSON_SCRIPTS. The units' words and
sentences fill their guidebooks; a lesson with no script yet has no pages and
the app shows "Lesson coming up" for it.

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
# UNIT_NODES, session). Each node has NODE_SESSIONS sessions ("Session 3 of
# 4"); session is which of those the script is for, counting from 1. A session
# with no script of its own replays the last written session before it (session 2
# replays session 1 until session 2 is written). A lesson is exactly these
# pages; after the last one come any mistakes, then "Lesson complete!". A lesson
# not listed here has no pages yet: the app shows "Lesson coming up".
# Lessons are being written one exercise at a time. Words are vocab.py keys;
# text, pictures and audio are filled in from the catalog by the builder.
#
#   select_image  word, choices (all need an image), new_word
#   listen_tap    sentence (word keys in order), speaker (optional character
#                 key; defaults to the unit's host),
#                 english (its meaning), bank (word keys shown as tiles,
#                 in display order), new_word (optional), tap_hint (optional
#                 bank word key; its tile is spotlighted with "Tap on a word to
#                 see its meaning!" and tapping it shows tap_hint_meaning,
#                 default the word's catalog English)
#   translate_tap sentence (word keys in order; shown as Tibetan, each word
#                 tappable for its meaning), hints ({word key: its one meaning
#                 in this sentence, shown on tap}), answer (English words in order), bank (English
#                 tiles shown, in display order), new_word (optional),
#                 tap_hint (optional word key from the sentence; spotlighted
#                 with "Tap on a word to see its meaning!" when the page opens)
#   select_translation  word (its English is said by a character), choices
#                 (word keys shown as Tibetan options, in display order),
#                 speaker (optional character key; defaults to the unit's host)
#   fill_blank    sentence (word keys in order, said by a character), blank
#                 (the sentence word left as a gap), choices (word keys shown as
#                 Tibetan options, in display order; the blank word is the
#                 right one), speaker (optional character key)
#   match         english (word keys, shown as their English in the left
#                 column, in display order), tibetan (the same keys, shown as
#                 Tibetan in the right column, in display order). Tap the
#                 matching pairs; the page ends by itself when all are matched.
#   listen_match  like match, but the Tibetan words are audio tiles (speaker
#                 and sound wave; tapping one plays the word) in the left
#                 column and their English is in the right: tibetan (word keys,
#                 left column, in display order; each needs a word recording),
#                 english (the same keys, right column, in display order)
#   letter_match  like match, for letters: tibetan (LETTERS keys in vocab.py,
#                 shown as Tibetan in the left column, in display order; tapping
#                 one plays it), wylie (the same keys, shown as Wylie in the
#                 right column, in display order)
#   listen_select "What do you hear?": a big speaker plays one letter: letter
#                 (LETTERS key, the answer), letters (LETTERS keys shown as four
#                 Wylie boxes, in display order; tapping one plays it)
#   translate_to_bo  english ([(English word, word key of its one Tibetan
#                 meaning, shown on tap)]),
#                 answer (word keys in order), bank (word keys shown as Tibetan
#                 tiles, in display order), hard (optional HARD EXERCISE tag),
#                 speaker (optional character key), pose (optional pose name)
#
# Any step can set "prompt": "text" to change the title of its page (e.g.
# "What does this mean?" instead of "Translate this sentence").
#
# Any step can also set "fix_mistakes_after": True. After that page, if the
# learner missed anything so far, the app shows "Let's fix some mistakes" and
# re-asks those pages before going on.
#
# Pages are numbered 1, 2, 3... through the whole course, in the order they are
# played (session 1 of the first lesson first). A page's number is its place,
# not stored anywhere: adding, removing or moving a page renumbers every page
# after it. Parked pages have no number. List them with:
#     python -m app.seed.pages
#
# Any step can also set "cheer_after": "text". After that page (and any
# mistakes being fixed), the yak says the text on its own page with CONTINUE.
# "cheer_before": "text" does the same just before that page (on a session's
# first page it opens the session). "cheer_pose" picks the yak's pose for them
# (a pose name from app/lib/core/characters.dart, e.g. "notes"; default
# "ready").
LESSON_SCRIPTS = {
    (0, 0, 1): [  # Unit 1 · node 1 · Session 1 of 4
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
            "type": "translate_tap",
            "sentence": ["ku_shu", "gcig"],
            "hints": {"ku_shu": "apple", "gcig": "an"},
            "answer": ["An", "apple"],
            "bank": ["Tashi", "An", "apple"],
        },
        {
            "type": "translate_tap",
            "sentence": ["dpe_deb", "de"],
            "hints": {"dpe_deb": "book", "de": "that"},
            "answer": ["That", "book"],
            "bank": ["Tashi", "That", "book"],
        },
    ],
    (0, 0, 2): [  # Unit 1 · node 1 · Session 2 of 4
        {
            "type": "select_image",
            "word": "bu",
            "choices": ["dpe_deb", "bu_mo", "ku_shu", "bu"],
            "new_word": True,
        },
        {
            "type": "translate_tap",
            "sentence": ["bu", "di"],
            "hints": {"bu": "boy", "di": "this"},
            "answer": ["This", "boy"],
            "bank": ["Tashi", "This", "boy"],
        },
        {
            "type": "select_translation",
            "word": "bu",
            "choices": ["bu", "dpe_deb", "sems_can"],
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
            "hints": {"bu_mo": "girl", "de": "that"},
            "answer": ["That", "girl"],
            "bank": ["Tashi", "That", "girl"],
            "fix_mistakes_after": True,
        },
        {
            "type": "select_translation",
            "word": "bu_mo",
            "choices": ["ku_shu", "bu", "bu_mo"],
        },
        {
            "type": "match",
            "english": ["bu", "ku_shu", "bu_mo", "dpe_deb"],
            "tibetan": ["dpe_deb", "bu_mo", "ku_shu", "bu"],
        },
    ],
    (0, 0, 3): [  # Unit 1 · node 1 · Session 3 of 4
        {
            "type": "translate_tap",
            "sentence": ["dpe_deb"],
            "hints": {"dpe_deb": "book"},
            "answer": ["book"],
            "bank": ["apple", "book", "girl"],
        },
        {
            "type": "translate_tap",
            "sentence": ["ku_shu"],
            "hints": {"ku_shu": "apple"},
            "answer": ["apple"],
            "bank": ["boy", "book", "apple"],
        },
        {
            "type": "translate_tap",
            "sentence": ["dpe_deb", "dang", "ku_shu"],
            "hints": {
                "dpe_deb": "book",
                "dang": "and",
                "ku_shu": "apple",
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
                ("A", "gcig"),
                ("boy", "bu"),
                ("and", "dang"),
                ("a", "gcig"),
                ("girl", "bu_mo"),
            ],
            "answer": ["bu", "gcig", "dang", "bu_mo", "gcig"],
            "bank": ["bu", "gcig", "gcig", "dang", "bu_mo", "gnyis"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("A", "gcig"),
                ("book", "dpe_deb"),
                ("and", "dang"),
                ("an", "gcig"),
                ("apple", "ku_shu"),
            ],
            "answer": ["dpe_deb", "gcig", "dang", "ku_shu", "gcig"],
            "bank": ["gcig", "gcig", "dang", "dpe_deb", "de", "ku_shu"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("That", "de"),
                ("boy", "bu"),
                ("and", "dang"),
                ("this", "di"),
                ("girl", "bu_mo"),
            ],
            "answer": ["bu", "de", "dang", "bu_mo", "di"],
            "bank": ["bu", "dang", "bu_mo", "gnam_gru", "di", "de"],
            "hard": True,
        },
    ],
    (0, 0, 4): [  # Unit 1 · node 1 · Session 4 of 4 · recap
        # book
        {
            "type": "select_image",
            "word": "dpe_deb",
            "choices": ["bu", "ku_shu", "dpe_deb", "bu_mo"],
            "cheer_before": "Let's recap!",
            "cheer_pose": "notes",
        },
        {
            "type": "listen_tap",
            "sentence": ["dpe_deb", "de"],
            "english": "that book",
            "bank": ["di", "dpe_deb", "bu", "de"],
        },
        # apple
        {
            "type": "select_image",
            "word": "ku_shu",
            "choices": ["dpe_deb", "ku_shu", "bu_mo", "bu"],
        },
        {
            "type": "translate_tap",
            "sentence": ["ku_shu", "gcig"],
            "hints": {"ku_shu": "apple", "gcig": "an"},
            "answer": ["An", "apple"],
            "bank": ["book", "An", "apple"],
        },
        # boy
        {
            "type": "select_image",
            "word": "bu",
            "choices": ["bu_mo", "dpe_deb", "bu", "ku_shu"],
        },
        {
            "type": "select_translation",
            "word": "bu",
            "choices": ["bu_mo", "bu", "ku_shu"],
        },
        # girl
        {
            "type": "select_image",
            "word": "bu_mo",
            "choices": ["ku_shu", "bu", "dpe_deb", "bu_mo"],
        },
        {
            "type": "translate_to_bo",
            "english": [("That", "de"), ("girl", "bu_mo")],
            "answer": ["bu_mo", "de"],
            "bank": ["bu", "de", "bu_mo", "di"],
        },
        # and
        {
            "type": "translate_to_bo",
            "english": [("Boy", "bu"), ("and", "dang"), ("girl", "bu_mo")],
            "answer": ["bu", "dang", "bu_mo"],
            "bank": ["bu_mo", "dang", "ku_shu", "bu"],
        },
    ],
    (0, 1, 1): [  # Unit 1 · node 2 (Lesson 2) · Session 1 of 4
        {
            "type": "translate_tap",
            "sentence": ["bu_mo", "zhig"],
            "hints": {"bu_mo": "girl", "zhig": "a"},
            "answer": ["A", "girl"],
            "bank": ["boy", "apple", "A", "girl", "Dolma"],
            "new_word": True,
            "tap_hint": "zhig",
        },
        {
            "type": "listen_tap",
            "sentence": ["sgrol_ma", "bu_mo", "zhig", "red"],
            "english": "Dolma is a girl",
            "bank": ["bu_mo", "red", "bu", "sgrol_ma", "zhig"],
        },
        {
            "type": "listen_tap",
            "sentence": ["di", "bstan_dzin", "red"],
            "english": "This is Tenzin",
            "bank": ["bstan_dzin", "di", "de", "ku_shu", "red"],
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("That", "de"),
                ("is", "red"),
                ("Tenzin", "bstan_dzin"),
            ],
            "answer": ["de", "bstan_dzin", "red"],
            "bank": ["dang", "sgrol_ma", "di", "de", "red", "bstan_dzin"],
        },
        {
            "type": "listen_tap",
            "sentence": ["bstan_dzin", "dang", "sgrol_ma"],
            "english": "Tenzin and Dolma",
            "bank": ["bu", "dang", "bu_mo", "sgrol_ma", "bstan_dzin"],
        },
        {
            "type": "translate_to_bo",
            "english": [("A", "zhig"), ("boy", "bu")],
            "answer": ["bu", "zhig"],
            "bank": ["bu_mo", "bu", "dang", "zhig", "ku_shu"],
        },
        {
            "type": "listen_tap",
            "sentence": ["bstan_dzin", "bu", "zhig", "red"],
            "english": "Tenzin is a boy",
            "bank": ["bu", "zhig", "sgrol_ma", "bstan_dzin", "de", "red"],
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("Dolma", "sgrol_ma"),
                ("is", "red"),
                ("a", "zhig"),
                ("girl", "bu_mo"),
            ],
            "answer": ["sgrol_ma", "bu_mo", "zhig", "red"],
            "bank": ["bu", "zhig", "bu_mo", "sgrol_ma", "de", "red"],
        },
    ],
    (0, 1, 2): [  # Unit 1 · node 2 (Lesson 2) · Session 2 of 4
        {
            "type": "translate_to_bo",
            "english": [("This", "di"), ("boy", "bu")],
            "answer": ["bu", "di"],
            "bank": ["bu", "bu_mo", "de", "di", "red"],
            "hard": True,
            "cheer_before": "You're ready for hard mode!\nLet's goooo!",
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("Tenzin", "bstan_dzin"),
                ("is", "red"),
                ("a", "zhig"),
                ("boy", "bu"),
            ],
            "answer": ["bstan_dzin", "bu", "zhig", "red"],
            "bank": ["bu", "zhig", "dang", "bstan_dzin", "sgrol_ma", "red"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("That", "de"),
                ("is", "red"),
                ("Tenzin", "bstan_dzin"),
                ("and", "dang"),
                ("this", "di"),
                ("is", "red"),
                ("Dolma", "sgrol_ma"),
            ],
            "answer": ["de", "bstan_dzin", "dang", "di", "sgrol_ma", "red"],
            "bank": ["bstan_dzin", "gcig", "dang", "sgrol_ma", "di", "red", "de"],
            "hard": True,
        },
        {
            "type": "listen_tap",
            "sentence": ["nga", "bud_med", "zhig", "yin"],
            "english": "I am a woman",
            "bank": ["zhig", "bud_med", "dpe_deb", "bu_mo", "yin", "nga"],
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("That", "de"),
                ("woman", "bud_med"),
                ("and", "dang"),
                ("this", "di"),
                ("woman", "bud_med"),
            ],
            "answer": ["bud_med", "de", "dang", "bud_med", "di"],
            "bank": ["dang", "di", "bu", "bud_med", "bud_med", "de", "red"],
        },
        {
            "type": "fill_blank",
            "sentence": ["sgrol_ma", "bud_med", "zhig", "red"],
            "blank": "red",
            "choices": ["yin", "dug", "red"],
        },
        {
            "type": "listen_tap",
            "sentence": ["nga", "g_yang_dzom", "yin"],
            "english": "I am Yangzom",
            "bank": ["dang", "g_yang_dzom", "sgrol_ma", "nga", "yin"],
        },
        {
            "type": "listen_match",
            "tibetan": ["bud_med", "dpe_deb", "bu", "bu_mo"],
            "english": ["bud_med", "dpe_deb", "bu_mo", "bu"],
        },
    ],
    (0, 1, 3): [  # Unit 1 · node 2 (Lesson 2) · Session 3 of 4
        {
            "type": "translate_to_bo",
            "english": [("I", "nga"), ("am", "yin"), ("Tashi", "bkra_shis")],
            "answer": ["nga", "bkra_shis", "yin"],
            "bank": ["g_yang_dzom", "bstan_dzin", "nga", "bkra_shis", "yin"],
        },
        {
            "type": "listen_tap",
            "sentence": ["de", "bud_med", "zhig", "red"],
            "english": "That is a woman",
            "bank": ["zhig", "di", "bud_med", "de", "red", "dang"],
        },
        {
            "type": "translate_to_bo",
            "english": [("I", "nga"), ("am", "yin"), ("Tashi", "bkra_shis")],
            "answer": ["nga", "bkra_shis", "yin"],
            "bank": ["dang", "bkra_shis", "nga", "de", "yin"],
            "cheer_after": "You're ready for hard mode!\nLet's goooo!",
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("She", "mo"),
                ("is", "red"),
                ("a", "zhig"),
                ("woman", "bud_med"),
            ],
            "answer": ["mo", "bud_med", "zhig", "red"],
            "bank": ["zhig", "red", "bud_med", "di", "mo", "yin"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("This", "di"),
                ("is", "red"),
                ("a", "zhig"),
                ("woman", "bud_med"),
            ],
            "answer": ["di", "bud_med", "zhig", "red"],
            "bank": ["zhig", "bud_med", "di", "bu_mo", "red"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("This", "di"),
                ("woman", "bud_med"),
                ("and", "dang"),
                ("that", "de"),
                ("boy", "bu"),
            ],
            "answer": ["bud_med", "di", "dang", "bu", "de"],
            "bank": ["dang", "nga", "di", "bu", "de", "bud_med", "red", "mo"],
            "hard": True,
        },
    ],
    (0, 1, 4): [  # Unit 1 · node 2 (Lesson 2) · Session 4 of 4 · recap
        # a (ཞིག་)
        {
            "type": "translate_tap",
            "sentence": ["bu_mo", "zhig"],
            "hints": {"bu_mo": "girl", "zhig": "a"},
            "answer": ["A", "girl"],
            "bank": ["boy", "A", "girl", "woman"],
            "cheer_before": "Let's recap!",
            "cheer_pose": "notes",
        },
        # woman
        {
            "type": "select_translation",
            "word": "bud_med",
            "choices": ["bu_mo", "bud_med", "bu"],
        },
        # I, am
        {
            "type": "listen_tap",
            "sentence": ["nga", "bud_med", "zhig", "yin"],
            "english": "I am a woman",
            "bank": ["zhig", "bud_med", "red", "nga", "yin", "mo"],
        },
        {
            "type": "fill_blank",
            "sentence": ["nga", "g_yang_dzom", "yin"],
            "blank": "yin",
            "choices": ["red", "yin", "dug"],
        },
        # she, I, woman, is
        {
            "type": "listen_match",
            "tibetan": ["mo", "nga", "bud_med", "red"],
            "english": ["bud_med", "red", "mo", "nga"],
        },
        # is
        {
            "type": "fill_blank",
            "sentence": ["de", "bud_med", "zhig", "red"],
            "blank": "red",
            "choices": ["yin", "dug", "red"],
        },
        {
            "type": "translate_to_bo",
            "english": [("She", "mo"), ("is", "red"), ("Yangzom", "g_yang_dzom")],
            "answer": ["mo", "g_yang_dzom", "red"],
            "bank": ["g_yang_dzom", "yin", "mo", "red", "nga", "de"],
            "cheer_after": "You're ready for hard mode!\nLet's goooo!",
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("She", "mo"),
                ("is", "red"),
                ("a", "zhig"),
                ("girl", "bu_mo"),
            ],
            "answer": ["mo", "bu_mo", "zhig", "red"],
            "bank": ["zhig", "bu_mo", "red", "mo", "yin", "nga", "bud_med"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("Dolma", "sgrol_ma"),
                ("is", "red"),
                ("a", "zhig"),
                ("woman", "bud_med"),
            ],
            "answer": ["sgrol_ma", "bud_med", "zhig", "red"],
            "bank": ["bud_med", "zhig", "yin", "sgrol_ma", "red", "nga"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "english": [
                ("That", "de"),
                ("woman", "bud_med"),
                ("is", "red"),
                ("Yangzom", "g_yang_dzom"),
            ],
            "answer": ["bud_med", "de", "g_yang_dzom", "red"],
            "bank": ["de", "g_yang_dzom", "red", "bud_med", "yin", "di", "zhig"],
            "hard": True,
        },
    ],
    (0, 2, 1): [  # Unit 1 · node 3 (Practice) · Session 1 of 2
        {
            "type": "listen_tap",
            "sentence": ["bu", "di"],
            "english": "this boy",
            "bank": ["bu", "de", "di", "bu_mo"],
        },
        {
            "type": "translate_tap",
            "sentence": ["bu_mo", "de"],
            "hints": {"bu_mo": "girl", "de": "that"},
            "answer": ["That", "girl"],
            "bank": ["boy", "That", "girl", "This"],
        },
        {
            "type": "translate_to_bo",
            "english": [("An", "gcig"), ("apple", "ku_shu")],
            "answer": ["ku_shu", "gcig"],
            "bank": ["dpe_deb", "gcig", "ku_shu", "de"],
        },
        # letters
        {
            "type": "letter_match",
            "tibetan": ["ga", "nga", "da", "ku", "ba"],
            "wylie": ["ku", "ga", "ba", "nga", "da"],
            "cheer_after": "Brilliant!",
            "cheer_pose": "cheer",
        },
        {
            "type": "letter_match",
            "tibetan": ["ma", "ra", "re", "tha", "mo"],
            "wylie": ["re", "mo", "ma", "ra", "tha"],
        },
        {
            "type": "listen_tap",
            "sentence": ["sgrol_ma", "bu_mo", "zhig", "red"],
            "english": "Dolma is a girl",
            "bank": ["zhig", "sgrol_ma", "yin", "bu_mo", "red"],
        },
        {
            "type": "translate_to_bo",
            "prompt": "What does this mean?",
            "english": [("This", "di"), ("book", "dpe_deb")],
            "answer": ["dpe_deb", "di"],
            "bank": ["de", "dpe_deb", "ku_shu", "di"],
        },
        {
            "type": "listen_select",
            "letter": "re",
            "letters": ["ra", "re", "mo", "ku"],
            "cheer_after": "Nice! Ready for a challenge?",
            "cheer_pose": "lift",
        },
        {
            "type": "translate_to_bo",
            "prompt": "What does this mean?",
            "english": [("I", "nga"), ("am", "yin"), ("a", "zhig"), ("boy", "bu")],
            "answer": ["nga", "bu", "zhig", "yin"],
            "bank": ["red", "bu", "nga", "bu_mo", "yin", "zhig"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "prompt": "What does this mean?",
            "english": [
                ("That", "de"),
                ("boy", "bu"),
                ("is", "red"),
                ("Tenzin", "bstan_dzin"),
            ],
            "answer": ["bu", "de", "bstan_dzin", "red"],
            "bank": ["bstan_dzin", "di", "red", "bu", "yin", "de"],
            "hard": True,
        },
        {
            "type": "translate_to_bo",
            "prompt": "What does this mean?",
            "english": [
                ("This", "di"),
                ("is", "red"),
                ("Tashi", "bkra_shis"),
                ("and", "dang"),
                ("that", "de"),
                ("is", "red"),
                ("Yangzom", "g_yang_dzom"),
            ],
            "answer": ["di", "bkra_shis", "dang", "de", "g_yang_dzom", "red"],
            "bank": ["de", "g_yang_dzom", "red", "dang", "bkra_shis", "sgrol_ma", "di"],
            "hard": True,
        },
    ],
}

# Finished pages kept for later, keyed like LESSON_SCRIPTS. Nothing reads this,
# so they are not shown in the app; move a step into LESSON_SCRIPTS to use it.
PARKED_STEPS = {}

# Node layout per unit, like Duolingo: lessons, a practice node, a chest and a unit review.
UNIT_NODES = [
    ("lesson", "Lesson 1", 10),
    ("lesson", "Lesson 2", 10),
    ("practice", "Practice", 10),
    ("chest", "Treasure", 0),
    ("lesson", "Lesson 3", 10),
    ("review", "Unit review", 20),
]

# How many sessions each kind of node has before it's done. A lesson's ring
# fills a quarter per session ("Session 1 of 4"), a practice node's half.
NODE_SESSIONS = {"lesson": 4, "practice": 2}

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
