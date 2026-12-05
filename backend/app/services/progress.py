from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import Lesson, LessonCompletion, Section, Unit
from app.schemas import CourseOut, LessonOut, SectionOut, UnitOut


async def load_sections(session: AsyncSession) -> list[Section]:
    # units and lessons are eager-loaded via selectin relationships
    result = await session.scalars(select(Section).order_by(Section.order))
    return list(result.all())


async def sessions_done(session: AsyncSession, user_id: int) -> dict[int, int]:
    """Lesson id -> times the learner has completed it (each play is one session)."""
    rows = await session.execute(
        select(LessonCompletion.lesson_id, func.count())
        .where(LessonCompletion.user_id == user_id)
        .group_by(LessonCompletion.lesson_id)
    )
    return dict(rows.all())


def build_course(sections: list[Section], done: dict[int, int]) -> CourseOut:
    """Duolingo-style linear unlocking: every lesson before the first incomplete one is
    completed, that one is 'current', everything after is locked. A lesson is completed
    once all its sessions are played. A section is locked until every lesson of the
    previous section is completed."""
    out: list[SectionOut] = []
    current_id: int | None = None
    prev_section_done = True
    for section in sections:
        locked = not prev_section_done
        section_done = True
        units: list[UnitOut] = []
        for unit in section.units:
            lessons: list[LessonOut] = []
            for lesson in unit.lessons:
                played = min(done.get(lesson.id, 0), lesson.sessions)
                if played >= lesson.sessions:
                    status = "completed"
                elif not locked and current_id is None:
                    status = "current"
                    current_id = lesson.id
                else:
                    status = "locked"
                if status != "completed":
                    section_done = False
                lessons.append(
                    LessonOut(
                        id=lesson.id, order=lesson.order, kind=lesson.kind,
                        title=lesson.title, xp_reward=lesson.xp_reward, status=status,
                        sessions=lesson.sessions, sessions_done=played,
                    )
                )
            units.append(
                UnitOut(
                    id=unit.id, order=unit.order, title=unit.title, title_bo=unit.title_bo,
                    color=unit.color, character_key=unit.character_key,
                    guidebook=unit.guidebook or [], lessons=lessons,
                )
            )
        out.append(
            SectionOut(
                id=section.id, order=section.order, title=section.title,
                description=section.description, locked=locked, units=units,
            )
        )
        prev_section_done = prev_section_done and section_done and bool(units) and any(
            u.lessons for u in units
        )
    return CourseOut(sections=out, current_lesson_id=current_id)


async def course_for_user(session: AsyncSession, user_id: int) -> CourseOut:
    sections = await load_sections(session)
    return build_course(sections, await sessions_done(session, user_id))


async def lesson_is_playable(session: AsyncSession, user_id: int, lesson: Lesson) -> bool:
    course = await course_for_user(session, user_id)
    for section in course.sections:
        for unit in section.units:
            for item in unit.lessons:
                if item.id == lesson.id:
                    return item.status != "locked"
    return False


async def unit_of(session: AsyncSession, lesson: Lesson) -> Unit:
    return await session.get(Unit, lesson.unit_id)


async def units_skipped_by_jump(
    session: AsyncSession, user_id: int, target_unit_id: int
) -> list[Unit] | None:
    """Units a learner skips by jumping ahead to `target_unit_id`: the unit holding their
    current lesson up to (not including) the target. None if the target isn't a later,
    not-yet-reached unit in an unlocked section."""
    sections = await load_sections(session)
    course = build_course(sections, await sessions_done(session, user_id))
    path = [
        (unit, unit_out)
        for section, section_out in zip(sections, course.sections)
        if not section_out.locked
        for unit, unit_out in zip(section.units, section_out.units)
        if unit.lessons
    ]
    current = next(
        (i for i, (_, u) in enumerate(path) if any(l.status == "current" for l in u.lessons)),
        None,
    )
    target = next((i for i, (u, _) in enumerate(path) if u.id == target_unit_id), None)
    if current is None or target is None or target <= current:
        return None
    return [unit for unit, _ in path[current:target]]


async def units_skipped_by_section_jump(
    session: AsyncSession, user_id: int, section_id: int
) -> list[Unit] | None:
    """Units a learner skips by jumping to a locked section: the unit holding their current
    lesson through the end of the section before it. None unless `section_id` is the locked
    section right after the one they're in."""
    sections = await load_sections(session)
    course = build_course(sections, await sessions_done(session, user_id))
    i = next((n for n, s in enumerate(sections) if s.id == section_id), None)
    if not i or not course.sections[i].locked or course.sections[i - 1].locked:
        return None
    path = [
        (unit, unit_out)
        for unit, unit_out in zip(sections[i - 1].units, course.sections[i - 1].units)
        if unit.lessons
    ]
    current = next(
        (n for n, (_, u) in enumerate(path) if any(l.status == "current" for l in u.lessons)),
        None,
    )
    if current is None:
        return None
    return [unit for unit, _ in path[current:]]
