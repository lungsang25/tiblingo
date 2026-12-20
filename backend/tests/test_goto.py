import pytest
from sqlalchemy import select

from app.core.db import SessionLocal
from app.goto import goto
from app.models import User


async def _goto(email: str, **target):
    async with SessionLocal() as db:
        user = await db.scalar(select(User).where(User.email == email))
        return await goto(db, user, **target)


async def test_goto_makes_target_session_current(auth_client):
    target = await _goto(auth_client.email, unit=3, node="2", session=3)
    course = (await auth_client.get("/course")).json()
    assert course["current_lesson_id"] == target.id
    units = course["sections"][0]["units"]
    assert all(l["status"] == "completed" for u in units[:2] for l in u["lessons"])
    lesson2 = next(l for l in units[2]["lessons"] if l["id"] == target.id)
    assert (lesson2["title"], lesson2["sessions_done"]) == ("Lesson 2", 2)
    assert units[2]["lessons"][0]["status"] == "completed"
    assert all(l["status"] == "locked" for l in units[3]["lessons"])
    assert (await auth_client.get(f"/lessons/{target.id}")).status_code == 200


async def test_goto_can_move_back(auth_client):
    await _goto(auth_client.email, unit=4, node="review")
    target = await _goto(auth_client.email, unit=1, node="1", session=1)
    course = (await auth_client.get("/course")).json()
    assert course["current_lesson_id"] == target.id
    first = course["sections"][0]["units"][0]["lessons"][0]
    assert first["sessions_done"] == 0


async def test_goto_rejects_unknown_targets(auth_client):
    with pytest.raises(ValueError):
        await _goto(auth_client.email, unit=1, node="9")
    with pytest.raises(ValueError):
        await _goto(auth_client.email, unit=1, node="1", session=5)


async def test_practice_circle_takes_two_sessions(auth_client):
    target = await _goto(auth_client.email, unit=1, node="practice")
    lesson = (await auth_client.get(f"/lessons/{target.id}")).json()
    assert [e["type"] for e in lesson["exercises"]] == [
        "listen_tap", "translate_tap", "translate_to_bo", "letter_match", "letter_match",
        "listen_tap", "translate_to_bo", "listen_select",
        "translate_to_bo", "translate_to_bo", "translate_to_bo",
    ]
    assert lesson["exercises"][6]["prompt"] == "What does this mean?"

    async def play():
        r = await auth_client.post(
            f"/lessons/{target.id}/complete",
            json={"correct": 11, "total": 11, "duration_sec": 60},
        )
        assert r.status_code == 200
        course = (await auth_client.get("/course")).json()
        return course["sections"][0]["units"][0]["lessons"][2:4]

    practice, chest = await play()  # half the ring
    assert (practice["status"], practice["sessions_done"], practice["sessions"]) == ("current", 1, 2)
    assert chest["status"] == "locked"
    practice, chest = await play()
    assert (practice["status"], chest["status"]) == ("completed", "current")
