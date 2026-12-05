"""Jump ahead: pass a test on the units in between to skip to a later unit or section."""

import random

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.routes.lessons import record_mistakes
from app.core.config import get_settings
from app.core.db import get_session
from app.core.security import get_current_user
from app.models import Exercise, LessonCompletion, Section, Unit, User, XpEvent
from app.schemas import ExerciseOut, JumpCompleteIn, JumpResultOut, SessionOut
from app.services.progress import (
    sessions_done,
    units_skipped_by_jump,
    units_skipped_by_section_jump,
)
from app.services.stats import record_activity, refresh_daily, stats_out

router = APIRouter(prefix="/units", tags=["jump"])
section_router = APIRouter(prefix="/sections", tags=["jump"])


async def _skipped(session: AsyncSession, user: User, unit_id: int) -> list[Unit]:
    skipped = await units_skipped_by_jump(session, user.id, unit_id)
    if skipped is None:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "You can't jump to this unit")
    return skipped


async def _skipped_to_section(session: AsyncSession, user: User, section_id: int) -> list[Unit]:
    skipped = await units_skipped_by_section_jump(session, user.id, section_id)
    if skipped is None:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "You can't jump to this section")
    return skipped


def _pool_query(units: list[Unit]):
    lesson_ids = [lesson.id for unit in units for lesson in unit.lessons]
    return select(Exercise).where(Exercise.lesson_id.in_(lesson_ids))


async def _build_test(session: AsyncSession, skipped: list[Unit], title: str) -> SessionOut:
    pool = list((await session.scalars(_pool_query(skipped))).all())
    chosen = random.sample(pool, k=min(get_settings().jump_questions, len(pool)))
    return SessionOut(
        title=title,
        exercises=[ExerciseOut.model_validate(e) for e in chosen],
        max_mistakes=get_settings().jump_max_mistakes,
    )


async def _grade_test(
    session: AsyncSession, user: User, skipped: list[Unit], body: JumpCompleteIn
) -> JumpResultOut:
    s = get_settings()
    pool_size = await session.scalar(
        select(func.count()).select_from(_pool_query(skipped).subquery())
    )
    if body.total < min(s.jump_questions, pool_size) or body.correct > body.total:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Incomplete jump test")

    stats = user.stats
    refresh_daily(stats)
    await record_mistakes(session, user.id, body.mistake_exercise_ids)
    passed = body.total - body.correct < s.jump_max_mistakes
    xp = 0
    if passed:
        done = await sessions_done(session, user.id)
        accuracy = body.correct / body.total if body.total else 1.0
        for unit in skipped:
            for lesson in unit.lessons:
                # fill in every session not yet played
                for _ in range(lesson.sessions - done.get(lesson.id, 0)):
                    session.add(
                        LessonCompletion(
                            user_id=user.id, lesson_id=lesson.id, xp=0,
                            accuracy=accuracy, duration_sec=0,
                        )
                    )
        xp = s.jump_xp
        session.add(XpEvent(user_id=user.id, amount=xp, source="jump"))
        stats.xp_total += xp
        record_activity(stats)
    await session.commit()
    return JumpResultOut(passed=passed, xp_earned=xp, stats=stats_out(stats))


@router.post("/{unit_id}/jump/session", response_model=SessionOut)
async def jump_session(
    unit_id: int,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> SessionOut:
    skipped = await _skipped(session, user, unit_id)
    target = await session.get(Unit, unit_id)
    return await _build_test(session, skipped, f"Jump to Unit {target.order}")


@router.post("/{unit_id}/jump/complete", response_model=JumpResultOut)
async def jump_complete(
    unit_id: int,
    body: JumpCompleteIn,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> JumpResultOut:
    skipped = await _skipped(session, user, unit_id)
    return await _grade_test(session, user, skipped, body)


@section_router.post("/{section_id}/jump/session", response_model=SessionOut)
async def section_jump_session(
    section_id: int,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> SessionOut:
    skipped = await _skipped_to_section(session, user, section_id)
    target = await session.get(Section, section_id)
    return await _build_test(session, skipped, f"Jump to {target.title}")


@section_router.post("/{section_id}/jump/complete", response_model=JumpResultOut)
async def section_jump_complete(
    section_id: int,
    body: JumpCompleteIn,
    user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> JumpResultOut:
    skipped = await _skipped_to_section(session, user, section_id)
    return await _grade_test(session, user, skipped, body)
