from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "postgresql+asyncpg://tiblingo:tiblingo@localhost:5432/tiblingo"
    jwt_secret: str = "dev-only-secret-change-me-in-production-0001"
    jwt_algorithm: str = "HS256"
    jwt_expire_minutes: int = 60 * 24 * 30
    cors_origins: list[str] = ["*"]

    max_hearts: int = 5
    chest_gems: int = 20
    practice_xp: int = 10
    # Jump-ahead unit test
    jump_questions: int = 10
    jump_max_mistakes: int = 3  # the test ends (failed) on this many mistakes
    jump_xp: int = 20


@lru_cache
def get_settings() -> Settings:
    return Settings()
