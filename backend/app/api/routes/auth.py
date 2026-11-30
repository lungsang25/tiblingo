from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.db import get_session
from app.core.security import create_access_token, hash_password, verify_password
from app.models import User, UserOnboarding, UserStats
from app.schemas import LoginIn, RegisterIn, TokenOut
from app.services.league import AVATAR_COLORS
from app.services.stats import me_out, refresh_daily, today

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/register", response_model=TokenOut, status_code=status.HTTP_201_CREATED)
async def register(body: RegisterIn, session: AsyncSession = Depends(get_session)) -> TokenOut:
    email = body.email.lower()
    exists = await session.scalar(select(User.id).where(func.lower(User.email) == email))
    if exists:
        raise HTTPException(status.HTTP_409_CONFLICT, "An account with this email already exists")
    user = User(
        email=email,
        password_hash=hash_password(body.password),
        name=body.name.strip(),
        age=body.age,
        avatar_color=AVATAR_COLORS[sum(email.encode()) % len(AVATAR_COLORS)],
    )
    user.stats = UserStats(hearts=5, hearts_refilled_on=today(), gems=500, xp_total=0, streak_count=0)
    user.onboarding = UserOnboarding(**body.onboarding.model_dump())
    session.add(user)
    await session.commit()
    await session.refresh(user)
    return TokenOut(access_token=create_access_token(user.id), me=me_out(user))


@router.post("/login", response_model=TokenOut)
async def login(body: LoginIn, session: AsyncSession = Depends(get_session)) -> TokenOut:
    user = await session.scalar(
        select(User).where(func.lower(User.email) == body.email.lower(), User.is_bot.is_(False))
    )
    if user is None or not verify_password(body.password, user.password_hash):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Incorrect email or password")
    refresh_daily(user.stats)
    await session.commit()
    return TokenOut(access_token=create_access_token(user.id), me=me_out(user))
