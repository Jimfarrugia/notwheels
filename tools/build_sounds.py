#!/usr/bin/env python3
"""Makes every sound in assets/sounds/: engine, squeal, backfire, lightning, crashes, blasts, meow and bark from CC0 recordings, wheels, rustle, creak, clatter, thud, spin, crash cymbal, latch,
chimes, neon, KITT's chatter and beeps from scratch. Needs ffmpeg. No GPU, a few seconds. Import afterwards.
The recordings (8 MB) are downloaded once into .sounds/, with checksums, and only the short cuts go in the game.
The landing's slam is Jim's own clip, in tools/recordings/.
The Clown Car's party horn is a recording Jim picked, put in .sounds/ by hand. Without it, that sound is skipped."""
import array, hashlib, itertools, math, multiprocessing, operator, random, struct, subprocess, urllib.parse, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "sounds"
CACHE = ROOT / ".sounds"
RATE = 44100
SLAM = ROOT / "tools" / "recordings" / "car-jump-slam.flac"     # made by Jim with AI, his to share
# Jim's too, but he hasn't said whether they may be public: neither they nor the sounds made from them are in git
THEME_PARK = {name: ROOT / "tools" / "recordings" / f"{file}.flac" for name, file in
              [("tower_climb", "drop-tower-climb"), ("tower_drop", "drop-tower-drop"), ("gap_sparks", "sparks")]}
HORN = CACHE / "party_horn_from_jim.mp3"    # licence unknown, so neither it nor the sound made from it is in git
ARCHIVE = "https://archive.org/download/"      # USC Optical Sound Effects Library, CC0
FREESOUND = "https://cdn.freesound.org/previews/"   # each is CC0. The page is freesound.org/s/ and the first number
RECORDINGS = {
    "wood": (ARCHIVE + "Red_Library_Explosions/R09-48-Huge Explosion with Wood and Sand Debris.flac", "afa8d968b702447b9b651529a35966e6eb83c359"),
    "huge": (ARCHIVE + "Red_Library_Explosions/R09-53-Huge Explosion.flac", "75df4b23243cbd284f2a404f14d81b27a2501147"),
    "crisp": (ARCHIVE + "Red_Library_Explosions/R30-06-Big Crisp Explosions.flac", "3d3aab8594aebc805aa936a7bc4b785377cf45a9"),
    "vehicle": (ARCHIVE + "Red_Library_Crashes/R29-28-Large Metal Vehicle Crashes.flac", "feca4b226f6ed29a6ce4ddae144a3e599f4a2a14"),
    "thump": (ARCHIVE + "Red_Library_Metal/R16-35-Metal Thump.flac", "b359216caf45993d547b12587e6f4f9da84fe36e"),
    "supra": (FREESOUND + "496/496171_1784475-hq.ogg", "005b1ddd531888aa0b4219068606b5fb60a9dafa"),       # Toyota Supra on a dyno, editboy23
    "maserati": (FREESOUND + "585/585215_1252192-hq.ogg", "0b6a6601fb0960ecaffe08e0a54f703099c6616f"),    # Maserati V8 idling, myeclecticself
    "tyres": (FREESOUND + "71/71739_995351-hq.ogg", "9bc99d09c52a295c4ef5265403a747b79f89cfab"),          # car circling the microphone, audible-edge
    "cat": (FREESOUND + "156/156643_2792951-hq.mp3", "424958b0e0cf87f586e521d0f57d3e91ab5b861b"),           # a cat longing for sun, Yoyodaman234
    "dog": (FREESOUND + "530/530604_1621161-hq.mp3", "e0344122e38828df0c9ae549f1e16b51ff41ebd5"),           # Annie the German Shepherd, _natiKatz
    "antilag": (FREESOUND + "797/797835_15956618-hq.ogg", "067397243d4d0b19c374b4729bb46dc460564c0d"),     # car with antilag, modusmogulus
    "sparks": (FREESOUND + "396/396470_5415774-hq.ogg", "4676ecadee6d344f9ee7e7e3368668aa73cbbe46"),       # sparks from 35,000 volts, kev_durr
}


def recording(name):
    if name == "slam":
        return SLAM
    if name in THEME_PARK:
        return THEME_PARK[name]
    url, sha1 = RECORDINGS[name]
    path = CACHE / url.rsplit("/", 1)[1]
    if not path.exists():
        request = urllib.request.Request(urllib.parse.quote(url, safe=":/"), headers={"User-Agent": "asset-browser/1.0"})
        with urllib.request.urlopen(request, timeout=120) as r:
            data = r.read()
        if hashlib.sha1(data).hexdigest() != sha1:
            raise SystemExit(f"checksum mismatch: {url}")
        CACHE.mkdir(exist_ok=True)
        path.write_bytes(data)
    return path


def read(name, start, length, filters="anull"):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(start), "-t", str(length), "-i", recording(name), "-af", filters,
                          "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], check=True, capture_output=True).stdout
    return array.array("f", raw)


def cut(name, start, length, fade, filters="anull"):
    """Part of a recording at full loudness, dying away over the last `fade` seconds."""
    sound = loud(read(name, start, length, filters), 1)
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


def even(sound, window):
    """The same loudness throughout, so a loop doesn't pulse."""
    n = int(window * RATE)
    total = [0.0, *itertools.accumulate(x * x for x in sound)]
    out = []
    for i, x in enumerate(sound):
        a, b = max(0, i - n), min(len(sound), i + n)
        out.append(x / math.sqrt((total[b] - total[a]) / (b - a) + 1e-9))
    return out


def alike(sound, at, gap, n):
    """How well a stretch of sound matches the one `gap` samples later. 1 is perfectly."""
    a, b = sound[at:at + n], sound[at + gap:at + gap + n]
    return sum(map(operator.mul, a, b)) / math.sqrt((sum(x * x for x in a) + 1e-9) * (sum(x * x for x in b) + 1e-9))


def engine(name, start, revs, wanted, length):
    """A loop at `wanted` revs from an engine that is speeding up, and starts at about `revs`. Follows each cycle of the
    engine (two turns) and stretches it to last as long as every other."""
    seconds = (length + 0.2) * max(1, wanted / revs) + 0.35
    sound = read(name, start, seconds)
    skip = 4   # following needs less detail
    rough = read(name, start, seconds, "highpass=f=35,lowpass=f=1200")[::skip]
    cycle = RATE / skip * 120 / revs
    n = int(cycle * 2.5)
    track = []   # when, and how long a cycle is by then
    at = 0
    while at + n + cycle * 1.2 < len(rough):
        reach = 0.035 if track else 0.12
        gaps = range(int(cycle * (1 - reach)), int(cycle * (1 + reach)) + 2)
        match = [alike(rough, at, gap, n) for gap in gaps]
        best = match.index(max(match))
        found = float(gaps[best])
        if 0 < best < len(match) - 1:   # the peak lies between samples
            before, peak, after = match[best - 1:best + 2]
            found += max(-0.5, min(0.5, (before - after) / (2 * (before - 2 * peak + after) - 1e-12)))
        cycle = 0.6 * cycle + 0.4 * found if track else found
        track.append(((at + (n + cycle) / 2) * skip, cycle * skip))
        at += int(0.03 * RATE / skip)

    cycles = round(length * wanted / 120)
    whole = round(RATE * 120 / wanted * cycles)
    each = whole / cycles
    out, pos, j = [], 0.0, 0
    while len(out) < whole + each * max(2, round(0.15 * wanted / 120)):
        while j < len(track) - 2 and track[j + 1][0] < pos:
            j += 1
        (t0, c0), (t1, c1) = track[j:j + 2]
        i = int(pos)
        a, b, c, d = sound[max(i - 1, 0)], *sound[i:i + 3]
        t = pos - i
        out.append(b + 0.5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a))))
        pos += (c0 + (c1 - c0) * max(0, min(1, (pos - t0) / (t1 - t0)))) / each
    out = even(out, 0.25)
    fade = len(out) - whole   # the cycles line up, so what follows the loop melts into its start
    return [out[i] * i / fade + out[whole + i] * (1 - i / fade) for i in range(fade)] + out[fade:whole]


def party_horn():
    return array.array("f", subprocess.run(["ffmpeg", "-v", "error", "-i", HORN, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                                           check=True, capture_output=True).stdout)


def squash(sound, drive):
    """Louder without going over, by flattening the sharpest peaks."""
    return [math.tanh(drive * s) for s in loud(sound, 1)]


def melt(sound, length, fade):
    """A loop of that many seconds. What follows it melts into its start."""
    fade, whole = int(fade * RATE), int(length * RATE)
    return [sound[i] * math.sqrt(i / fade) + sound[whole + i] * math.sqrt(1 - i / fade) for i in range(fade)] + list(sound[fade:whole])


def squeal():
    """Tyres in a long hard corner, without the engine under them."""
    return melt(even(read("tyres", 11.6, 2.6, "highpass=f=450"), 0.15), 2.2, 0.35)


def lightning():
    return squash(melt(read("sparks", 5.8, 3.75), 3.4, 0.3), 2.1)


def backfire(at):
    return squash(cut("antilag", at, 0.17, 0.12, "highpass=f=90"), 2.6)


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


def click(rings, length, body=0.0):
    """A dry switch: a tiny knock ringing in hard plastic, with no note to it. `body` adds a soft low thump."""
    rng = random.Random(11)
    n = int(length * RATE)
    knock = [rng.uniform(-1, 1) * math.exp(-i / (0.0012 * RATE)) for i in range(n)]
    sound = mix(*((loud(band(knock, freq, 2.5, loop=False), 1), level, 0) for freq, level in rings))
    thump = [body * math.sin(math.tau * 140 * i / RATE) * math.exp(-i / (0.012 * RATE)) for i in range(n)]
    return [(s + t) * min(1, (n - i) / (0.3 * n)) for i, (s, t) in enumerate(zip(sound, thump))]


def rustle():
    """A spider setting off: eight dry little feet on floorboards, quicker and quicker, over a papery scrape."""
    rng = random.Random(8)
    n = int(1.5 * RATE)
    taps, scrape = [0.0] * n, [0.0] * n
    at = 0.02
    while at < 1.35:
        tap = click([(rng.uniform(1900, 3100), 1), (rng.uniform(4200, 5600), 0.7)], 0.035, 0.25)
        level = rng.uniform(0.35, 1) * min(1, (1.5 - at) / 0.4)
        for i, x in enumerate(tap, int(at * RATE)):
            taps[i] += x * level
        at += rng.uniform(0.5, 1.3) * (0.11 - 0.065 * min(1, at / 0.7))
    for i in range(n):
        t = i / RATE
        scrape[i] = rng.uniform(-1, 1) * max(0, math.sin(math.tau * 5.5 * t)) ** 3 * min(1, t / 0.1) * min(1, (1.5 - t) / 0.5)
    return mix((loud(taps, 1), 1, 0), (loud(band(scrape, 3600, 0.9, loop=False), 1), 0.22, 0))


def creak(seed, late, pitch):
    """A swing's chains under load: a dry hook sticking and slipping in its eye, faster and slower again, ringing like steel.
    Above 1, `late` puts the fastest part near the end, so it rises. Below 1 it falls."""
    rng = random.Random(seed)
    n = int(0.63 * RATE)
    slips = [0.0] * n
    at = 0.01
    while at < 0.57:
        t = at / 0.57
        slips[int(at * RATE)] = rng.uniform(0.6, 1) * math.sin(math.pi * t) ** 0.6
        at += rng.uniform(0.93, 1.07) / (70 + 190 * math.sin(math.pi * t ** late) ** 2) / pitch
    ring = mix(*((loud(band(slips, freq * pitch, sharp, loop=False), 1), level, 0) for freq, sharp, level in ((780, 9, 1), (1650, 12, 0.8), (2900, 10, 0.45), (4700, 8, 0.2))))
    return [x * min(1, (n - i) / (0.15 * n)) for i, x in enumerate(ring)]


def buzzer():
    """A baggage belt about to start: two rasping blasts of an electric horn."""
    def blast(t):
        return sum(math.copysign(1, math.sin(math.tau * f * t)) * level for f, level in ((311, 0.6), (313.5, 0.5), (622, 0.25))) * min(1, t / 0.012, max(0, 0.34 - t) / 0.03)
    raw = [blast(i / RATE) if i / RATE < 0.34 else blast(i / RATE - 0.46) if 0.46 < i / RATE < 0.8 else 0.0 for i in range(int(0.95 * RATE))]
    return mix((loud(band(raw, 900, 0.8, loop=False), 1), 1, 0), (loud(band(raw, 2100, 2, loop=False), 1), 0.5, 0))


def latch():
    """A rack door's handle: lifted out of its rest, turned with a clack, and then the hinge, dry and rising."""
    lift, turn = click([(1750, 1), (3300, 0.7), (5200, 0.3)], 0.12, 0.3), click([(920, 1), (2150, 0.8), (4100, 0.5)], 0.3, 0.9)
    return mix((loud(lift, 1), 0.6, 0), (loud(turn, 1), 1, 0.34), (loud(turn, 1), 0.35, 0.47), (creak(12, 1.6, 0.62), 0.7, 1.0), (creak(13, 0.7, 0.55), 0.5, 1.6))


def shut():
    """The door falls back into its frame, and the handle snaps in."""
    return mix((cut("thump", 0.68, 0.5, 0.4), 1, 0), (loud(click([(920, 1), (2150, 0.8), (4100, 0.5)], 0.3, 0.9), 1), 0.5, 0.05), (loud(click([(1750, 1), (3300, 0.7)], 0.12, 0.3), 1), 0.35, 0.3))


def thud():
    """A football coming down on a roof: a deep, hollow thump, and the tiles clacking under it."""
    tiles = loud(click([(620, 1), (1450, 0.7), (2600, 0.3)], 0.22), 1)
    return mix((loud(beep(95, 0.4, 0.55), 1), 1, 0), (tiles, 0.45, 0), (tiles, 0.15, 0.09))


def clatter():
    """A steel spanner coming off its hook and bouncing on a workbench: dull knocks with a bar's clashing rings. The times are
    those in scripts/spanner.gd."""
    rng = random.Random(15)
    out = [0.0] * int(4.2 * RATE)
    strikes = ((0.05, 0.12), (0.22, 0.08), (0.4, 0.15), (1.0, 1.0), (1.5, 0.35), (2.1, 0.9), (2.45, 0.7), (2.75, 0.55), (3.0, 0.4), (3.1, 0.2), (3.18, 0.15), (3.27, 0.1))
    for when, level in strikes:
        for freq, strong, lasts in ((610, 0.5, 0.05), (1370, 1, 0.16), (2890, 0.8, 0.12), (4660, 0.55, 0.08), (6830, 0.3, 0.05)):
            turn = math.tau * freq * rng.uniform(0.94, 1.06) / RATE
            for i in range(int(lasts * 5 * RATE)):
                out[int(when * RATE) + i] += level * strong * math.exp(-i / (lasts * RATE)) * min(1, i / 20) * math.sin(turn * i)
        for i in range(int(0.02 * RATE)):   # the knock itself, on wood
            out[int(when * RATE) + i] += level * 2 * rng.uniform(-1, 1) * math.exp(-i / (0.003 * RATE))
    return out


def spin():
    """A washer in its spin cycle: the motor winds up to a whine and down again, and the drum's lopsided load knocks the
    machine against its feet, faster and faster. As long as Suds.SHAKES."""
    rng = random.Random(9)
    long = 6.5
    n = int(long * RATE)
    whine, knocks, rush = [0.0] * n, [0.0] * n, [0.0] * n
    motor = turn = 0.0
    thud = [math.sin(math.tau * 72 * i / RATE) * math.exp(-i / (0.045 * RATE)) + 0.35 * rng.uniform(-1, 1) * math.exp(-i / (0.006 * RATE)) for i in range(int(0.2 * RATE))]
    for i in range(n):
        t = i / RATE
        fast = min(1, t / 2.2) ** 0.7 * min(1, (long - t) / 1.6) ** 0.6
        motor += math.tau * (90 + 330 * fast) / RATE
        whine[i] = (math.sin(motor) + 0.5 * math.sin(2 * motor + 0.4) + 0.3 * math.sin(5 * motor)) * (0.25 + 0.75 * fast) * (1 + 0.25 * math.sin(math.tau * turn))
        rush[i] = rng.uniform(-1, 1) * fast
        before, turn = turn, turn + (1.8 + 5.2 * fast) / RATE
        if int(turn) > int(before):
            level = (0.4 + 0.6 * fast) * rng.uniform(0.75, 1)
            for k, x in enumerate(thud[:n - i], i):
                knocks[k] += x * level
    sound = mix((loud(whine, 1), 0.3, 0), (loud(band(rush, 340, 0.7, loop=False), 1), 0.45, 0), (loud(knocks, 1), 1, 0), (loud(band(knocks, 480, 4, loop=False), 1), 0.35, 0))
    return [math.tanh(1.5 * x) * min(1, i / (0.05 * RATE)) * min(1, (n - i) / (0.4 * RATE)) for i, x in enumerate(loud(sound, 1))]


def crash_cymbal():
    """Four kicks of a bass drum, two to a beat, and a crash cymbal: hundreds of clashing tones, the high ones spreading a moment after the
    blow and dying first. The times are those in scripts/crash_cymbal.gd."""
    rng = random.Random(21)
    for _ in range(8):   # the crash Jim liked began this far into the row of numbers
        rng.random()
    beat, crash, long = 0.45, 0.9, 5.6
    knock = loud(click([(1100, 1), (2800, 0.6)], 0.05), 1)   # the beater, which small speakers can play too
    kick = loud(mix((loud(beep(125, 0.22, 0.36), 1), 1, 0), (knock, 0.4, 0)), 1.1)
    out = [0.0] * round(long * RATE)
    for k in range(4):
        for i, x in enumerate(kick, int(k * beat / 2 * RATE)):
            out[i] += x
    n = len(out) - int(crash * RATE)
    hiss = [rng.uniform(-1, 1) for _ in range(n)]
    bands = ((330, 1.5, 0.35, 0.002, 1.5), (720, 1.2, 0.5, 0.004, 1.3), (1700, 1, 0.7, 0.01, 1.0), (3600, 0.9, 0.9, 0.025, 0.75), (7200, 0.8, 1, 0.04, 0.5), (11500, 0.9, 0.7, 0.03, 0.3))
    for freq, sharp, level, rises, lasts in bands:   # the wash
        for i, x in enumerate(loud(band(hiss, freq, sharp, loop=False), 1)):
            t = i / RATE
            out[int(crash * RATE) + i] += 0.5 * level * x * (1 - math.exp(-t / rises)) * (0.35 * math.exp(-t / 0.09) + 0.65 * math.exp(-t / lasts))
    for _ in range(46):   # and tones in it that never quite agree
        freq = 280 * 28 ** rng.random()
        turn, lasts, level, start = math.tau * freq / RATE, 1.5 / (1 + freq / 2500), rng.uniform(0.03, 0.09), rng.uniform(0, math.tau)
        for i in range(min(n, int(4 * lasts * RATE))):
            out[int(crash * RATE) + i] += level * math.exp(-i / (lasts * RATE)) * math.sin(start + turn * i)
    for i in range(int(0.05 * RATE)):   # the stick itself
        out[int(crash * RATE) + i] += 0.8 * rng.uniform(-1, 1) * math.exp(-i / (0.004 * RATE))
    return [x * min(1, (len(out) - i) / (0.6 * RATE)) for i, x in enumerate(out)]


NOTES = {"B4": 71, "C#5": 73, "D5": 74, "D#5": 75, "E5": 76, "F#5": 78, "G5": 79, "A5": 81, "B5": 83, "C#6": 85, "D6": 86}
# "Greensleeves", the traditional tune: notes and how many quavers each lasts, a bar of six to each part. The last note of some bars leads into the next
VERSE = ("G5 2 A5 1 B5 1.5 C#6 .5 B5 1", "A5 2 F#5 1 D5 1.5 E5 .5 F#5 1", "G5 2 E5 1 E5 1.5 D#5 .5 E5 1", "F#5 2 D#5 1 B4 2 E5 1",
         "G5 2 A5 1 B5 1.5 C#6 .5 B5 1", "A5 2 F#5 1 D5 1.5 E5 .5 F#5 1", "G5 1.5 F#5 .5 E5 1 D#5 1.5 C#5 .5 D#5 1", "E5 3 E5 3")
CHORUS = ("D6 3 D6 1.5 C#6 .5 B5 1", "A5 2 F#5 1 D5 1.5 E5 .5 F#5 1", "G5 2 E5 1 E5 1.5 D#5 .5 E5 1", "F#5 2 D#5 1 B4 3",
          "D6 3 D6 1.5 C#6 .5 B5 1", "A5 2 F#5 1 D5 1.5 E5 .5 F#5 1", "G5 1.5 F#5 .5 E5 1 D#5 1.5 C#5 .5 D#5 1", "E5 5 E5 1")
CHORDS = ((64, 71, 67), (62, 69, 66), (60, 67, 64), (59, 66, 63), (64, 71, 67), (62, 69, 66), (64, 59, 63), (64, 71, 67))      # plucked under each bar. The chorus starts on G


def chimes():
    """An old ice cream van's chimes: a plucked steel comb, a little out of tune, through a small horn on the roof."""
    rng = random.Random(4)
    quaver = 0.192
    plucks, at = [], 0.0
    for part in (VERSE, CHORUS):
        for bar, (melody, chord) in enumerate(zip(part, CHORDS)):
            if part is CHORUS and bar in (0, 4):
                chord = (67, 74, 71)
            plucks += [(at, chord[0], 0.34), (at + 3, chord[1], 0.24), (at + 4, chord[2], 0.20)]
            words = melody.split()
            for note, long in zip(words[::2], map(float, words[1::2])):
                plucks.append((at, NOTES[note], 1 if at % 3 == 0 else 0.8))
                at += long
    n = int(at * quaver * RATE)
    sound = [0.0] * n
    sour = {key: rng.uniform(-9, 9) for key in range(50, 100)}      # each tooth of the comb is out by its own few cents
    for when, key, level in plucks:
        freq = 440 * 2 ** ((key - 69 + sour[key] / 100) / 12)
        start = int((when * quaver + rng.uniform(0, 0.010)) * RATE)
        level *= rng.uniform(0.85, 1)
        for partial, strong, lasts in ((1, 1, 0.50), (2.003, 0.34, 0.30), (3.01, 0.16, 0.18), (6.27, 0.20, 0.05), (9.4, 0.07, 0.03)):
            if freq * partial > 12000:
                continue
            turn = math.tau * freq * partial / RATE
            for i in range(int(lasts * 5 * RATE)):
                wow = 0.10 * math.sin(math.tau * 2 * (start + i) / n * 5)       # a motor that doesn't quite keep its speed
                sound[(start + i) % n] += level * strong * math.exp(-i / (lasts * RATE)) * min(1, i / 40) * math.sin(turn * i + partial * wow)
    horn = mix((loud(sound, 1), 0.45, 0), (loud(band(sound, 1100, 0.7), 1), 0.5, 0), (loud(band(sound, 2900, 1.2), 1), 0.35, 0))
    return [math.tanh(1.7 * s) for s in loud(horn, 1)]


def neon():
    """A neon sign's transformer: a hum at twice the mains' 50 Hz, and a thin, uneven fizz in time with it. Two seconds are whole turns of all of it."""
    rng = random.Random(21)
    n = 2 * RATE
    hum = [sum(level * math.sin(math.tau * f * i / RATE + f) for f, level in ((100, 1), (200, 0.7), (300, 0.5), (500, 0.35), (700, 0.25), (1100, 0.15))) for i in range(n)]
    fizz = [rng.uniform(-1, 1) * abs(math.sin(math.tau * 50 * i / RATE)) ** 6 * (0.7 + 0.3 * math.sin(math.tau * 3.5 * i / RATE)) for i in range(n)]
    return mix((loud(hum, 1), 0.6, 0), (loud(band(fizz, 3300, 0.9), 1), 0.5, 0))


def chatter():
    """A heartless robot, for KITT: two quick chirps, a run of flat beeps like data being read out, and a pip, with no pauses. Jim chose every part
    of it by ear. Each tone starts and ends at nothing, so it loops without a click."""
    out = []

    def tone(length, freq, to=None):
        """With `to`, a chirp."""
        phase = 0.0
        for i in range(round(length * RATE)):
            t = i / RATE
            now = freq * (to / freq) ** (t / length) if to else freq
            phase += math.tau * now / RATE
            # The first few odd harmonics: most of a square wave's cold buzz, without its edge
            wave = sum(math.sin(k * phase) * level for k, level in ((1, 1), (3, 0.28), (5, 0.12)) if k * now < 6000)
            out.append(wave * min(1, t / 0.003, (length - t) / 0.003))

    tone(0.107, 700, 1500)
    tone(0.107, 700, 1500)
    for freq in (1200, 800, 1200, 1200, 600, 800) * 2:
        tone(0.14, freq)
    tone(0.107, 1500, 600)
    tone(0.14, 2200)
    return out


def boom(recorded, crunch_at):
    """A recorded blast with a deep thud under it and the car's metal tearing on top."""
    thud = beep(85, 0.9, 0.35)
    crunch = cut("vehicle", crunch_at, 1.6, 1.4)
    return [math.tanh(1.3 * s) for s in mix((recorded, 1, 0), (thud, 0.55, 0), (crunch, 0.4, 0.03))]


def crash(thump_at, crunch_at):
    return mix((cut("thump", thump_at, 0.4, 0.3), 0.8, 0), (cut("vehicle", crunch_at, 0.5, 0.45), 0.8, 0))


LOOPS = {
    "engine_1000": (engine, "maserati", 2.0, 850, 1000, 1.6), "engine_3300": (engine, "supra", 14.0, 3330, 3300, 1.2),
    "engine_5000": (engine, "supra", 20.3, 4150, 5000, 1.2), "engine_7200": (engine, "supra", 23.75, 7000, 7200, 0.8),
    "squeal": (squeal,), "lightning": (lightning,), "wheels": (wheels,),
    "neon": (neon,), "chatter": (chatter,),
}
ONCE = {
    "crash_1": lambda: crash(0.68, 7.98), "crash_2": lambda: crash(1.24, 16.64), "crash_3": lambda: crash(1.80, 17.52),
    "blast_1": lambda: boom(cut("wood", 1.15, 5.2, 3.5, "bass=g=5:f=90"), 7.98),
    "blast_2": lambda: boom(cut("huge", 0.08, 4.2, 3, "bass=g=5:f=90"), 9.4),
    "blast_3": lambda: boom(cut("crisp", 3.16, 4.0, 2.5, "bass=g=5:f=90"), 16.64),
    "backfire_1": lambda: backfire(1.572), "backfire_2": lambda: backfire(2.172), "backfire_3": lambda: backfire(5.272),
    "meow": lambda: cut("cat", 0, 0.86, 0.05),
    "bark": lambda: cut("dog", 5.17, 0.98, 0.15),   # twice
    "buzzer": buzzer, "latch": latch, "shut": shut,
    "thud": thud,
    "slam": lambda: cut("slam", 0.536, 0.5, 0.2),   # from the hit on, as the rear touches right then
    "clatter": clatter,
    "crash_cymbal": crash_cymbal,
    "chimes": chimes,       # goes round and round, but as a WAV it would be ten times the size. Its .import says loop=true
    "spin": spin,
    "rustle": rustle, "creak_1": lambda: creak(5, 0.5, 0.8), "creak_2": lambda: creak(6, 1.8, 1.05),   # away from the track, and towards it
    "move": lambda: [s * 0.1 for s in loud(click([(2300, 1), (3900, 0.4)], 0.03), 1)],
    "choose": lambda: [s * 0.25 for s in loud(click([(950, 1), (2100, 0.6)], 0.08, 0.6), 1)],
    "count": lambda: [s * 0.22 for s in beep(587, 0.22)], "go": lambda: [s * 0.22 for s in beep(1175, 0.7)],
}

if HORN.exists():
    ONCE["party_horn"] = party_horn
for name, make in {"tower_climb": lambda: cut("tower_climb", 0, 3.0, 0.05),
                   "tower_drop": lambda: [s * 0.5 for s in cut("tower_drop", 0.15, 2.85, 0.5)],   # from where it starts. Jim's is very loud
                   "sparks": lambda: [s * 0.2 for s in cut("gap_sparks", 0, 3.0, 0.02)]}.items():   # goes round and round
    if THEME_PARK.get(name, THEME_PARK["gap_sparks"]).exists():
        ONCE[name] = make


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
        quiet = name in ("move", "choose", "count", "go", "tower_drop", "sparks")   # keep the level they were made at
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
