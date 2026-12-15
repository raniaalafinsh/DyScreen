"""Deterministic synthetic ink fixture. Contains no participant data."""
from io import BytesIO

from PIL import Image, ImageDraw


def sample_image(image_format="PNG"):
    image = Image.new("RGB", (480, 320), "white")
    draw = ImageDraw.Draw(image)
    for y in (78, 150, 222):
        for x in range(90, 385, 33):
            draw.line([(x, y), (x + 8, y - 12), (x + 13, y + 9), (x + 22, y - 4)],
                      fill=(25, 30, 45), width=5)
    output = BytesIO()
    image.save(output, format=image_format)
    return output.getvalue()
