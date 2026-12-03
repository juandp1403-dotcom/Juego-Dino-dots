"""Compone el fondo (240x160) de los niveles que no tienen imagen de referencia propia.

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_mapas.py
Lee los mapas de generar_niveles.gd (constante NIVELES) y los arma con los píxeles de las
referencias del autor: el césped, el camino, el seto y la charca de nivel_0_prado.png y los objetos de
assets/sprites/mapas/objetos/ (los crea importar_arte_mapas.py). Cada ambiente cambia solo los colores.
Salida: assets/sprites/mapas/<escena>.png. Las casillas de Godot solo ponen las colisiones.
Después de cambiar un mapa: este script, `godot --headless --import` y generar_niveles.gd.
"""
import random
import re
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
CARPETA = RAIZ / "assets/sprites/mapas"
T, ANCHO, ALTO = 16, 240, 160

# Estos fondos salen directamente de las imágenes del autor (importar_arte_mapas.py).
CON_REFERENCIA = ["Nivel0Prado", "Nivel1Guanaco"]
CAMINO = "=NSU"
# Césped por tono (claro, medio, sombra, tierra seca): base, mata oscura, mata clara.
TONOS_ARIDO = [
	((0xB9, 0xA4, 0x4C), (0x8E, 0x7E, 0x38), (0xD6, 0xC2, 0x68)),
	((0xA2, 0x92, 0x44), (0x7C, 0x6E, 0x34), (0xBC, 0xAA, 0x54)),
	((0x66, 0x66, 0x34), (0x4C, 0x4E, 0x2C), (0x80, 0x7C, 0x3C)),
	((0xC8, 0xA0, 0x5C), (0xA8, 0x80, 0x46), (0xDE, 0xBC, 0x78)),
]
# Letra del mapa -> objeto. Se apoya en la base de su casilla, centrado.
OBJETOS = {"o": "roca", "O": "rocas", "b": "mata", "r": "costillas", "c": "craneo", "f": "fogata"}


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


def secar(a: np.ndarray, fuerza: float) -> np.ndarray:
	"""Lleva los verdes hacia el ocre (0 = igual, 1 = seco). No toca los demás colores."""
	a = a.copy()
	r, g, b = (a[..., i].astype(float) for i in range(3))
	verde = (g > r + 4) & (g > b + 10)
	exceso = (g - r) * fuerza
	a[..., 0] = np.where(verde, np.clip(r + exceso * 1.05, 0, 255), r)
	a[..., 1] = np.where(verde, g - exceso * 0.25, g)
	return a


def pintar_cesped(px: np.ndarray, mapa: list, sombras: list, prado: np.ndarray, rng: random.Random) -> None:
	"""El dibujo del pasto es el de la referencia (se repite cada 16 px) con los tonos del ambiente."""
	muestra = prado[5 * T:6 * T, 5 * T:6 * T].astype(int)
	luz = muestra.sum(axis=2)
	base = np.bincount(luz.ravel()).argmax()
	tinta = np.where(luz < base - 45, 1, np.where(luz > base + 45, 2, 0))
	tinta = np.tile(tinta, (ALTO // T, ANCHO // T))
	bosque = recortar(distancia(mascara(mapa, "TA|", True))) + ruido(rng, 12) * 3
	manchas = ruido(rng, 44) + ruido(rng, 9) * 0.12
	tono = np.zeros((ALTO, ANCHO), dtype=int)
	tono[(manchas < -0.12) | (bosque < 9)] = 1
	tono[manchas > 0.42] = 3
	tono[bosque < 3] = 2
	yy, xx = np.mgrid[0:ALTO, 0:ANCHO]
	for (cx, cy, rx, ry) in sombras:
		tono[((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1] = 2
	px[:] = np.array(TONOS_ARIDO, dtype=np.uint8)[tono, tinta]


def pintar_camino(px: np.ndarray, mapa: list, prado: np.ndarray, rng: random.Random) -> None:
	"""Tierra de la referencia; las franjas se desplazan para que no se note la repetición."""
	franja = prado[8:128, 115:125]
	tierra = np.concatenate([np.roll(franja, i * 47, axis=0) for i in range(24)], axis=1)
	tierra = np.tile(tierra, (2, 1, 1))[:ALTO, :ANCHO]
	d = firmada(mascara(mapa, CAMINO, True))
	diente = np.array([[rng.choice([0, 0, 1]) for _ in range(ANCHO // 2)] for _ in range(ALTO // 2)]).repeat(2, 0).repeat(2, 1)
	px[(d <= 0) & (d > -3) & (diente == 1)] = TONOS_ARIDO[1][1]
	px[d <= -2 - diente] = (0x93, 0x70, 0x3E)
	dentro = d <= -3 - diente
	px[dentro] = tierra[dentro]


def cortar_charca(prado: np.ndarray) -> Image.Image:
	"""La charca del Nivel 0 con su orilla de barro, sin el pasto de alrededor."""
	trozo = prado[78:128, 16:66]
	alto, ancho = trozo.shape[:2]

	def es_orilla(y: int, x: int) -> bool:
		r, g, b = (int(v) for v in trozo[y, x])
		return g > 60 and g >= r - 10 and b < g - 25 and b < 100

	cola = deque((y, x) for y in range(alto) for x in range(ancho) if y in (0, alto - 1) or x in (0, ancho - 1))
	fuera = set()
	while cola:
		y, x = cola.popleft()
		if (y, x) in fuera or not (0 <= y < alto and 0 <= x < ancho) or not es_orilla(y, x):
			continue
		fuera.add((y, x))
		cola.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
	img = np.dstack([trozo, np.full((alto, ancho), 255, dtype=np.uint8)])
	for (y, x) in fuera:
		img[y, x] = 0
	lleno = np.pad(img[..., 3] > 0, 2).astype(int)   # sin los puntos sueltos de alrededor
	vecinos = sum(np.roll(lleno, (dy, dx), (0, 1)) for dy in range(-2, 3) for dx in range(-2, 3))[2:-2, 2:-2]
	img[vecinos < 8] = 0
	return Image.fromarray(img)


def pintar(nombre: str, mapa: list) -> Image.Image:
	rng = random.Random(nombre)
	prado = np.array(Image.open(CARPETA / "nivel_0_prado.png").convert("RGB"))
	objetos = {}
	for ruta in (CARPETA / "objetos").glob("*.png"):
		objetos[ruta.stem] = Image.fromarray(secar(np.array(Image.open(ruta).convert("RGBA")), 0.75))
	piezas, sombras = [], []   # piezas: (base y, x izquierda, imagen)

	def poner(img: Image.Image, centro_x: float, base: int) -> None:
		piezas.append((base, round(centro_x - img.width / 2), img))

	for y, fila in enumerate(mapa):
		for x, c in enumerate(fila):
			cx, base = x * T + T // 2, (y + 1) * T
			if c == "A":
				poner(objetos["arbol"], cx, base + T)
				sombras.append((cx, base + T - 2, 11, 6))
			elif c == "P":
				poner(objetos["tienda"], cx + T // 2, base + T)
				sombras.append((cx + T // 2, base + T - 2, 18, 4))
			elif c in OBJETOS:
				img = objetos[OBJETOS[c]]
				poner(img, cx, base - (1 if img.height < T else 0))
				if c != "r":
					sombras.append((cx, base - 2, img.width / 2 + 1, 3))
	px = np.zeros((ALTO, ANCHO, 3), dtype=np.uint8)
	pintar_cesped(px, mapa, sombras, prado, rng)
	pintar_camino(px, mapa, prado, rng)
	seto = secar(np.tile(prado[4 * T:5 * T, :T], (ALTO // T, ANCHO // T, 1)), 1.0)
	bosque = recortar(mascara(mapa, "T", True))
	px[bosque] = seto[bosque]
	img = Image.fromarray(px).convert("RGBA")
	agua = [(x, y) for y, fila in enumerate(mapa) for x, c in enumerate(fila) if c == "~"]
	if agua:
		charca = cortar_charca(prado)
		img.paste(charca, (min(x for x, _y in agua) * T, min(y for _x, y in agua) * T - 2), charca)
	for (base, x, pieza) in sorted(piezas, key=lambda p: (p[0], -p[2].width)):
		img.paste(pieza, (x, base - pieza.height), pieza)
	return img.convert("RGB")


if __name__ == "__main__":
	for nombre, escena, mapa in leer_niveles():
		if nombre in CON_REFERENCIA:
			continue
		pintar(nombre, mapa).save(CARPETA / (escena + ".png"))
		print("Fondo:", escena)
