import os
import uuid

# Always point the app at the *test* database (tables are dropped and recreated),
# before anything imports app.core.db.
os.environ["DATABASE_URL"] = os.environ.get(
    "TEST_DATABASE_URL", "postgresql+asyncpg://tiblingo:tiblingo@localhost:5432/tiblingo_test"
)

import pytest
from httpx import ASGITransport, AsyncClient

from app.core.db import Base, SessionLocal, engine
from app.main import app
from app.seed.builder import seed_content


@pytest.fixture(scope="session", autouse=True)
async def database():
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.drop_all)
        await conn.run_sync(Base.metadata.create_all)
    async with SessionLocal() as session:
        await seed_content(session)
    yield
    await engine.dispose()


@pytest.fixture
async def client():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
        yield c


@pytest.fixture
async def auth_client(client):
    email = f"learner-{uuid.uuid4().hex[:8]}@example.com"
    r = await client.post(
        "/auth/register",
        json={
            "email": email, "password": "secret123", "name": "Learner", "age": 25,
            "onboarding": {"source": "friends", "motivation": "culture", "proficiency": 0,
                           "daily_goal_min": 10, "notifications": True},
        },
    )
    assert r.status_code == 201, r.text
    client.headers["Authorization"] = f"Bearer {r.json()['access_token']}"
    client.email = email
    return client
