from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.db import get_session
from app.core.security import get_current_user
from app.models import Exercise, Lesson, LessonCompletion, Mistake, User, XpEvent
from app.schemas import ExerciseOut, LessonCompleteIn, LessonDetailOut, RewardOut
from app.services.progress import lesson_is_playable, unit_of
from app.services.stats import record_activity, refresh_daily, stats_out

router = APIRouter(prefix="/lessons", tags=["lessons"])


async def _get_playable(session: AsyncSession, user: User, lesson_id: int) -> Lesson:
    lesson = await session.get(Lesson, lesson_id)
    if lesson is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Lesson not found")
    if not await lesson_is_playable(session, user.id, lesson):
        raise HTTPException(status.HTTP_403_FORBIDDEN, "This lesson is locked")
    return lesson


async def _session_to_play(session: AsyncSession, user_id: int, lesson: Lesson) -> int:
    """The session of the lesson this play is ("Session 3 of 4" -> 3), mapped to the
    last session at or before it that has exercises (unwritten sessions replay it)."""
    played = await session.scalar(
        select(func.count()).select_from(LessonCompletion).where(
            LessonCompletion.user_id == user_id, LessonCompletion.lesson_id == lesson.id
        )
    )
    current = min(played, lesson.sessions - 1) + 1  # replays of a finished lesson use the last
    written = (
        await session.scalars(select(Exercise.session).where(Exercise.lesson_id == lesson.id).distinct())
    ).all()
    earlier = [p for p in written if p <= current]
    return max(earlier) if earlier else min(written, default=1)


@router.get("/{lesson_id}", response_model=LessonDetailOut)
async def get_lesson(
    lesson_id: int,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> LessonDetailOut:
    lesson = await _get_playable(session, user, lesson_id)
    unit = await unit_of(session, lesson)
    number = await _session_to_play(session, user.id, lesson)
    exercises = (
        await session.scalars(
            select(Exercise)
            .where(Exercise.lesson_id == lesson.id, Exercise.session == number)
            .order_by(Exercise.order)
        )
    ).all()
    return LessonDetailOut(
        id=lesson.id, kind=lesson.kind, title=lesson.title, xp_reward=lesson.xp_reward,
        unit_title=unit.title, character_key=unit.character_key,
        exercises=[ExerciseOut.model_validate(e) for e in exercises],
    )


async def record_mistakes(session: AsyncSession, user_id: int, exercise_ids: list[int]) -> None:
    valid = (
        await session.scalars(select(Exercise.id).where(Exercise.id.in_(exercise_ids)))
    ).all()
    for ex_id in set(valid):
        stmt = insert(Mistake).values(user_id=user_id, exercise_id=ex_id, resolved=False)
        stmt = stmt.on_conflict_do_update(
            index_elements=["user_id", "exercise_id"], set_={"resolved": False}
        )
        await session.execute(stmt)


@router.post("/{lesson_id}/complete", response_model=RewardOut)
async def complete_lesson(
    lesson_id: int,
    body: LessonCompleteIn,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> RewardOut:
    lesson = await _get_playable(session, user, lesson_id)
    stats = user.stats
    refresh_daily(stats)
    stats.hearts = max(0, stats.hearts - body.hearts_lost)
    await record_mistakes(session, user.id, body.mistake_exercise_ids)

    xp = gems = 0
    if not body.failed:
        if lesson.kind == "chest":
            gems = get_settings().chest_gems
        else:
            xp = lesson.xp_reward
            if body.total and body.correct == body.total:
                xp += 5  # perfect-lesson bonus
        accuracy = (body.correct / body.total) if body.total else 1.0
        session.add(
            LessonCompletion(
                user_id=user.id, lesson_id=lesson.id, xp=xp,
                accuracy=accuracy, duration_sec=body.duration_sec,
            )
        )
        if xp:
            session.add(XpEvent(user_id=user.id, amount=xp, source="lesson"))
        stats.xp_total += xp
        stats.gems += gems
        record_activity(stats)
    await session.commit()
    return RewardOut(xp_earned=xp, gems_earned=gems, stats=stats_out(stats))
