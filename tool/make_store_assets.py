"""Generates the Google Play listing assets: icon, feature graphic, screenshots.

Reuses the brand system in make_brand.py so the store page and the installed app
are unmistakably the same product.

Device screenshots are read from `tool/screenshots/` — real captures from a real
build, not mockups — and composited onto branded frames at every size Play
accepts. Recapture them and re-run this to refresh the listing.

    python3 tool/make_store_assets.py

Everything lands in tool/store/.
"""

import os

from PIL import Image, ImageDraw, ImageFilter

import make_brand as brand

HERE = os.path.dirname(os.path.abspath(__file__))
SHOTS = os.path.join(HERE, "screenshots")
OUT = os.path.join(HERE, "store")

# Bold enough to hold up against a saturated background at thumbnail size.
DISPLAY_FONT = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
BODY_FONT = "/System/Library/Fonts/Supplemental/Arial.ttf"

# Thickness of the capture artefact trimmed from every screenshot edge.
BEZEL = 6

# Play's accepted canvases. Phone screenshots are the only required ones; the
# tablet sizes are what stop the listing being demoted on larger screens.
PHONE = (1080, 1920)
TABLET_7 = (1200, 1920)
TABLET_10 = (1600, 2560)

# Each entry is (source capture, headline, supporting line).
#
# The headlines lead with what the app does that others do not — working with no
# connection — because that is the only reason somebody picks this over the
# translator already on their phone.
PANELS = [
    (
        "shot_translate.png",
        "Translate with\nno signal at all",
        "Download a language once. It keeps working on the "
        "plane, underground, and abroad.",
    ),
    (
        "shot_packs.png",
        "59 languages,\nkept on your phone",
        "Take only the ones you need, and delete them when "
        "you get home.",
    ),
    (
        "shot_phrases.png",
        "121 phrases that\nalready work",
        "Ten situations, from the passport queue to the "
        "pharmacy.",
    ),
    (
        "shot_situation.png",
        "Tap it, show it,\nget on with it",
        "No typing when you are holding a suitcase and "
        "somebody is waiting.",
    ),
    (
        "shot_settings.png",
        "No account.\nNo servers.",
        "Translations happen on your phone. Your history "
        "never leaves it.",
    ),
]


def wrap(draw, text, font, max_width):
    """Greedy word wrap, honouring newlines already in the text."""
    lines = []
    for paragraph in text.split("\n"):
        words, line = paragraph.split(), ""
        for word in words:
            trial = f"{line} {word}".strip()
            if draw.textlength(trial, font=font) <= max_width or not line:
                line = trial
            else:
                lines.append(line)
                line = word
        lines.append(line)
    return lines


def fit_font(draw, text, path, size, max_width, min_size=8):
    """The largest size at or below `size` at which `text` still fits.

    Play crops the feature graphic on some surfaces and refuses images that are
    not exactly 1024x500, so text has to be made to fit the canvas rather than
    the canvas made to fit the text.
    """
    while size > min_size:
        f = brand.font(path, size)
        if draw.textlength(text, font=f) <= max_width:
            return f
        size -= 2
    return brand.font(path, min_size)


def rounded(img, radius):
    """Rounds an image's corners, supersampled so the curve is not stepped."""
    ss = 4
    mask = Image.new("L", (img.width * ss, img.height * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, img.width * ss - 1, img.height * ss - 1),
        radius=radius * ss, fill=255,
    )
    out = img.convert("RGBA")
    out.putalpha(mask.resize(img.size, Image.LANCZOS))
    return out


def backdrop(size):
    """The branded field every panel sits on.

    Darkened slightly from the app's own gradient: white headline text over the
    raw brand blue is legible on a monitor and marginal on a phone in daylight,
    which is where these are actually read.
    """
    w, h = size
    field = brand.diagonal_gradient(max(w, h), brand.BRAND_TOP, brand.BRAND_BOTTOM)
    field = field.resize((max(w, h), max(w, h)), Image.LANCZOS).crop((0, 0, w, h))
    field = field.convert("RGBA")

    shade = Image.new("RGBA", (w, h), (12, 22, 66, 46))
    field.alpha_composite(shade)

    # A soft light behind the headline lifts it off the flat gradient.
    glow = Image.new("L", (w, h), 0)
    ImageDraw.Draw(glow).ellipse(
        (-w * 0.35, -h * 0.30, w * 1.15, h * 0.42), fill=52
    )
    glow = glow.filter(ImageFilter.GaussianBlur(w * 0.09))
    light = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    light.putalpha(glow)
    field.alpha_composite(light)
    return field


def panel(size, shot_name, headline, subhead):
    """One store screenshot: headline, supporting line, and the real screen."""
    w, h = size
    canvas = backdrop(size)
    d = ImageDraw.Draw(canvas)

    margin = int(w * 0.085)
    f_head = brand.font(DISPLAY_FONT, int(w * 0.072))
    f_sub = brand.font(BODY_FONT, int(w * 0.035))

    y = int(h * 0.062)
    for line in wrap(d, headline, f_head, w - margin * 2):
        d.text((margin, y), line, font=f_head, fill=(255, 255, 255, 255))
        y += int(f_head.size * 1.16)

    y += int(h * 0.012)
    for line in wrap(d, subhead, f_sub, w - margin * 2):
        d.text((margin, y), line, font=f_sub, fill=(255, 255, 255, 214))
        y += int(f_sub.size * 1.42)

    shot = Image.open(os.path.join(SHOTS, shot_name)).convert("RGBA")

    # The emulator draws a focus outline around the frame it captures. Left in,
    # it becomes a lime hairline down the side of the phone in every listing
    # image, which reads as a rendering fault rather than a device.
    shot = shot.crop(
        (BEZEL, BEZEL, shot.width - BEZEL, shot.height - BEZEL)
    )

    # The device runs off the bottom edge rather than sitting fully inside the
    # frame: it buys roughly a third more visible pixels for the part of the
    # screen anybody actually reads, which is the top.
    device_w = int(w * 0.76)
    device_h = int(device_w * shot.height / shot.width)
    shot = rounded(shot.resize((device_w, device_h), Image.LANCZOS), int(w * 0.035))

    top = y + int(h * 0.030)
    left = (w - device_w) // 2

    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    shadow.paste((6, 12, 40, 130), (left, top + int(h * 0.008)), shot)
    shadow = shadow.filter(ImageFilter.GaussianBlur(w * 0.022))
    canvas.alpha_composite(shadow)
    canvas.alpha_composite(shot, (left, top))
    return canvas.convert("RGB")


def feature_graphic(size=(1024, 500)):
    """The banner at the top of the Play listing.

    Play crops and overlays this differently across surfaces, so the mark and
    the words stay well inside the middle and nothing important goes near an
    edge.
    """
    w, h = size
    canvas = backdrop(size)

    mark = brand.build_mark(int(h * 0.70), scale=1.0)
    mx = int(w * 0.10)
    my = (h - mark.height) // 2
    canvas.alpha_composite(mark, (mx, my))

    d = ImageDraw.Draw(canvas)
    text_x = mx + mark.width + int(w * 0.045)
    text_w = w - text_x - int(w * 0.06)

    tagline = "Translate offline, anywhere"
    f_name = fit_font(d, "Lingo", DISPLAY_FONT, int(h * 0.205), text_w)
    f_tag = fit_font(d, tagline, BODY_FONT, int(h * 0.083), text_w)

    d.text((text_x, int(h * 0.335)), "Lingo", font=f_name,
           fill=(255, 255, 255, 255))
    d.text((text_x, int(h * 0.585)), tagline,
           font=f_tag, fill=(255, 255, 255, 224))
    return canvas.convert("RGB")


def main():
    os.makedirs(OUT, exist_ok=True)
    written = []

    # Play wants a 512x512 32-bit PNG, separate from the icon in the APK.
    icon = brand.build_icon(512)
    icon.save(os.path.join(OUT, "play_icon_512.png"))
    written.append("play_icon_512.png")

    feature_graphic().save(os.path.join(OUT, "feature_graphic_1024x500.png"))
    written.append("feature_graphic_1024x500.png")

    for label, size in (
        ("phone", PHONE),
        ("tablet7", TABLET_7),
        ("tablet10", TABLET_10),
    ):
        folder = os.path.join(OUT, label)
        os.makedirs(folder, exist_ok=True)
        for i, (shot, head, sub) in enumerate(PANELS, start=1):
            name = f"{i:02d}_{os.path.splitext(shot)[0].replace('shot_', '')}.png"
            panel(size, shot, head, sub).save(os.path.join(folder, name))
            written.append(f"{label}/{name}")

    for name in written:
        print("wrote", os.path.join("tool/store", name))


if __name__ == "__main__":
    main()
