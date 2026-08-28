"""Generates Lingo's brand assets: launcher icon, adaptive foreground, splash logos.

The mark is two overlapping speech bubbles — one carrying a Latin "A", one a
CJK "文" — which reads as "two languages, one conversation" at any size, and
still reads as "two bubbles" once the glyphs are too small to resolve.
"""

import math
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "out")
os.makedirs(OUT, exist_ok=True)

S = 1024  # master canvas
SS = 4    # supersample factor for smooth edges

BRAND_TOP = (91, 124, 250)      # #5B7CFA
BRAND_BOTTOM = (16, 168, 176)   # #10A8B0
CORAL = (255, 122, 89)          # #FF7A59
CORAL_DEEP = (240, 96, 66)
INK = (37, 56, 148)             # deep brand blue for the "A"
WHITE = (255, 255, 255)

LATIN_FONT = "/System/Library/Fonts/SFNSRounded.ttf"
CJK_FONT = "/System/Library/Fonts/Hiragino Sans GB.ttc"


def font(path, size, index=0):
    try:
        return ImageFont.truetype(path, size, index=index)
    except OSError:
        return ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", size)


def diagonal_gradient(size, top, bottom):
    """A 45° linear gradient, drawn per-pixel on a small image then upscaled."""
    n = 256
    grad = Image.new("RGB", (n, n))
    px = grad.load()
    for y in range(n):
        for x in range(n):
            t = (x / (n - 1) + y / (n - 1)) / 2
            # Ease the ramp so the two brand colours each hold their own area
            # instead of the middle turning to mud.
            t = t * t * (3 - 2 * t)
            px[x, y] = tuple(
                int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)
            )
    return grad.resize((size, size), Image.LANCZOS)


def rounded_rect(draw, box, radius, fill):
    draw.rounded_rectangle(box, radius=radius, fill=fill)


def bubble(size, w, h, radius, fill, tail_side, tail_pos):
    """A rounded speech bubble on a transparent canvas of `size`, centred.

    `tail_side` is 'left' or 'right'; `tail_pos` is the (x, y) tip in canvas
    coordinates. The tail is a triangle blended into the body so the join
    disappears.
    """
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x0 = (size - w) // 2
    y0 = (size - h) // 2
    rounded_rect(d, (x0, y0, x0 + w, y0 + h), radius, fill)

    base_y = y0 + h - radius * 0.15
    if tail_side == "left":
        anchor_a = (x0 + w * 0.16, base_y)
        anchor_b = (x0 + w * 0.40, base_y)
    else:
        anchor_a = (x0 + w * 0.60, base_y)
        anchor_b = (x0 + w * 0.84, base_y)
    d.polygon([anchor_a, anchor_b, tail_pos], fill=fill)
    return img


def build_mark(size, scale=1.0, shadow=True):
    """The two-bubble mark on a transparent canvas."""
    c = size * SS
    canvas = Image.new("RGBA", (c, c), (0, 0, 0, 0))

    bw, bh = int(c * 0.50 * scale), int(c * 0.385 * scale)
    radius = int(bh * 0.34)

    # The tails hang below the bodies, so the whole mark is lifted to sit on the
    # canvas's optical centre rather than its geometric one.
    lift = int(-c * 0.069 * scale)

    # Back bubble (white, Latin) sits up and to the left.
    off_a = (int(-c * 0.105 * scale), int(-c * 0.095 * scale) + lift)
    # Front bubble (coral, CJK) sits down and to the right, overlapping it.
    off_b = (int(c * 0.105 * scale), int(c * 0.095 * scale) + lift)

    bub_a = bubble(c, bw, bh, radius, WHITE + (255,), "left",
                   (c / 2 - bw * 0.30, c / 2 + bh * 0.86))
    bub_b = bubble(c, bw, bh, radius, CORAL + (255,), "right",
                   (c / 2 + bw * 0.30, c / 2 + bh * 0.86))

    layer = Image.new("RGBA", (c, c), (0, 0, 0, 0))

    if shadow:
        sh = Image.new("RGBA", (c, c), (0, 0, 0, 0))
        for bub, off in ((bub_a, off_a), (bub_b, off_b)):
            solid = Image.new("RGBA", (c, c), (0, 0, 0, 0))
            solid.paste((10, 16, 48, 90), (0, 0), bub)
            sh.alpha_composite(solid, (off[0], off[1] + int(c * 0.018)))
        sh = sh.filter(ImageFilter.GaussianBlur(c * 0.016))
        layer.alpha_composite(sh)

    layer.alpha_composite(bub_a, off_a)

    # A slightly larger bubble in the background colour sits behind the front
    # one, cutting a hairline gap where the two overlap. Without it the coral
    # bubble reads as a bite taken out of the white one.
    g = int(c * 0.011)
    halo = bubble(
        c, bw + g * 2, bh + g * 2, radius + g, (0, 0, 0, 255), "right",
        (c / 2 + bw * 0.30, c / 2 + bh * 0.86 + g * 1.6),
    )
    cut = Image.new("RGBA", (c, c), (0, 0, 0, 0))
    cut.alpha_composite(halo, off_b)
    # Erase, rather than paint: the mark has to work on any background.
    layer.paste((0, 0, 0, 0), (0, 0), cut)
    layer.alpha_composite(bub_b, off_b)

    d = ImageDraw.Draw(layer)

    # Each glyph is centred on the part of its bubble that is actually visible,
    # not on the bubble itself: the front bubble covers the back one's lower
    # right, so the "A" is pushed up and left to stay clear of it.
    f_latin = font(LATIN_FONT, int(bh * 0.60))
    f_cjk = font(CJK_FONT, int(bh * 0.54), index=1)

    d.text(
        (c / 2 + off_a[0] - bw * 0.13, c / 2 + off_a[1] - bh * 0.11),
        "A", font=f_latin, fill=INK + (255,), anchor="mm",
    )
    d.text(
        (c / 2 + off_b[0] + bw * 0.09, c / 2 + off_b[1] + bh * 0.06),
        "文", font=f_cjk, fill=WHITE + (255,), anchor="mm",
    )

    canvas.alpha_composite(layer)
    return canvas.resize((size, size), Image.LANCZOS)


def build_field(size=S):
    """The gradient field on its own, also used as the adaptive background."""
    bg = diagonal_gradient(size, BRAND_TOP, BRAND_BOTTOM).convert("RGBA")

    # A soft light from the top-left keeps the flat gradient from looking dead.
    glow = Image.new("L", (size, size), 0)
    gd = ImageDraw.Draw(glow)
    gd.ellipse(
        (-size * 0.35, -size * 0.55, size * 0.85, size * 0.55), fill=70
    )
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.10))
    highlight = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    highlight.putalpha(glow)
    bg.alpha_composite(highlight)
    return bg


def build_icon(size=S):
    """Full-bleed launcher icon: gradient field plus the mark."""
    bg = build_field(size)
    bg.alpha_composite(build_mark(size, scale=0.94))
    return bg


def build_adaptive_foreground(size=S):
    """Android adaptive foreground: mark only, sized for the 66% safe zone.

    Two shrinks apply before this is seen: flutter_launcher_icons insets the
    foreground by 16%, and the launcher then masks it to a circle of 66%
    diameter. The scale here is chosen so that after both, the mark's diagonal
    — not just its width — still clears the mask, and it is not left looking
    lost in the middle of its own background.
    """
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    img.alpha_composite(build_mark(size, scale=0.90))
    return img


def build_splash_logo(size=S, badge_ratio=0.80):
    """Splash art: the icon itself as a rounded badge.

    The bare mark can't be used here — its back bubble is white, which all but
    disappears on the light splash background. Showing the badge also means the
    splash is literally the icon the user just tapped.
    """
    badge = int(size * badge_ratio)
    icon = build_icon(badge)

    mask = Image.new("L", (badge * SS, badge * SS), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, badge * SS - 1, badge * SS - 1),
        radius=int(badge * SS * 0.225), fill=255,
    )
    icon.putalpha(mask.resize((badge, badge), Image.LANCZOS))

    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    pos = ((size - badge) // 2, (size - badge) // 2)

    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shadow.paste((30, 42, 92, 70), pos, icon)
    shadow = shadow.filter(ImageFilter.GaussianBlur(size * 0.030))
    img.alpha_composite(shadow, (0, int(size * 0.018)))
    img.alpha_composite(icon, pos)
    return img


def build_splash_branded(size=S):
    """The bottom 'branding' strip: wordmark only."""
    w, h = size, int(size * 0.22)
    img = Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    f = font(LATIN_FONT, int(h * 1.05))
    d.text((w, h), "lingo", font=f, fill=(120, 132, 165, 255), anchor="mm")
    return img.resize((w, h), Image.LANCZOS)


if __name__ == "__main__":
    build_icon().save(os.path.join(OUT, "icon.png"))
    build_icon(1024).convert("RGB").save(os.path.join(OUT, "icon_ios.png"))
    build_adaptive_foreground().save(os.path.join(OUT, "icon_foreground.png"))
    build_field().convert("RGB").save(os.path.join(OUT, "icon_background.png"))
    build_splash_logo().save(os.path.join(OUT, "splash_logo.png"))
    build_splash_branded().save(os.path.join(OUT, "splash_branding.png"))
    # Android 12 masks the splash icon to a circle covering ~2/3 of the
    # drawable, so that build gets its own, smaller, rendering — small enough
    # that the badge's corners survive the circular crop.
    build_splash_logo(badge_ratio=0.46).save(
        os.path.join(OUT, "splash_logo_android12.png")
    )
    print("wrote", sorted(os.listdir(OUT)))
