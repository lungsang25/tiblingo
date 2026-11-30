from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.db import get_session
from app.core.security import get_current_user
from app.models import User
from app.schemas import MeOut
from app.services.stats import me_out, refresh_daily

router = APIRouter(tags=["me"])


@router.get("/me", response_model=MeOut)
async def get_me(
    user: User = Depends(get_current_user), session: AsyncSession = Depends(get_session)
) -> MeOut:
    refresh_daily(user.stats)
    await session.commit()
    return me_out(user)
