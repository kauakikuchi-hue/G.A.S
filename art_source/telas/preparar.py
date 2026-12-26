"""Prepara o que as telas usam em `ui/paper/`, a partir das peças geradas nesta pasta."""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / "ui" / "paper"


def mask(image: Image.Image) -> Image.Image:
    white = Image.new("RGBA", image.size, (255, 255, 255, 0))
    white.putalpha(image)
    return white


def save_photo(name: str, size: tuple[int, int], grey: bool = True) -> None:
    image = Image.open(HERE / f"{name}.png")
    image = image.convert("L").convert("RGB") if grey else image.convert("RGB")
    image.resize(size, Image.LANCZOS).save(OUT / f"{name}.jpg", quality=92)


save_photo("parede", (1024, 1024))
save_photo("bancada", (1024, 768), grey=False)
save_photo("folha", (512, 768))

stamp = Image.open(HERE / "carimbo.png").convert("L").crop((40, 40, 1214, 1214))
mask(stamp.resize((512, 512), Image.LANCZOS)).save(OUT / "carimbo.png")

tape = Image.open(HERE / "fita.png").convert("L")
tape = tape.crop(tape.point(lambda v: 255 if v > 60 else 0).getbbox())
tape = tape.resize((768, round(768 * tape.height / tape.width)), Image.LANCZOS)
shade = tape.point(lambda v: min(255, int(v * 0.92)))
Image.merge("RGBA", (shade, shade, shade, tape.point(lambda v: 255 if v > 90 else int(v * 2.6)))).save(
    OUT / "fita.png"
)
