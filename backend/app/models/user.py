from datetime import date, datetime

from sqlalchemy import Boolean, Date, DateTime, ForeignKey, Integer, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.db import Base


class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str] = mapped_column(String(255), unique=True, index=True)
    password_hash: Mapped[str] = mapped_column(String(255))
    name: Mapped[str] = mapped_column(String(100))
    age: Mapped[int | None] = mapped_column(Integer)
    avatar_color: Mapped[str] = mapped_column(String(9), default="#1CB0F6")
    is_bot: Mapped[bool] = mapped_column(Boolean, default=False, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    stats: Mapped["UserStats"] = relationship(back_populates="user", lazy="selectin", uselist=False)
    onboarding: Mapped["UserOnboarding | None"] = relationship(
        back_populates="user", lazy="selectin", uselist=False
    )


class UserOnboarding(Base):
    __tablename__ = "user_onboarding"

    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    source: Mapped[str | None] = mapped_column(String(50))
    motivation: Mapped[str | None] = mapped_column(String(50))
    proficiency: Mapped[int] = mapped_column(Integer, default=0)
    daily_goal_min: Mapped[int] = mapped_column(Integer, default=10)
    notifications: Mapped[bool] = mapped_column(Boolean, default=False)

    user: Mapped[User] = relationship(back_populates="onboarding")


class UserStats(Base):
    __tablename__ = "user_stats"

    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    xp_total: Mapped[int] = mapped_column(Integer, default=0)
    gems: Mapped[int] = mapped_column(Integer, default=500)
    hearts: Mapped[int] = mapped_column(Integer, default=5)
    hearts_refilled_on: Mapped[date | None] = mapped_column(Date)
    streak_count: Mapped[int] = mapped_column(Integer, default=0)
    last_active_date: Mapped[date | None] = mapped_column(Date)

    user: Mapped[User] = relationship(back_populates="stats")
