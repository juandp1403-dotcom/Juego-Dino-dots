"""Pinta el icono del juego: la cabeza de T-Rey sobre el atardecer del título.

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_icono.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
L = 42
ESCALA = 6   # 42 × 6 = 252: cabe en 256 con píxeles enteros
CIELO = ("#F6D488", "#F4C070", "#F0A858", "#E88C48", "#DC7040")


def main() -> None:
	forma = Image.new("L", (L, L))
	ImageDraw.Draw(forma).rounded_rectangle((0, 0, L - 1, L - 1), 8, fill=255)
	img = Image.new("RGBA", (L, L))
	d = ImageDraw.Draw(img)
	for y in range(L):
		d.line((0, y, L, y), fill=CIELO[min(4, y * 5 // 34)])
	d.polygon(((0, 35), (8, 28), (16, 33), (27, 25), (L, 34), (L, L), (0, L)), fill="#8C4C38")
	d.rectangle((0, 37, L, L), fill="#4E8A3C")
	dino = Image.open(RAIZ / "assets/sprites/dinos/t_rey.png").convert("RGBA").crop((0, 0, 40, 40))
	img.alpha_composite(dino, (3, 5))
	d.rounded_rectangle((0, 0, L - 1, L - 1), 8, outline="#2B1D12")
	d.rounded_rectangle((1, 1, L - 2, L - 2), 7, outline="#F8E8C0")
	d.rounded_rectangle((2, 2, L - 3, L - 3), 6, outline="#2B1D12")
	img.putalpha(forma)
	final = Image.new("RGBA", (256, 256))
	final.paste(img.resize((L * ESCALA, L * ESCALA), Image.NEAREST), (2, 2))
	final.save(RAIZ / "assets/sprites/ui/icono.png")


main()
