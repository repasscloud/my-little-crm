"""Makes the YouTube videos: 1920 x 1080, the app on the left, text on the right,
a voice-over and music, from the recordings made by app_preview.sh (iPhone) and
app_preview_android.sh (Android, for Google Play).

    python3 tool/store_listing/youtube.py iphone|android [voice.sh options]
    python3 tool/store_listing/youtube.py android --voice bf_emma --audio synthwave

The titles, descriptions and tags to upload them with are in docs/YOUTUBE.md.

Speech and music are made by RePass Cloud's marketing tool, voice.sh in
swoovr-marketing/video (set VOICE_SH if it is elsewhere), with the Kokoro voice
model from kokoro-blog-reader. Options go straight to it: see its README.
Needs ffmpeg, and Python with Pillow.

Writes to dist/youtube/<iphone or android>/: the video with voice and music, the same with voice only,
its subtitles (.srt) and a thumbnail. Each scene lasts as long as its words.
"""

import os
import re
import subprocess
import sys
import wave
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
if sys.argv[1:2] not in (["iphone"], ["android"]):
    sys.exit("usage: youtube.py iphone|android [voice.sh options]")
PLATFORM = sys.argv[1]
ANDROID = PLATFORM == "android"
SOURCE = ROOT / ("docs/play-store/previews/android-phone.mp4" if ANDROID else "docs/app-store/previews/iphone-medium.mp4")
OUT = ROOT / "dist/youtube" / PLATFORM
WORK = OUT / "work"
NAME = f"my-little-crm-{PLATFORM}"
VOICE_SH = Path(os.environ.get("VOICE_SH", "/Volumes/LaCie/Developer/swoovr-marketing/video/voice.sh"))
MUSIC = ["--audio", "paulyudin-minimal", "--audio-level", "-16"]  # unless options are given

W, H, FPS = 1920, 1080, 30
PHONE_W, PHONE_H = (442, 980) if ANDROID else (452, 980)  # the recording, scaled
PHONE_X, PHONE_Y, RADIUS, BEZEL = 210, 50, 34 if ANDROID else 62, 12
TEXT_X, TEXT_W = 850, 960
LEAD, TAIL, FADE = 0.6, 0.7, 0.4  # silence before and after the words; crossfade
BREATH = 0.3  # between sentences
# Kokoro reads these wrongly; how to say them, in its own phonemes. Subtitles keep the word.
SAY = {"RePass": "[RePass](/ɹˈipˌæs/)"}

# Seconds of the recording to show, headline, points, and what is said. A scene
# holds its last frame until the words are finished.
SCENES = [
    ([(0.0, 0.5)], "My Little CRM", ["Your private record of every", "conversation that matters"],
     "Ever been told, we have no record of that call? My Little CRM keeps your own record of who you spoke with, "
     "what was said, and what they promised."),
    ([(0.5, 1.7)], "Everything in one place", ["Phone calls", "Emails, chats and texts", "Letters"],
     "Every call, email, chat and letter is here, with the newest first."),
    ([(2.3, 3.4), (8.7, 13.5)], "Log it in seconds", ["Who, when and what was said", "Case and reference numbers", "What they promised", "Photos and files"],
     "Just got off the phone? Tap Add interaction. Enter the company, what was discussed, and who you spoke to. "
     "You can also keep reference numbers, promises, and attached files."),
    ([(13.9, 16.2)], "Saved on your device", ["No account", "Works offline"],
     "Save it, and it goes straight to the top of your list."),
    ([(16.9, 17.6)], "Never miss a follow-up", ["See what's still outstanding", "Get a reminder when it's due"],
     "Follow-ups shows what's still outstanding, and you can get a reminder when it's time to chase it up."),
    ([(18.6, 19.5), (20.2, 22.5)], "See the full history", ["Every contact, in order", "Export it as a PDF"],
     "Open any company or person to see everything that's been said, in order. "
     "Need to make a complaint? Export the history as a PDF."),
    ([(24.1, 25.0), (26.0, 27.7)], "Find it in seconds", ["Search names, notes", "and reference numbers"],
     "And when you need to find something, just search. Try a name, a reference number, or a word like refund."),
    ([(27.6, 27.75)], "Private by design", ["No ads and no tracking", "Your records stay with you"],
     "No account, no ads, and no tracking. Your records stay on your device. "
     "My Little CRM, from RePass Cloud."),
]
# The same scenes in the Android recording; app_preview_android.sh prints the times.
ANDROID_CUTS = [
    [(0.0, 0.5)], [(0.5, 2.2)], [(2.3, 9.65)], [(10.2, 12.1)], [(12.65, 13.9)],
    [(14.4, 15.9), (16.3, 18.7)], [(20.2, 22.95)], [(22.9, 23.0)],
]
if ANDROID:
    SCENES = [(cuts, *rest) for cuts, (_, *rest) in zip(ANDROID_CUTS, SCENES, strict=True)]


def run(*args) -> None:
    subprocess.run([str(a) for a in args], check=True)


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    root = os.environ.get("FLUTTER_ROOT", "/opt/flutter")
    return ImageFont.truetype(f"{root}/bin/cache/artifacts/material_fonts/Roboto-{name}.ttf", size)


def rounded(size, radius, scale=4) -> Image.Image:
    mask = Image.new("L", (size[0] * scale, size[1] * scale))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, mask.width - 1, mask.height - 1), radius * scale, fill=255)
    return mask.resize(size, Image.LANCZOS)


def backdrop() -> Image.Image:
    """The app's blue to teal, as on the Google Play graphic, with a phone body."""
    left, right = (10, 86, 224), (16, 170, 158)
    small = Image.new("RGB", (192, 108))
    small.putdata([tuple(round(a + (b - a) * (x / 191 * 0.75 + y / 107 * 0.25)) for a, b in zip(left, right))
                   for y in range(108) for x in range(192)])
    img = small.resize((W, H), Image.BICUBIC).convert("RGBA")
    body = (PHONE_W + BEZEL * 2, PHONE_H + BEZEL * 2)
    at = (PHONE_X - BEZEL, PHONE_Y - BEZEL)
    shadow = Image.new("RGBA", img.size)
    ImageDraw.Draw(shadow).rounded_rectangle(
        (at[0] + 8, at[1] + 18, at[0] + body[0] + 8, at[1] + body[1] + 18), RADIUS + BEZEL, fill=(0, 0, 0, 110))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(24)))
    img.paste((18, 20, 28, 255), at, rounded(body, RADIUS + BEZEL))
    return img


def slide(base: Image.Image, title: str, points: list, bullets: bool, footer: str) -> Image.Image:
    img = base.copy()
    draw = ImageDraw.Draw(img)
    size = 104
    while draw.textlength(title, font=font("Bold", size)) > TEXT_W:
        size -= 2
    height = size * 1.2 + 44 + len(points) * 72
    y = (H - height) / 2 - 20
    draw.text((TEXT_X, y), title, font=font("Bold", size), fill="white")
    y += size * 1.2 + 44
    for point in points:
        x = TEXT_X
        if bullets:
            draw.ellipse((x + 4, y + 20, x + 20, y + 36), fill=(150, 255, 214))
            x += 48
        draw.text((x, y), point, font=font("Regular", 46), fill=(235, 246, 255))
        y += 72
    logo = Image.open(ROOT / "assets/logo.png").convert("RGBA")
    logo = logo.resize((round(logo.width * 52 / logo.height), 52), Image.LANCZOS)
    tile = Image.new("RGBA", (76, 76), "white")
    tile.alpha_composite(logo, ((76 - logo.width) // 2, 12))
    img.paste(tile, (TEXT_X, 936), rounded((76, 76), 18))
    draw.text((TEXT_X + 96, 974), footer, font=font("Medium", 34), fill="white", anchor="lm")
    return img


def sentences(i: int) -> list:
    return re.split(r"(?<=[.?]) ", SCENES[i][3])


def spoken_form(words: str) -> str:
    for word, said in SAY.items():
        words = words.replace(word, said)
    return words


def stamp(t: float) -> str:
    ms = round(t * 1000)
    return f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02},{ms % 1000:03}"


def srt(cues: list) -> str:
    return "\n".join(f"{n}\n{stamp(a)} --> {stamp(b)}\n{words}\n" for n, (a, b, words) in enumerate(cues, 1))


def measure(voice: list) -> list:
    """How long each sentence takes to say: speaks them 20 s apart and finds the ends."""
    lines, gap = [x for i in range(len(SCENES)) for x in sentences(i)], 20
    (WORK / "measure.srt").write_text(srt([(n * gap, n * gap + gap - 1, spoken_form(x)) for n, x in enumerate(lines)]))
    run(VOICE_SH, WORK / "measure.srt", *voice, "--no-video", "--format", "wav", "--out", WORK)
    with wave.open(str(WORK / "measure.wav")) as w:
        rate, step = w.getframerate(), w.getframerate() // 100
        width = w.getnchannels() * w.getsampwidth()
        data = memoryview(w.readframes(w.getnframes()))
    assert w.getsampwidth() == 2
    loud = [max(map(abs, data[k:k + step * width].cast("h")[::8])) > 250 for k in range(0, len(data) - step * width, step * width)]
    out = []
    for n in range(len(lines)):
        window = loud[n * gap * 100:(n + 1) * gap * 100]
        out.append((max(k for k, on in enumerate(window) if on) + 5) / 100)
    return out


def scene(i: int, duration: float) -> None:
    cuts = SCENES[i][0]
    parts = "".join(f"[0:v]trim={a}:{b},setpts=PTS-STARTPTS[c{n}];" for n, (a, b) in enumerate(cuts))
    names = "".join(f"[c{n}]" for n in range(len(cuts)))
    graph = (
        f"{parts}{names}concat=n={len(cuts)}:v=1:a=0,fps={FPS},scale={PHONE_W}:{PHONE_H}:flags=lanczos,"
        f"tpad=start_mode=clone:start_duration={LEAD}:stop_mode=clone:stop_duration=60,format=rgba[app];"
        f"[2:v]format=gray[m];[app][m]alphamerge[phone];"
        f"[1:v][phone]overlay={PHONE_X}:{PHONE_Y},format=yuv420p[v]"
    )
    run("ffmpeg", "-v", "error", "-y", "-i", SOURCE, "-loop", 1, "-framerate", FPS, "-i", WORK / f"{i}.png",
        "-loop", 1, "-framerate", FPS, "-i", WORK / "mask.png", "-filter_complex", graph, "-map", "[v]",
        "-t", f"{duration:.3f}", "-r", FPS, "-c:v", "libx264", "-preset", "veryfast", "-crf", 12, WORK / f"{i}.mp4")


def main() -> None:
    WORK.mkdir(parents=True, exist_ok=True)
    options = sys.argv[2:]
    voice = []  # the options that change how long the words take
    for flag in ("--voice", "--speed", "--pause"):
        if flag in options:
            voice += [flag, options[options.index(flag) + 1]]
    said = iter(measure(voice))
    spoken = [[next(said) for _ in sentences(i)] for i in range(len(SCENES))]
    talk = [sum(x) + BREATH * (len(x) - 1) for x in spoken]
    lengths = [max(LEAD + t + TAIL, LEAD + sum(b - a for a, b in sc[0]) + FADE) for t, sc in zip(talk, SCENES)]
    lengths[-1] += 1.5
    starts = [sum(lengths[:i]) - FADE * i for i in range(len(SCENES))]
    cues = []
    for i, start in enumerate(starts):
        t = start + LEAD
        for words, length in zip(sentences(i), spoken[i]):
            cues.append((t, t + length, words))
            t += length + BREATH

    base = backdrop()
    rounded((PHONE_W, PHONE_H), RADIUS).save(WORK / "mask.png")
    last_scene = len(SCENES) - 1
    for i, (_, title, points, _) in enumerate(SCENES):
        footer = "repasscloud.com/products/my-little-crm" if i == last_scene else "My Little CRM"
        slide(base, title, points, i not in (0, 6), footer).convert("RGB").save(WORK / f"{i}.png")
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(scene, range(len(SCENES)), lengths))

    inputs = [x for i in range(len(SCENES)) for x in ("-i", WORK / f"{i}.mp4")]
    graph, last = "", "0:v"
    for i in range(1, len(SCENES)):
        graph += f"[{last}][{i}:v]xfade=transition=fade:duration={FADE}:offset={starts[i]:.3f}[x{i}];"
        last = f"x{i}"
    end = starts[-1] + lengths[-1]
    graph += f"[{last}]fade=in:0:12,fade=out:st={end - 0.6:.3f}:d=0.6[v]"
    silent = WORK / f"{NAME}.mp4"
    run("ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", graph, "-map", "[v]", "-t", f"{end:.3f}",
        "-c:v", "libx264", "-preset", "medium", "-crf", 17, "-pix_fmt", "yuv420p", "-colorspace", "bt709",
        "-color_primaries", "bt709", "-color_trc", "bt709", "-movflags", "+faststart", silent)
    silent.with_suffix(".srt").write_text(srt([(a, b, spoken_form(words)) for a, b, words in cues]))
    (OUT / f"{NAME}.srt").write_text(srt(cues))

    run(VOICE_SH, silent, *options, *([] if "--audio" in options else MUSIC), "--out", OUT)
    # voice.sh leaves the voice on its own too: the version without music.
    voiced = OUT / f"{NAME}--voiced"
    run("ffmpeg", "-v", "error", "-y", "-i", silent, "-i", f"{voiced}.m4a", "-map", "0:v", "-map", "1:a",
        "-c", "copy", "-movflags", "+faststart", f"{voiced}.mp4")
    run("ffmpeg", "-v", "error", "-y", "-ss", 2, "-i", silent, "-frames:v", 1,
        "-vf", "scale=1280:720:flags=lanczos", OUT / f"{NAME}-thumbnail.png")
    print(f"{end:.1f} s, in {OUT}")


if __name__ == "__main__":
    main()
