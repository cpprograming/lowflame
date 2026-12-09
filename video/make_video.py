"""Baut das lowflame-Werbevideo (1080x1920, 30 fps, ~31 s) mit Pillow + ffmpeg.

py video/make_video.py  ->  video/lowflame.mp4
"""
import math, pathlib, subprocess
from PIL import Image, ImageDraw, ImageFont

W, H, FPS = 1080, 1920, 30
OUT = pathlib.Path(__file__).with_name("lowflame.mp4")
FONTS = "C:/Windows/Fonts/"
BG, FG, DIM = (11, 7, 22), (240, 236, 248), (150, 140, 170)
EMBER, GOLD, RED, GREEN = (255, 122, 47), (255, 196, 84), (235, 64, 64), (120, 220, 140)
TERM_BG, TERM_BAR = (22, 17, 38), (38, 30, 60)


def font(name, size):
    return ImageFont.truetype(FONTS + name, size)


SANS = {s: font("bahnschrift.ttf", s) for s in (44, 52, 64, 84, 150)}
MONO = font("consola.ttf", 38)
MONO_B = font("consolab.ttf", 38)

# 12x14 Pixel-Flamme: 0 leer, 1 Rot, 2 Glut, 3 Gold, 4 Kern
FLAME = """
.....1......
....121.....
....1221....
...12221..1.
..122321.11.
..123322121.
.12233321221
.12334332221
123344433221
123444443321
123444443321
.1234444321.
..12333321..
...111111...
""".strip().split("\n")
FLAME_COL = {"1": RED, "2": EMBER, "3": GOLD, "4": (255, 240, 200)}


def ease(t):
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def text_c(d, y, s, f, col, alpha=1.0):
    col = tuple(int(BG[i] + (col[i] - BG[i]) * alpha) for i in range(3))
    w = d.textlength(s, font=f)
    d.text(((W - w) / 2, y), s, font=f, fill=col)


def flame(img, cx, cy, px, t):
    d = ImageDraw.Draw(img)
    for r, row in enumerate(FLAME):
        sway = round(math.sin(t * 9 + r * 0.7) * (len(FLAME) - r) / 10)
        for c, ch in enumerate(row):
            if ch in FLAME_COL:
                x = cx + (c - 6 + sway) * px
                y = cy + (r - 7) * px
                d.rectangle([x, y, x + px - 1, y + px - 1], fill=FLAME_COL[ch])


def terminal(d, top, lines, t, title="claude"):
    """lines: Liste (Startzeit, Text, Farbe, tippen?). Text erscheint ab Startzeit."""
    x0, x1, lh = 60, 1020, 54
    h = 110 + lh * len(lines)
    d.rounded_rectangle([x0, top, x1, top + h], 26, fill=TERM_BG)
    d.rounded_rectangle([x0, top, x1, top + 70], 26, fill=TERM_BAR)
    d.rectangle([x0, top + 44, x1, top + 70], fill=TERM_BAR)
    for i, c in enumerate((RED, GOLD, GREEN)):
        d.ellipse([x0 + 30 + i * 44, top + 22, x0 + 56 + i * 44, top + 48], fill=c)
    d.text((x0 + 180, top + 16), title, font=MONO, fill=DIM)
    y = top + 96
    for start, s, col, typed in lines:
        if t >= start:
            n = len(s) if not typed else min(len(s), int((t - start) * 28))
            f = MONO_B if s.startswith(">") else MONO
            d.text((x0 + 36, y), s[:n], font=f, fill=col)
            if typed and n < len(s) and int(t * 4) % 2 == 0:
                cx = x0 + 36 + d.textlength(s[:n], font=f)
                d.rectangle([cx, y + 4, cx + 18, y + 40], fill=FG)
        y += lh


def scene_hook(img, d, t):
    flame(img, W // 2, 640, 26, t)
    a = ease(t / 0.6)
    text_c(d, 980, "Running out of", SANS[84], FG, a)
    text_c(d, 1080, "Claude Code tokens?", SANS[84], EMBER, ease((t - 0.5) / 0.6))


def scene_problem(img, d, t):
    text_c(d, 420, "Long sessions get expensive:", SANS[64], FG, ease(t / 0.5))
    text_c(d, 510, "every message re-reads", SANS[52], DIM, ease((t - 0.3) / 0.5))
    text_c(d, 575, "the whole conversation.", SANS[52], DIM, ease((t - 0.3) / 0.5))
    p = ease((t - 0.8) / 3.0)
    x0, x1, y = 120, 960, 860
    d.rounded_rectangle([x0, y, x1, y + 80], 20, outline=DIM, width=4)
    col = tuple(int(EMBER[i] + (RED[i] - EMBER[i]) * p) for i in range(3))
    if p > 0.01:
        d.rounded_rectangle([x0 + 8, y + 8, x0 + 8 + (x1 - x0 - 16) * p, y + 72], 14, fill=col)
    tokens = int(10 + 140 * p)
    text_c(d, 980, f"context: {tokens}k tokens", SANS[64], col)


def scene_logo(img, d, t):
    flame(img, W // 2, 700, 30, t)
    text_c(d, 1000, "lowflame", SANS[150], EMBER, ease(t / 0.5))
    text_c(d, 1200, "a tiny Claude Code plugin", SANS[52], FG, ease((t - 0.4) / 0.5))
    text_c(d, 1265, "that keeps sessions short", SANS[52], FG, ease((t - 0.6) / 0.5))


def scene_flow(img, d, t):
    text_c(d, 300, "Save. Clear. Continue.", SANS[84], EMBER, ease(t / 0.5))
    terminal(d, 520, [
        (0.5, "> /checkpoint", FG, True),
        (1.4, "  STATE.md rewritten (max 30 lines)", GREEN, False),
        (1.8, "  Goal | Decisions | Open | Next step", DIM, False),
        (2.6, "> /clear", FG, True),
        (3.4, "  new session ...", DIM, False),
        (4.0, "  state loaded: ~300-500 tokens", GREEN, False),
        (4.6, "  Claude still knows where you are.", GOLD, False),
    ], t)
    text_c(d, 1240, "Short sessions,", SANS[64], FG, ease((t - 5.4) / 0.5))
    text_c(d, 1320, "nothing important forgotten.", SANS[64], FG, ease((t - 5.6) / 0.5))


def scene_auto(img, d, t):
    text_c(d, 340, "Forgot to checkpoint?", SANS[84], FG, ease(t / 0.5))
    terminal(d, 560, [
        (0.6, "lowflame: context is ~95k tokens.", GOLD, True),
        (1.8, "Saving state to .claude/STATE.md,", GOLD, False),
        (2.0, "then type /clear.", GOLD, False),
    ], t)
    text_c(d, 1000, "Past 80k tokens it saves", SANS[64], FG, ease((t - 2.4) / 0.5))
    text_c(d, 1080, "the state for you.", SANS[64], EMBER, ease((t - 2.6) / 0.5))


def scene_install(img, d, t):
    text_c(d, 300, "Install in 10 seconds", SANS[84], FG, ease(t / 0.5))
    terminal(d, 520, [
        (0.5, "> claude plugin marketplace add \\", FG, True),
        (1.8, "    cpprograming/lowflame", FG, False),
        (2.2, "> claude plugin install \\", FG, True),
        (3.2, "    lowflame@lowflame", FG, False),
    ], t, "terminal")
    for i, s in enumerate(("No MCP server", "No dependencies", "macOS | Linux | Windows")):
        text_c(d, 1020 + i * 80, s, SANS[52], DIM, ease((t - 3.4 - i * 0.2) / 0.5))


def scene_cta(img, d, t):
    flame(img, W // 2, 520, 22, t)
    text_c(d, 780, "Free & open source", SANS[84], EMBER, ease(t / 0.5))
    text_c(d, 900, "github.com/cpprograming/lowflame", SANS[52], FG, ease((t - 0.3) / 0.5))
    text_c(d, 1150, "Saved you tokens?", SANS[64], FG, ease((t - 1.0) / 0.5))
    text_c(d, 1235, "Support my plugins & games", SANS[64], FG, ease((t - 1.2) / 0.5))
    text_c(d, 1320, "on Patreon", SANS[84], GOLD, ease((t - 1.4) / 0.5))
    text_c(d, 1560, "@codeovercharts", SANS[52], DIM, ease((t - 1.8) / 0.5))


SCENES = [(scene_hook, 3.5), (scene_problem, 4.5), (scene_logo, 3.5), (scene_flow, 7.5),
          (scene_auto, 4.5), (scene_install, 5.0), (scene_cta, 4.5)]


def frames():
    for fn, dur in SCENES:
        for i in range(int(dur * FPS)):
            t = i / FPS
            img = Image.new("RGB", (W, H), BG)
            fn(img, ImageDraw.Draw(img), t)
            fade = min(1.0, t / 0.25, (dur - t) / 0.25)
            if fade < 1:
                img = Image.blend(Image.new("RGB", (W, H), BG), img, max(0.0, fade))
            yield img


def main():
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
           "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
           "-f", "lavfi", "-i", "anullsrc=r=44100:cl=stereo", "-shortest",
           "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-c:a", "aac", str(OUT)]
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for img in frames():
        p.stdin.write(img.tobytes())
    p.stdin.close()
    p.wait()
    print(OUT, "ok" if p.returncode == 0 else f"ffmpeg Fehler {p.returncode}")


if __name__ == "__main__":
    main()
