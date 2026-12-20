# Character art

Drop transparent PNGs (~512×512) here, one folder per character:

    mascot/  host1/  host2/  host3/  host4/  host5/  host6/

Each folder needs four poses: `idle.png`, `happy.png`, `sad.png`, `talk.png`.
The mascot also has `wave.png` (onboarding "Hi there!" screen) and `notes.png`
(onboarding "Just 6 quick questions" and question pages), and `lift.png`
(holding up a barbell, before the hard exercises).

A missing pose falls back to that character's `idle.png`; only a character with
no art at all is drawn as a coloured placeholder.
Names and colours are configured in `lib/core/characters.dart`.
Unit → host mapping comes from the backend (`units.character_key`).
