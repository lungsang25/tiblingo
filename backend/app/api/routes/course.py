from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.db import get_session
from app.core.security import get_current_user
from app.models import User
from app.schemas import CourseOut
from app.services.progress import course_for_user

router = APIRouter(tags=["course"])


@router.get("/course", response_model=CourseOut)
async def get_course(
    user: User = Depends(get_current_user), session: AsyncSession = Depends(get_session)
) -> CourseOut:
    return await course_for_user(session, user.id)
