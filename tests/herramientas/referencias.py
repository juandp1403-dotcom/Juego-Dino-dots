"""Lee las imágenes de referencia del autor en su cuadrícula nativa de pixel art.

Las imágenes de Gemini son pixel art ampliado (cada píxel mide unos 5 a 23 píxeles reales).
`nativa()` encuentra el tamaño y la fase exactos de esa cuadrícula y toma un color por celda:
el resultado son los píxeles originales, sin el desenfoque de reducir la imagen.
Las imágenes originales NO se copian al repositorio.
"""
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image

PREFIJO = "Gemini_Generated_Image_"


def _cuadricula(a: np.ndarray, eje: int, aprox: float) -> tuple:
	"""Periodo y posición del primer borde de la cuadrícula en un eje."""
	bordes = np.abs(np.diff(a, axis=eje)).sum(2)
	perfil = bordes.mean(0 if eje == 1 else 1)
	perfil = perfil - perfil.mean()
	n = np.arange(len(perfil))
	mejor = (0.0, aprox, 0.0)
	for p in np.arange(aprox * 0.985, aprox * 1.015, 0.002):
		c = (perfil * np.exp(-2j * np.pi * n / p)).sum()
		if abs(c) > mejor[0]:
			mejor = (abs(c), p, np.angle(c))
	_, p, angulo = mejor
	return p, (-angulo / (2 * np.pi) * p) % p + 0.5


def nativa(ruta: Path, aprox: float, aprox_y: float = 0.0) -> np.ndarray:
	"""Imagen (alto, ancho, 3) con un píxel por celda. `aprox`: tamaño aproximado de la celda
	(`aprox_y`, si la imagen está achatada)."""
	a = np.asarray(Image.open(ruta).convert("RGB")).astype(float)
	h, w = a.shape[:2]
	ejes = []
	for eje, largo in ((0, h), (1, w)):
		p, inicio = _cuadricula(a, eje, aprox_y if eje == 0 and aprox_y else aprox)
		ejes.append([c for c in (inicio + (k + 0.5) * p for k in range(-1, int(largo / p) + 1)) if 1 < c < largo - 2])
	r = max(1, int(aprox * 0.22))
	salida = np.zeros((len(ejes[0]), len(ejes[1]), 3), np.uint8)
	for j, y in enumerate(ejes[0]):
		for i, x in enumerate(ejes[1]):
			celda = a[max(0, int(y) - r):int(y) + r + 1, max(0, int(x) - r):int(x) + r + 1]
			salida[j, i] = np.median(celda.reshape(-1, 3), axis=0)
	return salida


def piezas(m: np.ndarray) -> list:
	"""Zonas True conectadas (también en diagonal), como listas de (y, x)."""
	h, w = m.shape
	visto = np.zeros((h, w), bool)
	salida = []
	for inicio in zip(*np.where(m)):
		if visto[inicio]:
			continue
		visto[inicio] = True
		pila, pieza = [inicio], []
		while pila:
			y, x = pila.pop()
			pieza.append((y, x))
			for ny in range(max(0, y - 1), min(h, y + 2)):
				for nx in range(max(0, x - 1), min(w, x + 2)):
					if m[ny, nx] and not visto[ny, nx]:
						visto[ny, nx] = True
						pila.append((ny, nx))
		salida.append(pieza)
	return salida


def sin_cuadros(a: np.ndarray, huecos: tuple = (), brillo: int = 95, suelo: int = 0, minimo: float = 0.004,
		torso: int = 0) -> np.ndarray:
	"""Quita el fondo de cuadros grises y devuelve RGBA.

	`huecos`: puntos (x, y) de fondo encerrado (entre las patas…). `suelo`: desde esa fila también se
	quita la sombra gris oscura. `minimo`: las piezas sueltas más pequeñas que esa fracción se borran.
	`torso`: desde esa fila se quitan también los grises claros encerrados (entre los brazos y el cuerpo).
	"""
	h, w = a.shape[:2]
	mayor, menor = a.max(2).astype(int), a.min(2).astype(int)
	limite = np.full((h, w), brillo)
	if suelo:
		limite[suelo:] = 50
	gris = (mayor - menor <= 14) & (mayor >= limite)
	fondo = np.zeros((h, w), bool)
	cola = deque([(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0, h - 1)] + [(y, x) for x, y in huecos])
	while cola:
		y, x = cola.popleft()
		if not (0 <= y < h and 0 <= x < w) or fondo[y, x] or not gris[y, x]:
			continue
		fondo[y, x] = True
		cola.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
	visible = ~fondo
	if torso:
		encerrado = gris & visible & (mayor >= 130)
		encerrado[:torso] = False
		for pieza in piezas(encerrado):
			if len(pieza) >= 3:
				for p in pieza:
					visible[p] = False
	grupos = piezas(visible)
	grande = max(len(p) for p in grupos)
	for pieza in grupos:
		if len(pieza) < grande * minimo:
			for p in pieza:
				visible[p] = False
	return np.dstack([a, visible * 255]).astype(np.uint8)


def a_la_mitad(img: np.ndarray) -> np.ndarray:
	"""Reduce RGBA exactamente a la mitad con colores reales (sin promediar) y conservando el contorno.
	Prueba las 4 formas de agrupar los píxeles y se queda con la que menos detalle pierde."""
	mejor = None
	for oy in (0, 1):
		for ox in (0, 1):
			b = np.pad(img, ((oy, 2), (ox, 2), (0, 0)))
			h, w = b.shape[0] // 2, b.shape[1] // 2
			salida, error = np.zeros((h, w, 4), np.uint8), 0.0
			for y in range(h):
				for x in range(w):
					bloque = b[2 * y:2 * y + 2, 2 * x:2 * x + 2].reshape(-1, 4).astype(float)
					c = bloque[bloque[:, 3] > 0][:, :3]
					if len(c) < 2:
						error += len(c) * 50
						continue
					luz = c @ np.array([0.3, 0.6, 0.1])
					distancias = np.abs(c[:, None] - c[None]).sum(2).sum(1)
					i = luz.argmin() if (luz < 38).sum() * 2 >= len(c) else distancias.argmin()
					salida[y, x] = (*c[i], 255)
					error += np.abs(c - c[i]).sum() / 10
			if mejor is None or error < mejor[0]:
				mejor = (error, salida)
	return mejor[1]


def reducida(img: np.ndarray, factor: float) -> np.ndarray:
	"""Reduce RGBA a un tamaño que no es la mitad exacta: un color real por píxel (el que más se parece
	a los demás de su zona) y el contorno, si ocupa casi media zona."""
	h, w = round(img.shape[0] * factor), round(img.shape[1] * factor)
	salida = np.zeros((h, w, 4), np.uint8)
	for y in range(h):
		for x in range(w):
			colores, pesos, total = [], [], 0.0
			for j in range(int(y / factor), min(img.shape[0], int(np.ceil((y + 1) / factor)))):
				for i in range(int(x / factor), min(img.shape[1], int(np.ceil((x + 1) / factor)))):
					p = (min((y + 1) / factor, j + 1) - max(y / factor, j)) * (min((x + 1) / factor, i + 1) - max(x / factor, i))
					total += p
					if img[j, i, 3]:
						colores.append(img[j, i, :3].astype(float))
						pesos.append(p)
			if sum(pesos) < total * 0.5:
				continue
			c, p = np.array(colores), np.array(pesos)
			luz = c @ np.array([0.3, 0.6, 0.1])
			contorno = p[luz < 38].sum() >= p.sum() * 0.45
			k = luz.argmin() if contorno else (np.abs(c[:, None] - c[None]).sum(2) * p).sum(1).argmin()
			salida[y, x] = (*c[k], 255)
	return salida


def recortada(img: np.ndarray) -> Image.Image:
	im = Image.fromarray(img, "RGBA")
	return im.crop(im.getbbox())
