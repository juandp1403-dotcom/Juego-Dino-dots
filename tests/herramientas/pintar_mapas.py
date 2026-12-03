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
from PIL import Image, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
CARPETA = RAIZ / "assets/sprites/mapas"
T, ANCHO, ALTO = 16, 240, 160

# Estos fondos salen directamente de las imágenes del autor (importar_arte_mapas.py).
CON_REFERENCIA = ["Nivel0Prado", "Nivel1Guanaco", "Nivel4Cueva", "Nivel5Cima"]
CAMINO = "=NSU"
# Cada ambiente: `tonos` del suelo (claro, medio, sombra, tierra seca; cada uno: base, mata oscura, mata
# clara) y `verde`: cuánto se secan los árboles y el seto.
TONOS_ARIDO = [
	((0xE2, 0xCA, 0x82), (0xBE, 0xA0, 0x5A), (0xF2, 0xE0, 0xA4)),
	((0xD2, 0xB8, 0x6C), (0xAE, 0x90, 0x4C), (0xE6, 0xD0, 0x8C)),
	((0x8E, 0x7C, 0x40), (0x70, 0x60, 0x32), (0xA8, 0x96, 0x52)),
	((0x9E, 0xA8, 0x48), (0x78, 0x86, 0x38), (0xBC, 0xC4, 0x5E)),
]
TONOS_VOLCAN = [
	((0xBA, 0x8E, 0x58), (0x92, 0x6A, 0x42), (0xD2, 0xA8, 0x70)),
	((0xA4, 0x78, 0x4C), (0x7E, 0x58, 0x3A), (0xBC, 0x90, 0x5E)),
	((0x6E, 0x50, 0x3C), (0x52, 0x3A, 0x2E), (0x86, 0x64, 0x4A)),
	((0x90, 0x70, 0x5C), (0x70, 0x54, 0x48), (0xAA, 0x88, 0x70)),
]
TONOS_CUEVA = [
	((0x5E, 0x66, 0x7E), (0x46, 0x4C, 0x62), (0x78, 0x82, 0x9A)),
	((0x52, 0x58, 0x70), (0x3E, 0x42, 0x58), (0x6A, 0x72, 0x8A)),
	((0x38, 0x3A, 0x4E), (0x2A, 0x2C, 0x3E), (0x4A, 0x4E, 0x64)),
	((0x6C, 0x68, 0x80), (0x52, 0x4E, 0x66), (0x86, 0x82, 0x9A)),
]
TONOS_CIMA = [
	((0x9A, 0x86, 0x8C), (0x78, 0x66, 0x6E), (0xB6, 0xA2, 0xA6)),
	((0x88, 0x74, 0x7C), (0x6A, 0x58, 0x62), (0xA2, 0x8E, 0x94)),
	((0x56, 0x46, 0x52), (0x40, 0x34, 0x40), (0x6C, 0x5A, 0x66)),
	((0xA8, 0x8C, 0x80), (0x86, 0x6C, 0x64), (0xC2, 0xA6, 0x98)),
]
TONOS_VERDE = [
	((0x8E, 0xB4, 0x46), (0x66, 0x8E, 0x3A), (0xB2, 0xCE, 0x5E)),
	((0x6C, 0x9C, 0x42), (0x4C, 0x7A, 0x3A), (0x8C, 0xB6, 0x50)),
	((0x42, 0x72, 0x3E), (0x32, 0x5A, 0x36), (0x58, 0x8C, 0x46)),
	((0xA6, 0xB0, 0x52), (0x80, 0x8C, 0x40), (0xC4, 0xCA, 0x6C)),
]
# Color del camino donde se confundiría con el suelo.
CAMINOS = {"Nivel2Tesos": np.array([0.84, 0.72, 0.66]), "Nivel4Cueva": np.array([0.8, 0.76, 0.84])}
# Tinte de los muros de roca: más oscuros que el suelo, para que resalte.
ROCAS = {
	"Nivel3Ladera": np.array([0.66, 0.56, 0.66]), "Nivel4Cueva": np.array([0.46, 0.4, 0.52]),
	"Nivel5Cima": np.array([0.62, 0.44, 0.46]), "Nivel3Verde": np.array([0.82, 0.76, 0.8]),
}
# Resplandor de la boca de la salida norte, del centro hacia fuera.
BOCAS = {
	"Nivel3Ladera": ((124, 48, 26), (78, 30, 24), (46, 22, 22)),
	"Nivel3Verde": ((62, 46, 46), (44, 32, 36), (32, 24, 28)),
	"Nivel4Cueva": ((255, 226, 150), (244, 164, 88), (168, 84, 66)),
}
LAVA = np.array([(0x9C, 0x24, 0x1A), (0xD8, 0x44, 0x1C), (0xF4, 0x82, 0x24), (0xFF, 0xB8, 0x3C), (0xFF, 0xE4, 0x7A)], dtype=np.uint8)
CUADROS_LAVA = 6
AMBIENTES = {"Nivel2Tesos": (TONOS_ARIDO, 0.12), "Nivel3Ladera": (TONOS_VOLCAN, 1.5), "Nivel4Cueva": (TONOS_CUEVA, 1.5), "Nivel5Cima": (TONOS_CIMA, 1.5),
	"Nivel3Verde": (TONOS_VERDE, 0.0)}
# Letra del mapa -> objeto. Se apoya en la base de su casilla, centrado.
OBJETOS = {"o": "roca", "O": "rocas", "b": "mata", "r": "costillas", "c": "craneo", "f": "fogata", "B": "arbusto_quemado", "h": "pasto_verde", "H": "pasto_verde_2"}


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


def pintar_cesped(px: np.ndarray, mapa: list, sombras: list, prado: np.ndarray, tonos: list, rng: random.Random) -> None:
	"""El dibujo del pasto es el de la referencia (se repite cada 16 px) con los tonos del ambiente."""
	muestra = prado[5 * T:6 * T, 5 * T:6 * T].astype(int)
	luz = muestra.sum(axis=2)
	base = np.bincount(luz.ravel()).argmax()
	tinta = np.where(luz < base - 45, 1, np.where(luz > base + 45, 2, 0))
	tinta = np.tile(tinta, (ALTO // T, ANCHO // T))
	bosque = recortar(distancia(mascara(mapa, "TMA|X", True))) + ruido(rng, 12) * 3
	manchas = ruido(rng, 44) + ruido(rng, 9) * 0.12
	tono = np.zeros((ALTO, ANCHO), dtype=int)
	tono[(manchas < -0.12) | (bosque < 9)] = 1
	tono[manchas > 0.42] = 3
	tono[bosque < 3] = 2
	yy, xx = np.mgrid[0:ALTO, 0:ANCHO]
	for (cx, cy, rx, ry) in sombras:
		tono[((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1] = 2
	px[:] = np.array(tonos, dtype=np.uint8)[tono, tinta]


def pintar_camino(px: np.ndarray, mapa: list, prado: np.ndarray, tonos: list, rng: random.Random) -> None:
	"""Tierra de la referencia; las franjas se desplazan para que no se note la repetición."""
	franja = prado[8:128, 115:125]
	tierra = np.concatenate([np.roll(franja, i * 47, axis=0) for i in range(24)], axis=1)
	tierra = np.tile(tierra, (2, 1, 1))[:ALTO, :ANCHO]
	d = firmada(mascara(mapa, CAMINO, True))
	diente = np.array([[rng.choice([0, 0, 1]) for _ in range(ANCHO // 2)] for _ in range(ALTO // 2)]).repeat(2, 0).repeat(2, 1)
	px[(d <= 0) & (d > -3) & (diente == 1)] = tonos[1][1]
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


def quemar(img: Image.Image) -> Image.Image:
	"""Árbol carbonizado: conserva sus luces y sombras."""
	a = np.array(img)
	luz = (a[..., :3] @ np.array([0.3, 0.6, 0.1]))[..., None] / 150
	a[..., :3] = np.clip(np.array([34, 24, 22]) + luz * np.array([74, 52, 44]), 0, 255)
	return Image.fromarray(a)


def poner_rocas(img: Image.Image, mapa: list, objetos: dict, rng: random.Random, tinte: np.ndarray) -> None:
	"""Muros de la ladera (M): rocas de la referencia apiladas, más oscuras por abajo."""
	suelo = Image.new("RGBA", img.size, (0, 0, 0, 0))
	zona = recortar(mascara(mapa, "M", True))
	px = np.array(img)
	px[zona] = (30, 24, 32, 255)
	img.paste(Image.fromarray(px))
	piezas = [objetos["roca"], objetos["rocas"], objetos["roca_grande"]]
	for fila, y in enumerate(range(-4, ALTO + 8, 8)):
		x = -6 if fila % 2 else 0
		while x < ANCHO:
			pieza = rng.choice(piezas)
			cx, cy = x + pieza.width // 2, y + pieza.height // 2
			if rng.random() < 0.5:
				pieza = pieza.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
			if zona[min(ALTO - 1, max(0, cy)), min(ANCHO - 1, max(0, cx))]:
				suelo.paste(pieza, (x, y), pieza)
			x += pieza.width - 3
	frio = np.array(suelo).astype(float)
	frio[..., :3] *= tinte
	suelo = Image.fromarray(frio.astype(np.uint8))
	recorte = np.array(suelo)
	borde = recortar(distancia(mascara(mapa, "M", True))) > 1
	recorte[borde] = 0
	img.alpha_composite(Image.fromarray(recorte))


def pintar_lava() -> np.ndarray:
	"""Lava (6 cuadros de pantalla completa): base para lo que tapan los personajes de las referencias."""
	rng = random.Random("lava")
	a, b, c, d = (ruido(rng, paso) for paso in (14, 14, 7, 7))
	tira = np.zeros((ALTO, ANCHO * CUADROS_LAVA, 3), dtype=np.uint8)
	for i in range(CUADROS_LAVA):
		t = 2 * np.pi * i / CUADROS_LAVA
		v = np.abs(a + (b * np.cos(t) + c * np.sin(t)) * 0.3 + d * 0.25)   # vetas claras entre costras oscuras
		tira[:, i * ANCHO:(i + 1) * ANCHO] = LAVA[np.digitize(-v, [-0.5, -0.24, -0.11, -0.045])]
	return tira


def abrir_lava(img: Image.Image, mapa: list, rng: random.Random, oscuridad: bool) -> Image.Image:
	"""Hueco en las casillas L (detrás se ve la lava animada), con orilla quemada y resplandor."""
	suave = Image.fromarray((mascara(mapa, "L", True) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(8))
	dentro = (recortar(np.array(suave)) / 255 + ruido(rng, 9) * 0.07 > 0.5)   # esquinas redondeadas
	lejos = distancia(np.pad(dentro, T), 70)[T:-T, T:-T]
	a = np.array(img).astype(float)
	borde = lejos + ruido(rng, 11) * 2
	if oscuridad:
		a[..., :3] *= np.where(borde < 26, 1.0, np.where(borde < 50, 0.86, 0.74))[..., None]
	for tope, fuerza in ((14, 0.16), (7, 0.2)):
		a[..., :3] = np.where((borde < tope)[..., None], a[..., :3] * (1 - fuerza) + np.array([250, 110, 40]) * fuerza, a[..., :3])
	a[(lejos <= 3) & ~dentro] = (58, 24, 28, 255)
	a[(lejos <= 1) & ~dentro] = (30, 14, 20, 255)
	a[dentro] = 0
	return Image.fromarray(a.astype(np.uint8))


def poner_pedestal(x: int, y: int, objetos: dict, poner) -> None:
	"""Roca grande (2x2 casillas) sobre la que está una de las bestias."""
	for pieza, cx, base in (("roca_grande", 8, 18), ("roca_grande", 25, 17), ("roca", 16, 15), ("rocas", 3, 29), ("roca_grande", 12, 31), ("roca_grande", 25, 32)):
		poner(objetos[pieza], x * T + cx, y * T + base)


def abrir_cueva(img: Image.Image, x0: int, boca: tuple) -> None:
	"""Boca de la cueva en la fila de arriba, con un resplandor al fondo."""
	centro = x0 + 7.5
	for y in range(16):
		medio = min(9, 6 + y)
		for x in range(x0 - 2, x0 + 18):
			lejos = abs(x - centro)
			if lejos > medio + 1:
				continue
			brillo = ((x - centro) / 7) ** 2 + ((y - 9) / 6) ** 2
			color = boca[0] if brillo < 0.15 else boca[1] if brillo < 0.45 else boca[2] if brillo < 0.9 else (24, 15, 17)
			if lejos > medio - 0.5:
				color = (18, 12, 14) if y % 5 else (70, 52, 48)
			img.putpixel((x, y), (*color, 255))


def pintar(nombre: str, mapa: list) -> Image.Image:
	rng = random.Random(nombre)
	tonos, verde = AMBIENTES[nombre]
	prado = np.array(Image.open(CARPETA / "nivel_0_prado.png").convert("RGB"))
	objetos = {}
	for ruta in (CARPETA / "objetos").glob("*.png"):
		objetos[ruta.stem] = Image.fromarray(secar(np.array(Image.open(ruta).convert("RGBA")), 0.0 if nombre == "Nivel3Verde" else 0.75))
	if nombre == "Nivel3Verde":   # lo quemado volvió a brotar
		objetos["arbusto_quemado"] = objetos["arbusto"]
	piezas, sombras = [], []   # piezas: (base y, x izquierda, imagen)

	def poner(img: Image.Image, centro_x: float, base: int) -> None:
		piezas.append((base, round(centro_x - img.width / 2), img))

	for y, fila in enumerate(mapa):
		for x, c in enumerate(fila):
			cx, base = x * T + T // 2, (y + 1) * T
			if c == "A":
				poner(quemar(objetos["arbol"]) if nombre == "Nivel3Ladera" else objetos["arbol"], cx, base + T)
				sombras.append((cx, base + T - 2, 11, 6))
			elif c == "P":
				poner(objetos["tienda"], cx + T // 2, base + T)
				sombras.append((cx + T // 2, base + T - 2, 18, 4))
			elif c == "X" and "X" not in (fila[x - 1], mapa[y - 1][x]):
				poner_pedestal(x, y, objetos, poner)
			elif c in OBJETOS:
				img = objetos[OBJETOS[c]]
				poner(img, cx, base - (1 if img.height < T else 0))
				if c != "r":
					sombras.append((cx, base - 2, img.width / 2 + 1, 3))
	px = np.zeros((ALTO, ANCHO, 3), dtype=np.uint8)
	pintar_cesped(px, mapa, sombras, prado, tonos, rng)
	pintar_camino(px, mapa, prado, tonos, rng)
	if nombre in CAMINOS:
		camino = recortar(mascara(mapa, CAMINO, True))
		px[camino] = (px[camino] * CAMINOS[nombre]).astype(np.uint8)
	seto = secar(np.tile(prado[4 * T:5 * T, :T], (ALTO // T, ANCHO // T, 1)), verde)
	bosque = recortar(mascara(mapa, "T", True))
	px[bosque] = seto[bosque]
	img = Image.fromarray(px).convert("RGBA")
	if any("M" in fila for fila in mapa):
		poner_rocas(img, mapa, objetos, rng, ROCAS[nombre])
		if nombre in BOCAS:
			abrir_cueva(img, mapa[0].index("N") * T, BOCAS[nombre])
	agua = [(x, y) for y, fila in enumerate(mapa) for x, c in enumerate(fila) if c == "~"]
	if agua:
		charca = objetos["charca_azul"] if nombre.startswith("Nivel3") else cortar_charca(prado)
		img.paste(charca, (min(x for x, _y in agua) * T, min(y for _x, y in agua) * T - 2), charca)
	for (base, x, pieza) in sorted(piezas, key=lambda p: (p[0], -p[2].width)):
		img.paste(pieza, (x, base - pieza.height), pieza)
	if any("L" in fila for fila in mapa):
		return abrir_lava(img, mapa, rng, nombre == "Nivel4Cueva")
	return img.convert("RGB")


if __name__ == "__main__":
	for nombre, escena, mapa in leer_niveles():
		if nombre in CON_REFERENCIA:
			continue
		pintar(nombre, mapa).save(CARPETA / (escena + ".png"))
		print("Fondo:", escena)
		if nombre == "Nivel3Ladera":   # el postgame, sin incendio
			pintar("Nivel3Verde", mapa).save(CARPETA / "nivel_3_verde.png")
