from sqlalchemy import select

from app.core.db import SessionLocal
from app.models import Exercise


async def _current_lesson(c):
    course = (await c.get("/course")).json()
    return course, course["current_lesson_id"]


async def _complete(c, lesson_id, correct=5, total=5, **extra):
    body = {"correct": correct, "total": total, "duration_sec": 60, **extra}
    return await c.post(f"/lessons/{lesson_id}/complete", json=body)


async def test_register_login_and_me(auth_client):
    me = (await auth_client.get("/me")).json()
    assert me["user"]["name"] == "Learner"
    assert me["stats"] == {
        "xp_total": 0, "gems": 500, "hearts": 5, "max_hearts": 5,
        "streak": 0, "practiced_today": False,
    }
    assert me["daily_goal_min"] == 10

    auth_client.headers.pop("Authorization")
    bad = await auth_client.post("/auth/login", json={"email": auth_client.email, "password": "nope123"})
    assert bad.status_code == 401
    ok = await auth_client.post("/auth/login", json={"email": auth_client.email, "password": "secret123"})
    assert ok.status_code == 200 and ok.json()["access_token"]


async def test_duplicate_email_rejected(auth_client):
    r = await auth_client.post(
        "/auth/register", json={"email": auth_client.email, "password": "secret123", "name": "X"}
    )
    assert r.status_code == 409


async def test_requires_auth(client):
    assert (await client.get("/course")).status_code == 401


async def test_course_structure_and_initial_state(auth_client):
    course, current = await _current_lesson(auth_client)
    s1, s2 = course["sections"]
    assert [u["title"] for u in s1["units"]] == [
        "Form basic sentences", "Talk about food", "Form the plural",
        "Introduce people", "Describe your family",
    ]
    assert s1["locked"] is False and s2["locked"] is True
    first = s1["units"][0]["lessons"][0]
    assert first["status"] == "current" and first["id"] == current
    statuses = [l["status"] for u in s1["units"] for l in u["lessons"]]
    assert statuses.count("current") == 1 and statuses.count("locked") == len(statuses) - 1


async def test_locked_lesson_forbidden(auth_client):
    course, _ = await _current_lesson(auth_client)
    locked_id = course["sections"][0]["units"][1]["lessons"][0]["id"]
    assert (await auth_client.get(f"/lessons/{locked_id}")).status_code == 403


async def test_each_session_of_a_lesson_serves_its_script(auth_client):
    _, current = await _current_lesson(auth_client)

    async def first_page():
        lesson = (await auth_client.get(f"/lessons/{current}")).json()
        page = lesson["exercises"][0]
        word = page["payload"].get("word") or page["payload"]["words"][0]["word"]
        return page["type"], word

    # Every session of 4 has its own script.
    assert await first_page() == ("select_image", "dpe_deb")  # page 1
    await _complete(auth_client, current)
    assert await first_page() == ("select_image", "bu")  # page 5
    await _complete(auth_client, current)
    assert await first_page() == ("translate_tap", "dpe_deb")  # page 12
    # Session 4 is the recap: the yak opens it before the first page.
    await _complete(auth_client, current)
    assert await first_page() == ("select_image", "dpe_deb")
    lesson = (await auth_client.get(f"/lessons/{current}")).json()
    first = lesson["exercises"][0]["payload"]
    assert (first["cheer_before"], first["cheer_pose"]) == ("Let's recap!", "notes")


async def test_complete_lesson_awards_xp_streak_and_unlocks(auth_client):
    _, current = await _current_lesson(auth_client)
    lesson = (await auth_client.get(f"/lessons/{current}")).json()
    assert lesson["exercises"] and lesson["character_key"] == "host1"
    first = lesson["exercises"][0]
    assert first["type"] == "select_image" and first["prompt"] == "Select the correct image"
    assert first["payload"]["answer"] == "Book" and len(first["payload"]["options"]) == 4

    mistake_id = lesson["exercises"][0]["id"]
    r = await _complete(auth_client, current, correct=4, total=5, hearts_lost=1,
                        mistake_exercise_ids=[mistake_id])
    assert r.status_code == 200
    reward = r.json()
    assert reward["xp_earned"] == 10
    assert reward["stats"]["streak"] == 1 and reward["stats"]["hearts"] == 4

    # A lesson takes 4 sessions: after the first it's still current, 1/4.
    course, nxt = await _current_lesson(auth_client)
    lessons = course["sections"][0]["units"][0]["lessons"]
    assert nxt == current and lessons[0]["status"] == "current"
    assert (lessons[0]["sessions"], lessons[0]["sessions_done"]) == (4, 1)
    assert (await auth_client.get(f"/lessons/{current}")).status_code == 200
    for _ in range(3):
        await _complete(auth_client, current)
    course, nxt = await _current_lesson(auth_client)
    lessons = course["sections"][0]["units"][0]["lessons"]
    assert lessons[0]["status"] == "completed" and lessons[0]["sessions_done"] == 4
    assert lessons[1]["id"] == nxt and lessons[1]["sessions_done"] == 0

    mistakes = (await auth_client.get("/practice/mistakes")).json()
    assert [m["exercise"]["id"] for m in mistakes] == [mistake_id]
    words = (await auth_client.get("/practice/words")).json()
    assert any(w["english"] == "student" for w in words)


async def test_perfect_bonus_and_chest_gems(auth_client):
    _, current = await _current_lesson(auth_client)
    assert (await _complete(auth_client, current)).json()["xp_earned"] == 15
    # walk forward to the chest
    while True:
        course, current = await _current_lesson(auth_client)
        kind = next(l["kind"] for s in course["sections"] for u in s["units"]
                    for l in u["lessons"] if l["id"] == current)
        if kind == "chest":
            break
        await _complete(auth_client, current)
    reward = (await _complete(auth_client, current, correct=0, total=0)).json()
    assert reward["gems_earned"] == 20 and reward["xp_earned"] == 0


async def test_failed_lesson_gives_no_progress(auth_client):
    _, current = await _current_lesson(auth_client)
    r = (await _complete(auth_client, current, correct=1, total=5, hearts_lost=5, failed=True)).json()
    assert r["xp_earned"] == 0 and r["stats"]["hearts"] == 0
    _, still = await _current_lesson(auth_client)
    assert still == current


async def test_impossible_score_rejected(auth_client):
    course, current = await _current_lesson(auth_client)
    assert (await _complete(auth_client, current, correct=20, total=15)).status_code == 422
    unit_id = course["sections"][0]["units"][1]["id"]
    r = await auth_client.post(
        f"/units/{unit_id}/jump/complete", json={"correct": 11, "total": 10}
    )
    assert r.status_code == 422
    assert (await auth_client.get("/me")).json()["stats"]["xp_total"] == 0


async def test_leaderboard_locked_then_ranked(auth_client):
    lb = (await auth_client.get("/leaderboard/current")).json()
    assert lb["locked"] is True and lb["lessons_needed"] == 1

    _, current = await _current_lesson(auth_client)
    await _complete(auth_client, current)
    lb = (await auth_client.get("/leaderboard/current")).json()
    assert lb["locked"] is False and lb["tier_name"] == "Bronze"
    entries = lb["entries"]
    assert 2 <= len(entries) <= 30
    xps = [e["xp"] for e in entries]
    assert xps == sorted(xps, reverse=True)
    me = [e for e in entries if e["is_me"]]
    assert len(me) == 1 and me[0]["xp"] == 15
    assert lb["promotion_count"] == 7 and lb["demotion_count"] == 0  # no demotion from Bronze


async def test_letters_and_practice(auth_client):
    letters = (await auth_client.get("/letters")).json()
    assert len(letters) == 34
    assert sum(l["category"] == "consonant" for l in letters) == 30
    assert [letters[0]["audio"], letters[22]["audio"]] == ["letters/ka", "letters/a_chung"]

    session = (await auth_client.post("/letters/practice/session")).json()
    assert len(session["exercises"]) == 8
    lid = session["exercises"][0]["payload"]["letter_id"]
    r = await auth_client.post(
        "/letters/practice/complete", json={"results": [{"letter_id": lid, "correct": True}]}
    )
    assert r.json()["xp_earned"] == 10
    strength = next(l["strength"] for l in (await auth_client.get("/letters")).json() if l["id"] == lid)
    assert strength == 0.25

    # practice requires a completed lesson
    assert (await auth_client.post("/practice/session", json={})).status_code == 400
    _, current = await _current_lesson(auth_client)
    lesson = (await auth_client.get(f"/lessons/{current}")).json()
    ex_id = lesson["exercises"][0]["id"]
    await _complete(auth_client, current, correct=4, hearts_lost=2, mistake_exercise_ids=[ex_id])

    mixed = (await auth_client.post("/practice/session", json={"mode": "mixed"})).json()
    assert mixed["exercises"]
    review = (await auth_client.post("/practice/session", json={"mode": "mistakes"})).json()
    assert [e["id"] for e in review["exercises"]] == [ex_id]

    r = (await auth_client.post("/practice/complete", json={"correct_exercise_ids": [ex_id]})).json()
    assert r["stats"]["hearts"] == 4  # 5 - 2 + 1
    assert (await auth_client.get("/practice/mistakes")).json() == []


async def _jump_test(c, unit_id):
    r = await c.post(f"/units/{unit_id}/jump/session")
    assert r.status_code == 200, r.text
    assert r.json()["max_mistakes"] == 3
    return r.json()["exercises"]


async def _jump_complete(c, unit_id, correct, total, mistakes=()):
    return await c.post(
        f"/units/{unit_id}/jump/complete",
        json={"correct": correct, "total": total, "duration_sec": 90,
              "mistake_exercise_ids": list(mistakes)},
    )


async def test_jump_ahead_only_to_later_units(auth_client):
    course, _ = await _current_lesson(auth_client)
    u1, u2 = course["sections"][0]["units"][:2]
    assert (await auth_client.post(f"/units/{u1['id']}/jump/session")).status_code == 403
    section2_unit = course["sections"][1]["units"][0]["id"]
    assert (await auth_client.post(f"/units/{section2_unit}/jump/session")).status_code == 403

    exercises = await _jump_test(auth_client, u2["id"])
    assert len(exercises) == 10
    async with SessionLocal() as db:
        unit1_ids = set(
            (await db.scalars(
                select(Exercise.id).where(Exercise.lesson_id.in_([l["id"] for l in u1["lessons"]]))
            )).all()
        )
    assert {e["id"] for e in exercises} <= unit1_ids  # drawn from Unit 1 content
    # A fake "1 of 1" result is rejected.
    assert (await _jump_complete(auth_client, u2["id"], 1, 1)).status_code == 400


async def test_jump_pass_unlocks_next_unit(auth_client):
    course, _ = await _current_lesson(auth_client)
    u1, u2 = course["sections"][0]["units"][:2]
    exercises = await _jump_test(auth_client, u2["id"])
    r = await _jump_complete(auth_client, u2["id"], 8, 10, [exercises[0]["id"]])
    assert r.status_code == 200
    result = r.json()
    assert result["passed"] is True and result["xp_earned"] == 20
    assert result["stats"]["xp_total"] == 20 and result["stats"]["streak"] == 1

    course, current = await _current_lesson(auth_client)
    u1, u2 = course["sections"][0]["units"][:2]
    assert all(l["status"] == "completed" for l in u1["lessons"])
    assert u2["lessons"][0]["id"] == current
    # Already in Unit 2 now, so jumping there again isn't possible.
    assert (await auth_client.post(f"/units/{u2['id']}/jump/session")).status_code == 403


async def test_jump_fail_stays_in_current_unit(auth_client):
    course, before = await _current_lesson(auth_client)
    u2 = course["sections"][0]["units"][1]
    exercises = await _jump_test(auth_client, u2["id"])
    wrong = [e["id"] for e in exercises[:3]]
    r = await _jump_complete(auth_client, u2["id"], 5, 10, wrong)
    assert r.status_code == 200
    assert r.json()["passed"] is False and r.json()["xp_earned"] == 0

    _, after = await _current_lesson(auth_client)
    assert after == before
    mistakes = (await auth_client.get("/practice/mistakes")).json()
    assert {m["exercise"]["id"] for m in mistakes} == set(wrong)


async def test_jump_to_next_section(auth_client):
    course, _ = await _current_lesson(auth_client)
    s1, s2 = course["sections"]
    assert (await auth_client.post(f"/sections/{s1['id']}/jump/session")).status_code == 403

    r = await auth_client.post(f"/sections/{s2['id']}/jump/session")
    assert r.status_code == 200 and r.json()["title"] == "Jump to Section 2"
    exercises = r.json()["exercises"]
    assert len(exercises) == 10
    s1_lessons = [l["id"] for u in s1["units"] for l in u["lessons"]]
    async with SessionLocal() as db:
        s1_ids = set(
            (await db.scalars(select(Exercise.id).where(Exercise.lesson_id.in_(s1_lessons)))).all()
        )
    assert {e["id"] for e in exercises} <= s1_ids  # drawn from Section 1

    url = f"/sections/{s2['id']}/jump/complete"
    body = {"duration_sec": 90, "mistake_exercise_ids": []}
    assert (await auth_client.post(url, json={**body, "correct": 1, "total": 1})).status_code == 400
    failed = (await auth_client.post(url, json={**body, "correct": 5, "total": 10})).json()
    assert failed["passed"] is False and failed["xp_earned"] == 0
    assert (await auth_client.get("/course")).json()["sections"][1]["locked"] is True

    passed = (await auth_client.post(url, json={**body, "correct": 10, "total": 10})).json()
    assert passed["passed"] is True and passed["xp_earned"] == 20
    course = (await auth_client.get("/course")).json()
    s1, s2 = course["sections"]
    assert all(l["status"] == "completed" for u in s1["units"] for l in u["lessons"])
    assert s2["locked"] is False
    # Already past it, so the jump isn't offered again.
    assert (await auth_client.post(f"/sections/{s2['id']}/jump/session")).status_code == 403


async def test_jump_two_units_ahead_skips_both(auth_client):
    course, _ = await _current_lesson(auth_client)
    u1, u2, u3 = course["sections"][0]["units"][:3]
    exercises = await _jump_test(auth_client, u3["id"])
    async with SessionLocal() as db:
        skipped_ids = set(
            (await db.scalars(
                select(Exercise.id).where(
                    Exercise.lesson_id.in_([l["id"] for l in u1["lessons"] + u2["lessons"]])
                )
            )).all()
        )
    assert {e["id"] for e in exercises} <= skipped_ids  # drawn from Units 1 and 2

    r = await _jump_complete(auth_client, u3["id"], 10, 10)
    assert r.status_code == 200 and r.json()["passed"] is True

    course, current = await _current_lesson(auth_client)
    u1, u2, u3 = course["sections"][0]["units"][:3]
    assert all(l["status"] == "completed" for l in u1["lessons"] + u2["lessons"])
    assert u3["lessons"][0]["id"] == current
