"""Genera el atlas de casillas de colisión (16x16, colores planos).

Uso (desde la raíz del proyecto):  python tests/herramientas/generar_sprites_mapa.py
Salida: assets/sprites/tiles/prado.png
Los personajes del mapa los crea importar_personajes.py desde las imágenes del autor.
"""
from pathlib import Path
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
T = 16
COLUMNAS_ATLAS = 8


def generar_atlas() -> None:
	"""Casillas de colores planos: en el juego están ocultas y solo ponen las colisiones
	(lo que se ve lo pinta pintar_mapas.py). En el editor sirven de guía."""
	sueltas = ["#7CAC3F", "#A2C450", "#7CAC3F", "#3C6E38", "#5A3A1E", "#28402A", "#8A8078", "#4C803E",
		"#E8D9B5", "#F0E4C4", "#D8C8A0", "#A0744C", "#A0744C", "#8A5A2B", "#8A5A2B", "#E0843A"]
	atlas = Image.new("RGBA", (T * COLUMNAS_ATLAS, T * 6), (0, 0, 0, 0))
	d = ImageDraw.Draw(atlas)
	for i, color in enumerate(sueltas + ["#D3A562"] * 16 + ["#1F8F91"] * 16):
		x, y = (i % COLUMNAS_ATLAS) * T, (i // COLUMNAS_ATLAS) * T
		d.rectangle([x, y, x + T - 1, y + T - 1], fill=color)
	guardar(atlas, "assets/sprites/tiles/prado.png")


def guardar(img: Image.Image, ruta: str) -> None:
	destino = RAIZ / ruta
	destino.parent.mkdir(parents=True, exist_ok=True)
	img.save(destino)
	print("Generado", ruta)


if __name__ == "__main__":
	generar_atlas()
