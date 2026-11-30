from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes import auth, course, jump, leaderboard, lessons, letters, me, practice
from app.core.config import get_settings

app = FastAPI(title="tiblingo API", version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=get_settings().cors_origins,
    allow_methods=["*"],
    allow_headers=["*"],
)

for r in (auth, me, course, jump, lessons, letters, leaderboard, practice):
    app.include_router(r.router)
app.include_router(jump.section_router)


@app.get("/health", tags=["meta"])
async def health() -> dict[str, str]:
    return {"status": "ok"}
