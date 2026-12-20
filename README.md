# tiblingo

Run three things, in this order, each in its own terminal: the **database**, the **backend API** and the **Flutter app**. Run all commands from the `tiblingo/` folder.

## Prerequisites
- [Docker](https://docs.docker.com/get-docker/)
- Python 3.12 and [Poetry](https://python-poetry.org/docs/#installation)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (check with `flutter doctor`)
- Google Chrome

## First-time setup
```bash
# Database
sudo systemctl start docker          # skip if Docker is already running
docker compose up -d db

# Backend
cd backend
cp .env.example .env
poetry install
poetry run alembic upgrade head
poetry run python -m app.seed
cd ..

# App
cd app
flutter pub get
cd ..
```

## Run

**Terminal 1: database**
```bash
sudo systemctl start docker          # skip if Docker is already running
docker compose up -d db
```

**Terminal 2: backend** (API docs at http://localhost:8000/docs)
```bash
cd backend
poetry run uvicorn app.main:app --reload --port 8000
```

**Terminal 3: app**
```bash
cd app
flutter run -d chrome
```

Other targets:

| Target | Command |
|---|---|
| Android emulator | `flutter run` |
| Physical phone on your Wi-Fi | `flutter run --dart-define=API_BASE_URL=http://<your-computer-ip>:8000` |

For a physical phone, start the backend with `--host 0.0.0.0`.

## Preview on iPhone Safari (or any browser on your Wi-Fi)
```bash
hostname -I                          # your computer's IP, e.g. 192.168.1.9

# Terminal 2: backend
cd backend
poetry run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

# Terminal 3: app
cd app
flutter run -d web-server --release --web-hostname 0.0.0.0 --web-port 8080 \
  --dart-define=API_BASE_URL=http://<your-computer-ip>:8000
```
Open http://localhost:8080 on your computer, or `http://<your-computer-ip>:8080` in Safari on your iPhone. Keep `--release`: a debug build shows a blank page on the phone.

## Skip sign-in while developing
Copy `app/dev.example.json` to `app/dev.json`, fill in an existing account's email and password, then:
```bash
cd app
flutter run -d chrome --dart-define-from-file=dev.json
```

## Start at any lesson
Each lesson has 4 sessions and each practice circle has 2. Make any session of any lesson current for your dev account (the one in `app/dev.json`), skipping everything before it, then start the app:
```bash
cd backend
poetry run python -m app.goto --unit 1 --lesson 2 --session 3   # Unit 1, Lesson 2, Session 3
```
- `--lesson` is `1`, `2`, `3`, `practice`, `chest` or `review`. `--session` is 1 to 4 for a lesson, 1 or 2 for `practice` (default 1).
- Everything before it is marked complete, everything after is locked, and hearts are refilled. It works backwards too.
- Set `"DEV_OPEN_LESSON": true` in `app/dev.json` and the app opens that lesson straight after startup. With `false` it stops on Home.
- After running it with the app already open, press `R` in the `flutter run` terminal to restart.

## See which lesson pages exist
[LESSON_PAGES.md](LESSON_PAGES.md) lists every lesson page with its serial number (#1, #2, ...), grouped by session. Numbers count in play order across all sessions, so adding, removing or moving a page renumbers the pages after it. The file is generated from `backend/app/seed/content.py`: don't edit it by hand. After changing lesson pages, refresh it:
```bash
cd backend
poetry run python -m app.seed.pages --write   # rewrite LESSON_PAGES.md
poetry run python -m app.seed.pages           # or just print the list
```
A test fails if the file is out of date.

## Reset
```bash
cd backend
poetry run python -m app.seed --reset   # rebuild course content
```
Run the API in Docker instead of Poetry: `docker compose --profile api up --build`.
