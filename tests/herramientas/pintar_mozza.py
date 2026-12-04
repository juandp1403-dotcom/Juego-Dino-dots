"""Mozza en el río de la pantalla de carga: nada, salta, cae al agua y se asoma a saludar.

Uso (desde la raíz del proyecto):
    python tests/herramientas/pintar_mozza.py ["C:/Users/ASUS/Pictures/Imagenes Dino-dots"]
Con la carpeta, vuelve a sacar las poses de la imagen del autor (despliegue/mozza_poses.png).
Salida: despliegue/web/mozza.png (animada, con transparencia). Va sobre carga.png, desde ORIGEN.
"""
import math
import sys
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from pintar_carga import AGUA, ESPUMA
from referencias import PREFIJO, nativa, piezas

RAIZ = Path(__file__).resolve().parents[2]
POSES = RAIZ / "despliegue/mozza_poses.png"
SALIDA = RAIZ / "despliegue/web/mozza.png"
IMAGEN = "dxupefdxupefdxup.jpg"
# Zona de carga.png que ocupa la animación, y la superficie del agua en ella.
ORIGEN, TAMANO = (64, 72), (300, 128)
AGUA_Y = 183 - ORIGEN[1]
MILISEGUNDOS = 90
# recorte en la imagen, fila de la superficie (en la imagen)
RECORTES = {"nada": ((5, 24, 101, 78), 62), "salta": ((111, 14, 189, 81), 81), "charco": ((118, 86, 190, 96), 91),
	"cae": ((16, 100, 90, 187), 178), "saluda": ((116, 127, 185, 181), 168)}
AZULES = [((32, 112, 192), AGUA[2]), ((46, 126, 204), AGUA[1]), ((76, 152, 222), AGUA[0])]
ALETA = (119, 148, 137, 169)   # la que saluda; gira en su esquina de abajo a la derecha


def importar(carpeta: Path) -> None:
	a = nativa(carpeta / (PREFIJO + IMAGEN), 10.24)
	h, w = a.shape[:2]
	mayor, menor = a.max(2).astype(int), a.min(2).astype(int)
	gris = (mayor - menor <= 14) & (mayor >= 95) & (mayor <= 240)   # los cuadros; la espuma es más blanca
	fondo = np.zeros((h, w), bool)
	cola = deque([(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0, h - 1)])
	while cola:
		y, x = cola.popleft()
		if 0 <= y < h and 0 <= x < w and gris[y, x] and not fondo[y, x]:
			fondo[y, x] = True
			cola.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
	a[170:181, 116:140][(gris & ~fondo)[170:181, 116:140]] = AZULES[1][0]   # un hueco entre el cuerpo y el agua
	Image.fromarray(np.dstack([a, ~fondo * 255]).astype(np.uint8)).save(POSES, optimize=True)


def capas(nombre: str) -> tuple:
	"""(cuerpo, agua) de una pose, del tamaño del recorte, y la fila de la superficie."""
	(x0, y0, x1, y1), linea = RECORTES[nombre]
	a = np.array(Image.open(POSES).convert("RGBA"))
	if nombre == "saluda":
		ax0, ay0, ax1, ay1 = ALETA
		a[ay0:ay1, ax0:ax1][:, :, 3] = 0   # va aparte
	a = a[y0:y1, x0:x1]
	es_agua = np.zeros(a.shape[:2], bool)
	visibles = piezas(a[..., 3] > 0)
	grande = max(visibles, key=len)
	for pieza in visibles:
		if pieza is not grande or nombre == "charco":
			for p in pieza:
				es_agua[p] = True
	color = a[..., :3].astype(int)
	azul = np.min([np.abs(color - c).sum(2) for c, _ in AZULES], axis=0) < 42
	claro = color.min(2) >= 185
	y, x = np.mgrid[y0:y1, x0:x1]
	if nombre == "cae":   # la espuma que rodea el hocico
		es_agua |= (y >= 158) & ((x < 29.5 + (y - 158) * 0.25) | (x > 57.5 - (y - 158) * 0.6))
		es_agua |= (y >= 177) | ((y >= 173) & (color.min(2) >= 200))
	else:
		es_agua |= ((y >= linea - 4) & (azul | (claro & (color[..., 2] >= color[..., 0] + 4)))) | (y >= linea + 4)
	es_agua &= a[..., 3] > 0
	for c, nuevo in AZULES:
		cerca = es_agua & (np.abs(color - c).sum(2) == np.min([np.abs(color - d).sum(2) for d, _ in AZULES], axis=0)) & (color.min(2) < 120)
		a[cerca, :3] = nuevo
	palido = es_agua & (color.min(2) >= 120) & (color.min(2) < 235)
	a[palido, :3] = ESPUMA
	cuerpo, agua = a.copy(), a.copy()
	cuerpo[es_agua, 3] = 0
	agua[~es_agua, 3] = 0
	# El cuerpo sigue un poco bajo el agua, para que no se abra un hueco al subir.
	for x in range(a.shape[1]):
		filas = np.where(cuerpo[:, x, 3] > 0)[0]
		if nombre in ("nada", "saluda") and len(filas) and es_agua[min(filas[-1] + 1, a.shape[0] - 1), x]:
			cuerpo[filas[-1] + 1:filas[-1] + 5, x] = cuerpo[filas[-1], x]
	return Image.fromarray(cuerpo), Image.fromarray(agua), linea - y0


def aleta(grados: float) -> tuple:
	"""La aleta girada, con píxeles enteros, y su eje."""
	a = np.array(Image.open(POSES).convert("RGBA").crop(ALETA))
	a[17:, :14, 3] = 0   # los anillos del agua
	pieza = Image.fromarray(a)
	lado = 48
	lienzo = Image.new("RGBA", (lado, lado))
	lienzo.paste(pieza, (lado // 2 - pieza.width + 2, lado // 2 - pieza.height + 6))
	grande = lienzo.resize((lado * 8, lado * 8), Image.NEAREST).rotate(grados, Image.NEAREST)
	return grande.resize((lado, lado), Image.NEAREST), (lado // 2, lado // 2)


class Cuadro:
	def __init__(self):
		self.img = Image.new("RGBA", TAMANO)

	def poner(self, capa: Image.Image, x: float, y: float, hundir: bool = False) -> None:
		"""Esquina en (x, y). `hundir`: lo que queda bajo la superficie no se ve."""
		lienzo = Image.new("RGBA", TAMANO)
		lienzo.paste(capa, (round(x), round(y)))
		if hundir:
			lienzo.paste((0, 0, 0, 0), (0, AGUA_Y + 2, TAMANO[0], TAMANO[1]))
		self.img.alpha_composite(lienzo)


def recorte_animado(agua: Image.Image, f: int) -> Image.Image:
	"""El agua se mueve: cada fila va y viene un píxel."""
	a = np.array(agua)
	for y in range(a.shape[0]):
		a[y] = np.roll(a[y], round(math.sin(f * 0.9 + y * 0.8)), axis=0)
	return Image.fromarray(a)


def anillos(c: Cuadro, x: float, t: float) -> None:
	"""Ondas que se abren donde entró o salió (t de 0 a 1)."""
	px = c.img.load()
	for radio in (6 + t * 30, t * 20):
		for i in range(90):
			a = i / 90 * math.tau
			if math.sin(i * 1.7 + radio) > t * 1.6 - 0.8:
				px[round(x + math.cos(a) * radio), round(AGUA_Y + 4 + math.sin(a) * radio * 0.2)] = (*ESPUMA, 255)


def gotas(c: Cuadro, x: float, t: float, semilla: int) -> None:
	rng = np.random.default_rng(semilla)
	px = c.img.load()
	for vx, vy in zip(rng.uniform(-26, 26, 16), rng.uniform(18, 46, 16)):
		gx, gy = round(x + vx * t), round(AGUA_Y - vy * t + 46 * t * t)
		if gy < AGUA_Y:
			px[gx, gy] = (255, 255, 255, 255)
			px[gx, gy + 1] = (*AGUA[0], 255)


def animar() -> list:
	cuadros = []
	nada, agua_nada, l_nada = capas("nada")
	salta = capas("salta")[0]
	cae, agua_cae, l_cae = capas("cae")
	saluda, agua_saluda, l_saluda = capas("saluda")

	def nuevo() -> Cuadro:
		c = Cuadro()
		cuadros.append(c)
		return c

	# Nada hacia la izquierda: asoma, avanza y se sumerge para tomar impulso.
	total = 30
	for f in range(total):
		c = nuevo()
		x = 200 - f * 5
		hondo = max(0, 4 - f) * 10 + max(0, f - (total - 4)) * 10
		sube = round(1.4 * math.sin(f * 0.75))
		c.poner(nada, x, AGUA_Y - l_nada + hondo + sube, True)
		if hondo < 30:
			c.poner(recorte_animado(agua_nada, f), x, AGUA_Y - l_nada)
	# Salta en arco y cae de cabeza.
	x0, x1, alto, pasos = 104, 46, 74, 15
	for f in range(pasos):
		c = nuevo()
		t = f / (pasos - 1)
		x = x0 + (x1 - x0) * t
		y = AGUA_Y - alto * 4 * t * (1 - t)   # el centro del cuerpo
		if t < 0.6:
			c.poner(salta, x - salta.width / 2, y - salta.height / 2, True)
		else:
			c.poner(cae, x - cae.width / 2, y - l_cae / 2, True)
			if y + l_cae / 2 > AGUA_Y:
				c.poner(recorte_animado(agua_cae, f), x1 - cae.width / 2, AGUA_Y - l_cae)
		if f < 9:
			anillos(c, x0 - 8, f / 9)
			gotas(c, x0 - 14, f / 9, 3)
	for f in range(5):
		c = nuevo()
		c.poner(cae, x1 - cae.width / 2, AGUA_Y - l_cae / 2 + (f + 1) * 9, True)
		if f < 5:
			c.poner(recorte_animado(agua_cae, f), x1 - cae.width / 2, AGUA_Y - l_cae)
		gotas(c, x1 - 8, f / 9 + 0.1, 5)
	for f in range(7):
		anillos(nuevo(), x1 - 6, f / 7)
	# Se asoma y saluda.
	asoma, saludo = 5, 26
	for f in range(asoma * 2 + saludo):
		c = nuevo()
		hondo = max(0, asoma - f, f - asoma - saludo + 1) * 9
		x, y = 54 - saluda.width / 2, AGUA_Y - l_saluda + hondo + round(0.7 * math.sin(f * 0.5))
		giro = -34 * (0.5 - 0.5 * math.cos((f - asoma) * math.tau / 6)) if asoma <= f < asoma + saludo - 2 else 0
		pieza, (ex, ey) = aleta(giro)
		rx, ry = ALETA[2] - 2 - RECORTES["saluda"][0][0], ALETA[3] - 6 - RECORTES["saluda"][0][1]
		if hondo < 36:   # el agua de debajo tapa el reflejo del volcán
			ImageDraw.Draw(c.img).ellipse([30, AGUA_Y - 3, 80, AGUA_Y + 7], fill=(*AGUA[3], 255))
		c.poner(pieza, x + rx - ex, y + ry - ey, True)
		c.poner(saluda, x, y, True)
		if hondo < 36:
			c.poner(recorte_animado(agua_saluda, f), x, AGUA_Y - l_saluda)
	for f in range(8):
		anillos(nuevo(), 52, f / 8)
	for f in range(5):
		nuevo()
	return [c.img for c in cuadros]


if __name__ == "__main__":
	if len(sys.argv) > 1:
		importar(Path(sys.argv[1]))
	cuadros = animar()
	# Pocos colores, los mismos en todos: pesa la mitad. El último es el transparente.
	muestra = Image.new("RGB", (TAMANO[0], TAMANO[1] * 5))
	for i, n in enumerate((10, 34, 41, 60, 70)):
		muestra.paste(cuadros[n], (0, i * TAMANO[1]), cuadros[n])
	paleta = muestra.quantize(47, dither=Image.Dither.NONE)
	for i, img in enumerate(cuadros):
		p = img.convert("RGB").quantize(palette=paleta, dither=Image.Dither.NONE)
		p.paste(47, (0, 0), img.getchannel("A").point(lambda v: 255 - v))
		p.putpalette(paleta.getpalette()[:141] + [0, 0, 0])
		cuadros[i] = p
	cuadros[0].save(SALIDA, save_all=True, append_images=cuadros[1:], duration=MILISEGUNDOS, loop=0, transparency=bytes([255] * 47 + [0]), optimize=True)
	print("mozza.png", TAMANO, len(cuadros), "cuadros,", SALIDA.stat().st_size // 1024, "KB")
