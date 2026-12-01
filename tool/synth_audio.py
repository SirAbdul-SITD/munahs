"""Synthesises every Whiskword sound from scratch (no samples).

Techniques: Karplus-Strong plucked strings, two-operator FM bells/keys and
band-passed noise. Music is rendered into a ring buffer so note tails wrap
round to the start, which makes each track loop without a click.

Run: python3 tool/synth_audio.py
"""
import os
import wave

import numpy as np

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets")
rng = np.random.default_rng(20261201)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def envelope(n, attack=0.005, release=0.08, curve=4.0):
    t = np.arange(n) / SR
    dur = n / SR
    env = np.minimum(1.0, t / max(attack, 1e-4))
    tail = np.clip((dur - t) / max(release, 1e-4), 0, 1)
    return env * tail * np.exp(-curve * t / max(dur, 1e-3))


def pluck(freq, dur, bright=0.5, decay=0.996):
    """Karplus-Strong: a noise burst circulating in a damped delay line."""
    n = int(dur * SR)
    period = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, period)
    # Darker strings get a pre-smoothed burst.
    for _ in range(int((1 - bright) * 4)):
        buf = 0.5 * (buf + np.roll(buf, 1))
    out = np.empty(n)
    for i in range(n):
        j = i % period
        out[i] = buf[j]
        buf[j] = decay * 0.5 * (buf[j] + buf[(j + 1) % period])
    return out * envelope(n, 0.001, 0.03, 0.5)


def fm(freq, dur, ratio=2.0, index=2.0, index_decay=6.0, curve=4.0):
    """Two-operator FM; the modulation index fades for a bell-like tone."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    idx = index * np.exp(-index_decay * t)
    sig = np.sin(2 * np.pi * freq * t + idx * np.sin(2 * np.pi * freq * ratio * t))
    return sig * envelope(n, 0.004, 0.05, curve)


def bandnoise(dur, lo, hi, sweep=1.0):
    """White noise band-limited in the frequency domain, centre swept over time."""
    n = int(dur * SR)
    noise = rng.normal(0, 1, n)
    out = np.zeros(n)
    hop = 256
    win = np.hanning(hop * 2)
    for start in range(0, n - hop * 2, hop):
        frac = start / n
        c_lo = lo * (sweep ** frac)
        c_hi = hi * (sweep ** frac)
        seg = np.fft.rfft(noise[start:start + hop * 2] * win)
        f = np.fft.rfftfreq(hop * 2, 1 / SR)
        seg[(f < c_lo) | (f > c_hi)] = 0
        out[start:start + hop * 2] += np.fft.irfft(seg)
    return out / (np.max(np.abs(out)) + 1e-9)


def glide(f0, f1, dur, shape="sine"):
    n = int(dur * SR)
    f = np.geomspace(f0, f1, n)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) if shape == "sine" else np.sign(np.sin(ph)) * 0.5


def place(buf, sig, at, gain=1.0, wrap=False):
    start = int(at * SR)
    if wrap:
        idx = (start + np.arange(len(sig))) % len(buf)
        np.add.at(buf, idx, sig * gain)
    else:
        end = min(len(buf), start + len(sig))
        buf[start:end] += sig[: end - start] * gain


def write(path, sig, peak=0.85, fade=False):
    sig = sig - np.mean(sig)
    if fade:
        sig = fade_ends(sig)
    sig = sig / (np.max(np.abs(sig)) + 1e-9) * peak
    pcm = (sig * 32767).astype("<i2")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"{os.path.relpath(path, ROOT):28s} {len(sig) / SR:6.2f}s")


def fade_ends(sig, ms=6):
    k = int(SR * ms / 1000)
    sig[:k] *= np.linspace(0, 1, k)
    sig[-k:] *= np.linspace(1, 0, k)
    return sig


# ---------------------------------------------------------------- effects
def sfx():
    d = os.path.join(ROOT, "sfx")
    # Letter tap: a short wooden tock.
    tap = pluck(hz(84), 0.09, bright=0.9, decay=0.97) + 0.4 * fm(hz(96), 0.09, 1.0, 0.5, 30, 30)
    write(f"{d}/tap.wav", tap, 0.6, fade=True)
    # Undo: soft falling blip.
    write(f"{d}/undo.wav", glide(900, 450, 0.12) * envelope(int(0.12 * SR), 0.003, 0.04, 3), 0.5, fade=True)
    # Shuffle: a whisk rattling round a bowl.
    n = int(0.36 * SR)
    t = np.arange(n) / SR
    whisk = bandnoise(0.36, 1800, 5200, sweep=1.8) * (0.55 + 0.45 * np.sin(2 * np.pi * 22 * t) ** 2)
    write(f"{d}/shuffle.wav", whisk * envelope(n, 0.03, 0.1, 1.5), 0.55, fade=True)
    # Hint: two sparkly bell notes.
    hint = np.zeros(int(0.45 * SR))
    place(hint, fm(hz(81), 0.3, 3.0, 2.0, 8), 0)
    place(hint, fm(hz(86), 0.3, 3.0, 2.0, 8), 0.11)
    write(f"{d}/hint.wav", hint, 0.6, fade=True)
    # Solve: rising plucked arpeggio with a bell on top.
    solve = np.zeros(int(0.75 * SR))
    for i, m in enumerate([72, 76, 79, 84]):
        place(solve, pluck(hz(m), 0.45, 0.7), i * 0.075, 0.8)
    place(solve, fm(hz(96), 0.4, 2.0, 1.5, 6), 0.3, 0.5)
    write(f"{d}/solve.wav", solve, 0.8, fade=True)
    # Spill: a wobbly sinking bloop.
    n = int(0.42 * SR)
    t = np.arange(n) / SR
    f = 330 * np.exp(-2.2 * t) * (1 + 0.06 * np.sin(2 * np.pi * 14 * t))
    spill = np.sin(2 * np.pi * np.cumsum(f) / SR) * envelope(n, 0.005, 0.12, 2.5)
    write(f"{d}/spill.wav", spill, 0.7, fade=True)
    # Boil over: rolling bubbles, a hiss, and a falling tone.
    boil = np.zeros(int(1.3 * SR))
    for _ in range(46):
        at = rng.uniform(0, 1.05)
        base = rng.uniform(260, 700)
        dur = rng.uniform(0.04, 0.09)
        place(boil, glide(base, base * 1.8, dur) * envelope(int(dur * SR), 0.002, 0.02, 3), at, rng.uniform(0.3, 0.7))
    place(boil, bandnoise(1.2, 3000, 8000) * envelope(int(1.2 * SR), 0.2, 0.4, 1.0), 0.05, 0.35)
    place(boil, glide(520, 130, 0.9) * envelope(int(0.9 * SR), 0.02, 0.3, 1.2), 0.3, 0.6)
    write(f"{d}/boil_over.wav", boil, 0.8, fade=True)


# ---------------------------------------------------------------- music
def chord_tones(root, quality):
    return [root, root + (3 if quality == "m" else 4), root + 7]


def parlour():
    """Home theme: an unhurried F major tune, 84 BPM, 8 bars (~22.9 s)."""
    bpm, bars = 84, 8
    beat = 60 / bpm
    length = int(bars * 4 * beat * SR)
    buf = np.zeros(length)
    prog = [(53, ""), (50, "m"), (58, ""), (48, ""), (53, ""), (57, "m"), (58, ""), (48, "")]
    melody = [
        [77, None, 76, 74], [72, None, 74, None], [70, 72, 74, 77], [76, None, None, None],
        [77, 79, 81, 79], [77, None, 76, 74], [74, 72, 70, 72], [72, None, None, None],
    ]
    for bar, (root, q) in enumerate(prog):
        t0 = bar * 4 * beat
        place(buf, pluck(hz(root - 12), beat * 2.2, 0.35, 0.998), t0, 0.9, wrap=True)
        place(buf, pluck(hz(root - 5), beat * 1.8, 0.35, 0.998), t0 + 2 * beat, 0.6, wrap=True)
        for k, tone in enumerate(chord_tones(root, q)):
            for b in (1, 3):
                place(buf, fm(hz(tone + 12), beat * 0.9, 1.0, 1.2, 5, 3), t0 + b * beat + k * 0.012, 0.22, wrap=True)
        for b, note in enumerate(melody[bar]):
            if note is not None:
                hold = 1
                while b + hold < 4 and melody[bar][b + hold] is None:
                    hold += 1
                place(buf, fm(hz(note), beat * hold * 0.95, 2.0, 1.8, 3, 2.2), t0 + b * beat, 0.42, wrap=True)
    return buf


def stove():
    """Play theme: a busy 124 BPM kitchen shuffle in A minor, 8 bars (~15.5 s)."""
    bpm, bars = 124, 8
    beat = 60 / bpm
    length = int(bars * 4 * beat * SR)
    buf = np.zeros(length)
    prog = [(57, "m"), (53, ""), (48, ""), (55, ""), (57, "m"), (53, ""), (52, ""), (52, "")]
    riff = [0, 3, 7, 10, 12, 10, 7, 3]
    shaker = bandnoise(0.06, 5000, 9000)
    for bar, (root, q) in enumerate(prog):
        t0 = bar * 4 * beat
        for step in range(8):
            at = t0 + step * beat / 2
            # Bass: root on the beat, fifth on the off-beat.
            if step % 2 == 0:
                place(buf, pluck(hz(root - 24 + (0 if step % 4 == 0 else 7)), beat * 0.9, 0.4, 0.995), at, 0.9, wrap=True)
            # Shaker (whisk) on every eighth, accented on the off-beats.
            place(buf, shaker * envelope(len(shaker), 0.002, 0.03, 3), at, 0.12 if step % 2 == 0 else 0.2, wrap=True)
            # Marimba-like riff over the chord.
            third = 3 if q == "m" else 4
            interval = [0, third, 7, 10 if q == "m" else 11, 12, 7, third, 0][step] if bar % 2 else riff[step] if q == "m" else [0, 4, 7, 11, 12, 11, 7, 4][step]
            place(buf, fm(hz(root + 12 + interval), beat * 0.45, 4.0, 1.2, 18, 7), at, 0.3, wrap=True)
        # Soft pad on beats 1 and 3.
        for k, tone in enumerate(chord_tones(root, q)):
            place(buf, fm(hz(tone), beat * 1.9, 1.0, 0.6, 2, 1.5), t0 + k * 0.01, 0.12, wrap=True)
            place(buf, fm(hz(tone), beat * 1.9, 1.0, 0.6, 2, 1.5), t0 + 2 * beat + k * 0.01, 0.1, wrap=True)
        # Kick-ish thump.
        for b in range(4):
            place(buf, glide(140, 50, 0.12) * envelope(int(0.12 * SR), 0.001, 0.05, 6), t0 + b * beat, 0.5, wrap=True)
    return buf


if __name__ == "__main__":
    sfx()
    write(os.path.join(ROOT, "music", "parlour_loop.wav"), parlour(), 0.8)
    write(os.path.join(ROOT, "music", "stove_loop.wav"), stove(), 0.8)
