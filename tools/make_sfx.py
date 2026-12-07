"""Synthesise the answer feedback sounds as dranyen (Tibetan lute) plucks.

    python3 tools/make_sfx.py            # needs ffmpeg; writes app/assets/audio/sfx/*.mp3
    python3 tools/make_sfx.py wrong      # or only the named sounds

Original sounds, no samples: Karplus-Strong plucked strings shaped to suggest a
dranyen (སྒྲ་སྙན) - doubled strings tuned a few cents apart, plucked near the
bridge for its bright twang, with a skin-body resonance around 1 kHz.

correct.mp3  quick rising pentatonic phrase over a drone (encouraging)
wrong.mp3    two slower, darker plucks, the second sliding down (a gentle sigh)

With TRANSPOSE = -5 they sound as A4-B4-E5 over A3, and E4 -> C#4 sliding to B3.
Change TRANSPOSE for higher/lower, or tweak the phrases at the bottom, and re-run.
"""

import math
import random
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

RATE = 44100
# Shift every note by this many semitones (-12 = an octave lower). The phrases
# below are written in their original key; -5 plays them a fourth lower.
TRANSPOSE = -5
OUT = Path(__file__).resolve().parents[1] / "app" / "assets" / "audio" / "sfx"


def note(name: str) -> float:
    """'A4' / 'F#4' -> frequency in Hz."""
    steps = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    letter, rest = name[0], name[1:]
    sharp = rest.startswith("#")
    octave = int(rest[1:] if sharp else rest)
    return 440.0 * 2 ** ((steps[letter] + sharp + 12 * (octave - 4) + TRANSPOSE) / 12)


def string(freq: float, seconds: float, brightness: float, sustain: float, rng: random.Random) -> list[float]:
    """One plucked string (Karplus-Strong with fractional tuning).

    brightness: 0..1, how much high end survives in the loop.
    sustain: loop gain (closer to 1 rings longer).
    """
    # The loop filter delays by half a sample, scaled by how much averaging it does.
    period = RATE / freq - 0.5 * (1 - brightness)
    n = int(period)
    frac = period - n
    c = (1 - frac) / (1 + frac)  # all-pass coefficient for the fractional part
    # Excitation: a noise burst, plucked near the bridge (comb notch) for twang.
    burst = [rng.uniform(-1, 1) for _ in range(n)]
    pick = max(1, int(n * 0.13))
    buf = [burst[i] - 0.9 * burst[i - pick] if i >= pick else burst[i] for i in range(n)]
    out = []
    idx = 0
    prev = 0.0
    ap_x = ap_y = 0.0
    total = int(seconds * RATE)
    for _ in range(total):
        cur = buf[idx]
        # Loop filter: blend of averaging (dark) and pass-through (bright).
        lp = (1 - brightness) * 0.5 * (cur + prev) + brightness * cur
        prev = cur
        # Fractional delay all-pass keeps the pitch in tune.
        ap = c * lp + ap_x - c * ap_y
        ap_x, ap_y = lp, ap
        buf[idx] = sustain * ap
        out.append(cur)
        idx = (idx + 1) % n
    return out


def course(freq: float, seconds: float, brightness: float, sustain: float, seed: int) -> list[float]:
    """Dranyen courses are doubled: two strings a few cents apart shimmer."""
    rng = random.Random(seed)
    a = string(freq * 2 ** (-4 / 1200), seconds, brightness, sustain, rng)
    b = string(freq * 2 ** (4 / 1200), seconds, brightness, sustain, rng)
    out = [(x + 0.8 * y) / 1.8 for x, y in zip(a, b)]
    # Damp the string over the last 60 ms so notes end softly, never with a click.
    fade = int(0.06 * RATE)
    for i in range(fade):
        out[-fade + i] *= math.cos(0.5 * math.pi * i / fade) ** 2
    return out


def bend(samples: list[float], start: float, cents: float, over: float) -> list[float]:
    """Slide the pitch down (or up) by `cents`, starting at `start` seconds."""
    out = []
    pos = 0.0
    t = 0.0
    while pos < len(samples) - 1:
        i = int(pos)
        out.append(samples[i] + (samples[i + 1] - samples[i]) * (pos - i))
        k = min(1.0, max(0.0, (t - start) / over))
        k = k * k * (3 - 2 * k)  # ease in/out
        pos += 2 ** (cents * k / 1200)
        t += 1 / RATE
    return out


def biquad(x: list[float], b0, b1, b2, a1, a2) -> list[float]:
    y = []
    x1 = x2 = y1 = y2 = 0.0
    for s in x:
        v = b0 * s + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, s, y1, v
        y.append(v)
    return y


def body(x: list[float], twang_hz: float, gain_db: float) -> list[float]:
    """Skin-body colour: cut rumble below ~110 Hz, peak around twang_hz."""
    # High-pass (RBJ cookbook), Q 0.7.
    w = 2 * math.pi * 110 / RATE
    alpha = math.sin(w) / (2 * 0.7)
    cw = math.cos(w)
    a0 = 1 + alpha
    x = biquad(x, (1 + cw) / 2 / a0, -(1 + cw) / a0, (1 + cw) / 2 / a0, -2 * cw / a0, (1 - alpha) / a0)
    # Peaking EQ, Q 1.2.
    a = 10 ** (gain_db / 40)
    w = 2 * math.pi * twang_hz / RATE
    alpha = math.sin(w) / (2 * 1.2)
    cw = math.cos(w)
    a0 = 1 + alpha / a
    return biquad(x, (1 + alpha * a) / a0, -2 * cw / a0, (1 - alpha * a) / a0, -2 * cw / a0, (1 - alpha / a) / a0)


def mix(length: float, parts: list[tuple[float, list[float], float]]) -> list[float]:
    """parts: (start seconds, samples, gain)."""
    out = [0.0] * int(length * RATE)
    for start, samples, gain in parts:
        off = int(start * RATE)
        for i, s in enumerate(samples[: len(out) - off]):
            out[off + i] += gain * s
    # Short fade-out so the tail never clicks.
    fade = int(0.08 * RATE)
    for i in range(fade):
        out[-fade + i] *= 1 - i / fade
    return out


def render(samples: list[float], peak: float) -> list[int]:
    scale = peak / max(abs(s) for s in samples)
    return [int(s * scale * 32767) for s in samples]


def correct() -> list[float]:
    bright = dict(brightness=0.55, sustain=0.996)
    phrase = [
        (0.000, "D4", 0.9, 0.55),  # open drone string, struck with the first note
        (0.000, "D5", 0.45, 0.8),
        (0.075, "E5", 0.45, 0.85),
        (0.150, "A5", 0.65, 1.0),
    ]
    parts = [
        (t, course(note(n), dur, seed=i, **bright), g) for i, (t, n, dur, g) in enumerate(phrase)
    ]
    return body(mix(0.8, parts), twang_hz=1100, gain_db=5)


def wrong() -> list[float]:
    dark = dict(brightness=0.2, sustain=0.993)
    first = course(note("A4"), 0.3, seed=10, **dark)
    second = bend(course(note("F#4"), 0.55, seed=11, **dark), start=0.08, cents=-200, over=0.25)
    return body(mix(0.7, [(0.0, first, 0.8), (0.16, second, 1.0)]), twang_hz=900, gain_db=3)


def write_mp3(name: str, samples: list[int]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(struct.pack(f"<{len(samples)}h", *samples))
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
             "-codec:a", "libmp3lame", "-q:a", "2", str(OUT / f"{name}.mp3")],
            check=True,
        )
    print(f"wrote {OUT / name}.mp3")


if __name__ == "__main__":
    import sys

    sounds = {
        "correct": lambda: render(correct(), peak=0.7),
        "wrong": lambda: render(wrong(), peak=0.45),  # softer than correct
    }
    for name in sys.argv[1:] or sounds:
        write_mp3(name, sounds[name]())
