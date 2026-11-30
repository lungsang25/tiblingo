import argparse
import asyncio

from app.core.db import SessionLocal, engine
from app.seed.builder import seed_content


async def main(reset: bool) -> None:
    async with SessionLocal() as session:
        created = await seed_content(session, reset=reset)
    await engine.dispose()
    print("Seeded course content." if created else "Content already present (use --reset to rebuild).")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Seed tiblingo course content")
    parser.add_argument("--reset", action="store_true", help="delete and rebuild content tables")
    asyncio.run(main(parser.parse_args().reset))
