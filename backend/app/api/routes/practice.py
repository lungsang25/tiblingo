import random

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.routes.lessons import record_mistakes
from app.core.config import get_settings
from app.core.db import get_session
from app.core.security import get_current_user
from app.models import Exercise, Lesson, LessonCompletion, Mistake, Unit, User, Word, XpEvent
from app.schemas import (
    ExerciseOut, MistakeOut, PracticeCompleteIn, PracticeSessionIn, RewardOut, SessionOut, WordOut,
)
from app.services.stats import record_activity, refresh_daily, stats_out

router = APIRouter(prefix="/practice", tags=["practice"])


async def _open_mistakes(session: AsyncSession, user_id: int) -> list[tuple[Mistake, Exercise]]:
    rows = await session.execute(
        select(Mistake, Exercise)
        .join(Exercise, Exercise.id == Mistake.exercise_id)
        .where(Mistake.user_id == user_id, Mistake.resolved.is_(False))
        .order_by(Mistake.created_at.desc())
    )
    return [(m, e) for m, e in rows.all()]


@router.get("/mistakes", response_model=list[MistakeOut])
async def list_mistakes(
    user: User = Depends(get_current_user), session: AsyncSession = Depends(get_session)
) -> list[MistakeOut]:
    return [
        MistakeOut(exercise=ExerciseOut.model_validate(e), created_at=m.created_at)
        for m, e in await _open_mistakes(session, user.id)
    ]


@router.get("/words", response_model=list[WordOut])
async def list_words(
    user: User = Depends(get_current_user), session: AsyncSession = Depends(get_session)
) -> list[WordOut]:
    unit_ids = (
        select(Lesson.unit_id)
        .join(LessonCompletion, LessonCompletion.lesson_id == Lesson.id)
        .where(LessonCompletion.user_id == user.id)
    )
    rows = await session.execute(
        select(Word, Unit.title)
        .join(Unit, Unit.id == Word.unit_id)
        .where(Word.unit_id.in_(unit_ids))
        .order_by(Unit.id, Word.id)
    )
    return [
        WordOut(tibetan=w.tibetan, wylie=w.wylie, english=w.english, unit_title=title)
        for w, title in rows.all()
    ]


@router.post("/session", response_model=SessionOut)
async def practice_session(
    body: PracticeSessionIn,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> SessionOut:
    mistakes = [e for _, e in await _open_mistakes(session, user.id)]
    if body.mode == "mistakes":
        if not mistakes:
            raise HTTPException(status.HTTP_400_BAD_REQUEST, "No mistakes to review")
        chosen = mistakes[:10]
        title = "Mistakes review"
    else:
        done = (
            select(LessonCompletion.lesson_id).where(LessonCompletion.user_id == user.id)
        )
        pool = list(
            (await session.scalars(select(Exercise).where(Exercise.lesson_id.in_(done)))).all()
        )
        if not pool:
            raise HTTPException(status.HTTP_400_BAD_REQUEST, "Complete a lesson to unlock practice")
        mistake_ids = {e.id for e in mistakes}
        rest = [e for e in pool if e.id not in mistake_ids]
        random.shuffle(rest)
        chosen = (mistakes[:3] + rest)[:8]
        random.shuffle(chosen)
        title = "Practice"
    return SessionOut(title=title, exercises=[ExerciseOut.model_validate(e) for e in chosen])


@router.post("/complete", response_model=RewardOut)
async def practice_complete(
    body: PracticeCompleteIn,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> RewardOut:
    if body.correct_exercise_ids:
        await session.execute(
            update(Mistake)
            .where(Mistake.user_id == user.id, Mistake.exercise_id.in_(body.correct_exercise_ids))
            .values(resolved=True)
        )
    await record_mistakes(session, user.id, body.mistake_exercise_ids)
    s = get_settings()
    stats = user.stats
    refresh_daily(stats)
    stats.hearts = min(s.max_hearts, stats.hearts + 1)  # practice earns a heart back
    xp = s.practice_xp
    session.add(XpEvent(user_id=user.id, amount=xp, source="practice"))
    stats.xp_total += xp
    record_activity(stats)
    await session.commit()
    return RewardOut(xp_earned=xp, gems_earned=0, stats=stats_out(stats))
