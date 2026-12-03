"""Pinta el fondo de cada nivel (240x160) a partir de su mapa en texto.

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_mapas.py
Lee los mapas de generar_niveles.gd (constante NIVELES) y los objetos de
assets/sprites/mapas/objetos/ (los crea importar_arte_mapas.py).
Salida: assets/sprites/mapas/<escena>.png, una por cada nivel sin imagen de referencia. Las casillas de Godot solo ponen
las colisiones. Después de cambiar un mapa: este script, `godot --headless --import` y generar_niveles.gd.
La paleta sale de las imágenes de referencia del autor.
"""
import math
import random
import re
from pathlib import Path
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
CARPETA = RAIZ / "assets/sprites/mapas"
T, ANCHO, ALTO = 16, 240, 160

CONTORNO = (0x22, 0x1C, 0x10)
# Césped por tono (claro, medio, sombra): base, mata oscura, mata clara.
TONOS = [
	((0x7C, 0xAC, 0x3F), (0x55, 0x86, 0x36), (0xA2, 0xC4, 0x50)),
	((0x56, 0x8D, 0x3E), (0x3C, 0x6E, 0x38), (0x79, 0xA9, 0x42)),
	((0x35, 0x66, 0x3A), (0x28, 0x50, 0x33), (0x4C, 0x80, 0x3E)),
]
MATAS = [(9, 0), (3, 2), (13, 6), (5, 8), (14, 11), (1, 12), (9, 12)]
CAMINO, CAMINO_OSCURO, CAMINO_CLARO, CAMINO_BORDE = (0xD3, 0xA5, 0x62), (0xB4, 0x84, 0x4A), (0xE9, 0xC4, 0x80), (0x93, 0x70, 0x3E)
AGUA, AGUA_HONDA, AGUA_BRILLO, AGUA_ESPUMA = (0x1F, 0x8F, 0x91), (0x16, 0x6A, 0x92), (0x3B, 0xAC, 0x93), (0x86, 0xE0, 0xCC)
ORILLA, BARRO = (0x9C, 0x9A, 0x47), (0x5C, 0x46, 0x32)
SETO = [(0x40, 0x4F, 0x25), (0x5A, 0x6B, 0x2D), (0x7B, 0x8F, 0x38), (0x96, 0xA8, 0x45)]
FLOR, FLOR_CENTRO = (0xF2, 0xE6, 0xD0), (0xE0, 0x6A, 0x3A)

# Letra del mapa -> objeto. Se apoya en la base de su casilla, centrado.
OBJETOS = {"o": "roca", "O": "rocas", "b": "arbusto", "r": "costillas", "c": "craneo", "f": "fogata", "R": "roble"}
# Estos fondos salen directamente de las imágenes del autor (importar_arte_mapas.py).
CON_REFERENCIA = ["Nivel0Prado", "Nivel1Guanaco"]
VEGETACION = "TA|RGgb"
# Robles que asoman del bosque del borde (solo adorno): centro x, base y.
ROBLES_BORDE = {
	"Nivel1Guanaco": [(4, 90), (236, 92), (3, 136), (237, 140), (70, 188), (166, 187)],
}
HUEVO = [
	"....K.K.K.....",
	"...KHKHKHKK...",
	"..KHHHHHHHHK..",
	"..KHHHHHhHHK..",
	"..KHhHHHHHhK..",
	"K..KhhhhhhK.K.",
	"HK..KKKKKK.KHK",
]
JUNCOS = [
	"....N....",
	".G..N..N.",
	".G..g..N.",
	"..G.g.Gg.",
	"g.G.gGG.g",
	".gGgGgGg.",
	"..GgGGg..",
]


def leer_niveles() -> list:
	texto = (RAIZ / "tests/herramientas/generar_niveles.gd").read_text(encoding="utf-8")
	niveles = []
	for bloque in re.finditer(r'"nombre": "(\w+)",\s*"escena": (\w+),.*?"mapa": \[(.*?)\]', texto, re.S):
		ruta = re.search(r'const %s: String = "(.*?)"' % bloque[2], texto)[1]
		niveles.append((bloque[1], Path(ruta).stem, re.findall(r'"(.*?)"', bloque[3])))
	return niveles


def ruido(rng: random.Random, paso: int) -> np.ndarray:
	"""Ruido suave entre -1 y 1 del tamaño de la pantalla."""
	w, h = ANCHO // paso + 2, ALTO // paso + 2
	base = Image.fromarray(np.array([[rng.random() for _ in range(w)] for _ in range(h)], dtype=np.float32))
	return np.array(base.resize((ANCHO, ALTO), Image.BICUBIC)) * 2 - 1


def mascara(mapa: list, letras: str, fuera: bool) -> np.ndarray:
	"""True en los píxeles de esas letras, con un margen de una casilla (valor `fuera`: continúa el borde)."""
	m = np.zeros((ALTO + 2 * T, ANCHO + 2 * T), dtype=bool)
	for y in range(-1, 11):
		for x in range(-1, 16):
			cx, cy = min(14, max(0, x)), min(9, max(0, y))
			dentro = (cx, cy) == (x, y)
			if mapa[cy][cx] in letras and (dentro or fuera):
				m[(y + 1) * T:(y + 2) * T, (x + 1) * T:(x + 2) * T] = True
	return m


def distancia(m: np.ndarray, tope: int = 48) -> np.ndarray:
	"""Distancia (en píxeles) de cada píxel a la zona True más cercana."""
	d = np.where(m, 0.0, float(tope))
	for _ in range(tope):
		p = np.pad(d, 1, constant_values=tope)
		vecinos = np.minimum.reduce([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]]) + 1
		diagonales = np.minimum.reduce([p[:-2, :-2], p[2:, 2:], p[:-2, 2:], p[2:, :-2]]) + 1.4
		nuevo = np.minimum.reduce([d, vecinos, diagonales])
		if np.array_equal(nuevo, d):
			break
		d = nuevo
	return d


def recortar(a: np.ndarray) -> np.ndarray:
	return a[T:-T, T:-T]


def firmada(m: np.ndarray) -> np.ndarray:
	"""Distancia con signo: negativa dentro de la zona."""
	return recortar(distancia(m) - distancia(~m))


def pintar_cesped(px: np.ndarray, mapa: list, sombras: list, rng: random.Random) -> None:
	bosque = recortar(distancia(mascara(mapa, "T", True)))
	campo = recortar(distancia(mascara(mapa, VEGETACION, True)))
	for _ in range(8):   # sin las esquinas cuadradas de las casillas
		p = np.pad(campo, 2, mode="edge")
		campo = (p[:-4, 2:-2] + p[4:, 2:-2] + p[2:-2, :-4] + p[2:-2, 4:] + p[2:-2, 2:-2]) / 5
	campo = campo + ruido(rng, 40) * 24 + ruido(rng, 9) * 2.5
	tono = np.where(campo < 12, 1, 0)
	tono[(bosque + ruido(rng, 11) * 3) < 2.5] = 2
	yy, xx = np.mgrid[0:ALTO, 0:ANCHO]
	for (cx, cy, rx, ry) in sombras:
		tono[((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1] = 2
	for t, (base, _o, _c) in enumerate(TONOS):
		px[tono == t] = base
	for y0 in range(0, ALTO, T):
		for x0 in range(0, ANCHO, T):
			for (mx, my) in MATAS:
				for dx, dy, tinta in ((0, 0, 2), (-1, 1, 1), (1, 1, 1), (0, 2, 1)):
					x, y = x0 + mx + dx, y0 + my + dy
					if 0 <= x < ANCHO and 0 <= y < ALTO:
						px[y, x] = TONOS[tono[y, x]][tinta]


def pintar_camino(px: np.ndarray, mapa: list, rng: random.Random) -> None:
	d = firmada(mascara(mapa, "=NSU", True))
	# Orilla de pasto con dientes irregulares, como si la hierba creciera sobre la tierra.
	diente = np.array([[rng.choice([0, 0, 1]) for _ in range(ANCHO // 2)] for _ in range(ALTO // 2)]).repeat(2, 0).repeat(2, 1)
	px[(d <= 0) & (d > -3)] = TONOS[0][1]
	px[(d <= 0) & (d > -2) & (diente == 0)] = TONOS[0][0]
	px[d <= -2 - diente] = CAMINO_BORDE
	px[d <= -3 - diente] = CAMINO
	firme = d <= -4
	for _ in range(900):
		x, y = rng.randrange(1, ANCHO - 4), rng.randrange(1, ALTO - 1)
		if firme[y, x] and firme[y, x + 3]:
			if rng.random() < 0.45:
				px[y, x:x + rng.choice([2, 3])] = CAMINO_CLARO
			else:
				px[y, x] = CAMINO_OSCURO


def pintar_agua(px: np.ndarray, mapa: list, rng: random.Random) -> None:
	zona = mascara(mapa, "~", False)
	if not zona.any():
		return
	# Suaviza las esquinas de las casillas y ondula la orilla.
	d = firmada(zona) + 2.5
	suave = d.copy()
	for _ in range(16):
		p = np.pad(suave, 1, mode="edge")
		suave = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:] + p[1:-1, 1:-1]) / 5
	d = suave + ruido(rng, 6) * 1.9
	arriba = np.vstack([np.full((3, ANCHO), 9.0), d[:-3]])   # ¿hay orilla 3 px más arriba?
	hierba = ~recortar(mascara(mapa, "T=NSU", True))
	px[(d < 10 + ruido(rng, 14) * 5) & hierba] = ORILLA
	px[(d < 3) & hierba] = BARRO
	px[d < 0.8] = CONTORNO
	px[d < 0] = AGUA
	px[(d < 0) & (d > -4.5)] = AGUA_HONDA
	px[(d < 0) & (arriba > 0)] = AGUA_HONDA
	px[(d < 0) & (d > -1.3)] = AGUA_ESPUMA
	# Ondas en arco alrededor del centro.
	ys, xs = np.where(d < -5)
	cx, cy = xs.mean(), ys.mean()
	for radio, inicio, largo, color in [(5, 20, 100, AGUA_BRILLO), (9, 200, 80, AGUA_ESPUMA), (9, 30, 60, AGUA_BRILLO),
			(13, 290, 60, AGUA_ESPUMA), (13, 100, 50, AGUA_ESPUMA), (17, 170, 40, AGUA_BRILLO)]:
		for g in range(inicio, inicio + largo, 2):
			x, y = round(cx + radio * math.cos(math.radians(g))), round(cy + radio * 0.8 * math.sin(math.radians(g)))
			if 0 <= x < ANCHO and 0 <= y < ALTO and d[y, x] < -4:
				px[y, x] = color


def pintar_seto(px: np.ndarray, mapa: list) -> None:
	"""Bosque del borde: matas redondas en filas alternas."""
	zona = recortar(mascara(mapa, "T", True))
	px[zona] = CONTORNO
	for fila, cy in enumerate(range(3, ALTO + 8, 8)):
		for cx in range(4 if fila % 2 else 0, ANCHO + 8, 8):
			for dy in range(-4, 4):
				for dx in range(-4, 4):
					x, y = cx + dx, cy + dy
					if not (0 <= x < ANCHO and 0 <= y < ALTO and zona[y, x]):
						continue
					if (dx + 0.5) ** 2 + (dy + 0.5) ** 2 > 13.5:
						continue
					luz = (dx + 1.5) ** 2 + (dy + 2) ** 2
					px[y, x] = SETO[3 if luz < 2.5 else 2 if luz < 9 else 1 if luz < 20 else 0]


def rejilla(filas: list, paleta: dict) -> Image.Image:
	img = Image.new("RGBA", (len(filas[0]), len(filas)), (0, 0, 0, 0))
	for y, fila in enumerate(filas):
		for x, c in enumerate(fila):
			if c in paleta:
				img.putpixel((x, y), (*paleta[c], 255))
	return img


def resplandor(px: np.ndarray, cx: int, cy: int) -> None:
	yy, xx = np.mgrid[0:ALTO, 0:ANCHO]
	r = np.hypot(xx - cx, (yy - cy) * 1.15)
	for radio, fuerza in [(31, 0.06), (28, 0.06), (25, 0.07), (21, 0.07), (17, 0.08), (12, 0.1)]:
		m = r < radio
		px[m] = (px[m] * (1 - fuerza) + np.array([236, 140, 30]) * fuerza).astype(np.uint8)


def pintar(nombre: str, mapa: list) -> Image.Image:
	rng = random.Random(nombre)
	objetos = {p.stem: Image.open(p).convert("RGBA") for p in (CARPETA / "objetos").glob("*.png")}
	huevo = rejilla(HUEVO, {"K": CONTORNO, "H": (0xF0, 0xE4, 0xC4), "h": (0xC8, 0xB4, 0x8C)})
	juncos = rejilla(JUNCOS, {"G": (0x2C, 0x5A, 0x34), "g": (0x8C, 0xB8, 0x44), "N": (0xE0, 0x84, 0x3A)})
	piezas, sombras, fuegos = [], [], []   # piezas: (base y, x izquierda, imagen)

	def poner(img: Image.Image, centro_x: float, base: int) -> None:
		piezas.append((base, round(centro_x - img.width / 2), img))

	for y, fila in enumerate(mapa):
		for x, c in enumerate(fila):
			cx, base = x * T + T // 2, (y + 1) * T
			if c == "A":
				poner(objetos["arbol"], cx, base + T)
				sombras.append((cx, base + T - 4, 13, 8))
			elif c == "G":                        # roble de 2 casillas de ancho; G = abajo a la izquierda
				poner(objetos["roble"], cx + T // 2, base)
				sombras.append((cx + T // 2, base - 5, 20, 8))
			elif c == "P":
				poner(objetos["tienda"], cx + T // 2, base + T)
				sombras.append((cx + T // 2, base + T - 2, 18, 4))
			elif c == "e":
				poner(huevo, cx, base - 4)
			elif c in OBJETOS:
				img = objetos[OBJETOS[c]]
				poner(img, cx, base - (1 if img.height < T else 0))
				if c == "R":
					sombras.append((cx, base - 2, 18, 8))
				elif c == "f":
					fuegos.append((cx, base - 6))
				elif c != "r":
					sombras.append((cx, base - 2, img.width / 2 + 1, 3))
	for (cx, base) in ROBLES_BORDE.get(nombre, []):
		poner(objetos["roble"], cx, base)

	px = np.zeros((ALTO, ANCHO, 3), dtype=np.uint8)
	pintar_cesped(px, mapa, sombras, rng)
	pintar_agua(px, mapa, rng)
	pintar_camino(px, mapa, rng)
	for (cx, cy) in fuegos:
		resplandor(px, cx, cy)
	pintar_seto(px, mapa)
	for y, fila in enumerate(mapa):
		for x, c in enumerate(fila):
			if c == ",":
				for (fx, fy) in [(4, 5), (11, 3), (7, 11), (13, 13)]:
					px[y * T + fy:y * T + fy + 2, x * T + fx:x * T + fx + 2] = FLOR
					px[y * T + fy + 1, x * T + fx + 1] = FLOR_CENTRO
	img = Image.fromarray(px).convert("RGBA")
	agua = [(x, y) for y, fila in enumerate(mapa) for x, c in enumerate(fila) if c == "~"]
	if agua:
		izq, der = min(agua), max(agua)
		poner(juncos, izq[0] * T + 6, (izq[1] + 1) * T + 6)
		poner(juncos, der[0] * T + 5, (der[1] + 1) * T - 3)
	for (base, x, pieza) in sorted(piezas, key=lambda p: (p[0], -p[2].width)):
		img.paste(pieza, (x, base - pieza.height), pieza)
	return img.convert("RGB")


if __name__ == "__main__":
	for nombre, escena, mapa in leer_niveles():
		if nombre in CON_REFERENCIA:
			continue
		pintar(nombre, mapa).save(CARPETA / (escena + ".png"))
		print("Fondo:", escena)
