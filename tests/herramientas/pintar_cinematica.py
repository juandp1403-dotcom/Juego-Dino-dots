"""Pinta las imágenes de la cinemática inicial (GDD 2.1) con el estilo y los sprites del juego.

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_cinematica.py
Salida en assets/sprites/cinematica/:
  intro_<escena>_<capa>.png   el paisaje de cada escena, por capas (paralaje)
  intro_<nombre>.png          piezas sueltas: nube, reptil volador, hojas del frente y lo que se ve a lo lejos
"""
import math
import random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from importar_arte_mapas import pieza_principal
from referencias import a_la_mitad

RAIZ = Path(__file__).resolve().parents[2]
SPRITES = RAIZ / "assets/sprites"
SALIDA = SPRITES / "cinematica"
ANCHO, ALTO = 272, 112
CLARO = (0, 0, 0, 0)
CONTORNO = (0x22, 0x1C, 0x10)
# Césped por tono (claro, medio, sombra): base, mata oscura, mata clara.
TONOS = [
	((0x7C, 0xAC, 0x3F), (0x55, 0x86, 0x36), (0xA2, 0xC4, 0x50)),
	((0x56, 0x8D, 0x3E), (0x3C, 0x6E, 0x38), (0x79, 0xA9, 0x42)),
	((0x35, 0x66, 0x3A), (0x28, 0x50, 0x33), (0x4C, 0x80, 0x3E)),
]
SETO = [(0x40, 0x4F, 0x25), (0x5A, 0x6B, 0x2D), (0x7B, 0x8F, 0x38), (0x96, 0xA8, 0x45)]


def abrir(ruta: str) -> Image.Image:
	return Image.open(SPRITES / ruta).convert("RGBA")


def dino(nombre: str, derecha: bool = False, mitad: bool = False) -> Image.Image:
	img = abrir("dinos/%s.png" % nombre)
	img = img.crop(img.getbbox())
	if derecha:
		img = img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
	if mitad:   # a lo lejos: la mitad, sin medios tonos en el borde
		img = img.resize((img.width // 2, img.height // 2), Image.BOX)
		alfa = img.getchannel("A").point(lambda a: 255 if a > 110 else 0)
		img.putalpha(alfa)
	return img


def persona(nombre: str, direccion: int, paso: int = 0) -> Image.Image:
	"""direccion: 0 abajo, 1 arriba (de espaldas), 2 izquierda, 3 derecha."""
	hoja = abrir("personajes/%s.png" % nombre)
	w = hoja.width // 3
	return hoja.crop((paso * w, direccion * 32, (paso + 1) * w, direccion * 32 + 32))


def objeto(nombre: str) -> Image.Image:
	return abrir("mapas/objetos/%s.png" % nombre)


def poner(img: Image.Image, pieza: Image.Image, cx: float, base: int) -> None:
	capa = Image.new("RGBA", img.size, CLARO)
	capa.paste(pieza, (round(cx - pieza.width / 2), base - pieza.height))
	img.alpha_composite(capa)


def sombra(img: Image.Image, cx: float, base: int, medio: float, alto: float = 3) -> None:
	capa = Image.new("RGBA", img.size, CLARO)
	ImageDraw.Draw(capa).ellipse([cx - medio, base - alto - 1, cx + medio, base + alto - 1], fill=(0x18, 0x2C, 0x1A, 110))
	img.alpha_composite(capa)


def poner_dino(img: Image.Image, pieza: Image.Image, cx: float, base: int) -> None:
	sombra(img, cx, base, pieza.width * 0.45, max(2, pieza.height // 16))
	poner(img, pieza, cx, base)


def cielo(ancho: int, arriba: tuple, abajo: tuple, hasta: int, franjas: int = 8) -> Image.Image:
	img = Image.new("RGBA", (ancho, ALTO), (*abajo, 255))
	d = ImageDraw.Draw(img)
	paso = hasta / franjas
	for i in range(franjas):
		t = i / (franjas - 1)
		d.rectangle([0, round(i * paso), ancho, round((i + 1) * paso)], fill=tuple(round(a + (b - a) * t) for a, b in zip(arriba, abajo)))
	return img


def nube(img: Image.Image, cx: int, base: int, ancho: int, rng: random.Random, luz=(0xFB, 0xEC, 0xC8), media=(0xEC, 0xD2, 0xA4)) -> None:
	capa = Image.new("RGBA", img.size, CLARO)
	d = ImageDraw.Draw(capa)
	bolas = []
	for i in range(max(4, ancho // 6)):
		x = cx - ancho / 2 + (i + 0.5) * ancho / max(4, ancho // 6)
		r = (1 - abs(x - cx) / (ancho / 2) * 0.75) * ancho * 0.17 + rng.random() * 2
		bolas.append((x, r))
	for (x, r) in bolas:
		d.ellipse([x - r, base - r * 1.5, x + r, base + r * 0.5], fill=(*media, 255))
	for (x, r) in bolas:
		d.ellipse([x - r + 1, base - r * 1.5, x + r - 2, base - r * 0.3], fill=(*luz, 255))
	d.rectangle([0, base, img.width, img.height], fill=CLARO)
	img.alpha_composite(capa)


def pico(img: Image.Image, cx: int, cima: int, base: int, pendiente: float, luz: tuple, sombra_: tuple, rng: random.Random, nieve: int = 0) -> None:
	"""Montaña con la ladera izquierda iluminada, aristas y nieve opcional."""
	izq = der = 0.0
	arista = 0.0
	d = ImageDraw.Draw(img)
	for y in range(cima, base + 1):
		izq += pendiente * rng.choice([0.5, 1, 1.5])
		der += pendiente * rng.choice([0.5, 1, 1.5])
		arista += rng.choice([-1, 0, 0.6, 1])
		a, b, m = round(cx - izq), round(cx + der), round(cx + max(-izq * 0.4, min(der * 0.6, arista)))
		d.line([a, y, m, y], fill=(*luz, 255))
		d.line([m + 1, y, b, y], fill=(*sombra_, 255))
		for x in range(a, b + 1) if nieve else ():
			if y < cima + nieve + round(3 * math.sin(x * 1.1) + 2 * math.sin(x * 0.5)):   # borde de la nieve en picos
				d.point([x, y], fill=(0xFA, 0xF6, 0xEA, 255) if x <= m else (0xC6, 0xD2, 0xDA, 255))
	# Grietas en las laderas.
	for _ in range((base - cima) // 2):
		y = rng.randrange(cima + nieve + 3, base) if base > cima + nieve + 4 else base
		x = round(cx + (rng.random() * 2 - 1) * pendiente * (y - cima) * 0.8)
		tinta = tuple(int(v * 0.86) for v in (luz if x < cx else sombra_))
		d.line([x, y, x + (2 if x > cx else -2), min(base, y + 4)], fill=(*tinta, 255))


def volcan() -> Image.Image:
	"""El volcán del título, sin el cielo."""
	img = abrir("ui/titulo_fondo.png").crop((0, 50, 102, 90))
	pila = [(x, 0) for x in range(img.width)] + [(img.width - 1, y) for y in range(img.height)]
	vistos = set()
	while pila:
		x, y = pila.pop()
		if (x, y) in vistos or not (0 <= x < img.width and 0 <= y < img.height):
			continue
		r, g, b, _a = img.getpixel((x, y))
		monte = x > 70 and r > g > b and r - b > 30 and y < 34   # los montes pardos de detrás
		if (r + g + b) / 3 < 150 and not monte:
			continue
		vistos.add((x, y))
		img.putpixel((x, y), CLARO)
		pila += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
	return pieza_principal(img)


def humo(img: Image.Image, cx: int, base: int, alto: int, deriva: float, rng: random.Random, color=(0x9C, 0x8C, 0x7A)) -> None:
	capa = Image.new("RGBA", img.size, CLARO)
	d = ImageDraw.Draw(capa)
	bolas = []
	for i in range(alto // 3):
		t = i / (alto / 3)
		bolas.append((cx + deriva * t * t + math.sin(t * 9) * 3, base - t * alto, 2.5 + t * 8 + rng.random() * 2))
	for dx, dy, f in [(0, 0, 0.88), (-1, -1, 1.06), (-2, -2, 1.2)]:
		for (x, y, r) in bolas:
			r2 = r + dx
			if r2 > 1:
				d.ellipse([x - r2 + dx, y - r2 + dy, x + r2 + dx, y + r2 + dy], fill=tuple(min(255, int(v * f)) for v in color) + (255,))
	img.alpha_composite(capa)


def espesura(img: Image.Image, base: int, alto: int, rng: random.Random, colores=SETO, paso: int = 6) -> None:
	"""Línea de vegetación: matas redondas con luz arriba a la izquierda."""
	d = ImageDraw.Draw(img)
	d.rectangle([0, base - alto // 2, img.width, base], fill=(*colores[0], 255))
	for fila in range(2):
		for x in range(-4, img.width + 8, paso):
			r = rng.choice([4, 5, 6, 7])
			cx, cy = x + rng.randrange(-2, 3), base - alto + 6 + fila * 5 + rng.randrange(-2, 3)
			d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(*colores[0], 255))
			d.ellipse([cx - r + 1, cy - r + 1, cx + r - 2, cy + r - 2], fill=(*colores[1], 255))
			d.ellipse([cx - r + 1, cy - r + 1, cx + 1, cy], fill=(*colores[2], 255))
			d.point([cx - r // 2, cy - r // 2], fill=(*colores[3], 255))


def prado(img: Image.Image, arriba: int, rng: random.Random, tonos=TONOS) -> None:
	"""Suelo con zonas de luz y sombra y matas que crecen hacia el frente."""
	fases = [rng.random() * 6 for _ in range(4)]
	px = img.load()
	for x in range(img.width):
		borde = arriba + round(math.sin(x / 23 + fases[0]) * 1.6)
		for y in range(borde, img.height):
			v = math.sin(x / 31 + fases[1]) + math.sin(x / 13 + y / 9 + fases[2]) * 0.5 + math.sin(y / 8 + fases[3])
			t = 1 if v > 0.55 or y < borde + 5 else 0
			px[x, y] = (*tonos[t][0], 255)
	for _ in range((img.height - arriba) * img.width // 60):
		x, y = rng.randrange(1, img.width - 1), rng.randrange(arriba + 4, img.height - 3)
		t = next((t for t in tonos if (*t[0], 255) == px[x, y]), None)
		if t:
			for dx, dy, i in ((0, 0, 2), (-1, 1, 1), (1, 1, 1), (0, 2, 1)):
				px[x + dx, y + dy] = (*t[i], 255)


def helecho(img: Image.Image, cx: int, base: int, alto: int, largo: int, rng: random.Random) -> None:
	"""Helecho arbóreo prehistórico."""
	capa = Image.new("RGBA", img.size, CLARO)
	d = ImageDraw.Draw(capa)
	for y in range(base - alto, base):
		ancho = 1 + (y > base - 4)
		x = cx + round(math.sin((base - y) / alto * 2) * 2)
		d.line([x - ancho - 1, y, x + ancho + 1, y], fill=(*CONTORNO, 255))
		d.line([x - ancho, y, x + ancho, y], fill=(0x8A, 0x5A, 0x38, 255) if y % 3 else (0x64, 0x3C, 0x24, 255))
	x0, y0 = cx + round(math.sin(2) * 2), base - alto
	for paso in (0, 1):
		for k, (dx, sube) in enumerate([(-1.0, 2), (1.0, 2), (-0.85, 9), (0.85, 9), (-0.45, 13), (0.45, 13)]):
			for i in range(largo + 1):
				t = i / largo
				x = x0 + dx * largo * t
				y = y0 - sube * math.sin(t * 2.6) * 0.8 + 11 * t * t
				g = 3 if 0.15 < t < 0.75 else 2
				if paso == 0:
					d.rectangle([x - 1, y - 1, x + 1, y + g + 1], fill=(0x1E, 0x2E, 0x18, 255))
				else:
					d.line([x, y, x, y + g - 1 + i % 2], fill=((0x4C, 0x8A, 0x38, 255) if i % 2 else (0x35, 0x66, 0x30, 255)))
					d.point([x, y], fill=(0x8C, 0xBE, 0x48, 255))
	img.alpha_composite(capa)


def lago(img: Image.Image, cx: int, cy: int, rx: int, ry: int) -> None:
	d = ImageDraw.Draw(img)
	for extra, color in [(3, (0x9C, 0x9A, 0x47)), (1, (0x5C, 0x46, 0x32)), (0, (0x86, 0xE0, 0xCC)), (-1, (0x16, 0x6A, 0x92)), (-5, (0x1F, 0x8F, 0x91))]:
		d.ellipse([cx - rx - extra, cy - ry - extra * 0.6, cx + rx + extra, cy + ry + extra * 0.6], fill=(*color, 255))
	for dx, dy, l in [(-0.4, -0.2, 12), (0.15, 0.25, 16), (0.4, -0.35, 9), (-0.2, 0.5, 10)]:
		x, y = cx + dx * rx, cy + dy * ry
		d.line([x, y, x + l, y], fill=(0x86, 0xE0, 0xCC, 255))


def alado(img: Image.Image, x: int, y: int, e: int = 1) -> None:
	d = ImageDraw.Draw(img)
	tinta = (0x5A, 0x3E, 0x30, 255)
	d.line([x - 7 * e, y - 2 * e, x - 3 * e, y - 3 * e, x, y, x + 3 * e, y - 3 * e, x + 7 * e, y - 2 * e], fill=tinta, width=e)
	d.line([x, y, x + 2 * e, y + 2 * e], fill=tinta)


# ------------------------------------------------------------------ escenas
# Solo el paisaje: los dinos, la gente y el fuego los pone y los mueve `escenas_intro.gd`.
# Cada escena es {capa: imagen}; las capas más anchas se mueven más (paralaje).

def capa(ancho: int) -> Image.Image:
	return Image.new("RGBA", (ancho, ALTO), CLARO)


def tenida(img: Image.Image, color: tuple) -> Image.Image:
	r, g, b, a = img.split()
	return Image.merge("RGBA", [c.point(lambda v, k=k: min(255, int(v * k))) for c, k in zip((r, g, b), color)] + [a])


def escena_1() -> dict:
	"""Mundo de dinosaurios, al amanecer."""
	rng = random.Random(11)
	lejos = cielo(256, (0xE8, 0x9A, 0x6A), (0xFC, 0xEC, 0xB4), 56)
	pico(lejos, 130, 30, 62, 1.2, (0xC2, 0x9C, 0x74), (0xA4, 0x80, 0x62), rng)
	pico(lejos, 188, 22, 62, 1.1, (0xC8, 0xA2, 0x78), (0xAA, 0x86, 0x66), rng)
	pico(lejos, 240, 34, 62, 1.3, (0xC2, 0x9C, 0x74), (0xA4, 0x80, 0x62), rng)
	poner(lejos, volcan(), 51, 62)
	ImageDraw.Draw(lejos).rectangle([0, 62, 256, ALTO], fill=(*SETO[0], 255))
	cerca = capa(288)
	espesura(cerca, 66, 16, rng)
	prado(cerca, 64, rng)
	lago(cerca, 176, 76, 44, 8)
	helecho(cerca, 12, 92, 38, 18, rng)
	helecho(cerca, 276, 96, 44, 20, rng)
	poner(cerca, objeto("mata"), 112, 108)
	poner(cerca, objeto("rocas"), 146, 106)
	return {"lejos": lejos, "cerca": cerca}


def escena_2() -> dict:
	"""Campamento neandertal en un paisaje cenozoico, de noche. La fogata (136, 100) ilumina el suelo."""
	rng = random.Random(5)
	lejos = cielo(256, (0x12, 0x18, 0x3E), (0x6A, 0x5C, 0x96), 58)
	d = ImageDraw.Draw(lejos)
	for _ in range(70):
		d.point([rng.randrange(256), rng.randrange(46)], fill=rng.choice([(0xFF, 0xF8, 0xDC, 255), (0x9A, 0x9C, 0xD0, 255)]))
	d.ellipse([196, 6, 214, 24], fill=(0xF6, 0xF0, 0xD0, 255))
	d.ellipse([200, 9, 204, 13], fill=(0xDC, 0xD2, 0xB0, 255))
	d.ellipse([206, 15, 209, 18], fill=(0xDC, 0xD2, 0xB0, 255))
	for (x, cima, p) in [(24, 26, 1.1), (96, 14, 1.05), (160, 28, 1.2), (226, 20, 1.0)]:
		pico(lejos, x, cima, 64, p, (0x62, 0x6C, 0x9C), (0x40, 0x48, 0x78), rng, nieve=13)
	dia = capa(288)
	espesura(dia, 66, 12, rng, [(0x2C, 0x4A, 0x34), (0x3C, 0x60, 0x3C), (0x54, 0x7C, 0x44), (0x76, 0x9A, 0x50)])
	estepa = [((0xB4, 0xB0, 0x4C), (0x8A, 0x8C, 0x3A), (0xD6, 0xCE, 0x6A)), ((0x94, 0x9E, 0x44), (0x6E, 0x7C, 0x36), (0xB6, 0xBC, 0x58)), TONOS[2]]
	prado(dia, 64, rng, estepa)
	for (x, base) in [(38, 92), (236, 96)]:
		sombra(dia, x, base, 19, 3)
		poner(dia, objeto("tienda"), x, base)
	poner(dia, objeto("roca_grande"), 12, 110)
	poner(dia, objeto("roca_grande"), 276, 110)
	cerca = tenida(dia, (0.36, 0.44, 0.78))
	for r, luz in [(92, (0.42, 0.46, 0.74)), (76, (0.5, 0.49, 0.68)), (60, (0.6, 0.54, 0.62)), (44, (0.72, 0.61, 0.57)), (28, (0.86, 0.7, 0.55))]:
		mascara = Image.new("L", cerca.size, 0)
		ImageDraw.Draw(mascara).ellipse([136 - r, 100 - r * 0.42, 136 + r, 100 + r * 0.42], fill=255)
		mascara.paste(0, (0, 0, 288, 64))
		cerca.paste(tenida(dia, luz), (0, 0), mascara)
	return {"lejos": lejos, "cerca": cerca}


def escena_3() -> dict:
	"""Un claro al atardecer, donde pelean dos dinosaurios."""
	rng = random.Random(8)
	lejos = cielo(256, (0x9A, 0x3E, 0x44), (0xFA, 0xBE, 0x6C), 60)
	for (x, cima) in [(30, 36), (120, 28), (190, 38), (246, 30)]:
		pico(lejos, x, cima, 66, 1.3, (0x9A, 0x66, 0x54), (0x78, 0x4C, 0x48), rng)
	ImageDraw.Draw(lejos).rectangle([0, 66, 256, ALTO], fill=(*SETO[0], 255))
	cerca = capa(272)
	espesura(cerca, 70, 14, rng)
	prado(cerca, 68, rng)
	poner(cerca, objeto("arbusto"), 14, 112)
	poner(cerca, objeto("roca_grande"), 258, 112)
	return {"lejos": lejos, "cerca": cerca}


def escena_4() -> dict:
	"""Un claro a pleno día, donde los neandertales capturan dinosaurios."""
	rng = random.Random(21)
	lejos = cielo(256, (0x58, 0xA8, 0xDC), (0xE2, 0xF4, 0xEA), 56)
	for (x, cima) in [(60, 34), (150, 26), (220, 36)]:
		pico(lejos, x, cima, 62, 1.2, (0x8E, 0xB0, 0xA8), (0x6C, 0x90, 0x92), rng)
	ImageDraw.Draw(lejos).rectangle([0, 62, 256, ALTO], fill=(*SETO[0], 255))
	cerca = capa(272)
	espesura(cerca, 62, 16, rng)
	prado(cerca, 60, rng)
	poner(cerca, objeto("roble"), 16, 80)
	poner(cerca, objeto("roble"), 258, 82)
	return {"lejos": lejos, "cerca": cerca}


def escena_5() -> dict:
	"""Mundo de volcanes."""
	rng = random.Random(33)
	fondo = cielo(240, (0x3C, 0x74, 0x94), (0xFC, 0xD6, 0x92), 72, 9)
	lejos = capa(288)
	for (x, cima) in [(6, 40), (124, 32), (190, 42), (284, 34)]:
		pico(lejos, x, cima, 72, 1.2, (0x9A, 0x5E, 0x50), (0x74, 0x46, 0x46), rng)
	v = volcan()
	chico = v.resize((v.width // 2, v.height // 2), Image.BOX)
	chico.putalpha(chico.getchannel("A").point(lambda a: 255 if a > 120 else 0))
	poner(lejos, chico, 152, 66)
	poner(lejos, v, 66, 68)
	poner(lejos, v.transpose(Image.Transpose.FLIP_LEFT_RIGHT), 236, 68)
	ImageDraw.Draw(lejos).rectangle([0, 67, 288, ALTO], fill=(*SETO[0], 255))
	medio = capa(336)
	espesura(medio, 84, 16, rng, [(0x2E, 0x3C, 0x24), (0x46, 0x56, 0x2A), (0x62, 0x76, 0x32), (0x80, 0x94, 0x40)])
	for x in (10, 150, 178, 326):
		helecho(medio, x, 84, 26 + x % 9, 14, rng)
	frente = capa(400)
	prado(frente, 82, rng)
	poner(frente, objeto("roca_grande"), 112, 106)
	poner(frente, objeto("mata"), 262, 108)
	poner(frente, objeto("rocas"), 286, 104)
	return {"cielo": fondo, "lejos": lejos, "medio": medio, "frente": frente}


def escena_6() -> dict:
	"""La boca del volcán, de noche: dos peñascos para las dos bestias legendarias."""
	rng = random.Random(66)
	lejos = cielo(256, (0x12, 0x0C, 0x24), (0x7A, 0x2A, 0x38), 92, 9)
	for (x, base, ancho) in [(30, 16, 70), (120, 11, 90), (214, 18, 80), (70, 30, 50), (180, 33, 56)]:
		nube(lejos, x, base, ancho, rng, (0x3E, 0x2A, 0x4A), (0x2A, 0x1C, 0x38))
	for (x, cima, p) in [(0, 56, 1.0), (128, 70, 2.4), (256, 54, 1.0)]:
		pico(lejos, x, cima, 100, p, (0x3A, 0x20, 0x34), (0x28, 0x16, 0x2A), rng)
	d = ImageDraw.Draw(lejos)
	for e, color in [(9, (0x8A, 0x24, 0x20)), (5, (0xD8, 0x48, 0x1C)), (1, (0xF8, 0x9A, 0x2C)), (-4, (0xFE, 0xE0, 0x7A))]:   # la lava
		d.ellipse([128 - 34 - e, 104 - 6 - e, 128 + 34 + e, 130], fill=(*color, 255))
	cerca = capa(272)
	roca = objeto("roca_grande")
	for cx, lado in ((62, 1), (210, -1)):
		for fila in range(5):   # de atrás hacia delante: la cima va plana para que apoyen las patas
			for i in range(-4, 5):
				x = cx + i * 14 + (fila % 2) * 7 + rng.randrange(-2, 3)
				dx = abs(x - cx)
				luz = 0.62 - fila * 0.07
				lava = dx > 34 and (x - cx) * lado > 0   # el lado que mira a la lava
				pieza = tenida(roca if rng.random() < 0.5 else roca.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (luz * 1.7, luz * 0.8, luz * 0.62) if lava else (luz * 0.78, luz * 0.64, luz * 0.95))
				poner(cerca, pieza, x, 101 + fila * 6 + max(0, dx - 40) // 2 + rng.randrange(2))
	return {"lejos": lejos, "cerca": cerca}


def primer_plano() -> Image.Image:
	"""Hojas oscuras muy cerca de la cámara, en las esquinas."""
	img = capa(352)
	rng = random.Random(3)
	d = ImageDraw.Draw(img)
	for cx in (-4, 22, 168, 190, 330, 356):
		for k in range(7):
			giro, largo = -math.pi / 2 + (k - 3) * 0.36 + rng.uniform(-0.1, 0.1), rng.randrange(22, 36)
			for i in range(largo):
				x, y = cx + math.cos(giro) * i, ALTO + 3 + math.sin(giro) * i + (i / largo) ** 2 * 7
				r = 2.4 * math.sin(math.pi * min(1, i / largo + 0.12))
				d.ellipse([x - r, y - r, x + r, y + r], fill=(0x14, 0x2A, 0x1E, 255))
				if i % 3:
					d.point([round(x), round(y - r)], fill=(0x2C, 0x52, 0x2E, 255))
	return img


def sueltos() -> dict:
	"""Nube (se tiñe en el juego), reptil volador (2 cuadros) y lo que se ve a lo lejos, a la mitad."""
	una = Image.new("RGBA", (54, 20), CLARO)
	nube(una, 27, 17, 48, random.Random(2), (0xFF, 0xFF, 0xFF), (0xDC, 0xDC, 0xE4))
	vuelo = Image.new("RGBA", (34, 12), CLARO)
	d = ImageDraw.Draw(vuelo)
	for x, punta in ((8, 1), (25, 9)):
		for alto in (0, 1):
			d.line([x - 7, punta + alto, x - 3, 4 + alto, x, 5 + alto, x + 3, 4 + alto, x + 7, punta + alto], fill=(0x4A, 0x32, 0x2E, 255))
		d.line([x - 1, 6, x + 3, 7], fill=(0x4A, 0x32, 0x2E, 255))
	piezas = {"nube": una, "volador": vuelo}
	for nombre in ("brontopress", "estegostrius", "mozza"):
		piezas["lejos_" + nombre] = Image.fromarray(a_la_mitad(np.array(dino(nombre))))
	piezas["lejos_persona"] = Image.fromarray(a_la_mitad(np.array(persona("rosendo", 3, 1))))
	return {nombre: img.crop(img.getbbox()) if nombre.startswith("lejos") else img for nombre, img in piezas.items()}


def fondo_personaje() -> Image.Image:
	"""Prado de la pantalla Hombre/Mujer, con un claro de tierra para cada uno."""
	rng = random.Random(17)
	img = cielo(240, (0xD6, 0x9E, 0x5C), (0xF6, 0xE2, 0xA8), 56)
	nube(img, 120, 22, 50, rng)
	for (x, cima) in [(24, 34), (120, 30), (206, 36)]:
		pico(img, x, cima, 62, 1.2, (0xC2, 0x9C, 0x74), (0xA4, 0x80, 0x62), rng)
	espesura(img, 70, 18, rng)
	prado(img, 68, rng)
	poner(img, objeto("arbol"), 12, 84)
	poner(img, objeto("arbol"), 228, 84)
	d = ImageDraw.Draw(img)
	for cx in (72, 168):
		for e, color in [(2, (0x3C, 0x6E, 0x38)), (0, (0x93, 0x70, 0x3E)), (-2, (0xD3, 0xA5, 0x62)), (-8, (0xDF, 0xB6, 0x74))]:
			d.ellipse([cx - 34 - e, 96 - 6 - e / 2, cx + 34 + e, 96 + 6 + e / 2], fill=(*color, 255))
		sombra(img, cx, 98, 18, 3)
	return img


if __name__ == "__main__":
	SALIDA.mkdir(parents=True, exist_ok=True)
	for i, escena in enumerate([escena_1, escena_2, escena_3, escena_4, escena_5, escena_6], 1):
		for nombre, img in escena().items():
			img.save(SALIDA / ("intro_%d_%s.png" % (i, nombre)))
	for nombre, img in {"primer_plano": primer_plano(), **sueltos()}.items():
		img.save(SALIDA / ("intro_%s.png" % nombre))
	fondo_personaje().convert("RGB").save(SPRITES / "ui/personaje_fondo.png")
	print("Cinemática pintada en", SALIDA)
