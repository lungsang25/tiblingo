import random
from datetime import UTC, date, datetime, time, timedelta

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import LeagueMembership, LessonCompletion, User, UserStats, XpEvent
from app.schemas import LeaderboardEntry, LeaderboardOut
from app.services.stats import today

TIERS = [
    "Bronze", "Silver", "Gold", "Sapphire", "Ruby",
    "Emerald", "Amethyst", "Pearl", "Obsidian", "Diamond",
]
COHORT_SIZE = 30
BOTS_PER_COHORT = 22
PROMOTE = 7
DEMOTE = 5

BOT_NAMES = [
    "Tenzin", "Dolma", "Pema", "Karma", "Sonam", "Dawa", "Lhamo", "Norbu", "Yangchen",
    "Tashi", "Jampa", "Kunga", "Dechen", "Nyima", "Phuntsok", "Rinchen", "Tsering",
    "Wangmo", "Yeshi", "Choden", "Anna", "Kenji", "Lucas", "Priya", "Mateo", "Sara",
    "Leo", "Mina", "Omar", "Ella", "Noah", "Aiko", "Ravi", "Zoe", "Hugo", "Lina",
]
AVATAR_COLORS = [
    "#58CC02", "#1CB0F6", "#CE82FF", "#FF9600", "#FF4B4B", "#FFC800", "#2B70C9", "#00CD9C",
]


def week_start(on: date) -> date:
    return on - timedelta(days=on.weekday())


def _week_bounds(ws: date) -> tuple[datetime, datetime]:
    start = datetime.combine(ws, time.min, tzinfo=UTC)
    return start, start + timedelta(days=7)


async def create_bots(session: AsyncSession, count: int) -> list[User]:
    existing = await session.scalar(select(func.count()).select_from(User).where(User.is_bot))
    bots = []
    for i in range(count):
        n = (existing or 0) + i
        name = f"{BOT_NAMES[n % len(BOT_NAMES)]} {chr(65 + (n // len(BOT_NAMES)) % 26)}."
        bot = User(
            email=f"bot{n}@bots.tiblingo.local", password_hash="!", name=name,
            avatar_color=random.choice(AVATAR_COLORS), is_bot=True,
        )
        bot.stats = UserStats()
        session.add(bot)
        bots.append(bot)
    await session.flush()
    return bots


async def _weekly_xp(session: AsyncSession, user_ids: list[int], ws: date) -> dict[int, int]:
    start, end = _week_bounds(ws)
    rows = await session.execute(
        select(XpEvent.user_id, func.coalesce(func.sum(XpEvent.amount), 0))
        .where(XpEvent.user_id.in_(user_ids), XpEvent.created_at >= start, XpEvent.created_at < end)
        .group_by(XpEvent.user_id)
    )
    return {uid: int(xp) for uid, xp in rows.all()}


async def _ranked(session: AsyncSession, ws: date, cohort_id: int) -> list[tuple[User, int]]:
    members = (
        await session.scalars(
            select(LeagueMembership).where(
                LeagueMembership.week_start == ws, LeagueMembership.cohort_id == cohort_id
            )
        )
    ).all()
    ids = [m.user_id for m in members]
    users = {u.id: u for u in (await session.scalars(select(User).where(User.id.in_(ids)))).all()}
    xp = await _weekly_xp(session, ids, ws)
    ranked = sorted(((users[i], xp.get(i, 0)) for i in ids), key=lambda t: (-t[1], t[0].id))
    return ranked


async def _tier_for_new_week(session: AsyncSession, user: User, ws: date) -> int:
    prev = await session.scalar(
        select(LeagueMembership)
        .where(LeagueMembership.user_id == user.id, LeagueMembership.week_start < ws)
        .order_by(LeagueMembership.week_start.desc())
        .limit(1)
    )
    if prev is None:
        return 0
    ranked = await _ranked(session, prev.week_start, prev.cohort_id)
    rank = next((i + 1 for i, (u, _) in enumerate(ranked) if u.id == user.id), len(ranked))
    if rank <= PROMOTE and prev.tier < len(TIERS) - 1:
        return prev.tier + 1
    if rank > len(ranked) - DEMOTE and prev.tier > 0:
        return prev.tier - 1
    return prev.tier


async def _fill_cohort_with_bots(session: AsyncSession, ws: date, tier: int, cohort_id: int) -> None:
    taken = select(LeagueMembership.user_id).where(LeagueMembership.week_start == ws)
    free = list(
        (await session.scalars(select(User).where(User.is_bot, User.id.not_in(taken)))).all()
    )
    random.shuffle(free)
    bots = free[:BOTS_PER_COHORT]
    if len(bots) < BOTS_PER_COHORT:
        bots += await create_bots(session, BOTS_PER_COHORT - len(bots))
    start, _ = _week_bounds(ws)
    elapsed = max((datetime.now(UTC) - start).total_seconds(), 60)
    for bot in bots:
        session.add(LeagueMembership(user_id=bot.id, week_start=ws, tier=tier, cohort_id=cohort_id))
        xp = int(random.expovariate(1 / 90)) if random.random() > 0.15 else 0
        if xp:
            when = start + timedelta(seconds=random.uniform(0, elapsed))
            session.add(XpEvent(user_id=bot.id, amount=xp, source="bot", created_at=when))


async def _simulate_bot_activity(session: AsyncSession, ws: date, cohort_id: int) -> None:
    """Give bots a little XP over time so the board feels alive."""
    bot_ids = (
        await session.scalars(
            select(LeagueMembership.user_id)
            .join(User, User.id == LeagueMembership.user_id)
            .where(LeagueMembership.week_start == ws, LeagueMembership.cohort_id == cohort_id, User.is_bot)
        )
    ).all()
    if not bot_ids:
        return
    last = await session.scalar(
        select(func.max(XpEvent.created_at)).where(XpEvent.user_id.in_(bot_ids), XpEvent.source == "bot")
    )
    now = datetime.now(UTC)
    if last is not None and now - last < timedelta(hours=1):
        return
    for bot_id in random.sample(list(bot_ids), k=max(1, len(bot_ids) // 3)):
        session.add(XpEvent(user_id=bot_id, amount=random.randint(10, 40), source="bot", created_at=now))


async def ensure_membership(session: AsyncSession, user: User, on: date) -> LeagueMembership:
    ws = week_start(on)
    m = await session.scalar(
        select(LeagueMembership).where(
            LeagueMembership.user_id == user.id, LeagueMembership.week_start == ws
        )
    )
    if m:
        return m
    tier = await _tier_for_new_week(session, user, ws)
    open_cohort = await session.scalar(
        select(LeagueMembership.cohort_id)
        .where(LeagueMembership.week_start == ws, LeagueMembership.tier == tier)
        .group_by(LeagueMembership.cohort_id)
        .having(func.count() < COHORT_SIZE)
        .limit(1)
    )
    if open_cohort is None:
        open_cohort = (await session.scalar(select(func.max(LeagueMembership.cohort_id))) or 0) + 1
        await _fill_cohort_with_bots(session, ws, tier, open_cohort)
    m = LeagueMembership(user_id=user.id, week_start=ws, tier=tier, cohort_id=open_cohort)
    session.add(m)
    await session.flush()
    return m


async def leaderboard_for(session: AsyncSession, user: User) -> LeaderboardOut:
    done = await session.scalar(
        select(func.count()).select_from(LessonCompletion).where(LessonCompletion.user_id == user.id)
    )
    if not done:
        return LeaderboardOut(locked=True, lessons_needed=1, tiers=TIERS)
    on = today()
    m = await ensure_membership(session, user, on)
    await _simulate_bot_activity(session, m.week_start, m.cohort_id)
    await session.flush()
    ranked = await _ranked(session, m.week_start, m.cohort_id)
    await session.commit()
    week_end = m.week_start + timedelta(days=7)
    return LeaderboardOut(
        locked=False,
        tier=m.tier,
        tier_name=TIERS[m.tier],
        tiers=TIERS,
        week_end=week_end,
        days_left=(week_end - on).days,
        promotion_count=PROMOTE if m.tier < len(TIERS) - 1 else 0,
        demotion_count=DEMOTE if m.tier > 0 else 0,
        entries=[
            LeaderboardEntry(
                rank=i + 1, user_id=u.id, name=u.name, avatar_color=u.avatar_color,
                xp=xp, is_me=u.id == user.id,
            )
            for i, (u, xp) in enumerate(ranked)
        ],
    )
