#!/usr/bin/env python3
"""Makes every sound in assets/sounds/: engine, wheels, squeal and beeps from scratch, crashes and blasts from CC0
recordings. Needs ffmpeg. No GPU, a second or two. Import afterwards.
The recordings (6 MB) are downloaded once into .sounds/, with checksums, and only the short cuts go in the game."""
import array, hashlib, math, multiprocessing, random, struct, subprocess, urllib.parse, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "sounds"
CACHE = ROOT / ".sounds"
RATE = 44100
# USC Optical Sound Effects Library, https://archive.org/details/Red_Library_Explosions and its neighbours, CC0
RECORDINGS = {
    "wood": ("Red_Library_Explosions", "R09-48-Huge Explosion with Wood and Sand Debris", "afa8d968b702447b9b651529a35966e6eb83c359"),
    "huge": ("Red_Library_Explosions", "R09-53-Huge Explosion", "75df4b23243cbd284f2a404f14d81b27a2501147"),
    "crisp": ("Red_Library_Explosions", "R30-06-Big Crisp Explosions", "3d3aab8594aebc805aa936a7bc4b785377cf45a9"),
    "vehicle": ("Red_Library_Crashes", "R29-28-Large Metal Vehicle Crashes", "feca4b226f6ed29a6ce4ddae144a3e599f4a2a14"),
    "thump": ("Red_Library_Metal", "R16-35-Metal Thump", "b359216caf45993d547b12587e6f4f9da84fe36e"),
}


def recording(name):
    item, title, sha1 = RECORDINGS[name]
    path = CACHE / f"{title}.flac"
    if not path.exists():
        url = f"https://archive.org/download/{item}/{urllib.parse.quote(path.name)}"
        with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-browser/1.0"}), timeout=120) as r:
            data = r.read()
        if hashlib.sha1(data).hexdigest() != sha1:
            raise SystemExit(f"checksum mismatch: {url}")
        CACHE.mkdir(exist_ok=True)
        path.write_bytes(data)
    return path


def cut(name, start, length, fade, filters="anull"):
    """Part of a recording at full loudness, dying away over the last `fade` seconds."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(start), "-t", str(length), "-i", recording(name), "-af", filters,
                          "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], check=True, capture_output=True).stdout
    sound = loud(array.array("f", raw), 1)
    n = len(sound)
    return [s * min(1, i / 60) * min(1, (n - i) / (fade * RATE)) ** 2 for i, s in enumerate(sound)]


def loud(sound, peak):
    top = max(map(abs, sound))
    return [s * peak / top for s in sound]


def mix(*layers):
    """Each layer is (sound, level, seconds late)."""
    out = [0.0] * max(len(s) + int(late * RATE) for s, _, late in layers)
    for sound, level, late in layers:
        for i, s in enumerate(sound, int(late * RATE)):
            out[i] += s * level
    return out


def band(sound, freq, q, loop=True):
    """Ring at one frequency. A loop goes round twice, so its start already carries the ringing of its end."""
    w = math.tau * freq / RATE
    a = math.sin(w) / (2 * q)
    b0, a1, a2 = a / (1 + a), -2 * math.cos(w) / (1 + a), (1 - a) / (1 + a)
    x1 = x2 = y1 = y2 = 0.0
    for _ in range(2 if loop else 1):
        out = []
        for x in sound:
            y = b0 * (x - x2) - a1 * y1 - a2 * y2
            x2, x1, y2, y1 = x1, x, y1, y
            out.append(y)
    return out


def low(sound, freq):
    k, y = 1 - math.exp(-math.tau * freq / RATE), 0.0
    for _ in range(2):
        out = []
        for x in sound:
            y += k * (x - y)
            out.append(y)
    return out


def wander(n, rate, rng):
    """Smooth random values from -1 to 1 that join up at the ends, changing about `rate` times a second."""
    count = max(2, round(n / RATE * rate))
    points = [rng.uniform(-1, 1) for _ in range(count)]
    out = []
    for i in range(n):
        at = i * count / n
        t = (1 - math.cos(math.pi * (at % 1))) / 2
        out.append(points[int(at) % count] * (1 - t) + points[(int(at) + 1) % count] * t)
    return out


def engine(revs):
    """A V8 at a steady speed: eight uneven bangs every two turns, ringing in the exhaust."""
    rng = random.Random(8)
    cycles = max(12, round(1.6 * revs / 120))
    n = round(cycles * 120 / revs * RATE)
    hardness = revs / 7500
    strength = [rng.uniform(0.75, 1.25) for _ in range(8)]
    early = [rng.uniform(-0.05, 0.05) for _ in range(8)]
    bangs = [0.0] * n
    width = RATE * (0.0030 - 0.0018 * hardness)
    for c in range(cycles):
        for cyl in range(8):
            at = (c + (cyl + early[cyl] + rng.uniform(-0.02, 0.02)) / 8) / cycles * n
            force = strength[cyl] * rng.uniform(0.88, 1.12)
            for i in range(int(width * 7)):
                t = i / width
                bangs[(int(at) + i) % n] += force * t * math.exp(1 - t) * (1 + rng.uniform(-0.5, 0.5) * (0.3 + 0.5 * hardness))
    middle = sum(bangs) / n
    bangs = [b - middle for b in bangs]
    exhaust = mix((bangs, 0.5, 0), (band(bangs, 95, 1.2), 1.3, 0), (band(bangs, 210, 1.6), 1.2, 0), (band(bangs, 430, 2), 1.1, 0),
                  (band(bangs, 900, 2), 0.9 + hardness, 0), (band(bangs, 1900, 2), 0.6 + 1.6 * hardness, 0))
    growl = [math.tanh(2.2 * s) for s in loud(exhaust, 1)]
    return low(growl, 1800 + 5000 * hardness)


def squeal():
    """Rubber sliding: two wobbling, slightly clashing notes with a rough edge."""
    rng = random.Random(3)
    n = 2 * RATE
    out = [0.0] * n
    for note, level in ((980, 1.0), (1235, 0.7)):
        slide = wander(n, 9, rng)
        rough = wander(n, 55, rng)
        phase = 0.0
        for i in range(n):
            phase += note * (1 + 0.025 * slide[i]) / RATE
        stretch = round(phase) / phase   # a whole number of waves, so the loop joins up
        phase = 0.0
        for i in range(n):
            phase += note * (1 + 0.025 * slide[i]) / RATE * stretch
            wave = sum(math.sin(math.tau * phase * h) * a for h, a in ((1, 1), (2, 0.55), (3, 0.4), (4, 0.2), (5, 0.12)))
            out[i] += level * wave * (0.72 + 0.28 * rough[i])
    hiss = [rng.uniform(-1, 1) for _ in range(n)]
    return mix((loud(out, 1), 0.8, 0), (loud(band(hiss, 2600, 1.2), 1), 0.3, 0))


def wheels():
    """Rumble, with the light rattle of plastic on plastic."""
    rng = random.Random(5)
    n = 2 * RATE
    hiss = [rng.uniform(-1, 1) for _ in range(n)]
    ticks = [0.0] * n
    for _ in range(90):
        ticks[rng.randrange(n)] = rng.uniform(-1, 1)
    return mix((loud(band(hiss, 170, 0.8), 1), 0.7, 0), (loud(band(hiss, 620, 1), 1), 0.35, 0), (loud(band(ticks, 1700, 5), 1), 0.4, 0))


def beep(freq, length, slide=1.0):
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += math.tau * freq * slide ** (t / length) / RATE
        shape = min(1, t / 0.004) * min(1, (length - t) / (length * 0.6)) ** 2
        out.append(shape * (math.sin(phase) + 0.3 * math.sin(2 * phase) + 0.12 * math.sin(3 * phase)))
    return out


def boom(recorded, crunch_at):
    """A recorded blast with a deep thud under it and the car's metal tearing on top."""
    thud = beep(85, 0.9, 0.35)
    crunch = cut("vehicle", crunch_at, 1.6, 1.4)
    return [math.tanh(1.3 * s) for s in mix((recorded, 1, 0), (thud, 0.55, 0), (crunch, 0.4, 0.03))]


def crash(thump_at, crunch_at):
    return mix((cut("thump", thump_at, 0.4, 0.3), 0.8, 0), (cut("vehicle", crunch_at, 0.5, 0.45), 0.8, 0))


LOOPS = {
    "engine_1000": (engine, 1000), "engine_2500": (engine, 2500), "engine_4500": (engine, 4500), "engine_7500": (engine, 7500),
    "squeal": (squeal,), "wheels": (wheels,),
}
ONCE = {
    "crash_1": lambda: crash(0.68, 7.98), "crash_2": lambda: crash(1.24, 16.64), "crash_3": lambda: crash(1.80, 17.52),
    "blast_1": lambda: boom(cut("wood", 1.15, 5.2, 3.5, "bass=g=5:f=90"), 7.98),
    "blast_2": lambda: boom(cut("huge", 0.08, 4.2, 3, "bass=g=5:f=90"), 9.4),
    "blast_3": lambda: boom(cut("crisp", 3.16, 4.0, 2.5, "bass=g=5:f=90"), 16.64),
    "move": lambda: [s * 0.2 for s in beep(1500, 0.035, 0.6)],
    "choose": lambda: [s * 0.3 for s in beep(620, 0.11, 1.5)],
    "count": lambda: [s * 0.22 for s in beep(587, 0.22)], "go": lambda: [s * 0.22 for s in beep(1175, 0.7)],
}


def write(name):
    """Loops are WAV, with marks that tell Godot to loop them. The rest is Ogg Vorbis."""
    if name in LOOPS:
        make, *args = LOOPS[name]
        data = array.array("h", (round(s * 32767) for s in loud(make(*args), 0.8))).tobytes()
        count = len(data) // 2
        parts = [(b"fmt ", struct.pack("<HHIIHH", 1, 1, RATE, RATE * 2, 2, 16)), (b"data", data),
                 (b"smpl", struct.pack("<9I6I", 0, 0, 10**9 // RATE, 60, 0, 0, 0, 1, 0, 0, 0, 0, count - 1, 0, 0))]
        body = b"WAVE" + b"".join(tag + struct.pack("<I", len(part)) + part for tag, part in parts)
        (OUT / f"{name}.wav").write_bytes(b"RIFF" + struct.pack("<I", len(body)) + body)
    else:
        sound = ONCE[name]()
        quiet = name in ("move", "choose", "count", "go")
        data = array.array("f", sound if quiet else loud(sound, 0.9)).tobytes()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", OUT / f"{name}.ogg"], input=data, check=True)
    return name


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for source in RECORDINGS:
        recording(source)
    with multiprocessing.Pool(8) as pool:
        for done in pool.imap_unordered(write, [*LOOPS, *ONCE]):
            print("sound", done)
