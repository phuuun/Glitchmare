#!/usr/bin/env python3
"""Builds the game's own sounds from plain maths. Run it again after changing a number:
python3 audio/sfx/make_sounds.py   (needs ffmpeg for the two ambience loops)"""
import math, os, random, struct, subprocess, wave

RATE = 32000
HERE = os.path.dirname(os.path.abspath(__file__))
TAU = 2 * math.pi


def noise(n):
    return [random.uniform(-1, 1) for _ in range(n)]


def band(samples, center, q=1.0, kind="band"):
    """Filter; center is a number or a function of the time in seconds."""
    low = mid = 0.0
    out = []
    for i, s in enumerate(samples):
        f = 2 * math.sin(math.pi * min(center(i / RATE) if callable(center) else center, RATE / 7) / RATE)
        low += f * mid
        high = s - low - mid / q
        mid += f * high
        out.append({"low": low, "band": mid, "high": high}[kind])
    return out


def tone(seconds, pitch, shape="sine"):
    out, phase = [], 0.0
    for i in range(int(seconds * RATE)):
        phase += (pitch(i / RATE) if callable(pitch) else pitch) / RATE
        p = phase % 1
        out.append(math.sin(TAU * p) if shape == "sine" else 4 * abs(p - 0.5) - 1 if shape == "triangle" else (0.6 if p < 0.5 else -0.6))
    return out


def fade(samples, decay, attack=0.002):
    return [s * min(1, i / RATE / attack) * math.exp(-i / RATE / decay) for i, s in enumerate(samples)]


def mix(seconds, *layers):
    """Each layer is (volume, start in seconds, samples)."""
    out = [0.0] * int(seconds * RATE)
    for volume, start, samples in layers:
        for i, s in enumerate(samples, int(start * RATE)):
            if i < len(out):
                out[i] += volume * s
    return out


def crush(samples, hold, levels):
    """Old console grit: fewer samples and fewer steps."""
    return [round(samples[i - i % hold] * levels) / levels for i in range(len(samples))]


def save(name, samples, peak, tail=0.01):
    top = max(map(abs, samples))
    n, t = len(samples), int(tail * RATE)
    data = [int(32767 * peak * s / top * (min(1, (n - i) / t) if t else 1)) for i, s in enumerate(samples)]
    with wave.open(os.path.join(HERE, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(struct.pack("<%dh" % n, *data))


def slide(a, b, seconds):
    return lambda t: a * (b / a) ** min(1, t / seconds)


def step():
    n = int(0.11 * RATE)
    return mix(0.11, (1.0, 0, fade(band(noise(n), 420, 1.2), 0.014)), (0.35, 0.012, fade(band(noise(n), 2600, 1.5), 0.02)),
            (0.5, 0, fade(tone(0.1, slide(150, 80, 0.05)), 0.018)))


def land():
    n = int(0.28 * RATE)
    return mix(0.28, (1.0, 0, fade(tone(0.28, slide(150, 48, 0.12)), 0.06)), (0.9, 0, fade(band(noise(n), 500, 0.9), 0.035)),
            (0.3, 0.02, fade(band(noise(n), 3000, 1.2), 0.05)))


def jump():
    n = int(0.2 * RATE)
    return mix(0.2, (0.8, 0, fade(band(noise(n), slide(500, 2400, 0.16), 2.0), 0.06, 0.02)),
            (0.45, 0, crush(fade(tone(0.2, slide(190, 430, 0.14), "triangle"), 0.06, 0.005), 3, 12)))


def hurt():
    n = int(0.38 * RATE)
    wobble = lambda t: slide(430, 120, 0.3)(t) * (1.0 if int(t * 34) % 2 else 1.32)
    return mix(0.38, (0.7, 0, crush(fade(tone(0.38, wobble, "square"), 0.12), 5, 7)), (0.8, 0, fade(band(noise(n), 1400, 0.8), 0.03)),
            (0.8, 0, fade(tone(0.38, slide(160, 50, 0.1)), 0.07)))


def die():
    n = int(1.7 * RATE)
    fall = lambda detune: lambda t: detune * slide(330, 52, 1.2)(t) * (1 + 0.03 * math.sin(TAU * 7 * t))
    voice = mix(1.7, (0.5, 0, tone(1.7, fall(1.0), "square")), (0.5, 0, tone(1.7, fall(1.06), "square")))
    stutter = [s * (1.0 if int(i / RATE * 17) % 4 else 0.15) for i, s in enumerate(voice)]
    return mix(1.7, (0.6, 0, crush(fade(stutter, 0.55, 0.01), 6, 9)), (0.9, 0, fade(tone(1.2, slide(120, 34, 0.5)), 0.3)),
            (0.5, 0, fade(band(noise(n), slide(2500, 200, 1.0), 1.0), 0.35)))


def lantern():
    n = int(0.6 * RATE)
    bell = lambda pitch: mix(1.5, (0.7, 0, fade(tone(1.5, pitch), 0.38)), (0.25, 0, fade(tone(1.5, pitch * 2.0), 0.2)), (0.12, 0, fade(tone(1.5, pitch * 3.01), 0.1)))
    return mix(1.7, (1.1, 0, fade(band(noise(n), slide(300, 1500, 0.2), 0.8), 0.13, 0.05)),
            (0.5, 0.10, bell(440)), (0.5, 0.21, bell(523.25)), (0.6, 0.33, bell(659.25)))


def loop(samples, seam):
    """Blends the end into the start, so the loop has no click."""
    n, k = len(samples) - int(seam * RATE), int(seam * RATE)
    return [samples[i] * math.sqrt(i / k) + samples[n + i] * math.sqrt(1 - i / k) if i < k else samples[i] for i in range(n)]


def forest():
    s = 20.0
    n = int((s + 2) * RATE)
    gust = lambda t: 0.55 + 0.3 * math.sin(TAU * 2 * t / s) + 0.15 * math.sin(TAU * 5 * t / s + 1)
    wind = band(noise(n), lambda t: 260 + 420 * gust(t), 3.0)
    air = band(noise(n), 1900, 0.8)
    return loop([(w * (0.25 + gust(i / RATE)) + 0.1 * a * gust(i / RATE)) for i, (w, a) in enumerate(zip(wind, air))], 2)


def furnace():
    s = 20.0
    n = int((s + 2) * RATE)
    breath = lambda t: 0.7 + 0.3 * math.sin(TAU * 3 * t / s)
    rumble = band(band(noise(n), 150, 0.8, "low"), 90, 1.2)
    wind = band(noise(n), lambda t: 330 + 180 * breath(t), 2.5)
    out = [4.0 * r * breath(i / RATE) + 0.4 * w * breath(i / RATE) for i, (r, w) in enumerate(zip(rumble, wind))]
    for _ in range(150):  # embers
        at, size = random.randrange(n - 2000), random.uniform(0.2, 1.0) ** 2
        for i, c in enumerate(fade(band(noise(500), random.uniform(1200, 3800), 2.0), 0.003, 0.0003)):
            out[at + i] += 1.6 * size * c
    return loop(out, 2)


if __name__ == "__main__":
    random.seed(9)
    save("step", step(), 0.30)
    save("land", land(), 0.60)
    save("jump", jump(), 0.40)
    save("hurt", hurt(), 0.70)
    save("die", die(), 0.75, 0.2)
    save("lantern", lantern(), 0.60, 0.3)
    for name, make in (("forest", forest), ("furnace", furnace)):
        save(name, make(), 0.35, 0)
        wav = os.path.join(HERE, name + ".wav")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", wav[:-3] + "ogg"], check=True)
        os.remove(wav)
