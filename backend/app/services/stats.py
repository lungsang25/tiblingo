from datetime import UTC, date, datetime, timedelta

from app.core.config import get_settings
from app.models import User, UserStats
from app.schemas import MeOut, StatsOut, UserOut


def today() -> date:
    return datetime.now(UTC).date()


def refresh_daily(stats: UserStats, on: date | None = None) -> None:
    """Refill hearts once per day (Phase 1 simplification of Duolingo's heart regen)."""
    on = on or today()
    if stats.hearts_refilled_on != on:
        stats.hearts = get_settings().max_hearts
        stats.hearts_refilled_on = on


def record_activity(stats: UserStats, on: date | None = None) -> None:
    on = on or today()
    if stats.last_active_date == on:
        return
    if stats.last_active_date == on - timedelta(days=1):
        stats.streak_count += 1
    else:
        stats.streak_count = 1
    stats.last_active_date = on


def effective_streak(stats: UserStats, on: date | None = None) -> int:
    on = on or today()
    if stats.last_active_date in (on, on - timedelta(days=1)):
        return stats.streak_count
    return 0


def stats_out(stats: UserStats) -> StatsOut:
    return StatsOut(
        xp_total=stats.xp_total,
        gems=stats.gems,
        hearts=stats.hearts,
        max_hearts=get_settings().max_hearts,
        streak=effective_streak(stats),
        practiced_today=stats.last_active_date == today(),
    )


def me_out(user: User) -> MeOut:
    return MeOut(
        user=UserOut.model_validate(user),
        stats=stats_out(user.stats),
        daily_goal_min=user.onboarding.daily_goal_min if user.onboarding else 10,
    )
