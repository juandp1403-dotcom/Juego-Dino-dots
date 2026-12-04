"""Dibuja las piezas de las animaciones de ataque (scripts/combate/animacion_ataque.gd).

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_ataques.py
Salida: assets/sprites/ui/ataques/<pieza>.png. Las que tienen varios cuadros van en fila:
el número de cuadros está en AnimacionAtaque.CUADROS.
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

SALIDA = Path(__file__).resolve().parents[2] / "assets/sprites/ui/ataques"
G = 8   # las formas se dibujan 8 veces más grandes y se reducen a píxeles exactos

ACERO = ("#22303E", "#7C98AC", "#B4CCDA", "#F0FAFF")
MARFIL = ("#4A3420", "#C8AC7C", "#EAD8AE", "#FFF8E4")
AGUA = ("#163E7C", "#2E7CC8", "#62B8EE", "#E4FAFF")
FUEGO = ("#8C1C12", "#E04A1C", "#FF9C2A", "#FFF09C")
LAVA = ("#5A100C", "#C42C14", "#FF7A1E", "#FFE070")
ALMA = ("#3A1C6E", "#7844C8", "#B488F4", "#F6ECFF")
PELO = ("#0E0C10", "#2E2B31", "#4B4740", "#6C665A")
TRONCO = ("#2E1A10", "#6A4228", "#925E3A", "#BE8A5A")
PULPO = ("#24123E", "#5A2C96", "#8450C4", "#C49CF0")
PLACA = ("#7A2410", "#D8581C", "#F88E2C", "#FFD06A")
OTONO = ("#6A2410", "#C85418", "#F09030", "#FFD878")
HOJA = ("#163E22", "#2E8234", "#62B844", "#D0F484")
TINTA = ("#08040E", "#1C1030", "#3A2260", "#6E4CA8")
BLANCO = ("#6A6488", "#D8D4F0", "#FFFFFF", "#FFFFFF")


def rgb(c):
	return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def mascara(w, h, dibujar):
	img = Image.new("L", (w * G, h * G))
	d = ImageDraw.Draw(img)
	dibujar(d)
	return np.array(img.resize((w, h), Image.BOX)) > 120


def movida(m, dx, dy):
	s = np.zeros_like(m)
	h, w = m.shape
	s[max(0, dy):min(h, h + dy), max(0, dx):min(w, w + dx)] = m[max(0, -dy):min(h, h - dy), max(0, -dx):min(w, w - dx)]
	return s


def sombreada(m, tonos, brillo=1):
	"""Contorno oscuro, sombra abajo a la derecha y luz arriba a la izquierda."""
	dentro = m & movida(m, 1, 0) & movida(m, -1, 0) & movida(m, 0, 1) & movida(m, 0, -1)
	luz = dentro & ~movida(dentro, 1, 1)
	sombra = dentro & ~movida(dentro, -1, -1)
	img = np.zeros(m.shape + (4,), np.uint8)
	for zona, tono in ((m, 0), (dentro, 2), (sombra, 1)) + (((luz, 3),) if brillo else ()):
		img[zona] = rgb(tonos[tono]) + (255,)
	return img


def ovalo(d, x, y, rx, ry, relleno=255):
	d.ellipse([(x - rx) * G, (y - ry) * G, (x + rx) * G, (y + ry) * G], fill=relleno)


def poli(d, puntos, relleno=255):
	d.polygon([(x * G, y * G) for x, y in puntos], fill=relleno)


def guardar(nombre, *cuadros):
	img = np.concatenate(cuadros, 1)
	Image.fromarray(img).save(SALIDA / (nombre + ".png"))
	print("%-16s %d×%d  %d cuadro(s)" % (nombre, cuadros[0].shape[1], cuadros[0].shape[0], len(cuadros)))


def curva(puntos, ancho):
	"""Cinta que sigue los puntos, con el ancho que da la función (0 a 1)."""
	izq, der = [], []
	for i, (x, y) in enumerate(puntos):
		a, b = puntos[max(0, i - 1)], puntos[min(len(puntos) - 1, i + 1)]
		l = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
		nx, ny, r = -(b[1] - a[1]) / l, (b[0] - a[0]) / l, ancho(i / (len(puntos) - 1))
		izq.append((x + nx * r, y + ny * r))
		der.append((x - nx * r, y - ny * r))
	return izq + der[::-1]


def tajo(tonos, parte):
	"""Corte en diagonal que se va abriendo (parte de 0 a 1)."""
	n = 24
	pts = [(33 - 29 * t - 4 * math.sin(t * math.pi), 3 + 29 * t - 4 * math.sin(t * math.pi)) for t in (i / n * parte for i in range(n + 1))]
	return sombreada(mascara(36, 36, lambda d: poli(d, curva(pts, lambda t: 2.9 * math.sin(math.pi * min(0.96, 0.04 + t * 0.92)) + 0.5))), tonos)


def barrido(tonos, parte):
	"""Media luna que barre de arriba abajo."""
	n = 30
	pts = [(8 + 36 * math.cos(a), 30 + 27 * math.sin(a)) for a in (-1.25 + 2.5 * parte * i / n for i in range(n + 1))]
	return sombreada(mascara(50, 60, lambda d: poli(d, curva(pts, lambda t: 0.6 + 6.5 * t * (1 if t < 0.85 else (1 - t) / 0.15)))), tonos)


def mandibula(tonos):
	def d_(d):
		ovalo(d, 24, 3, 23, 8)
		for i in range(5):
			x = 6 + i * 9
			largo = 18 - abs(i - 2) * 2.4
			poli(d, [(x - 4.6, 7), (x + 4.6, 7), (x + 0.6, 7 + largo), (x - 0.6, 7 + largo)])
	m = mascara(48, 26, d_)
	img = sombreada(m, MARFIL)
	encia = mascara(48, 26, lambda d: ovalo(d, 24, 1, 22, 8)) & m
	img[encia] = sombreada(encia, tonos)[encia]
	return img


def mandibula_oso():
	"""Media boca del oso: colmillos enormes delante y muelas que trituran."""
	def dientes(d):
		for x, ancho, largo in ((6, 3.5, 7), (15, 5, 17), (26, 3, 6), (34, 3, 6), (45, 5, 17), (54, 3.5, 7)):
			poli(d, [(x - ancho, 15), (x + ancho, 15), (x + 0.7, 16 + largo), (x - 0.7, 16 + largo)])
	m = mascara(60, 35, dientes)
	img = sombreada(m, MARFIL)
	labio = mascara(60, 35, lambda d: (ovalo(d, 30, 10, 29, 9.5), [poli(d, [(x - 3, 15), (x + 3, 15), (x + 1, 21)]) for x in (3.5, 22, 30, 38, 56.5)]))
	img[labio] = sombreada(labio, PELO)[labio]
	encia = mascara(60, 35, lambda d: ovalo(d, 30, 15, 22, 3.4))
	img[encia] = sombreada(encia, ("#4A1018", "#A83444", "#D05C68", "#F0949C"))[encia]
	return img


def femur(roto):
	"""Hueso grande; roto, solo su mitad izquierda, astillada."""
	def d_(d):
		poli(d, [(7, 6), (43, 6), (43, 13), (7, 13)])
		for x in (6, 44):
			for y in (5, 13.5):
				ovalo(d, x, y, 5, 4.6)
		if roto:
			poli(d, [(24, 0), (50, 0), (50, 19), (22, 19), (26, 15), (20, 12), (27, 9), (21, 6)], 0)
	return sombreada(mascara(50, 19, d_), ("#5A6470", "#A8B4C0", "#DCE6EC", "#FFFFFF"))


def colmillos():
	"""Los dos colmillos del mamut: salen de la cabeza (izquierda), bajan y se curvan hacia arriba."""
	img = np.zeros((46, 64, 4), np.uint8)
	for dx, dy, tonos in ((9, -5, ("#3A2818", "#8C7450", "#B89C6C", "#DCC490")), (0, 0, MARFIL)):
		pts = []
		for i in range(31):
			t = i / 30
			p = [(3, 12), (8, 46), (50, 50), (51, 8)]
			c = ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3)
			pts.append((sum(a * q[0] for a, q in zip(c, p)) + dx, sum(a * q[1] for a, q in zip(c, p)) + dy))
		m = mascara(64, 46, lambda d: poli(d, curva(pts, lambda t: 4.9 * (1 - t) ** 0.6 + 0.4)))
		img[m] = sombreada(m, tonos)[m]
	return img


def mancha(k):
	"""Tinta pegada al rival, que chorrea."""
	def d_(d):
		for x, y, r in ((28, 20, 13), (15, 16, 7), (42, 17, 8), (21, 29, 8), (37, 28, 8), (8, 8, 3), (50, 7, 3.4), (30, 4, 3)):
			ovalo(d, x, y, r, r * 0.9)
		for x, largo in ((16, 8), (23, 13), (31, 10), (39, 15)):
			poli(d, [(x - 2, 26), (x + 2, 26), (x + 1.4, 34 + largo * k * 0.5), (x - 1.4, 34 + largo * k * 0.5)])
			ovalo(d, x, 34 + largo * k * 0.5, 2.3, 2.6)
	return sombreada(mascara(56, 50, d_), TINTA)


def llama(tonos, s, k=0):
	def d_(d):
		ovalo(d, s / 2, s * 0.66, s * 0.36, s * 0.3)
		poli(d, [(s * 0.14, s * 0.62), (s * (0.5 + 0.1 * k), 0.5), (s * 0.86, s * 0.62)])
		poli(d, [(s * 0.1, s * 0.3), (s * 0.14, s * 0.66), (s * 0.4, s * 0.5)])
	m = mascara(s, s, d_)
	img = sombreada(m, tonos, 0)
	nucleo = mascara(s, s, lambda d: ovalo(d, s / 2, s * 0.72, s * 0.17, s * 0.17))
	img[nucleo & m] = rgb(tonos[3]) + (255,)
	return img


def alma(k):
	img = llama(ALMA, 17, k)
	for x in (6, 10):
		img[10:13, x] = rgb(ALMA[0]) + (255,)
	img[14, 8] = rgb(ALMA[0]) + (255,)
	return img


def explosion(tonos, t):
	s = 56
	rng = np.random.default_rng(4)
	angulos = [(i + rng.uniform(-0.3, 0.3)) / 13 * 2 * math.pi for i in range(13)]
	largos = rng.uniform(0.75, 1.15, 13)
	r = 8 + 17 * min(1, t * 1.5)

	def nube(radio, escala):
		return mascara(s, s, lambda d: [ovalo(d, s / 2 + math.cos(a) * radio * l, s / 2 + math.sin(a) * radio * l, escala * l, escala * l) for a, l in zip(angulos, largos)] + [ovalo(d, s / 2, s / 2, radio, radio)])
	fuera = nube(r * 0.75, 4 + r * 0.22)
	img = sombreada(fuera, tonos, 0)
	if t < 0.75:
		img[nube(r * 0.5, 2 + r * 0.2) & fuera] = rgb(tonos[3]) + (255,)
	if t > 0.45:   # se abre por dentro
		img[nube(r * (t - 0.4) * 1.15, r * 0.2)] = 0
	return img


def aro(tonos, r):
	s = 64
	m = mascara(s, s, lambda d: (ovalo(d, s / 2, s / 2, r, r), ovalo(d, s / 2, s / 2, r - 3.6, r - 3.6, 0)))
	return sombreada(m, tonos, 0)


def columna(tonos, alto, k):
	w, h = 40, 84

	def d_(d):
		y0 = h - alto
		pts = [(20 - 10 - 0.9 * math.sin(y * 0.22 + k) - (y / h) ** 4 * 4, y) for y in range(int(y0) + 5, h + 1)]
		poli(d, pts + [(40 - x, y) for x, y in pts[::-1]])
		for i, (dx, r) in enumerate(((-11, 5.5), (-4, 7), (5, 7), (12, 5))):
			ovalo(d, 20 + dx, y0 + 7 + 2 * math.sin(k * 2 + i * 2), r, r - 1)
	m = mascara(w, h, d_)
	img = sombreada(m, tonos)
	for x in (14, 19, 25):   # chorros claros que suben
		for y in range(h):
			if m[y, x] and (y + x * 5 + int(k * 5)) % 13 < 7 and img[y, x, 3] and tuple(img[y, x, :3]) == rgb(tonos[2]):
				img[y, x] = rgb(tonos[3]) + (255,)
	return img


def ola(k):
	w, h = 92, 78

	def d_(d):
		poli(d, [(0, h), (4, 52), (16, 30), (34, 13), (54, 5), (72, 8), (84, 20), (87, 33), (78, 27), (68, 26), (62, 34), (62, 48), (70, 62), (84, h)])
		for i, (x, y) in enumerate(((54, 6), (66, 7), (77, 13), (85, 23), (86, 33), (78, 29))):
			ovalo(d, x, y + math.sin(k + i), 4.6, 4.2)
	m = mascara(w, h, d_)
	img = sombreada(m, AGUA)
	espuma = mascara(w, h, lambda d: [ovalo(d, x, y + math.sin(k + i), 4, 3.4) for i, (x, y) in enumerate(((54, 6), (66, 7), (77, 13), (85, 23), (86, 33), (78, 29)))]) & m
	img[espuma] = rgb(AGUA[3]) + (255,)
	for j in range(4):   # líneas de agua que suben por la espalda de la ola
		for i in range(60):
			t = i / 60
			x, y = int(10 + j * 12 + t * 34), int(h - 4 - t * (58 - j * 7) + 3 * math.sin(t * 5 + k))
			if 0 <= x < w and 0 <= y < h and m[y, x] and (i + int(k * 4)) % 12 < 8:
				img[y, x] = rgb(AGUA[3] if j % 2 else AGUA[1]) + (255,)
	return img


def cuchilla():
	m = mascara(52, 46, lambda d: poli(d, [(3, 2), (49, 2), (49, 22), (3, 44)]))
	img = sombreada(m, ACERO)
	for x in range(5, 48):   # el filo
		y = int(44 - (x - 3) * 22 / 46)
		for k in range(2, 6):
			if m[y - k, x]:
				img[y - k, x] = rgb(ACERO[3]) + (255,)
	img[6:9, 8:44] = rgb(ACERO[1]) + (255,)
	return img


def sable():
	pts = [(6 + 13 * math.sin(t * 1.5), 2 + 46 * t) for t in (i / 20 for i in range(21))]
	return sombreada(mascara(24, 50, lambda d: poli(d, curva(pts, lambda t: 5.2 * (1 - t) ** 0.7 + 0.5))), MARFIL)


def placa():
	return sombreada(mascara(17, 19, lambda d: poli(d, [(8.5, 0.5), (16, 9), (12.5, 18.5), (4.5, 18.5), (1, 9)])), PLACA)


def hueso():
	def d_(d):
		poli(d, [(4, 3.6), (14, 3.6), (14, 6.4), (4, 6.4)])
		for x in (3.2, 14.8):
			for y in (3, 7):
				ovalo(d, x, y, 2.7, 2.5)
	return sombreada(mascara(18, 10, d_), MARFIL)


def zarpa():
	"""El brazo del oso, que llega desde la izquierda: pelo revuelto, cuatro dedos y sus garras."""
	dedos = ((38, 10, -5), (42, 18, -1), (42, 26, 4), (37, 33, 8))

	def brazo(d):
		ovalo(d, 8, 22, 16, 11)
		ovalo(d, 25, 21.5, 14, 14)
		for i in range(7):   # mechones
			x = 1 + i * 4
			y = 11.5 - 2 * math.sin(i * 0.7)
			poli(d, [(x - 2, y + 4), (x - 3, y - 2), (x + 4, y + 4)])
			poli(d, [(x - 2, 40 - y), (x - 3, 46 - y), (x + 4, 40 - y)])
	img = np.zeros((44, 58, 4), np.uint8)
	for x, y, cae in dedos:   # garras curvas
		m = mascara(58, 44, lambda d: poli(d, [(x, y - 3.4), (x + 8, y - 2.6 + cae * 0.2), (x + 14, y + 3 + cae * 0.5), (x + 6, y + 2.6), (x, y + 3)]))
		img[m] = sombreada(m, MARFIL)[m]
	for x, y, _ in dedos:
		m = mascara(58, 44, lambda d: ovalo(d, x - 2, y, 7, 4.8))
		img[m] = sombreada(m, PELO)[m]
	m = mascara(58, 44, brazo)
	img[m] = sombreada(m, PELO)[m]
	azar = np.random.default_rng(4)
	for _ in range(34):   # pelo
		x, y = int(azar.integers(3, 34)), int(azar.integers(11, 33))
		if m[y, x] and m[y + 1, x + 2]:
			tono = rgb(PELO[int(azar.choice((1, 1, 3)))]) + (255,)
			img[y, x:x + 2] = tono
			img[y + 1, x + 2] = tono
	return img


def lazo():
	"""Tentáculo que rodea: la mitad de atrás no se ve."""
	pts = [(32 + 29 * math.cos(a), 5 + 9 * math.sin(a)) for a in (math.pi * i / 24 for i in range(25))]
	img = sombreada(mascara(64, 20, lambda d: poli(d, curva(pts, lambda t: 3.7))), PULPO)
	return ventosas(img, pts[3:-2:4], 0)


def ventosas(img, puntos, dx):
	for x, y in puntos:
		x, y = int(x + dx), int(y)
		if img[y, x, 3]:
			img[y:y + 2, x:x + 2][img[y:y + 2, x:x + 2, 3] > 0] = rgb(PULPO[3]) + (255,)
	return img


def tentaculo(k):
	pts = [(13 + (3 + 5 * t) * math.sin(t * 4.2 + k), 55 - 52 * t) for t in (i / 24 for i in range(25))]
	return ventosas(sombreada(mascara(26, 56, lambda d: poli(d, curva(pts, lambda t: 5.2 * (1 - t) + 1.4))), PULPO), pts[2:-6:4], 0)


def trompa():
	pts = [(2 + 40 * t, 24 - 17 * math.sin(t * 2.5)) for t in (i / 24 for i in range(25))]
	img = sombreada(mascara(50, 34, lambda d: (poli(d, curva(pts, lambda t: 7.5 - 3.2 * t)), ovalo(d, 42, 14.5, 5.5, 5.5))), TRONCO)
	for x, y in pts[3:-3:3]:
		for k in range(-3, 3):
			if img[int(y) + k, int(x), 3] and tuple(img[int(y) + k, int(x), :3]) != rgb(TRONCO[0]):
				img[int(y) + k, int(x)] = rgb(TRONCO[1]) + (255,)
	return img


def burbuja(s):
	m = mascara(s, s, lambda d: ovalo(d, s / 2, s / 2, s / 2 - 0.6, s / 2 - 0.6))
	img = sombreada(m, AGUA)
	img[int(s * 0.25):int(s * 0.25) + max(1, s // 7), int(s * 0.28):int(s * 0.28) + max(2, s // 5)] = (255, 255, 255, 255)
	return img


def polvo(t):
	return sombreada(mascara(18, 14, lambda d: [ovalo(d, x, y, r * (1 - t * 0.5), r * (1 - t * 0.5)) for x, y, r in ((5, 9, 4.2), (10, 6, 5), (14, 10, 3.6))]), ("#6E5238", "#B08C62", "#D4B48A", "#F0DCBA"))


def brillo(r):
	m = mascara(13, 13, lambda d: (poli(d, [(6.5, 6.5 - r), (7.9, 5.1), (6.5 + r, 6.5), (7.9, 7.9), (6.5, 6.5 + r), (5.1, 7.9), (6.5 - r, 6.5), (5.1, 5.1)])))
	img = np.zeros((13, 13, 4), np.uint8)
	img[m] = rgb("#FFF4A0") + (255,)
	img[5:8, 5:8][m[5:8, 5:8]] = 255
	return img


def rayo():
	"""Rayo de sol: franjas con transparencia."""
	img = np.zeros((86, 30, 4), np.uint8)
	for y in range(86):
		a, b = 11 - y * 8 / 86, 17 + y * 11 / 86
		for x in range(30):
			if a <= x <= b:
				img[y, x] = rgb("#FFF6B0") + (150 if a + 3 <= x <= b - 3 else 80,)
	return img


def aurora(k):
	"""Cortina de luces del norte."""
	w, h = 240, 62
	img = np.zeros((h, w, 4), np.uint8)
	tonos = [rgb(c) for c in ("#6CF0B4", "#48D8C0", "#58A8E8", "#9478E8", "#D070D0")]
	for x in range(w):
		base = 40 + 9 * math.sin(x * 0.045 + k) + 5 * math.sin(x * 0.11 - k * 1.4)
		largo = 30 + 8 * math.sin(x * 0.21 + k * 2)
		for y in range(h):
			t = (base - y) / largo
			if 0 <= t < 1:
				img[y, x] = tonos[int(t * 5)] + (int((1 - t) * 5 + 1) * 34 if (x // 3 + int(k * 2)) % 4 else int((1 - t) * 5 + 1) * 22,)
	return img


def meneo():
	"""Raya de movimiento."""
	m = mascara(8, 26, lambda d: (ovalo(d, -5, 13, 12, 13), ovalo(d, -7, 13, 12, 13, 0)))
	img = np.zeros((26, 8, 4), np.uint8)
	img[m] = 255
	return img


def mira():
	def d_(d):
		ovalo(d, 20, 20, 16, 16)
		ovalo(d, 20, 20, 13, 13, 0)
		for p in ([(18.5, 0), (21.5, 0), (21.5, 10), (18.5, 10)], [(18.5, 30), (21.5, 30), (21.5, 40), (18.5, 40)]):
			poli(d, p)
			poli(d, [(y, x) for x, y in p])
	m = mascara(40, 40, d_)
	img = np.zeros((40, 40, 4), np.uint8)
	img[m] = rgb("#E0301E") + (255,)
	return img


if __name__ == "__main__":
	SALIDA.mkdir(parents=True, exist_ok=True)
	for nombre, tonos in (("tajo", BLANCO), ("tajo_lava", LAVA), ("tajo_tierra", MARFIL)):
		guardar(nombre, *[tajo(tonos, p) for p in (0.35, 0.7, 1)])
	for nombre, tonos in (("barrido", BLANCO), ("barrido_agua", AGUA), ("barrido_hoja", HOJA)):
		guardar(nombre, *[barrido(tonos, p) for p in (0.4, 0.7, 1)])
	for nombre, tonos in (("mandibula", ("#4A1018", "#A83444", "#D05C68", "#F0949C")), ("mandibula_fuego", FUEGO), ("mandibula_tierra", TRONCO)):
		guardar(nombre, mandibula(tonos))
	guardar("fuego", *[llama(FUEGO, 15, k) for k in (-1, 1)])
	guardar("bola", *[llama(FUEGO, 26, k) for k in (-1, 1)])
	guardar("alma", *[alma(k) for k in (-1, 1)])
	for nombre, tonos in (("explosion", FUEGO), ("explosion_alma", ALMA), ("explosion_agua", AGUA), ("explosion_tinta", TINTA), ("explosion_polvo", ("#6E5238", "#B08C62", "#D4B48A", "#F6E6C8"))):
		guardar(nombre, *[explosion(tonos, t) for t in (0, 0.25, 0.5, 0.75, 1)])
	for nombre, tonos in (("aro", FUEGO), ("aro_tierra", TRONCO), ("aro_blanco", BLANCO)):
		guardar(nombre, *[aro(tonos, r) for r in (9, 15, 22, 30)])
	for nombre, tonos in (("columna", AGUA), ("columna_lava", LAVA)):
		guardar(nombre, *[columna(tonos, a, k) for a, k in ((28, 0), (56, 1.3), (80, 2.6), (80, 4.1))])
	guardar("ola", *[ola(k) for k in (0, 2, 4)])
	guardar("cuchilla", cuchilla())
	guardar("sable", sable())
	guardar("placa", placa())
	guardar("hueso", hueso())
	guardar("zarpa", zarpa())
	guardar("mandibula_oso", mandibula_oso())
	guardar("femur", femur(False))
	guardar("femur_roto", femur(True))
	guardar("colmillos", colmillos())
	guardar("mancha", *[mancha(k) for k in (0, 1, 2)])
	guardar("tinta", sombreada(mascara(15, 15, lambda d: ovalo(d, 7.5, 7.5, 6.8, 6.2)), TINTA))
	guardar("lazo", lazo())
	guardar("tentaculo", *[tentaculo(k) for k in (0, 1.5, 3)])
	guardar("trompa", trompa())
	guardar("burbuja", burbuja(9))
	guardar("esfera", burbuja(17))
	guardar("chorro", burbuja(13))
	guardar("polvo", *[polvo(t) for t in (0, 0.5, 1)])
	guardar("brillo", *[brillo(r) for r in (3, 6)])
	guardar("rayo", rayo())
	guardar("aurora", *[aurora(k) for k in (0, 0.8, 1.6)])
	guardar("meneo", meneo())
	guardar("mira", mira())
	guardar("lava", llama(LAVA, 13))
	for nombre, tonos in (("hoja", HOJA), ("hoja_otono", OTONO)):
		guardar(nombre, sombreada(mascara(14, 10, lambda d: poli(d, curva([(0.6 + 12.8 * t, 8 - 5 * math.sin(t * 1.9)) for t in (i / 12 for i in range(13))], lambda t: 3.4 * math.sin(math.pi * t) + 0.3))), tonos))
