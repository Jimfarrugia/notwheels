#!/usr/bin/env python3
"""Draws what is printed on things in the recording studio: the tour posters and the front of the bass drum, the pedals' faces, the rugs,
the amplifiers' cloth and the cymbals' grooves. Needs Pillow. Writes assets/recording_studio/. Import afterwards.
The bands don't exist, and the pedals carry no maker's name. blender/recording_studio.py knows where each picture is."""
import math, random
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "recording_studio"
PAPER, INK, TEAL, RUST, SUN, PLUM = (232, 221, 194), (24, 23, 26), (22, 118, 124), (188, 66, 30), (243, 176, 44), (88, 38, 104)
W, H = 640, 912                 # one poster. The sixth place has the bass drum's front
rng = random.Random(5)


def font(size, weight=800):
    face = ImageFont.truetype(str(ROOT / "assets/fonts/Rubik.ttf"), size)
    face.set_variation_by_axes([weight])
    return face


def line(d, y, text, wide, tall, fill, weight=900):
    """A line of text as wide as asked, or as tall, whichever comes first. Its top is at y. Gives where it ends."""
    size = tall
    while d.textlength(text, font=font(size, weight)) > wide:
        size -= 2
    box = d.textbbox((0, 0), text, font=font(size, weight))
    d.text((d.im.size[0] / 2 - (box[0] + box[2]) / 2, y - box[1]), text, font=font(size, weight), fill=fill)
    return y + box[3] - box[1]


def worn(picture, seed):
    """Ink on paper: blotches, folds and rubbed edges."""
    r = random.Random(seed)
    w, h = picture.size
    grain = Image.effect_noise((w, h), 26).filter(ImageFilter.GaussianBlur(0.7))
    cloud = Image.effect_noise((w // 16, h // 16), 60).resize((w, h), Image.BICUBIC)
    picture = ImageChops.multiply(picture, Image.merge("RGB", [Image.blend(grain, cloud, 0.4).point(lambda v: min(255, 205 + v // 3))] * 3))
    mask = Image.new("L", (w, h))
    d = ImageDraw.Draw(mask)
    for x in (w // 2,):
        d.line((x, 0, x, h), fill=70, width=2)
    for y in (h // 2,):
        d.line((0, y, w, y), fill=70, width=2)
    for _ in range(60):
        x, y = r.choice(((r.randrange(w), r.choice((0, h))), (r.choice((0, w)), r.randrange(h))))
        d.ellipse((x - r.randrange(2, 9), y - r.randrange(2, 9), x + r.randrange(2, 9), y + r.randrange(2, 9)), fill=150)
    return Image.composite(Image.new("RGB", (w, h), (238, 230, 210)), picture, mask.filter(ImageFilter.GaussianBlur(1)))


def poster(back, fore, title, tour, art, seed):
    picture = Image.new("RGB", (W, H), back)
    d = ImageDraw.Draw(picture)
    art(d)
    d.rectangle((22, 22, W - 23, H - 23), outline=fore, width=6)
    y = 62
    for word in title:
        y = line(d, y, word, W - 110, 132, fore) + 20
    y = line(d, 742, tour, W - 130, 48, fore) + 16
    d.rectangle((70, y, W - 70, y + 4), fill=fore)
    line(d, y + 20, "ONE NIGHT ONLY", W - 260, 36, fore, 600)
    return worn(picture, seed)


def choir(d):      # a row of pipes, or voices, before a setting sun
    for k in range(-5, 6):
        tall = 330 - abs(k) * 26
        d.rounded_rectangle((320 + k * 50 - 15, 530 - tall / 2, 320 + k * 50 + 15, 530 + tall / 2), 15, fill=PAPER)
    d.ellipse((215, 430, 425, 640), fill=SUN)
    for k in range(5):
        d.rectangle((210, 560 + k * 17, 430, 564 + k * 17 + k), fill=TEAL)


def toast(d):      # a record with a bite of toast for a label
    for i, r in enumerate((215, 205, 168, 158, 124, 116)):
        d.ellipse((320 - r, 510 - r, 320 + r, 510 + r), fill=(INK, RUST)[i % 2])
    d.ellipse((204, 394, 436, 626), fill=INK)
    d.rounded_rectangle((264, 462, 376, 574), 16, fill=SUN)
    d.ellipse((250, 440, 330, 510), fill=SUN)
    d.ellipse((310, 440, 390, 510), fill=SUN)
    d.ellipse((311, 510, 329, 528), fill=INK)


def volt(d):       # a fuse about to blow
    for k in range(24):
        a = math.tau * k / 24
        d.line((320 + 150 * math.cos(a), 515 + 150 * math.sin(a), 320 + (215 + 30 * (k % 2)) * math.cos(a), 515 + (215 + 30 * (k % 2)) * math.sin(a)), fill=RUST, width=9)
    d.polygon([(375, 300), (215, 545), (312, 535), (268, 700), (430, 470), (333, 480), (420, 300)], fill=SUN)


def kettles(d):    # steam rings over a loudspeaker
    for i, r in enumerate((212, 172, 132, 92, 50, 18)):
        d.ellipse((320 - r, 520 - r, 320 + r, 520 + r), fill=(PAPER, INK)[i % 2])
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        d.ellipse((320 + 192 * math.cos(a) - 9, 520 + 192 * math.sin(a) - 9, 320 + 192 * math.cos(a) + 9, 520 + 192 * math.sin(a) + 9), fill=INK)


def comets(d):     # folded paper comets over hills
    r = random.Random(2)
    for _ in range(70):
        x, y, s = r.randrange(50, 590), r.randrange(330, 640), r.choice((2, 2, 3, 5))
        d.ellipse((x - s, y - s, x + s, y + s), fill=PAPER)
    for x, y, s in ((430, 400, 1.0), (230, 470, 0.7), (510, 545, 0.5)):
        d.polygon([(x, y), (x - 210 * s, y + 92 * s), (x - 20 * s, y + 42 * s)], fill=SUN)
        d.polygon([(x, y), (x - 20 * s, y + 42 * s), (x - 130 * s, y + 130 * s)], fill=RUST)
        d.polygon([(x + 30 * s, y - 14 * s), (x - 12 * s, y - 6 * s), (x + 6 * s, y + 38 * s)], fill=PAPER)
    d.polygon([(26, 690), (26, 600), (150, 540), (250, 630), (370, 560), (480, 640), (614, 570), (614, 720), (26, 720)], fill=INK)


def drum_head():
    s = 640
    picture = Image.new("RGB", (W, H), (226, 220, 205))
    d = ImageDraw.Draw(picture)
    d.ellipse((34, 34, s - 34, s - 34), outline=INK, width=8)
    d.ellipse((52, 52, s - 52, s - 52), outline=RUST, width=16)
    line(d, 180, "THE LOUD", 330, 76, INK)
    line(d, 268, "KETTLES", 460, 120, RUST)
    for k in range(3):   # steam
        pts = [(270 + k * 50 + 13 * math.sin(t / 9), 470 - t) for t in range(0, 76, 3)]
        d.line(pts, fill=INK, width=9, joint="curve")
    return worn(picture, 9)


PEDALS = (("DISTORTION", (214, 92, 20), "LEVEL TONE DIST"), ("OVERDRIVE", (226, 176, 26), "LEVEL TONE DRIVE"), ("CHORUS", (40, 104, 186), "RATE DEPTH MIX"),
          ("PHASER", (36, 124, 70), "RATE DEPTH RES"), ("DELAY", (222, 220, 212), "TIME ECHO MIX"), ("FUZZ", (176, 28, 28), "LEVEL TONE FUZZ"),
          ("NOISE GATE", (128, 136, 146), "LEVEL DECAY MODE"), ("TREMOLO", (132, 176, 36), "RATE DEPTH WAVE"), ("OCTAVE", (214, 96, 140), "DRY LOW LOWER"),
          ("REVERB", (214, 198, 160), "TIME TONE MIX"), ("FLANGER", (112, 62, 158), "RATE DEPTH MANUAL"), ("BOOST", (206, 78, 26), "LEVEL BASS TREBLE"))


def pedals():
    """The upper part of each pedal's top, 256 x 200, in three rows of four. Under it a patch of plain paint for its sides."""
    sheet = Image.new("RGB", (1024, 768))
    for i, (name, paint, knobs) in enumerate(PEDALS):
        face = Image.new("RGB", (256, 256), paint)
        d = ImageDraw.Draw(face)
        dark = sum(paint) < 420
        text = (245, 243, 236) if dark else (26, 25, 26)
        d.rounded_rectangle((10, 8, 245, 112), 10, fill=(26, 26, 28))
        for k, word in enumerate(knobs.split()):
            x = 52 + 76 * k
            d.text((x, 18), word, font=font(17, 700), fill=(235, 233, 226), anchor="ma")
            for t in range(11):
                a = math.radians(135 + 27 * t)
                d.line((x + 31 * math.cos(a), 74 + 31 * math.sin(a), x + 36 * math.cos(a), 74 + 36 * math.sin(a)), fill=(235, 233, 226), width=2)
        size = 46
        while d.textlength(name, font=font(size, 900)) > 232:
            size -= 1
        d.text((128, 172), name, font=font(size, 900), fill=text, anchor="mm")
        d.text((128, 126), "CHECK", font=font(13, 700), fill=text, anchor="mm")
        sheet.paste(face, (256 * (i % 4), 256 * (i // 4)))
    return ImageChops.multiply(sheet, Image.merge("RGB", [Image.effect_noise(sheet.size, 12).filter(ImageFilter.GaussianBlur(1)).point(lambda v: min(255, 175 + v // 2))] * 3))


def rug(w, h, ground, middle, thread, second, seed):
    """An old patterned carpet, drawn as a quarter and mirrored."""
    r = random.Random(seed)
    q = Image.new("RGB", (w // 2, h // 2), ground)
    d = ImageDraw.Draw(q)
    a, b = w // 2, h // 2
    for edge, colour in ((0, second), (7, thread), (13, ground), (17, second), (58, thread), (64, ground), (69, middle), (74, ground)):
        d.rectangle((edge, edge, a, b), fill=colour)
    for k in range(40):       # flowers along the border
        for x, y in ((38 + k * 42, 38), (38, 38 + k * 42)):
            d.ellipse((x - 12, y - 12, x + 12, y + 12), fill=ground)
            for t in range(6):
                u = math.tau * t / 6
                d.ellipse((x + 8 * math.cos(u) - 4, y + 8 * math.sin(u) - 4, x + 8 * math.cos(u) + 4, y + 8 * math.sin(u) + 4), fill=thread)
            d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=middle)
    for _ in range(90):       # leaves and blossoms over the field
        x, y, s, u = r.randrange(95, a), r.randrange(95, b), r.randrange(5, 15), r.random() * math.tau
        colour = r.choice((thread, second, middle))
        d.line((x, y, x + 3 * s * math.cos(u), y + 3 * s * math.sin(u)), fill=thread, width=2)
        for t in range(5):
            v = u + math.tau * t / 5
            d.ellipse((x + s * 0.7 * math.cos(v) - s / 2, y + s * 0.7 * math.sin(v) - s / 2, x + s * 0.7 * math.cos(v) + s / 2, y + s * 0.7 * math.sin(v) + s / 2), fill=colour)
        d.ellipse((x - s / 3, y - s / 3, x + s / 3, y + s / 3), fill=ground)
    for size, colour in ((1.0, thread), (0.94, middle), (0.7, thread), (0.66, ground), (0.4, second), (0.3, thread), (0.24, middle)):   # a medallion in the middle
        points = []
        for t in range(0, 91, 3):
            u = math.radians(t)
            wave = size * (1 + 0.07 * math.cos(u * 12))
            points.append((a - 0.62 * b * wave * math.cos(u) * 1.25, b - 0.62 * b * wave * math.sin(u)))
        d.polygon(points + [(a, b)], fill=colour)
    whole = Image.new("RGB", (w, h))
    whole.paste(q, (0, 0))
    whole.paste(q.transpose(Image.FLIP_LEFT_RIGHT), (a, 0))
    whole.paste(whole.crop((0, 0, w, b)).transpose(Image.FLIP_TOP_BOTTOM), (0, b))
    pile = Image.effect_noise((w, h), 50).filter(ImageFilter.GaussianBlur(0.6))
    fade = Image.effect_noise((w // 32, h // 32), 70).resize((w, h), Image.BICUBIC)
    return ImageChops.multiply(whole.filter(ImageFilter.GaussianBlur(0.7)), Image.merge("RGB", [Image.blend(pile, fade, 0.45).point(lambda v: min(255, 130 + v * 2 // 3))] * 3))


def cloth():
    """A loudspeaker's woven cloth, black and straw. Repeats."""
    picture = Image.new("RGB", (64, 64))
    for y in range(64):
        for x in range(64):
            over = (x // 4 + y // 4) % 2
            light = 1 - 0.35 * abs((x if over else y) % 4 - 1.5) / 1.5
            picture.putpixel((x, y), tuple(int(c * light) for c in ((150, 128, 92) if over and (x // 4) % 4 != 1 else (44, 38, 32))))
    return picture


def grooves():
    """The lathe's marks on a cymbal, from its middle (left) to its edge. Repeats downwards."""
    picture = Image.new("RGB", (512, 16))
    level = 0.0
    for x in range(512):
        level = 0.75 * level + rng.uniform(-1, 1)
        shade = 226 + 15 * level + (-40 if x in (118, 119, 120) else 0) - (30 if x > 503 else 0)
        for y in range(16):
            picture.putpixel((x, y), tuple(int(max(0, min(255, shade * c))) for c in (1, 0.98, 0.94)))
    return picture


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    made = [poster(TEAL, PAPER, ("GRAVEL", "CHOIR"), "LOW ROAD TOUR", choir, 1), poster(PAPER, RUST, ("MIDNIGHT", "TOAST"), "BURNT EDGES TOUR", toast, 2),
            poster(INK, SUN, ("VOLT", "AUNTIE"), "FUSE BOX TOUR", volt, 3), poster(RUST, PAPER, ("THE LOUD", "KETTLES"), "ON THE BOIL TOUR", kettles, 4),
            poster(PLUM, SUN, ("PAPER", "COMETS"), "LONG WAY HOME TOUR", comets, 5), drum_head()]
    sheet = Image.new("RGB", (3 * W, 2 * H))
    for i, each in enumerate(made):
        sheet.paste(each, (i % 3 * W, i // 3 * H))
    sheet.save(OUT / "posters.jpg", quality=90)
    pedals().save(OUT / "pedals.jpg", quality=92)
    both = Image.new("RGB", (1024, 1408))   # the drums' rug, and the one under the guitars
    both.paste(rug(1024, 672, (112, 22, 24), (28, 38, 82), (204, 168, 112), (150, 62, 34), 3), (0, 0))
    both.paste(rug(1024, 736, (26, 36, 80), (112, 30, 34), (196, 172, 124), (54, 84, 122), 8), (0, 672))
    both.save(OUT / "rugs.jpg", quality=90)
    cloth().save(OUT / "cloth.png")
    grooves().save(OUT / "grooves.png")
    print("prints in", OUT)
