#!/usr/bin/env python3
"""Generates the offline demo audio assets for Sicnorp (assets/audio/).

Everything the app plays in the Offline Showcase is baked here:

- voice clips per language (assets/audio/{ru,en}/*.wav) - the virtual
  callee and spoken effect lines, synthesized with espeak-ng (robotic
  voice is a feature, not a bug);
- language-neutral effect stems (assets/audio/stems/*.wav) - sitcom
  laugh, applause, crickets, drill, seagulls, siren, airport PA,
  elevator music, radio static, censor beep, fanfare, simlish babble.

All files: WAV PCM, 16 kHz, mono, 16-bit - small enough to ship and
decodable byte-by-byte by the Dart-side DSP (lib/data/services/voice_fx.dart).

Requires: espeak-ng, ffmpeg, python3 with numpy. Idempotent: overwrites.
"""

from __future__ import annotations

import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "assets" / "audio"
SR = 16000


# ----------------------------------------------------------------- utils

def save(path: Path, samples: np.ndarray) -> None:
    """Write float samples (-1..1) as 16-bit mono WAV."""
    path.parent.mkdir(parents=True, exist_ok=True)
    clipped = np.clip(samples, -1.0, 1.0)
    pcm = (clipped * 32767).astype(np.int16)
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    print(f"  {path.relative_to(ROOT)}  {len(samples)/SR:.2f}s  "
          f"{path.stat().st_size/1024:.0f} KB")


def speak(text: str, voice: str, pitch: int = 45, speed: int = 150,
          amp: float = 0.85) -> np.ndarray:
    """Synthesize a phrase with espeak-ng, resampled to SR mono s16."""
    with tempfile.TemporaryDirectory() as tmp:
        raw = Path(tmp) / "raw.wav"
        out = Path(tmp) / "out.wav"
        subprocess.run(
            ["espeak-ng", f"-v{voice}", f"-p{pitch}", f"-s{speed}",
             f"-a{int(amp * 200)}", "-w", str(raw), text],
            check=True, capture_output=True)
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw),
             "-ar", str(SR), "-ac", "1", "-sample_fmt", "s16", str(out)],
            check=True, capture_output=True)
        with wave.open(str(out), "rb") as f:
            pcm = np.frombuffer(f.readframes(f.getnframes()), dtype=np.int16)
    samples = pcm.astype(np.float64) / 32768.0
    peak = np.abs(samples).max()
    if peak > 0:
        samples = samples / peak * amp
    # небольшие поля до/после фразы, чтобы склейки не рубались в упор
    head = np.zeros(int(0.12 * SR))
    tail = np.zeros(int(0.25 * SR))
    return np.concatenate([head, samples, tail])


def silence(seconds: float) -> np.ndarray:
    return np.zeros(int(seconds * SR))


def t(duration: float) -> np.ndarray:
    return np.arange(int(duration * SR)) / SR


def env(n: int, attack: float = 0.01, release: float = 0.05) -> np.ndarray:
    """Attack/release envelope over n samples."""
    a = int(attack * SR)
    r = int(release * SR)
    e = np.ones(n)
    a = min(a, n)
    r = min(r, n)
    if a > 0:
        e[:a] *= np.linspace(0, 1, a)
    if r > 0:
        e[-r:] *= np.linspace(1, 0, r)
    return e


def norm(samples: np.ndarray, peak: float = 0.8) -> np.ndarray:
    m = np.abs(samples).max()
    return samples / m * peak if m > 0 else samples


def place(base: np.ndarray, at: float, piece: np.ndarray,
          gain: float = 1.0) -> np.ndarray:
    """Mix `piece` into `base` starting at second `at`."""
    i = int(at * SR)
    end = min(i + len(piece), len(base))
    if end > i:
        base[i:end] += piece[:end - i] * gain
    return base


# --------------------------------------------------------------- voices

VOICE = {
    "ru": {
        "voice": "ru",
        "voice_base": "Алло? Алло-алло? Ты меня слышишь? Так, ну давай, говори — я слушаю.",
        "voicemail_line": ("Здравствуйте, вы позвонили на секретную базу. "
                           "Ваш звонок очень важен для обороны планеты. "
                           "Оставьте сообщение после сигнала."),
        "excuse_line": "Не могу говорить: кот сдал меня в такси, и мы едем за новыми смыслами.",
        "queue_line": "Ваш звонок очень важен для нас. Вы сорок восьмой в очереди.",
        "redirect_line": ("Соединяю со случайным пользователем приложения. "
                          "Номер четыре восемьсот двенадцать."),
        "countdown": "Пять. Четыре. Три. Два. Один. Время вышло!",
        "over_line": "Приём.",
    },
    "en": {
        "voice": "en-us",
        "voice_base": "Hello? Hello? Can you hear me? Okay, go ahead — I'm listening.",
        "voicemail_line": ("Hello, you have reached a secret base. Your call "
                           "is vital for planetary defense. Leave a message "
                           "after the signal."),
        "excuse_line": ("Can't talk: my cat booked me a taxi, and we are off "
                        "to find new meaning."),
        "queue_line": "Your call is very important to us. You are caller number forty eight.",
        "redirect_line": "Connecting you to a random user of the app. Number four eight one two.",
        "countdown": "Five. Four. Three. Two. One. Time's up!",
        "over_line": "Over.",
    },
}


def gen_voices() -> None:
    print("Voice clips (espeak-ng):")
    for lang, lines in VOICE.items():
        voice_name = lines["voice"]
        for name, text in lines.items():
            if name == "voice":
                continue
            # секретарь — ниже и медленнее, обратный отсчёт — бодрее
            pitch = 40 if name == "voicemail_line" else 45
            speed = 145 if name == "voicemail_line" else 155
            save(AUDIO / lang / f"{name}.wav",
                 speak(text, voice_name, pitch=pitch, speed=speed))


# ---------------------------------------------------------------- stems

def gen_laugh() -> np.ndarray:
    """Роботизированный закадровый смех ситкома."""
    a = speak("Ha ha ha! Ha ha ha ha!", "en+f3", pitch=35, speed=175, amp=0.7)
    b = speak("Ha ha ha ha ha!", "en+f4", pitch=55, speed=165, amp=0.6)
    n = max(len(a), len(b)) + int(0.2 * SR)
    out = np.zeros(n)
    out[:len(a)] += a
    place(out, 0.35, b, 0.8)
    return norm(out, 0.75)


def gen_applause() -> np.ndarray:
    """Аплодисменты: россыпь хлопков поверх лёгкого шума зала."""
    rng = np.random.default_rng(42)
    dur = 3.0
    out = silence(dur)
    crowd = rng.normal(0, 1, len(out))
    crowd = np.convolve(crowd, np.ones(64) / 64, mode="same") * 0.12
    out += crowd * env(len(out), 0.3, 1.2)
    for _ in range(220):
        at = rng.uniform(0, dur - 0.06)
        ln = int(rng.uniform(0.008, 0.02) * SR)
        clap = rng.normal(0, 1, ln) * env(ln, 0.001, 0.006)
        out = place(out, at, clap, rng.uniform(0.25, 0.7))
    return norm(out, 0.8)


def gen_crickets() -> np.ndarray:
    """Сверчки: короткие чирпы 4.2 кГц."""
    rng = np.random.default_rng(7)
    out = silence(3.0)
    for _ in range(9):
        at = rng.uniform(0, 2.4)
        for k in range(3):
            piece = np.sin(2 * np.pi * 4200 * t(0.03)) * env(int(0.03 * SR), 0.002, 0.004)
            out = place(out, at + k * 0.05, piece, 0.5)
    return norm(out, 0.45)


def gen_drill() -> np.ndarray:
    """Перфоратор: гул 55 Гц с жёсткой амплитудной модуляцией + шум."""
    rng = np.random.default_rng(3)
    tt = t(3.5)
    buzz = np.sign(np.sin(2 * np.pi * 55 * tt)) * 0.5 + np.sin(2 * np.pi * 110 * tt) * 0.25
    mod = (np.sin(2 * np.pi * 27 * tt) > -0.2).astype(float)
    noise = rng.normal(0, 1, len(tt))
    noise = np.convolve(noise, np.ones(8) / 8, mode="same")
    out = buzz * mod * 0.8 + noise * 0.35
    return norm(out * env(len(out), 0.05, 0.4), 0.8)


def gen_seagulls() -> np.ndarray:
    """Кричащие чайки: нисходящие вибрато-крики."""
    rng = np.random.default_rng(11)
    out = silence(3.5)
    for _ in range(5):
        at = rng.uniform(0, 2.2)
        ln = rng.uniform(0.35, 0.55)
        tt = t(ln)
        f0 = rng.uniform(1150, 1400)
        freq = f0 - 380 * (tt / ln) + 60 * np.sin(2 * np.pi * 11 * tt)
        phase = 2 * np.pi * np.cumsum(freq) / SR
        cry = np.sin(phase) * env(int(ln * SR), 0.05, 0.18)
        cry += 0.35 * np.sin(2 * phase) * env(int(ln * SR), 0.05, 0.18)
        out = place(out, at, cry, rng.uniform(0.5, 0.8))
    return norm(out, 0.65)


def gen_siren() -> np.ndarray:
    """Сирена: медленное качание 600-900 Гц."""
    tt = t(4.0)
    freq = 750 + 150 * np.sign(np.sin(2 * np.pi * 0.55 * tt))
    phase = 2 * np.pi * np.cumsum(freq) / SR
    out = (np.sin(phase) + 0.4 * np.sin(2 * phase)) * env(len(tt), 0.4, 0.6)
    return norm(out, 0.7)


def gen_airport() -> np.ndarray:
    """Аэропорт: гонг PA + гул толпы."""
    rng = np.random.default_rng(5)
    dur = 4.0
    out = silence(dur)
    crowd = rng.normal(0, 1, len(out))
    crowd = np.convolve(crowd, np.ones(96) / 96, mode="same") * 0.25
    crowd *= (1 + 0.4 * np.sin(2 * np.pi * 0.7 * t(dur)))
    out += crowd * env(len(out), 0.6, 0.8)
    for i, f in enumerate((880, 1100, 1320)):
        at = i * 0.45
        piece = np.sin(2 * np.pi * f * t(0.28)) * env(int(0.28 * SR), 0.01, 0.12)
        out = place(out, at, piece, 0.55)
    return norm(out, 0.75)


def gen_elevator() -> np.ndarray:
    """Лифтовая музыка (Bossa Nova lite): мягкие плаки аккордов."""
    out = silence(4.0)
    # Am - D7 - G - Cmaj7 по полтакта, мягкое арпеджио
    chords = [
        [220.0, 261.63, 329.63],
        [220.0, 293.66, 369.99],
        [196.0, 246.94, 293.66],
        [261.63, 329.63, 392.0],
    ]
    step = 1.0 / SR
    note_len = 0.5
    idx = 0
    for bar in range(8):
        chord = chords[bar % 4]
        for k, f in enumerate(chord):
            at = bar * 0.5 + k * 0.16
            ln = note_len
            tt = t(ln)
            pluck = (np.sin(2 * np.pi * f * tt)
                     + 0.3 * np.sin(4 * np.pi * f * tt))
            pluck *= np.exp(-tt * 6)
            out = place(out, at, pluck, 0.4)
        idx += 1
    # мягкий шейк
    rng = np.random.default_rng(9)
    for i in range(16):
        at = i * 0.25 + 0.125
        piece = rng.normal(0, 1, int(0.05 * SR)) * env(int(0.05 * SR), 0.004, 0.02)
        out = place(out, at, piece, 0.06)
    return norm(out, 0.6)


def gen_static() -> np.ndarray:
    """Радио-помехи: рваные пакеты белого шума."""
    rng = np.random.default_rng(13)
    out = silence(3.0)
    at = 0.0
    while at < 2.8:
        ln = rng.uniform(0.08, 0.3)
        burst = rng.normal(0, 1, int(ln * SR))
        burst = burst * env(len(burst), 0.004, 0.01)
        out = place(out, at, burst, 0.8)
        at += ln + rng.uniform(0.05, 0.18)
    return norm(out, 0.55)


def gen_beep() -> np.ndarray:
    """Телевизионный «пик» цензуры: 1 кГц."""
    out = np.sin(2 * np.pi * 1000 * t(0.3)) * env(int(0.3 * SR), 0.004, 0.01)
    return norm(out, 0.85)


def gen_fanfare() -> np.ndarray:
    """Торжественная фанфара: арпеджио с вибрато."""
    notes = [261.63, 329.63, 392.0, 523.25, 659.25]
    out = silence(2.2)
    for i, f in enumerate(notes):
        at = i * 0.28
        ln = 0.7 if i == len(notes) - 1 else 0.3
        tt = t(ln)
        vib = 1 + 0.02 * np.sin(2 * np.pi * 6 * tt)
        wave_ = (np.sign(np.sin(2 * np.pi * f * vib * tt)) * 0.4
                 + np.sin(2 * np.pi * f * vib * tt) * 0.6)
        out = place(out, at, wave_ * env(int(ln * SR), 0.01, 0.15), 0.6)
    return norm(out, 0.8)


def gen_simlish() -> np.ndarray:
    """Симлиш: выдуманные эмоциональные фразы."""
    syll = ["blo", "zep", "mir", "shu", "ka", "ve", "do", "ta", "rin", "za",
            "pel", "noo", "ga", "fim", "lu", "bor", "wes", "chi"]
    rng = np.random.default_rng(21)
    out = silence(0.1)
    for _ in range(14):
        word = " ".join(rng.choice(syll, rng.integers(1, 3)))
        pitch = int(rng.integers(30, 85))
        speed = int(rng.integers(150, 210))
        piece = speak(str(word), "en", pitch=pitch, speed=speed, amp=0.6)
        out = np.concatenate([out, piece, silence(rng.uniform(0.02, 0.09))])
    return norm(out[:int(3.6 * SR)], 0.7)


def gen_typing() -> np.ndarray:
    """Стук клавиш авто-суфлёра."""
    rng = np.random.default_rng(17)
    out = silence(1.6)
    at = 0.0
    while at < 1.5:
        ln = int(0.004 * SR)
        tick = rng.normal(0, 1, ln) * env(ln, 0.0005, 0.001)
        out = place(out, at, tick, 0.8)
        at += rng.uniform(0.03, 0.14)
    return norm(out, 0.5)


def gen_whoosh() -> np.ndarray:
    """Свист-переброс (рулетка): шум со скользящей полосой."""
    rng = np.random.default_rng(23)
    dur = 0.8
    noise = rng.normal(0, 1, int(dur * SR))
    # простой свип по громкости и «высоте» (Баттерворта нет — делаем
    # скользящее среднее с растущим окном: звук уходит «вверх-вдаль»)
    windows = np.linspace(2, 90, len(noise)).astype(int)
    smoothed = np.empty_like(noise)
    csum = np.cumsum(np.insert(noise, 0, 0))
    for i, w in enumerate(windows):
        lo = max(0, i - w)
        smoothed[i] = (csum[i + 1] - csum[lo]) / (i - lo + 1)
    out = (noise - smoothed) * env(int(dur * SR), 0.08, 0.35)
    return norm(out, 0.6)


def gen_hangup() -> np.ndarray:
    """Клик сброса + короткий отбой."""
    out = silence(0.35)
    tick = np.zeros(int(0.01 * SR))
    tick[:] = 0.9
    out = place(out, 0.02, tick)
    tone = np.sin(2 * np.pi * 425 * t(0.18)) * env(int(0.18 * SR), 0.01, 0.05)
    out = place(out, 0.12, tone, 0.5)
    return norm(out, 0.8)


STEMS = {
    "laugh": gen_laugh,
    "applause": gen_applause,
    "crickets": gen_crickets,
    "drill": gen_drill,
    "seagulls": gen_seagulls,
    "siren": gen_siren,
    "airport": gen_airport,
    "elevator": gen_elevator,
    "static": gen_static,
    "beep": gen_beep,
    "fanfare": gen_fanfare,
    "simlish": gen_simlish,
    "typing": gen_typing,
    "whoosh": gen_whoosh,
    "hangup": gen_hangup,
}


def gen_stems() -> None:
    print("Effect stems:")
    for name, fn in STEMS.items():
        save(AUDIO / "stems" / f"{name}.wav", fn())


def main() -> None:
    gen_voices()
    gen_stems()
    total = sum(p.stat().st_size for p in AUDIO.rglob("*.wav"))
    files = len(list(AUDIO.rglob("*.wav")))
    print(f"\nDone: {files} files, {total / 1024 / 1024:.1f} MB in assets/audio/")


if __name__ == "__main__":
    main()
