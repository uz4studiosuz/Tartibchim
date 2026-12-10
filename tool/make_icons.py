"""Tartibchim ilova ikonkasini yaratadi.

Ishga tushirish (loyiha ildizidan):  python tool/make_icons.py

Dizayn: yashil fon, ichida oq "belgi" (galochka) va uning ustida kichik nuqta,
ya'ni "bajarilgan kun". Gradient va soya yo'q.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android" / "app" / "src" / "main" / "res"

GREEN = (31, 122, 87, 255)  # #1F7A57
WHITE = (255, 255, 255, 255)

# 108x108 dp koordinatalarida (adaptiv ikonka shkalasi) belgi chiziqlari.
CHECK = [(36, 61), (48, 73), (72, 47)]
DOT = (72, 34, 5)  # markaz x, y, radius
STROKE = 9


def draw_mark(d: ImageDraw.ImageDraw, scale: float, ox: float = 0, oy: float = 0) -> None:
    pts = [(ox + x * scale, oy + y * scale) for x, y in CHECK]
    w = round(STROKE * scale)
    d.line(pts, fill=WHITE, width=w, joint="curve")
    r = w / 2
    for x, y in (pts[0], pts[-1]):
        d.ellipse((x - r, y - r, x + r, y + r), fill=WHITE)
    cx, cy, cr = DOT
    d.ellipse(
        (ox + (cx - cr) * scale, oy + (cy - cr) * scale, ox + (cx + cr) * scale, oy + (cy + cr) * scale),
        fill=WHITE,
    )


def legacy(size: int) -> Image.Image:
    """Android 7 va undan pastlar uchun: yumaloq burchakli kvadrat."""
    k = 4  # silliq chiziqlar uchun katta chizib, kichraytiramiz
    S = size * k
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, S - 1, S - 1), radius=round(S * 0.23), fill=GREEN)
    # 108 lik shkaladagi markaziy 84 qismini ikonkaga moslaymiz
    scale = S / 84
    draw_mark(d, scale, ox=-12 * scale, oy=-12 * scale)
    return img.resize((size, size), Image.LANCZOS)


def foreground(size: int) -> Image.Image:
    """Adaptiv ikonkaning old qatlami (108dp, shaffof fon)."""
    k = 4
    S = size * k
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw_mark(ImageDraw.Draw(img), S / 108)
    return img.resize((size, size), Image.LANCZOS)


DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

for name, f in DENSITIES.items():
    folder = RES / f"mipmap-{name}"
    folder.mkdir(parents=True, exist_ok=True)
    legacy(round(48 * f)).save(folder / "ic_launcher.png")
    foreground(round(108 * f)).save(folder / "ic_launcher_foreground.png")

(ROOT / "assets").mkdir(exist_ok=True)
legacy(512).save(ROOT / "assets" / "icon-512.png")
print("Ikonkalar yaratildi")
