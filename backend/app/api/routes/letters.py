import random

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.db import get_session
from app.core.security import get_current_user
from app.models import Letter, LetterProgress, User, XpEvent
from app.schemas import (
    ExerciseOut, LetterOut, LetterPracticeCompleteIn, RewardOut, SessionOut,
)
from app.seed.vocab import letter_audio
from app.services.stats import record_activity, refresh_daily, stats_out

router = APIRouter(prefix="/letters", tags=["letters"])


async def _letters_with_strength(session: AsyncSession, user_id: int) -> list[LetterOut]:
    letters = (await session.scalars(select(Letter).order_by(Letter.order))).all()
    progress = {
        p.letter_id: p.strength
        for p in (
            await session.scalars(select(LetterProgress).where(LetterProgress.user_id == user_id))
        ).all()
    }
    return [
        LetterOut(
            id=l.id, char=l.char, wylie=l.wylie, category=l.category,
            order=l.order, strength=progress.get(l.id, 0.0),
            audio=letter_audio(l.wylie),
        )
        for l in letters
    ]


@router.get("", response_model=list[LetterOut])
async def list_letters(
    user: User = Depends(get_current_user), session: AsyncSession = Depends(get_session)
) -> list[LetterOut]:
    return await _letters_with_strength(session, user.id)


@router.post("/practice/session", response_model=SessionOut)
async def letters_session(
    user: User = Depends(get_current_user), session: AsyncSession = Depends(get_session)
) -> SessionOut:
    letters = await _letters_with_strength(session, user.id)
    # weakest letters first, in alphabet order among equals
    pool = sorted(letters, key=lambda l: (l.strength, l.order))[:8]
    exercises: list[ExerciseOut] = []
    for i, letter in enumerate(pool):
        same_cat = [l for l in letters if l.category == letter.category and l.id != letter.id]
        distractors = random.sample(same_cat, k=min(3, len(same_cat)))
        if i % 2 == 0:
            options = [letter.wylie] + [d.wylie for d in distractors]
            random.shuffle(options)
            exercises.append(ExerciseOut(
                id=-letter.id, type="select_meaning", prompt="What sound does this letter make?",
                payload={"tibetan": letter.char, "wylie": None, "options": options,
                         "answer": letter.wylie, "letter_id": letter.id},
            ))
        else:
            options = [{"tibetan": letter.char, "wylie": None}] + [
                {"tibetan": d.char, "wylie": None} for d in distractors
            ]
            random.shuffle(options)
            exercises.append(ExerciseOut(
                id=-letter.id, type="select_tibetan", prompt=f"Select “{letter.wylie}”",
                payload={"english": letter.wylie, "options": options,
                         "answer": letter.char, "letter_id": letter.id},
            ))
    return SessionOut(title="Learn the letters", exercises=exercises)


@router.post("/practice/complete", response_model=RewardOut)
async def letters_complete(
    body: LetterPracticeCompleteIn,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> RewardOut:
    for r in body.results:
        if await session.get(Letter, r.letter_id) is None:
            continue
        p = await session.get(LetterProgress, (user.id, r.letter_id))
        if p is None:
            p = LetterProgress(user_id=user.id, letter_id=r.letter_id, strength=0.0)
            session.add(p)
        p.strength = min(1.0, p.strength + 0.25) if r.correct else max(0.0, p.strength - 0.1)
    xp = get_settings().practice_xp if body.results else 0
    stats = user.stats
    refresh_daily(stats)
    if xp:
        session.add(XpEvent(user_id=user.id, amount=xp, source="letters"))
        stats.xp_total += xp
        record_activity(stats)
    await session.commit()
    return RewardOut(xp_earned=xp, gems_earned=0, stats=stats_out(stats))
