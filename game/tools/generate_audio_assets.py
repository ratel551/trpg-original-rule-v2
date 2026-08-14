"""Generate original, redistributable nonverbal voice cues.

The generator is deterministic and uses only Python's standard library.  It is
kept in the repository so fallback ambience and every shipped voice cue can be
reproduced without an external recording or a third-party voice/font licence.
Production BGM is preserved unless --replace-bgm-with-procedural is explicit.
"""

from __future__ import annotations

import argparse
import math
import random
import wave
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
RATE = 44_100


def write_wav(path: Path, samples: list[float] | list[tuple[float, float]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = bytearray()
    stereo = bool(samples) and isinstance(samples[0], tuple)
    for value in samples:
        channels = value if isinstance(value, tuple) else (value,)
        for channel in channels:
            clipped = max(-1.0, min(1.0, channel))
            frames += int(clipped * 32767).to_bytes(2, "little", signed=True)
    with wave.open(str(path), "wb") as output:
        output.setnchannels(2 if stereo else 1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(frames)


def ambience(kind: str, duration: float = 32.0) -> list[tuple[float, float]]:
    rng = random.Random(
        {
            "nox_office": 11,
            "apartment": 23,
            "mansion": 37,
            "index_room": 53,
            "coast": 71,
            "still_sea": 89,
            "coast_tension": 97,
            "still_sea_combat": 101,
        }[kind]
    )
    values: list[tuple[float, float]] = []
    low_noise = 0.0
    side_noise = 0.0
    coastal_music = {
        "coast": (
            (73.42, 87.31, 110.00),
            (65.41, 82.41, 110.00),
            (58.27, 73.42, 98.00),
            (65.41, 82.41, 103.83),
        ),
        "coast_tension": (
            (55.00, 73.42, 77.78),
            (51.91, 69.30, 73.42),
            (49.00, 65.41, 69.30),
            (51.91, 69.30, 77.78),
        ),
        "still_sea": (
            (41.20, 61.74, 92.50),
            (38.89, 58.27, 87.31),
            (36.71, 55.00, 82.41),
            (38.89, 58.27, 92.50),
        ),
        "still_sea_combat": (
            (55.00, 58.27, 82.41),
            (51.91, 55.00, 77.78),
            (49.00, 55.00, 73.42),
            (51.91, 58.27, 82.41),
        ),
    }
    for frame in range(int(duration * RATE)):
        t = frame / RATE
        low_noise = low_noise * 0.997 + rng.uniform(-1.0, 1.0) * 0.003
        side_noise = side_noise * 0.995 + rng.uniform(-1.0, 1.0) * 0.005
        fade = min(1.0, t / 0.6, (duration - t) / 0.6)
        if kind == "nox_office":
            sample = (
                math.sin(math.tau * 52.0 * t) * 0.010
                + math.sin(math.tau * 78.0 * t) * 0.006
                + low_noise * 0.12
            )
            # A distant clock-like wooden tick.
            phase = t % 2.0
            if phase < 0.025:
                sample += math.sin(math.tau * 910.0 * phase) * (1.0 - phase / 0.025) * 0.025
        elif kind == "apartment":
            sample = math.sin(math.tau * 50.0 * t) * 0.008 + low_noise * 0.18
            phase = (t + 0.7) % 4.1
            if phase < 0.06:
                sample += math.sin(math.tau * 120.0 * phase) * (1.0 - phase / 0.06) * 0.018
        elif kind == "mansion":
            sample = (
                math.sin(math.tau * 43.0 * t) * 0.012
                + math.sin(math.tau * 64.5 * t) * 0.005
                + low_noise * 0.10
            )
            phase = (t + 0.2) % 3.0
            if phase < 0.045:
                sample += math.sin(math.tau * 680.0 * phase) * (1.0 - phase / 0.045) * 0.020
        elif kind == "index_room":
            sample = (
                math.sin(math.tau * 38.0 * t) * 0.018
                + math.sin(math.tau * (71.0 + math.sin(t * 0.11)) * t) * 0.007
                + low_noise * 0.06
            )
        else:
            # SCN_003 uses an evolving four-part harmonic bed rather than a
            # single test tone. Exploration, decision and combat each receive
            # a distinct motif while retaining the same sonic identity.
            chords = coastal_music[kind]
            chord = chords[min(3, int(t / (duration / 4.0)))]
            pad_l = 0.0
            pad_r = 0.0
            for note_index, frequency in enumerate(chord):
                breath = 0.72 + 0.28 * math.sin(
                    math.tau * (0.027 + note_index * 0.006) * t
                )
                pad_l += math.sin(math.tau * frequency * 0.997 * t) * breath
                pad_r += math.sin(math.tau * frequency * 1.003 * t + 0.35) * breath
            intensity = 0.006 if kind == "coast" else 0.008
            left = pad_l * intensity + low_noise * 0.11
            right = pad_r * intensity + side_noise * 0.10

            # An incomplete bell phrase answers at irregular-feeling intervals.
            bell_period = 8.0 if kind in ("coast", "still_sea") else 4.0
            bell_phase = (t + (1.3 if kind == "coast" else 0.4)) % bell_period
            if bell_phase < 1.6:
                bell_env = math.exp(-2.8 * bell_phase)
                bell_root = 220.0 if kind == "coast" else 174.61
                bell = (
                    math.sin(math.tau * bell_root * bell_phase) * 0.018
                    + math.sin(math.tau * bell_root * 1.503 * bell_phase) * 0.010
                    + math.sin(math.tau * bell_root * 2.17 * bell_phase) * 0.005
                ) * bell_env
                left += bell * 0.72
                right += bell

            if kind == "coast":
                # Rope and hull movement keep the harbor physically present.
                creak_phase = (t + 0.35) % 5.3
                if creak_phase < 0.16:
                    creak = (
                        math.sin(math.tau * (148.0 - 62.0 * creak_phase) * creak_phase)
                        * (1.0 - creak_phase / 0.16)
                        * 0.022
                    )
                    left += creak
                    right += creak * 0.55
            elif kind == "coast_tension":
                pulse = max(0.0, math.sin(math.tau * 0.72 * t)) ** 8
                left += math.sin(math.tau * 46.25 * t) * pulse * 0.025
                right += math.sin(math.tau * 46.25 * t + 0.18) * pulse * 0.025
            elif kind == "still_sea":
                left += math.sin(math.tau * 29.14 * t) * 0.014
                right += math.sin(math.tau * 29.14 * t + 0.12) * 0.014
            else:
                # A restrained 7-beat pulse supports combat without becoming
                # heroic trailer music or masking dialogue.
                beat = int((t * 2.8) % 7)
                beat_phase = (t * 2.8) % 1.0
                if beat in (0, 3, 5):
                    hit = math.exp(-13.0 * beat_phase)
                    left += math.sin(math.tau * (54.0 - 18.0 * beat_phase) * t) * hit * 0.055
                    right += math.sin(math.tau * (51.0 - 16.0 * beat_phase) * t) * hit * 0.050
                scrape = math.sin(math.tau * 0.19 * t) * side_noise * 0.16
                left += scrape
                right -= scrape
            values.append((left * max(0.0, fade), right * max(0.0, fade)))
            continue
        values.append((sample * max(0.0, fade), sample * max(0.0, fade)))
    return values


def voice_cue(base: float, pattern: tuple[float, ...], duration: float = 0.72) -> list[float]:
    values: list[float] = []
    frame_count = int(duration * RATE)
    segment = duration / len(pattern)
    for frame in range(frame_count):
        t = frame / RATE
        index = min(len(pattern) - 1, int(t / segment))
        local = (t - index * segment) / segment
        envelope = math.sin(math.pi * local) ** 1.8
        attack = min(1.0, t / 0.025)
        release = min(1.0, (duration - t) / 0.05)
        frequency = base * pattern[index]
        sample = (
            math.sin(math.tau * frequency * t) * 0.055
            + math.sin(math.tau * frequency * 2.01 * t) * 0.012
        ) * envelope * attack * release
        values.append(sample)
    return values


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--replace-bgm-with-procedural",
        action="store_true",
        help="replace the SongForge masters with deterministic fallback ambience",
    )
    args = parser.parse_args()
    ambience_dir = ROOT / "assets" / "audio" / "ambience"
    voices_dir = ROOT / "assets" / "audio" / "voices"
    if args.replace_bgm_with_procedural:
        for name in (
            "nox_office",
            "apartment",
            "mansion",
            "index_room",
            "coast",
            "coast_tension",
            "still_sea",
            "still_sea_combat",
        ):
            write_wav(ambience_dir / f"{name}.wav", ambience(name))
    definitions = {
        "nox": (162.0, (1.0, 0.84, 1.12, 0.92)),
        "mori": (128.0, (1.0, 0.94, 0.88)),
        "tachibana": (194.0, (1.0, 1.08, 0.98)),
        "chizuru": (226.0, (1.0, 1.12, 1.04, 0.94)),
        "seno": (176.0, (1.0, 0.96, 1.05)),
        "takamine": (112.0, (1.0, 0.78, 0.91, 0.70)),
        "kuze": (148.0, (1.0, 0.91, 1.04, 0.86)),
        "makihara": (132.0, (1.0, 0.88, 0.96, 0.82)),
        "miwa": (154.0, (1.0, 0.92, 1.08, 0.86)),
        "katase": (168.0, (1.0, 0.97, 0.90)),
        "kuze_scn003": (184.0, (1.0, 1.06, 0.96, 1.02)),
        "minato": (142.0, (1.0, 0.84, 0.72, 0.93)),
    }
    for name, (base, pattern) in definitions.items():
        write_wav(voices_dir / f"{name}.wav", voice_cue(base, pattern))
    if args.replace_bgm_with_procedural:
        print("Generated 8 procedural fallback loops and 12 character voice cues.")
    else:
        print("Generated 12 character voice cues; preserved SongForge BGM masters.")


if __name__ == "__main__":
    main()
