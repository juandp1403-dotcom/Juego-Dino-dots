"""Pinta la pantalla de carga de la versión web (despliegue/plantilla.html).

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_carga.py
Salida en despliegue/web/:
  carga.png     volcanes, montañas y río (480x200, animada): se recorta por los lados según la ventana
  letrero.png   el letrero CARGANDO, con el hueco del porcentaje y de la barra
  numeros.png   0123456789% para el porcentaje, en celdas de 6x7
(El Mozza del río lo pinta pintar_mozza.py.)
"""
import math
import random
from PIL import Image, ImageDraw
import pintar_cinematica as pc
from generar_ui import TINTA, escrito, logo, marco
from pintar_cinematica import objeto, poner, sombra

SALIDA = pc.RAIZ / "despliegue/web"
pc.ALTO = ALTO = 200
ANCHO = 480
CUADROS = 12
MILISEGUNDOS = 110
HORIZONTE, ORILLA = 138, 154
ROCA = [(0x2C, 0x28, 0x22), (0x45, 0x3E, 0x33), (0x5E, 0x53, 0x44), (0x78, 0x69, 0x56), (0x94, 0x82, 0x6A)]
LAVA = [(0xB4, 0x2A, 0x18), (0xE4, 0x4C, 0x1C), (0xF8, 0x8A, 0x28), (0xFE, 0xD0, 0x58)]
AGUA = [(0x2E, 0xA6, 0xA4), (0x1F, 0x8F, 0x91), (0x1B, 0x7C, 0x96), (0x16, 0x6A, 0x92), (0x14, 0x5A, 0x84)]
ESPUMA = (0x86, 0xE0, 0xCC)
# centro, cima, base, medio ancho abajo, boca del cráter
VOLCANES = [(118, 62, 141, 84, 8), (366, 78, 141, 66, 7)]
PASO, PERIODO = 4, 48   # la corriente avanza un periodo entero en cada vuelta


def volcan(img: Image.Image, cx: int, cima: int, base: int, medio: int, boca: int, semilla: int) -> list:
	"""Cono con crestas, como el del título. Devuelve los píxeles de lava (x, y, distancia al cráter, borde)."""
	rng = random.Random(semilla)
	crestas = [(rng.uniform(5, 26), rng.random() * 6.3, rng.uniform(0.5, 1)) for _ in range(5)]
	rios = [(rng.uniform(-0.85, 0.85), rng.uniform(0.2, 0.52), rng.random() * 6) for _ in range(7)] + [(0.1, 0.62, 1.0), (-0.45, 0.5, 4.0)]
	px = img.load()
	lava = []
	alto = base - cima
	for y in range(cima, base):
		t = (y - cima) / alto
		ancho = boca + (medio - boca) * t ** 1.22 + rng.choice([0, 0, 1])
		for x in range(round(cx - ancho), round(cx + ancho) + 1):
			u = (x - cx) / ancho
			if y < cima + 2 + round(2 * (1 - u * u)) and abs(u) < 0.75:
				continue   # el hueco del cráter
			v = sum(math.sin(u * f + fase + t * 2.2 * math.sin(fase * 3)) * a for f, fase, a in crestas) / 2.4
			tono = 2.2 + v * 1.5 - u * 0.9 - (0.5 if t > 0.8 else 0)
			color = ROCA[max(0, min(4, round(tono)))]
			if abs(u) > 1 - 1.3 / ancho:
				color = TINTA
			px[x, y] = (*color, 255)
			for centro, largo, fase in rios:
				d = abs(u - centro - math.sin(t * 16 + fase) * 0.05) * ancho
				grueso = 2.6 * (1 - t / largo)
				if t < largo and d < grueso:
					lava.append((x, y, y - cima, d / 2.6))
					break
			else:
				if t < 0.07:
					lava.append((x, y, y - cima, 0.5))
	return lava


def humo(img: Image.Image, cx: int, base: int, alto: int, deriva: float, cuadro: int) -> None:
	capa = Image.new("RGBA", img.size, pc.CLARO)
	d = ImageDraw.Draw(capa)
	n = alto // 5
	bolas = []
	for i in range(n):
		t = (i + cuadro / CUADROS) / n
		bolas.append((cx + deriva * t * t + math.sin(t * 9) * 3, base - t * alto, 3 + t * 10))
	for corre, color in [(0, (0x7E, 0x6E, 0x62)), (1, (0x9C, 0x8C, 0x7A)), (3, (0xB8, 0xA8, 0x92))]:
		for x, y, r in bolas:
			r -= corre * 1.3
			if r > 1:
				d.ellipse([round(x - r - corre), round(y - r - corre), round(x + r - corre), round(y + r - corre)], fill=(*color, 255))
	img.alpha_composite(capa)


def orilla(x: int) -> int:
	return ORILLA + round(math.sin(x / 480 * math.tau * 3) * 2.2 + math.sin(x / 480 * math.tau * 7 + 1) * 1.4)


def fondo() -> tuple:
	rng = random.Random(21)
	img = pc.cielo(ANCHO, (0xC8, 0x86, 0x4E), (0xF8, 0xE2, 0xAA), HORIZONTE - 12, 12)
	for cx, base, ancho in [(54, 34, 50), (214, 20, 62), (306, 48, 40), (438, 30, 56)]:
		pc.nube(img, cx, base, ancho, rng)
	for cx, cima, pendiente, nieve in [(10, 92, 1.1, 0), (188, 72, 0.95, 8), (298, 66, 0.95, 9), (438, 82, 1.1, 0), (240, 40, 0.85, 16)]:
		pc.pico(img, cx, cima, HORIZONTE, pendiente, (0xC8, 0x9C, 0x78), (0xA6, 0x7C, 0x64), rng, nieve)
	for cx, cima, pendiente in [(40, 108, 1.3), (222, 100, 1.2), (300, 96, 1.15), (472, 104, 1.3)]:
		pc.pico(img, cx, cima, HORIZONTE, pendiente, (0xA4, 0x78, 0x5E), (0x80, 0x5A, 0x4C), rng)
	lava = [volcan(img, *v, i) for i, v in enumerate(VOLCANES)]
	pc.espesura(img, HORIZONTE + 4, 14, rng)
	pc.prado(img, HORIZONTE + 2, rng)
	px = img.load()
	for x in range(ANCHO):
		y0 = orilla(x)
		for y in range(y0, ALTO):
			p = y - y0
			if p < 5:
				color = [(0x5C, 0x46, 0x32), (0x8A, 0x5E, 0x3C), (0x6E, 0x48, 0x30), TINTA, ESPUMA][p]
			else:
				color = AGUA[min(4, int((p - 5 + (x * 7 + y * 3) % 5 * 0.4) / 8))]
			px[x, y] = (*color, 255)
	for cx in (22, 452):
		pc.helecho(img, cx, 152, 34, 16, rng)
	for nombre, cx, base in [("rocas", 60, 152), ("mata", 160, 151), ("roca_grande", 318, 153), ("mata", 406, 151)]:
		sombra(img, cx, base, 10, 2)
		poner(img, objeto(nombre), cx, base)
	return img, lava


def cuadro(base: Image.Image, lava: list, f: int) -> Image.Image:
	img = base.copy()
	px = img.load()
	rng = random.Random(4)
	for puntos in lava:
		for x, y, lejos, borde in puntos:
			brillo = 2.9 - borde * 2.2 - lejos * 0.02 + 0.7 * math.sin((lejos / 14 - f / CUADROS) * math.tau)
			px[x, y] = (*LAVA[max(0, min(3, round(brillo)))], 255)
	for (cx, cima, *_), alto in zip(VOLCANES, (76, 92)):
		humo(img, cx, cima + 1, alto, 34, f)
	# Corriente: rayas que avanzan, más largas cuanto más cerca.
	for y in range(ORILLA + 10, ALTO, 4):
		cerca = (y - ORILLA) / (ALTO - ORILLA)
		for _ in range(2):
			x0, largo = rng.randrange(PERIODO), round(4 + cerca * 12 * rng.random())
			color = ESPUMA if rng.random() < 0.45 else (0x3E, 0xB8, 0xB4)
			fila = y + rng.randrange(3)
			for k in range(-1, ANCHO // PERIODO + 1):
				for i in range(largo):
					x = x0 + k * PERIODO + f * PASO + i
					if 0 <= x < ANCHO and fila < ALTO and fila > orilla(x) + 5:
						px[x, fila] = (*color, 255)
	# Reflejo de la lava.
	for cx, *_ in VOLCANES:
		for i in range(13):
			y = ORILLA + 9 + i * 2
			ancho = 7 - abs(i - 5) * 0.6 + 1.6 * math.sin((i / 4 + f / CUADROS) * math.tau)
			for x in range(round(cx - ancho), round(cx + ancho)):
				px[x, y] = (*(LAVA[2] if i % 3 else LAVA[3]), 255)
	return img.convert("RGB")


def letrero() -> Image.Image:
	"""El marco de madera de los menús, el texto como el logo y el hueco de la barra."""
	texto = logo("CARGANDO")
	w, h = texto.width + 30, texto.height + 45
	m, e = marco(), 12   # las esquinas no se estiran
	img = Image.new("RGBA", (w, h))
	xs, ys = [(0, e, 0, e), (e, 32 - e, e, w - e), (32 - e, 32, w - e, w)], [(0, e, 0, e), (e, 32 - e, e, h - e), (32 - e, 32, h - e, h)]
	for a, b, x0, x1 in xs:
		for c, d, y0, y1 in ys:
			img.paste(m.crop((a, c, b, d)).resize((x1 - x0, y1 - y0), Image.NEAREST), (x0, y0))
	img.alpha_composite(texto, (15, 11))
	dibujo = ImageDraw.Draw(img)
	dibujo.rectangle([15, h - 20, w - 16, h - 13], fill=(0x4A, 0x38, 0x26), outline=TINTA)
	return img


def numeros() -> Image.Image:
	img = Image.new("RGBA", (66, 7))
	for i, c in enumerate("0123456789%"):
		letra = escrito(c)
		letra = letra.crop((0, 2, letra.width, 9))
		img.paste((*TINTA, 255), (i * 6 + (6 - letra.width) // 2, 0), letra)
	return img


if __name__ == "__main__":
	base, lava = fondo()
	cuadros = [cuadro(base, lava, f) for f in range(CUADROS)]
	# La misma paleta en todos: pesa menos y no parpadea.
	muestra = Image.new("RGB", (ANCHO, ALTO * 2))
	muestra.paste(cuadros[0], (0, 0))
	muestra.paste(cuadros[CUADROS // 2], (0, ALTO))
	paleta = muestra.quantize(255, dither=Image.Dither.NONE)
	cuadros = [c.quantize(palette=paleta, dither=Image.Dither.NONE) for c in cuadros]
	cuadros[0].save(SALIDA / "carga.png", save_all=True, append_images=cuadros[1:], duration=MILISEGUNDOS, loop=0, optimize=True)
	letrero().save(SALIDA / "letrero.png", optimize=True)
	numeros().save(SALIDA / "numeros.png", optimize=True)
	for nombre in ("carga.png", "letrero.png", "numeros.png"):
		print(nombre, Image.open(SALIDA / nombre).size, (SALIDA / nombre).stat().st_size // 1024, "KB")
