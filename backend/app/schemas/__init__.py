from datetime import date, datetime
from typing import Any

from pydantic import BaseModel, ConfigDict, EmailStr, Field, model_validator


class OnboardingIn(BaseModel):
    source: str | None = None
    motivation: str | None = None
    proficiency: int = 0
    daily_goal_min: int = 10
    notifications: bool = False


class RegisterIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=6, max_length=128)
    name: str = Field(min_length=1, max_length=100)
    age: int | None = Field(default=None, ge=3, le=120)
    onboarding: OnboardingIn = OnboardingIn()


class LoginIn(BaseModel):
    email: EmailStr
    password: str


class StatsOut(BaseModel):
    xp_total: int
    gems: int
    hearts: int
    max_hearts: int
    streak: int
    practiced_today: bool


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    email: str
    name: str
    age: int | None
    avatar_color: str
    created_at: datetime


class MeOut(BaseModel):
    user: UserOut
    stats: StatsOut
    daily_goal_min: int


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    me: MeOut


class LessonOut(BaseModel):
    id: int
    order: int
    kind: str
    title: str
    xp_reward: int
    status: str  # locked | current | completed
    sessions: int = 1  # plays needed to complete the node
    sessions_done: int = 0


class UnitOut(BaseModel):
    id: int
    order: int
    title: str
    title_bo: str
    color: str
    character_key: str
    guidebook: list[dict[str, Any]]
    lessons: list[LessonOut]


class SectionOut(BaseModel):
    id: int
    order: int
    title: str
    description: str
    locked: bool
    units: list[UnitOut]


class CourseOut(BaseModel):
    sections: list[SectionOut]
    current_lesson_id: int | None


class ExerciseOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    type: str
    prompt: str
    payload: dict[str, Any]


class LessonDetailOut(BaseModel):
    id: int
    kind: str
    title: str
    xp_reward: int
    unit_title: str
    character_key: str
    exercises: list[ExerciseOut]


class ScoreIn(BaseModel):
    correct: int = Field(ge=0)
    total: int = Field(ge=0)

    @model_validator(mode="after")
    def correct_within_total(self) -> "ScoreIn":
        if self.correct > self.total:
            raise ValueError("correct cannot exceed total")
        return self


class LessonCompleteIn(ScoreIn):
    duration_sec: int = Field(ge=0)
    hearts_lost: int = Field(default=0, ge=0)
    failed: bool = False
    mistake_exercise_ids: list[int] = []


class RewardOut(BaseModel):
    xp_earned: int
    gems_earned: int
    stats: StatsOut


class JumpCompleteIn(ScoreIn):
    duration_sec: int = Field(default=0, ge=0)
    mistake_exercise_ids: list[int] = []


class JumpResultOut(BaseModel):
    passed: bool
    xp_earned: int
    stats: StatsOut


class LetterOut(BaseModel):
    id: int
    char: str
    wylie: str
    category: str
    order: int
    strength: float
    audio: str  # relative to the app's assets/audio/, e.g. letters/ka


class LetterResult(BaseModel):
    letter_id: int
    correct: bool


class LetterPracticeCompleteIn(BaseModel):
    duration_sec: int = 0
    results: list[LetterResult]


class SessionOut(BaseModel):
    title: str
    exercises: list[ExerciseOut]
    # Set for tests (jump ahead): the session ends, failed, at this many mistakes and
    # missed questions aren't re-asked.
    max_mistakes: int | None = None


class PracticeSessionIn(BaseModel):
    mode: str = "mixed"  # mixed | mistakes


class PracticeCompleteIn(BaseModel):
    duration_sec: int = 0
    correct_exercise_ids: list[int] = []
    mistake_exercise_ids: list[int] = []


class MistakeOut(BaseModel):
    exercise: ExerciseOut
    created_at: datetime


class WordOut(BaseModel):
    tibetan: str
    wylie: str
    english: str
    unit_title: str


class LeaderboardEntry(BaseModel):
    rank: int
    user_id: int
    name: str
    avatar_color: str
    xp: int
    is_me: bool


class LeaderboardOut(BaseModel):
    locked: bool
    lessons_needed: int = 0
    tier: int = 0
    tier_name: str = ""
    tiers: list[str] = []
    week_end: date | None = None
    days_left: int = 0
    promotion_count: int = 0
    demotion_count: int = 0
    entries: list[LeaderboardEntry] = []
