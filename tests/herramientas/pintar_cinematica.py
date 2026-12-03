"""Pinta las imágenes de la cinemática inicial (GDD 2.1) con el estilo y los sprites del juego.

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_cinematica.py
Salida en assets/sprites/cinematica/:
  intro_1.png … intro_4.png     imágenes de 272x112 (la cámara se desliza 32 px)
  intro_5_{cielo,lejos,medio,frente}.png   capas en paralaje de la escena 5
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw
from importar_arte_mapas import pieza_principal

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


def cuerda(img: Image.Image, a: tuple, b: tuple, caida: float = 5) -> None:
	puntos = []
	for i in range(25):
		t = i / 24
		puntos.append((round(a[0] + (b[0] - a[0]) * t), round(a[1] + (b[1] - a[1]) * t + caida * math.sin(math.pi * t))))
	d = ImageDraw.Draw(img)
	d.line([(x, y + 1) for x, y in puntos], fill=(*CONTORNO, 255))
	d.line(puntos, fill=(0xE4, 0xC4, 0x84, 255))


# ------------------------------------------------------------------ escenas

def escena_1() -> Image.Image:
	"""Mundo de dinosaurios."""
	rng = random.Random(11)
	img = cielo(ANCHO, (0xD6, 0x9E, 0x5C), (0xF6, 0xE2, 0xA8), 56)
	nube(img, 150, 18, 44, rng)
	nube(img, 244, 28, 36, rng)
	pico(img, 130, 30, 62, 1.2, (0xC2, 0x9C, 0x74), (0xA4, 0x80, 0x62), rng)
	pico(img, 188, 22, 62, 1.1, (0xC8, 0xA2, 0x78), (0xAA, 0x86, 0x66), rng)
	pico(img, 246, 34, 62, 1.3, (0xC2, 0x9C, 0x74), (0xA4, 0x80, 0x62), rng)
	humo(img, 54, 24, 40, 26, rng)
	poner(img, volcan(), 51, 62)
	for (x, y, e) in [(112, 14, 1), (126, 20, 1), (208, 12, 1)]:
		alado(img, x, y, e)
	espesura(img, 66, 16, rng)
	prado(img, 64, rng)
	lago(img, 176, 75, 40, 7)
	poner_dino(img, dino("brontopress", mitad=True), 128, 74)
	poner_dino(img, dino("brontopress", derecha=True, mitad=True), 232, 72)
	poner_dino(img, dino("estegostrius", mitad=True), 92, 78)
	helecho(img, 12, 92, 38, 18, rng)
	helecho(img, 262, 96, 44, 20, rng)
	poner_dino(img, dino("parasiphon", derecha=True), 60, 106)
	poner_dino(img, dino("trice"), 206, 108)
	poner(img, objeto("mata"), 112, 108)
	poner(img, objeto("rocas"), 146, 106)
	return img


def escena_2() -> Image.Image:
	"""Neandertales en un paisaje cenozoico."""
	rng = random.Random(5)
	img = cielo(ANCHO, (0x7C, 0xB0, 0xC4), (0xF4, 0xE6, 0xBE), 56)
	nube(img, 60, 16, 46, rng, (0xFF, 0xFA, 0xEC), (0xD8, 0xE2, 0xDE))
	nube(img, 214, 22, 40, rng, (0xFF, 0xFA, 0xEC), (0xD8, 0xE2, 0xDE))
	for (x, cima, p) in [(24, 26, 1.1), (96, 14, 1.05), (160, 28, 1.2), (226, 16, 1.0)]:
		pico(img, x, cima, 64, p, (0x8E, 0x98, 0xA0), (0x66, 0x72, 0x82), rng, nieve=13)
	espesura(img, 66, 12, rng, [(0x2C, 0x4A, 0x34), (0x3C, 0x60, 0x3C), (0x54, 0x7C, 0x44), (0x76, 0x9A, 0x50)])
	estepa = [((0xB4, 0xB0, 0x4C), (0x8A, 0x8C, 0x3A), (0xD6, 0xCE, 0x6A)), ((0x94, 0x9E, 0x44), (0x6E, 0x7C, 0x36), (0xB6, 0xBC, 0x58)), TONOS[2]]
	prado(img, 64, rng, estepa)
	poner_dino(img, dino("mamuthus", mitad=True), 148, 76)
	poner_dino(img, dino("mamuthus", mitad=True), 184, 73)
	poner_dino(img, dino("saberbeast", derecha=True, mitad=True), 256, 80)
	for (x, base) in [(34, 92), (234, 98)]:
		sombra(img, x, base, 19, 3)
		poner(img, objeto("tienda"), x, base)
	brillo = Image.new("RGBA", img.size, CLARO)
	for r, a in [(34, 26), (26, 30), (18, 40)]:
		capa = Image.new("RGBA", img.size, CLARO)
		ImageDraw.Draw(capa).ellipse([130 - r, 99 - r * 0.4, 130 + r, 99 + r * 0.4], fill=(0xF0, 0x90, 0x28, a))
		brillo.alpha_composite(capa)
	img.alpha_composite(brillo)
	poner(img, objeto("fogata"), 130, 104)
	poner(img, persona("hombre", 3), 104, 104)
	poner(img, persona("mujer", 2), 156, 104)
	poner(img, persona("josefina", 0), 78, 97)
	poner(img, persona("arthur", 2), 188, 100)
	poner(img, persona("steller", 1), 128, 91)
	poner(img, objeto("roca_grande"), 12, 110)
	return img


def escena_3() -> Image.Image:
	"""Un neandertal observa a dos dinosaurios pelear (con los elementos)."""
	rng = random.Random(8)
	img = cielo(ANCHO, (0xB0, 0x5C, 0x44), (0xF6, 0xC8, 0x78), 60)
	nube(img, 46, 20, 50, rng, (0xF8, 0xC6, 0x8C), (0xD6, 0x8E, 0x66))
	nube(img, 226, 14, 42, rng, (0xF8, 0xC6, 0x8C), (0xD6, 0x8E, 0x66))
	for (x, cima) in [(30, 36), (120, 28), (190, 38), (256, 30)]:
		pico(img, x, cima, 66, 1.3, (0x9A, 0x66, 0x54), (0x78, 0x4C, 0x48), rng)
	espesura(img, 70, 14, rng)
	prado(img, 68, rng)
	poner_dino(img, dino("trice", derecha=True), 62, 98)
	poner_dino(img, dino("t_rey"), 212, 98)
	d = ImageDraw.Draw(img)
	# Llamarada desde la derecha y hojas cortantes desde la izquierda: chocan en el centro.
	for capa, (color, f) in enumerate([((0xA8, 0x2A, 0x1C), 1.25), ((0xE8, 0x5A, 0x24), 1.0), ((0xF8, 0xA8, 0x30), 0.65), ((0xFE, 0xEC, 0x8C), 0.32)]):
		forma = random.Random(4)
		for i in range(40):
			t = i / 39
			x, r = 178 - t * 38, (1.5 + t * 6 + forma.random() * 2) * f
			y = 54 + t * 6 + forma.randrange(-2, 3)
			d.ellipse([x - r, y - r, x + r, y + r], fill=(*color, 255))
	for i in range(26):
		t = rng.random()
		x, y = round(96 + t * 42), round(60 + (rng.random() * 2 - 1) * (4 + t * 13))
		d.line([x - 2, y + 1, x + 3, y - 1], fill=(0x1E, 0x3A, 0x1C, 255), width=3)
		d.line([x - 1, y, x + 2, y - 1], fill=rng.choice([(0x7C, 0xC0, 0x3C, 255), (0xB4, 0xDC, 0x58, 255)]))
	for i in range(14):   # chispas del choque
		a, r = i * math.tau / 14, 12 + (i % 3) * 4
		x, y = 138 + math.cos(a) * r, 60 + math.sin(a) * r
		d.line([138 + math.cos(a) * (r - 3), 60 + math.sin(a) * (r - 3), x, y], fill=(0xFE, 0xF2, 0xB4, 255))
	# El neandertal mira desde las matas del frente.
	poner(img, persona("hombre", 1), 136, 108)
	for x in (112, 160):
		poner(img, objeto("mata"), x, 113)
	poner(img, objeto("arbusto"), 14, 112)
	poner(img, objeto("roca_grande"), 258, 112)
	return img


def escena_4() -> Image.Image:
	"""Neandertales capturando dinosaurios."""
	rng = random.Random(21)
	img = cielo(ANCHO, (0xD8, 0xA2, 0x60), (0xF6, 0xE0, 0xA6), 56)
	nube(img, 86, 18, 44, rng)
	nube(img, 200, 26, 34, rng)
	for (x, cima) in [(60, 34), (150, 26), (220, 36)]:
		pico(img, x, cima, 62, 1.2, (0xC2, 0x9C, 0x74), (0xA4, 0x80, 0x62), rng)
	espesura(img, 66, 18, rng)
	prado(img, 64, rng)
	poner(img, objeto("roble"), 20, 78)
	poner(img, objeto("roble"), 254, 80)
	cuerda(img, (62, 78), (116, 56), 3)
	poner_dino(img, dino("carnivex"), 138, 102)
	cuerda(img, (84, 95), (112, 62), 4)
	cuerda(img, (192, 96), (124, 60), 6)
	cuerda(img, (214, 80), (150, 64), 4)
	d = ImageDraw.Draw(img)
	for y in (58, 61):   # lazo en el cuello
		d.arc([112, y - 3, 134, y + 4], 0, 180, fill=(*CONTORNO, 255), width=2)
		d.arc([112, y - 4, 134, y + 3], 0, 180, fill=(0xE4, 0xC4, 0x84, 255))
	poner(img, persona("mujer", 3, 1), 56, 90)
	poner(img, persona("hombre", 3, 1), 78, 107)
	poner(img, persona("steller", 2, 1), 198, 108)
	poner(img, persona("josefina", 2, 1), 220, 92)
	for x, base in [(110, 111), (162, 112), (24, 108)]:
		poner(img, objeto("mata" if x != 24 else "rocas"), x, base)
	return img


def escena_5() -> dict:
	"""Mundo de volcanes: capas para el paralaje (lo lejano se mueve menos)."""
	rng = random.Random(33)
	fondo = cielo(240, (0x8A, 0x3A, 0x38), (0xF8, 0xC0, 0x6C), 72, 9)
	lejos = Image.new("RGBA", (288, ALTO), CLARO)
	for (x, cima) in [(6, 40), (124, 32), (190, 42), (284, 34)]:
		pico(lejos, x, cima, 72, 1.2, (0x9A, 0x5E, 0x50), (0x74, 0x46, 0x46), rng)
	v = volcan()
	chico = v.resize((v.width // 2, v.height // 2), Image.BOX)
	chico.putalpha(chico.getchannel("A").point(lambda a: 255 if a > 120 else 0))
	poner(lejos, chico, 152, 66)
	poner(lejos, v, 66, 68)
	poner(lejos, v.transpose(Image.Transpose.FLIP_LEFT_RIGHT), 236, 68)
	ImageDraw.Draw(lejos).rectangle([0, 67, 288, ALTO], fill=(*SETO[0], 255))
	medio = Image.new("RGBA", (336, ALTO), CLARO)
	espesura(medio, 84, 16, rng, [(0x2E, 0x3C, 0x24), (0x46, 0x56, 0x2A), (0x62, 0x76, 0x32), (0x80, 0x94, 0x40)])
	for x in (10, 150, 178, 326):
		helecho(medio, x, 84, 26 + x % 9, 14, rng)
	frente = Image.new("RGBA", (400, ALTO), CLARO)
	prado(frente, 82, rng)
	parejas = [("hombre", "t_rey", 14, 106), ("mujer", "trice", 170, 108), ("steller", "carnivex", 322, 106)]
	for (quien, bicho, x, base) in parejas:
		poner_dino(frente, dino(bicho, derecha=True), x + 34, base)
		poner(frente, persona(quien, 3), x - 4, base + 1)
	poner(frente, objeto("roca_grande"), 112, 106)
	poner(frente, objeto("mata"), 262, 108)
	poner(frente, objeto("rocas"), 286, 104)
	return {"cielo": fondo, "lejos": lejos, "medio": medio, "frente": frente}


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
	for i, escena in enumerate([escena_1, escena_2, escena_3, escena_4], 1):
		escena().convert("RGB").save(SALIDA / ("intro_%d.png" % i))
	for nombre, capa in escena_5().items():
		capa.save(SALIDA / ("intro_5_%s.png" % nombre))
	fondo_personaje().convert("RGB").save(SPRITES / "ui/personaje_fondo.png")
	print("Cinemática pintada en", SALIDA)
