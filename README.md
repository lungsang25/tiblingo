# tiblingo

A Duolingo-style app for learning Tibetan (བོད་ཡིག). It has two parts:
- **app/**: Flutter app for Android and iOS. Web is enabled too, for preview during development.
- **backend/**: FastAPI with PostgreSQL. It stores accounts, progress, XP, streaks, hearts and leagues.

## What's in Phase 1

| Area | Status |
|---|---|
| Landing & onboarding | Splash, welcome, mascot intro, 6 questions (source, motivation, level, daily goal, reminders, starting point), create profile, login |
| Home | Winding lesson path with lesson, practice, chest and review nodes. Node states are locked, current or completed. Sticky unit header, guidebook, and a host character per unit. **Section 1**: Unit 1 Form basic sentences · 2 Talk about food · 3 Form the plural · 4 Introduce people · 5 Describe your family. **Section 2** is shown locked. |
| Jump ahead | The first node of every unit after the learner's current one shows a **JUMP HERE?** bubble. It opens a page with the yak, the Tibetan flag and the unit number, plus Start test / Not now. The test is 10 questions drawn from every unit being skipped (jumping from Unit 1 to Unit 3 tests Units 1 and 2). Three mistakes ends it and the learner stays in their current unit. Passing marks the skipped lessons complete and awards 20 XP. Limits live in `backend/app/core/config.py` (`jump_*`). |
| Lesson player | Exercise types: select meaning, select Tibetan, and word-bank translate. Check/continue feedback, hearts, and missed questions re-asked at the end. Lesson-complete screen shows XP, accuracy and time. |
| Letters | 30 consonants and 4 vowels with Wylie romanization and mastery bars, plus a letter practice session |
| Leaderboard | Weekly leagues from Bronze to Diamond in cohorts of 30, with promotion and demotion zones. Bots fill each cohort. Unlocks after the first lesson. |
| Practice | Personalized practice (earns back a heart), mistakes review, and a learned-words list. Listen and Speak are marked "coming soon". |

The lesson content is a light sample. **Phase 2** adds the full teaching method.

## Running locally

You run three things: the **database**, the **backend API** and the **Flutter app**. The app talks to the API, and the API talks to the database, so start them in that order. Use a separate terminal for each.

### Prerequisites
Install these once:
- [Docker](https://docs.docker.com/get-docker/) (for PostgreSQL)
- Python 3.12 and [Poetry](https://python-poetry.org/docs/#installation) (backend)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (app). Run `flutter doctor` to check it.
- Google Chrome (the quickest way to preview the app)

### First-time setup
Do this once. Run all commands from the `tiblingo/` folder.

```bash
# 1. Start the database (PostgreSQL 16 on port 5432)
sudo systemctl start docker          # skip if Docker is already running
docker compose up -d db

# 2. Set up the backend
cd backend
cp .env.example .env                 # defaults work as they are for local development
poetry install
poetry run alembic upgrade head      # creates the tables
poetry run python -m app.seed        # loads the course, 34 letters and leaderboard bots
cd ..

# 3. Set up the app
cd app
flutter pub get
cd ..
```

### Every time you want to run it

**Terminal 1: database** (skip if it is already running)
```bash
sudo systemctl start docker          # skip if Docker is already running
docker compose up -d db
```

**Terminal 2: backend API**
```bash
cd backend
poetry run uvicorn app.main:app --reload --port 8000
```
Check it: open http://localhost:8000/docs. You should see the API docs page.

**Terminal 3: app**
```bash
cd app
flutter run -d chrome
```
The app opens in Chrome on the welcome screen. Tap **Get started** to create an account.

To run on something other than Chrome:

| Target | Command |
|---|---|
| Android emulator | `flutter run` (uses `http://10.0.2.2:8000` automatically) |
| Physical phone on your Wi-Fi | `flutter run --dart-define=API_BASE_URL=http://<your-computer-ip>:8000` |
| iPhone (Safari) or any browser on your Wi-Fi | See [Preview in a browser and on iPhone Safari](#preview-in-a-browser-and-on-iphone-safari) |

For a physical phone, start the backend with `--host 0.0.0.0` too, so it accepts connections from other devices.

### Preview in a browser and on iPhone Safari
Building the native iOS app needs a Mac with Xcode. On Linux or Windows, you can still preview the app on an iPhone by serving the web build over your Wi-Fi. A single command serves it to your computer's browser and your phone at the same time.

1. Find your computer's IP address on the Wi-Fi network:
   ```bash
   hostname -I        # Linux: the first address, e.g. 192.168.1.9
   ```
2. **Terminal 2: backend**, started with `--host 0.0.0.0` so other devices can connect to it:
   ```bash
   cd backend
   poetry run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```
   It should print `Uvicorn running on http://0.0.0.0:8000`. If it prints `127.0.0.1`, only your computer can reach it.
3. **Terminal 3: app**, replacing `<your-computer-ip>` with the address from step 1:
   ```bash
   cd app
   flutter run -d web-server --release --web-hostname 0.0.0.0 --web-port 8080 \
     --dart-define=API_BASE_URL=http://<your-computer-ip>:8000
   ```
4. Open the app:
   - **On your computer:** http://localhost:8080 in any browser.
   - **On your iPhone:** connect to the same Wi-Fi, then open `http://<your-computer-ip>:8080` in Safari. To open it full screen like an app, tap Share → **Add to Home Screen**.

Things to know:
- **Keep `--release`.** A debug build shows a blank white page on the iPhone, because it tries to reach Flutter's debug service at `127.0.0.1`, which on the phone means the phone itself.
- **Hot reload doesn't work in release mode.** After you change code, stop the app (`q`) and run the command again. Then reload the page.
- **You sign in once per browser.** Release builds ignore `dev.json` (see the next section). Sign in once on each device. The browser keeps you signed in for as long as you use the same address.
- **The slow (0.6×) audio sounds less natural on the web**, especially in Safari. The browser stretches the recording as it plays, which adds a warbly sound. Normal-speed audio is unaffected.

### Skip the sign-in screen while developing
`flutter run -d chrome` opens a fresh Chrome profile each time, so you would otherwise sign in on every run. To avoid that:
1. Create an account in the app once.
2. Copy `app/dev.example.json` to `app/dev.json` (it is git-ignored) and put that account's email and password in it.
3. Run:
   ```bash
   flutter run -d chrome --dart-define-from-file=dev.json
   ```
Debug builds then sign in automatically. Release builds ignore these values. To see onboarding again, run without `--dart-define-from-file`.

### Reset or rebuild
- Rebuild the course content: `poetry run python -m app.seed --reset` (from `backend/`).
- Run the API in Docker instead of Poetry: `docker compose --profile api up --build`.

### Troubleshooting
| Problem | Fix |
|---|---|
| App says "Can't reach the tiblingo server" | The backend is not running, or the app points at the wrong address. Check http://localhost:8000/docs, and see the table above for emulators and phones. |
| iPhone shows a blank white page | The app is running as a debug build. Start it with `--release` (see [Preview in a browser and on iPhone Safari](#preview-in-a-browser-and-on-iphone-safari)). |
| iPhone can't open the page, or says "Can't reach the tiblingo server" | Check that the phone is on the same Wi-Fi, that the backend was started with `--host 0.0.0.0`, and that your IP address hasn't changed (`hostname -I`). Open `http://<your-computer-ip>:8000/docs` on the phone to test the backend. If it still won't load, your firewall may be blocking the ports: `sudo ufw allow 8000` and `sudo ufw allow 8080`. |
| `address already in use` on port 8000 | Something else is using the port. Stop it, or run the backend on another port (`--port 8001`) and start the app with `--dart-define=API_BASE_URL=http://localhost:8001`. |
| Backend cannot connect to the database | Run `docker compose ps` and make sure `db` is up. Check that `DATABASE_URL` in `backend/.env` matches. |
| `Command not found: uvicorn`, or `poetry install` puts packages in the wrong place | Your shell exports `VIRTUAL_ENV` (for example, pointing at a pyenv interpreter), so Poetry uses that interpreter instead of `backend/.venv`. Run `unset VIRTUAL_ENV` in the terminal (or remove it from your shell config), then use plain `poetry install` and `poetry run ...`. If you moved the project folder, delete `backend/.venv` and run `poetry install` again. |
| Lesson shows "Unsupported exercise" | The app is running from an old build. Stop it and run `flutter run` again. |

## Tests
```bash
cd backend && poetry run pytest       # needs the tiblingo_test database (created by docker compose)
cd app && flutter analyze && flutter test
```
The backend tests always use `TEST_DATABASE_URL`, which defaults to `tiblingo_test` on :5432. They drop and recreate its tables.

## Characters
There are 6 characters: the mascot and 5 unit hosts (`host1` to `host5`, one per unit). Each needs 4 poses: `idle`, `happy`, `sad` and `talk`.
- Drop PNGs into `app/assets/characters/<key>/<pose>.png`.
- Set names and colours in `app/lib/core/characters.dart`.

Until the art is added, the app draws placeholder characters.

## Course content and media
Every word is written once in the catalog, `backend/app/seed/vocab.py`. Its key comes from its Wylie: `dpe deb` becomes `dpe_deb`. Units and lessons (`backend/app/seed/content.py`) refer to words only by key. The seed step fills in the Tibetan, English, pictures and audio.

| What | Where | Named by |
|---|---|---|
| Word recording | `app/assets/audio/words/<key>.mp3` | word key, e.g. `dpe_deb.mp3` |
| Sentence recording | `app/assets/audio/sentences/<keys>.mp3` | the sentence's word keys joined, e.g. `dpe_deb_de.mp3` |
| Picture | `app/assets/images/<name>.png` | concept, e.g. `book.png` (set as `image=` in the catalog; several words can share one) |

To add a word, add a `Word(...)` line to `vocab.py`, then drop in its recording and picture. Rebuild the content with `python -m app.seed --reset`.

To add recordings, name each file after its Tibetan text (for example `དཔེ་དེབ་.wav` or `དཔེ་དེབ་དེ་.m4a`) and drop it into `audio_inbox/`. Then run `python -m app.seed.import_audio` from `backend/`. It matches each file to its word or sentence, converts it to mp3 with ffmpeg, and saves it under the right key. Originals are moved to `audio_inbox/imported/`. Files that match nothing stay where they are.

To see what's missing, run `python -m app.seed.media_report`. Add `--csv todo.csv` to get a recording checklist for a speaker. `pytest` fails if a word key or picture is missing. The app maps keys to files in one place, `app/lib/core/media.dart`.

## Fonts
Nunito and Noto Serif Tibetan are bundled from Google Fonts under the SIL Open Font License.

## Layout
```
app/lib/
  core/        theme, API client, router, character registry, config
  data/        models, repository (all HTTP calls), Riverpod providers
  widgets/     3D buttons, option tiles, progress bar, speech bubble, characters
  features/    onboarding, auth, shell, home, lesson, letters, leaderboard, practice
backend/app/
  models/      users, content (sections/units/lessons/exercises/words/letters), progress
  api/routes/  auth, me, course, lessons, letters, leaderboard, practice
  services/    unlock logic, streak/hearts, leagues
  seed/        word catalog (vocab.py), course content, media naming + report
```
