"""Development shortcut: put an account's progress at any lesson session.

    poetry run python -m app.goto --unit 1 --lesson 2 --session 3

Everything before the target is marked completed, the target becomes the current
lesson with `session - 1` of its sessions done (so the next one is `session`), everything after
is locked, and hearts are refilled. The account defaults to DEV_EMAIL in app/dev.json.
"""

import argparse
import asyncio
import json
from pathlib import Path

from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.db import SessionLocal, engine
from app.models import Lesson, LessonCompletion, User
from app.services.progress import load_sections

DEV_JSON = Path(__file__).resolve().parents[2] / "app" / "dev.json"
NODE_KINDS = ("practice", "chest", "review")


def _matches(lesson: Lesson, node: str) -> bool:
    """`node` is a lesson number ("2" is the node titled "Lesson 2") or a node kind."""
    if node in NODE_KINDS:
        return lesson.kind == node
    return lesson.kind == "lesson" and lesson.title == f"Lesson {node}"


async def goto(
    db: AsyncSession, user: User, *, section: int = 1, unit: int, node: str, session: int = 1
) -> Lesson:
    """Rewrite `user`'s completions so `node` of `unit` is the current lesson at `session`."""
    path = [
        (s.order, u.order, lesson)
        for s in await load_sections(db)
        for u in s.units
        for lesson in u.lessons
    ]
    index = next(
        (i for i, (s, u, lesson) in enumerate(path)
         if (s, u) == (section, unit) and _matches(lesson, node)),
        None,
    )
    if index is None:
        raise ValueError(f"No '{node}' node in section {section}, unit {unit}")
    target = path[index][2]
    if not 1 <= session <= target.sessions:
        raise ValueError(f"{target.title} has sessions 1 to {target.sessions}")

    await db.execute(delete(LessonCompletion).where(LessonCompletion.user_id == user.id))
    plays = [(lesson, lesson.sessions) for _, _, lesson in path[:index]] + [(target, session - 1)]
    for lesson, count in plays:
        for _ in range(count):
            db.add(LessonCompletion(
                user_id=user.id, lesson_id=lesson.id, xp=0, accuracy=1.0, duration_sec=0,
            ))
    user.stats.hearts = get_settings().max_hearts
    await db.commit()
    return target


def _default_email() -> str | None:
    try:
        return json.loads(DEV_JSON.read_text()).get("DEV_EMAIL")
    except (OSError, ValueError):
        return None


async def main(args: argparse.Namespace) -> None:
    email = args.email or _default_email()
    if not email:
        raise SystemExit("No account: pass --email or set DEV_EMAIL in app/dev.json")
    try:
        async with SessionLocal() as db:
            user = await db.scalar(select(User).where(User.email == email))
            if user is None:
                raise SystemExit(f"No account with email {email}")
            try:
                target = await goto(
                    db, user, section=args.section, unit=args.unit,
                    node=args.lesson, session=args.session,
                )
            except ValueError as e:
                raise SystemExit(str(e)) from None
    finally:
        await engine.dispose()
    print(
        f"{email}: section {args.section}, unit {args.unit}, {target.title} "
        f"(session {args.session} of {target.sessions}) is now current. Lesson id {target.id}."
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Jump a dev account to any lesson session")
    parser.add_argument("--unit", type=int, required=True, help="unit number, from 1")
    parser.add_argument(
        "--lesson", default="1",
        help="lesson number (1, 2, 3) or practice / chest / review (default 1)",
    )
    parser.add_argument("--session", type=int, default=1, help="session: 1 to 4 for a lesson, 1 or 2 for practice (default 1)")
    parser.add_argument("--section", type=int, default=1, help="section number (default 1)")
    parser.add_argument("--email", help="account to change (default: DEV_EMAIL in app/dev.json)")
    asyncio.run(main(parser.parse_args()))
