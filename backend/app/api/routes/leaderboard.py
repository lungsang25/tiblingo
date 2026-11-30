from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.db import get_session
from app.core.security import get_current_user
from app.models import User
from app.schemas import LeaderboardOut
from app.services.league import leaderboard_for

router = APIRouter(prefix="/leaderboard", tags=["leaderboard"])


@router.get("/current", response_model=LeaderboardOut)
async def current_leaderboard(
    user: User = Depends(get_current_user), session: AsyncSession = Depends(get_session)
) -> LeaderboardOut:
    return await leaderboard_for(session, user)
