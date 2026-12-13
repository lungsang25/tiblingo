from sqlalchemy import ForeignKey, Integer, String, Text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.db import Base


class Section(Base):
    __tablename__ = "sections"

    id: Mapped[int] = mapped_column(primary_key=True)
    order: Mapped[int] = mapped_column(Integer, unique=True)
    title: Mapped[str] = mapped_column(String(100))
    description: Mapped[str] = mapped_column(String(255), default="")

    units: Mapped[list["Unit"]] = relationship(
        back_populates="section", order_by="Unit.order", lazy="selectin"
    )


class Unit(Base):
    __tablename__ = "units"

    id: Mapped[int] = mapped_column(primary_key=True)
    section_id: Mapped[int] = mapped_column(ForeignKey("sections.id", ondelete="CASCADE"), index=True)
    order: Mapped[int] = mapped_column(Integer)
    title: Mapped[str] = mapped_column(String(100))
    title_bo: Mapped[str] = mapped_column(String(100), default="")
    color: Mapped[str] = mapped_column(String(9), default="#D4823C")
    character_key: Mapped[str] = mapped_column(String(30), default="mascot")
    guidebook: Mapped[list] = mapped_column(JSONB, default=list)

    section: Mapped[Section] = relationship(back_populates="units")
    lessons: Mapped[list["Lesson"]] = relationship(
        back_populates="unit", order_by="Lesson.order", lazy="selectin"
    )
    words: Mapped[list["Word"]] = relationship(back_populates="unit", order_by="Word.id")


class Lesson(Base):
    __tablename__ = "lessons"

    id: Mapped[int] = mapped_column(primary_key=True)
    unit_id: Mapped[int] = mapped_column(ForeignKey("units.id", ondelete="CASCADE"), index=True)
    order: Mapped[int] = mapped_column(Integer)
    # lesson | practice | chest | review
    kind: Mapped[str] = mapped_column(String(20), default="lesson")
    title: Mapped[str] = mapped_column(String(100), default="")
    xp_reward: Mapped[int] = mapped_column(Integer, default=10)
    # Times the node is played before it counts as done ("Session 1 of 4").
    sessions: Mapped[int] = mapped_column(Integer, default=1, server_default="1")

    unit: Mapped[Unit] = relationship(back_populates="lessons")
    exercises: Mapped[list["Exercise"]] = relationship(
        back_populates="lesson", order_by="Exercise.order"
    )


class Exercise(Base):
    __tablename__ = "exercises"

    id: Mapped[int] = mapped_column(primary_key=True)
    lesson_id: Mapped[int] = mapped_column(ForeignKey("lessons.id", ondelete="CASCADE"), index=True)
    order: Mapped[int] = mapped_column(Integer)
    # Which session of the lesson this belongs to (1-based). A play with no
    # exercises of its own uses the last session before it that has some.
    session: Mapped[int] = mapped_column(Integer, default=1, server_default="1")
    # select_meaning | select_tibetan | translate | select_image | select_translation | match
    # | listen_tap | translate_tap | translate_to_bo | fill_blank | listen_match
    type: Mapped[str] = mapped_column(String(30))
    prompt: Mapped[str] = mapped_column(Text)
    payload: Mapped[dict] = mapped_column(JSONB)

    lesson: Mapped[Lesson] = relationship(back_populates="exercises")


class Word(Base):
    __tablename__ = "words"

    id: Mapped[int] = mapped_column(primary_key=True)
    unit_id: Mapped[int] = mapped_column(ForeignKey("units.id", ondelete="CASCADE"), index=True)
    tibetan: Mapped[str] = mapped_column(String(100))
    wylie: Mapped[str] = mapped_column(String(100))
    english: Mapped[str] = mapped_column(String(100))

    unit: Mapped[Unit] = relationship(back_populates="words")


class Letter(Base):
    __tablename__ = "letters"

    id: Mapped[int] = mapped_column(primary_key=True)
    char: Mapped[str] = mapped_column(String(10))
    wylie: Mapped[str] = mapped_column(String(10))
    # consonant | vowel
    category: Mapped[str] = mapped_column(String(20))
    order: Mapped[int] = mapped_column(Integer)
