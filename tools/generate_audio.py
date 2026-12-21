"""Offline procedural audio generator (WAV) for MITRA: A Day in My Life."""
import os
import wave
import math
import numpy as np

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "audio")
os.makedirs(OUT_DIR, exist_ok=True)
SR = 22050


def save_wav(name: str, data: np.ndarray):
    data = np.clip(data, -0.95, 0.95)
    pcm = (data * 32767.0).astype(np.int16)
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"  [WAV] {name} ({len(pcm)/SR:.2f}s)")


def tone(freq: float, dur: float, decay: float = 3.0, amp: float = 0.45):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    sig = (np.sin(2 * math.pi * freq * t) + 0.35 * np.sin(4 * math.pi * freq * t) + 0.12 * np.sin(6 * math.pi * freq * t))
    env = np.minimum(t / 0.012, 1.0) * np.exp(-decay * t)
    return sig * env * amp


def main():
    print("Generating offline procedural audio...")
    # School bell (classic 3-chime melody: C5-E5-G5-C6 style)
    bell = np.concatenate([
        tone(523.25, 0.45, 2.8, 0.42),
        tone(659.25, 0.45, 2.8, 0.42),
        tone(783.99, 0.55, 2.2, 0.45),
        tone(1046.50, 0.95, 1.8, 0.42),
    ])
    save_wav("school_bell.wav", bell)

    # Assembly chime (gentle 3-note announcement)
    chime = np.concatenate([
        tone(440.0, 0.42, 3.0, 0.38),
        tone(554.37, 0.42, 3.0, 0.38),
        tone(659.25, 0.85, 2.0, 0.42),
    ])
    save_wav("assembly_chime.wav", chime)

    # Quest complete (warm uplifting chord arpeggio)
    qc = np.concatenate([
        tone(523.25, 0.16, 4.5, 0.32),
        tone(659.25, 0.16, 4.5, 0.34),
        tone(783.99, 0.22, 3.5, 0.36),
        tone(1046.5, 0.55, 2.5, 0.38),
    ])
    save_wav("quest_complete.wav", qc)

    # Quest missed (gentle constructive cue)
    qm = np.concatenate([
        tone(392.0, 0.28, 3.8, 0.28),
        tone(329.63, 0.55, 2.8, 0.26),
    ])
    save_wav("quest_missed.wav", qm)

    # UI click
    t = np.linspace(0, 0.045, int(SR * 0.045), endpoint=False)
    ui = np.sin(2 * math.pi * 880 * t) * np.exp(-65 * t) * 0.30
    save_wav("ui_click.wav", ui)

    # Footsteps
    rng = np.random.default_rng(7)
    tf = np.linspace(0, 0.09, int(SR * 0.09), endpoint=False)
    noise = rng.normal(0, 1.0, len(tf))
    concrete = (noise * 0.28 + np.sin(2 * math.pi * 120 * tf) * 0.35) * np.exp(-42 * tf) * 0.4
    save_wav("footstep_concrete.wav", concrete)
    grass = (noise * 0.45) * np.exp(-26 * tf) * 0.32
    save_wav("footstep_grass.wav", grass)

    # Morning birds + gentle breeze loop (6 seconds)
    dur = 6.0
    tb = np.linspace(0, dur, int(SR * dur), endpoint=False)
    breeze = rng.normal(0, 1.0, len(tb))
    # Smooth noise for soft breeze
    kernel = np.ones(180) / 180.0
    breeze = np.convolve(breeze, kernel, mode="same") * 0.45
    amb = breeze * (0.7 + 0.3 * np.sin(2 * math.pi * 0.25 * tb))
    # Gentle distant bird chirps
    for start_s, f0, f1 in [(0.7, 2300, 3100), (1.0, 2600, 2100), (2.4, 2800, 3500), (4.1, 2200, 2900), (4.35, 2900, 2400)]:
        i0 = int(start_s * SR)
        ln = int(0.14 * SR)
        tc = np.linspace(0, 0.14, ln, endpoint=False)
        freq = f0 + (f1 - f0) * (tc / 0.14)
        phase = 2 * math.pi * np.cumsum(freq) / SR
        chirp = np.sin(phase) * np.sin(math.pi * tc / 0.14) * 0.06
        if i0 + ln < len(amb):
            amb[i0:i0 + ln] += chirp
    save_wav("morning_birds.wav", amb)

    # Daytime soft school ambience (6 seconds)
    wind = np.convolve(rng.normal(0, 1.0, len(tb)), np.ones(260) / 260.0, mode="same") * 0.35
    save_wav("school_ambience.wav", wind)
    print("Done generating audio.")


if __name__ == "__main__":
    main()
