"""Recorta los objetos del mapa de las imágenes de referencia del autor (2026-12-02).

Uso (desde la raíz del proyecto):
    python tests/herramientas/importar_arte_mapas.py "C:/Users/ASUS/Pictures/Imagenes Dino-dots"

Las referencias son pantallas de 240x160 ampliadas unas 5.24 veces. Se reducen a su tamaño
nativo, se recorta cada objeto y se le quita el césped: un relleno desde los bordes del recorte
que solo avanza por verdes y se detiene en el contorno oscuro del objeto.
Los originales NO se copian al repositorio. Salida: assets/sprites/mapas/objetos/<nombre>.png
        assets/sprites/mapas/nivel_0_prado.png y nivel_1_guanaco.png (las pantallas sin los personajes)
        assets/sprites/mapas/efectos/ (llamas, dinos pequeños y piedra del cara o cruz del Nivel 3)
        assets/sprites/ui/titulo_fondo.png (paisaje de la pantalla de título, sin la interfaz)
"""
import random
import sys
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import pintar_mapas
from referencias import a_la_mitad, nativa, piezas

RAIZ = Path(__file__).resolve().parents[2]
SALIDA = RAIZ / "assets/sprites/mapas/objetos"
ANCHO, ALTO = 240, 160
COLORES = 40
CUADROS_LAVA = 8
IMAGENES = {
	"prado": "Gemini_Generated_Image_s7j3q9s7j3q9s7j3.jpg",
	"aldea": "Gemini_Generated_Image_ndyc9tndyc9tndyc.jpg",
}
LADERA = "Gemini_Generated_Image_k9znw9k9znw9k9zn.jpg"   # guía de color del Nivel 3 (celdas de 7.5)
# Objetos de la ladera: recorte en sus píxeles nativos (320x238).
OBJETOS_LADERA = {
	"arbusto_quemado": (83, 158, 102, 180),
	"pasto_verde": (95, 180, 106, 190),
	"pasto_verde_2": (24, 166, 42, 175),
	"hoguera": (106, 28, 136, 60),
	"tronco_ardiendo": (178, 3, 205, 47),
	"charca_azul": (25, 168, 98, 212),
}
# Cueva y cima: mis mapas retocados por el autor. (imagen, celda x, celda y, desfase y, desfase x, última fila que
# no tapa la caja de texto, personajes que hay que quitar)
RETOQUES = {
	"Nivel4Cueva": ("Gemini_Generated_Image_ysdqhnysdqhnysdq.jpg", 10.67, 10.28, -1, 2, 158, [(108, 0, 146, 30)]),
	"Nivel5Cima": ("Gemini_Generated_Image_ysdqhnysdqhnysdq (1).jpg", 10.95, 10.47, -1, -1, 109,
		[(24, 22, 72, 64), (168, 22, 218, 64), (110, 50, 130, 112)]),
}
TITULO = "Gemini_Generated_Image_unto05unto05unto.jpg"
# nombre: (imagen, recorte en píxeles nativos, opciones)
#   "islas": True conserva las piezas sueltas (huesos separados).
#   "silueta": polígono (píxeles nativos) que nunca se borra, para las copas verdes.
OBJETOS = {
	"arbol": ("prado", (174, 18, 194, 48), {"silueta": [
		(181, 18), (186, 18), (189, 20), (191, 23), (191, 34), (187, 37), (180, 37), (176, 34), (176, 23), (178, 20)]}),
	"roble": ("prado", (190, 99, 224, 144), {"silueta": [
		(202, 102), (207, 101), (215, 102), (219, 104), (221, 108), (223, 116), (223, 122), (221, 126), (216, 129),
		(203, 130), (198, 130), (196, 127), (192, 122), (191, 119), (192, 112), (195, 108), (197, 105)]}),
	"roca": ("prado", (158, 110, 178, 128), {}),
	"rocas": ("prado", (190, 45, 209, 60), {}),
	"craneo": ("prado", (30, 46, 50, 66), {}),
	"costillas": ("prado", (207, 64, 224, 80), {"islas": True}),
	"arbusto": ("prado", (207, 48, 224, 64), {}),
	"esqueleto_bolsa": ("prado", (128, 70, 162, 98), {}),
	"tienda": ("aldea", (31, 47, 63, 82), {}),
	"fogata": ("aldea", (62, 110, 82, 130), {}),
	"cartel": ("aldea", (128, 16, 146, 33), {}),
	"roca_grande": ("aldea", (152, 110, 176, 129), {}),
	"mata": ("aldea", (30, 96, 49, 114), {"silueta": [
		(37, 98), (41, 98), (44, 101), (46, 105), (46, 108), (44, 112), (33, 112), (31, 108), (32, 104), (34, 100)]}),
}


def reducir(ruta: Path) -> Image.Image:
	"""Los píxeles originales de la pantalla, encajados en las casillas de 16 px (240x160)."""
	img = nativa(ruta, Image.open(ruta).width / 238.95)
	img = np.pad(img, ((0, 0), (1, 2), (0, 0)), mode="edge")[:ALTO, :ANCHO]
	return Image.fromarray(img)


def rellenar(img: Image.Image, caja: tuple, casilla: tuple) -> None:
	"""Tapa una zona repitiendo el pasto de una casilla (el dibujo del pasto se repite cada 16 px)."""
	x0, y0, x1, y1 = caja
	for y in range(y0, y1):
		for x in range(x0, x1):
			img.putpixel((x, y), img.getpixel((casilla[0] * 16 + x % 16, casilla[1] * 16 + y % 16)))


def copiar(img: Image.Image, caja: tuple, dx: int, dy: int) -> None:
	x0, y0, x1, y1 = caja
	img.paste(img.crop((x0 + dx, y0 + dy, x1 + dx, y1 + dy)), (x0, y0))


def fondo_prado(img: Image.Image) -> Image.Image:
	img = img.copy()
	copiar(img, (112, 62, 128, 98), 0, -36)       # el jugador
	rellenar(img, (107, 62, 112, 98), (5, 4))
	rellenar(img, (128, 70, 162, 101), (5, 4))    # el esqueleto: es un objeto aparte
	return img


def fondo_aldea(img: Image.Image) -> Image.Image:
	img = img.copy()
	copiar(img, (106, 9, 128, 39), 0, 41)         # Steller
	rellenar(img, (128, 16, 147, 34), (9, 3))     # el cartel: es un objeto aparte
	rellenar(img, (62, 49, 80, 84), (5, 4))       # Arthur
	rellenar(img, (55, 49, 62, 64), (5, 4))
	rellenar(img, (159, 56, 176, 84), (9, 3))     # Josefina
	copiar(img, (107, 88, 128, 97), -21, 0)       # el jugador, sobre el cruce de caminos
	copiar(img, (107, 97, 128, 119), 0, 24)
	return img


def es_cesped(c: tuple) -> bool:
	r, g, b = c[:3]
	brillo = (r * 3 + g * 6 + b) / 10
	return (brillo > 50 and g > r + 6 and g > b + 12) or (brillo > 34 and g > r + 14)


def es_resplandor(c: tuple) -> bool:
	"""Césped iluminado por la fogata (ocre verdoso)."""
	r, g, b = c[:3]
	return g > 95 and r < 190 and b < 70 and g > r * 0.75


def quitar_cesped(img: Image.Image, fondo=es_cesped, protegidos: Image.Image = None) -> Image.Image:
	img = img.convert("RGBA")
	w, h = img.size
	cola = deque((x, y) for x in range(w) for y in range(h) if x in (0, w - 1) or y in (0, h - 1))
	vistos = set()
	while cola:
		x, y = cola.popleft()
		if (x, y) in vistos or not (0 <= x < w and 0 <= y < h) or not fondo(img.getpixel((x, y))) 				or (protegidos and protegidos.getpixel((x, y))):
			continue
		vistos.add((x, y))
		cola.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
	for p in vistos:
		img.putpixel(p, (0, 0, 0, 0))
	return img


def pieza_principal(img: Image.Image) -> Image.Image:
	"""Deja solo la pieza conectada más grande (quita flores, matas y bordes vecinos)."""
	w, h = img.size
	vistos, mejor = set(), []
	for inicio in ((x, y) for y in range(h) for x in range(w)):
		if inicio in vistos or img.getpixel(inicio)[3] == 0:
			continue
		pieza, cola = [], deque([inicio])
		vistos.add(inicio)
		while cola:
			x, y = cola.popleft()
			pieza.append((x, y))
			for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
				q = (x + dx, y + dy)
				if 0 <= q[0] < w and 0 <= q[1] < h and q not in vistos and img.getpixel(q)[3]:
					vistos.add(q)
					cola.append(q)
		if len(pieza) > len(mejor):
			mejor = pieza
	salida = Image.new("RGBA", img.size, (0, 0, 0, 0))
	for p in mejor:
		salida.putpixel(p, img.getpixel(p))
	return salida


def pocos_colores(img: Image.Image) -> Image.Image:
	alfa = img.getchannel("A")
	plana = img.convert("RGB").quantize(COLORES, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGBA")
	plana.putalpha(alfa)
	limpia = Image.new("RGBA", img.size, (0, 0, 0, 0))
	limpia.paste(plana, (0, 0), alfa)
	return limpia


def fondo_titulo(ref: Image.Image) -> Image.Image:
	"""El paisaje del título sin textos, paneles ni teclas: cielo y prado se rehacen y el
	volcán, los montes, las nubes y los dos neandertales salen de la referencia."""
	img = Image.new("RGB", (ANCHO, ALTO))
	d = ImageDraw.Draw(img)
	for y in range(ALTO):   # cielo: el color de cada fila en zonas sin dibujo
		columnas = (22, 24, 26, 28, 30, 32) if y > 42 else (36, 38, 40, 42, 44, 46)
		franja = min(y // 10 * 10 + 5, 66)   # el cielo va en franjas de 10 px
		fila = sorted(ref.getpixel((x, franja)) for x in columnas)
		d.line([0, y, ANCHO, y], fill=fila[3])
	for caja in [(0, 12, 36, 30), (197, 9, 240, 29)]:   # nubes
		img.paste(ref.crop(caja), caja[:2])
	paisaje = ref.crop((0, 46, 126, 112))
	for x in range(126, ANCHO, 26):   # detrás del menú: los montes de la izquierda, en espejo
		trozo = ref.crop((100, 60, 126, 112))
		img.paste(trozo if (x - 126) // 26 % 2 else trozo.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (x, 60))
	img.paste(paisaje, (0, 46))
	for y in range(44, 53):   # sin el humo pintado: se anima en el juego
		d.line([46, y, 64, y], fill=img.getpixel((70, y)))
	img.paste(ref.crop((44, 53, 64, 56)), (44, 53))
	prado = ref.getpixel((110, 134))
	d.rectangle([0, 111, ANCHO, ALTO], fill=prado)
	rng = random.Random(3)
	for y in range(111, ALTO):
		t = (y - 108) / 52
		izq, der = round(55 - 21 * t), round(71 - 8 * t)
		d.line([izq, y, der, y], fill=ref.getpixel((56, 135)))
		img.putpixel((izq - (y % 3 == 0), y), (0x93, 0x8A, 0x40))
		img.putpixel((der + (y % 4 < 2), y), (0xA8, 0xB0, 0x48))
	for i in range(90):
		x, y = rng.randrange(2, 238), rng.randrange(113, 158)
		if img.getpixel((x, y)) == prado and img.getpixel((x + 1, y)) == prado:
			img.putpixel((x, y), (0xA4, 0xA6, 0x4A))
			img.putpixel((x - 1, y + 1), (0x6C, 0x72, 0x2E))
			img.putpixel((x + 1, y + 1), (0x6C, 0x72, 0x2E))
	return img.quantize(160, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")


def objetos_ladera(ruta: Path) -> None:
	"""Objetos de la guía de color: se quita la tierra y la roca que los rodea."""
	img = Image.fromarray(nativa(ruta, 7.5))

	def es_tierra(c: tuple) -> bool:
		r, g, b = c[:3]
		return r > 62 and r >= g + 8 and g > b - 6 and r - b < 120 and r < 215

	for nombre, caja in OBJETOS_LADERA.items():
		objeto = img.crop(caja).convert("RGBA")
		if nombre.startswith("pasto"):
			for y in range(objeto.height):
				for x in range(objeto.width):
					r, g, b, _a = objeto.getpixel((x, y))
					if not (g > r - 4 and g > b + 18):
						objeto.putpixel((x, y), (0, 0, 0, 0))
		elif nombre == "charca_azul":
			objeto = pieza_principal(quitar_cesped(objeto, lambda c: es_tierra(c) and c[0] > 112 or c[1] > c[0] - 12 and c[1] > c[2] + 15))
		else:
			objeto = pieza_principal(quitar_cesped(objeto, es_tierra))
		objeto = objeto.crop(objeto.getbbox())
		if objeto.width > 20:   # la guía mide 320 de ancho y el juego 240
			objeto = objeto.resize((round(objeto.width * 0.75), round(objeto.height * 0.75)), Image.Resampling.NEAREST)
		objeto.save(SALIDA / (nombre + ".png"))


def retocar(nombre: str, escena: str, mapa: list, carpeta: Path) -> None:
	"""Fondo con los píxeles de la referencia; debajo de los personajes y del texto queda el mapa pintado."""
	archivo, celda_x, celda_y, dy, dx, ultima, personajes = RETOQUES[nombre]
	base = np.array(pintar_mapas.pintar(nombre, mapa)).astype(int)
	lava = pintar_mapas.pintar_lava()[:, :ANCHO].astype(int)
	hueco = base[..., 3] == 0
	mio = np.where(hueco[..., None], lava, base[..., :3])
	ref = nativa(carpeta / archivo, celda_x, celda_y).astype(int)
	yy, xx = np.mgrid[0:ALTO, 0:ANCHO]
	ry, rx = yy + dy, xx + dx
	valido = (ry >= 0) & (ry < ref.shape[0]) & (rx >= 0) & (rx < ref.shape[1]) & (yy <= ultima)
	for x0, y0, x1, y1 in personajes:
		valido[y0:y1, x0:x1] = False
	suyo = ref[ry.clip(0, ref.shape[0] - 1), rx.clip(0, ref.shape[1] - 1)]
	# Los colores del mapa pintado se ajustan a los de la referencia donde se ven los dos.
	for c in range(3):
		x, y = mio[valido & ~hueco][:, c], suyo[valido & ~hueco][:, c]
		cerca = np.abs(x - y) < 40
		a, b = np.polyfit(x[cerca], y[cerca], 1)
		mio[..., c] = np.where(hueco, mio[..., c], (mio[..., c] * a + b).clip(0, 255))
	img = np.where(valido[..., None], suyo, mio)

	r, g, b = (img[..., i] for i in range(3))
	ardiente = (r > 125) & (r - b > 95) & (r - g > 20) | (r > 215) & (g > 150) & (b < 140)
	pozo = np.array(Image.fromarray(hueco).convert("L").filter(ImageFilter.MaxFilter(11))) > 0
	liquido = np.zeros((ALTO, ANCHO), dtype=bool)
	for pieza in piezas(ardiente & pozo):
		if len(pieza) > 60:
			liquido[tuple(zip(*pieza))] = True
	if nombre == "Nivel5Cima":
		liquido |= hueco & pozo & (r + g + b > 170)
	liquido = np.array(Image.fromarray(liquido).convert("L").filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))) > 0   # el vapor también
	chispas = np.zeros_like(liquido)   # sueltas por el suelo: en el juego se mueven
	for pieza in piezas(ardiente & ~liquido):
		if len(pieza) <= 5:
			chispas[tuple(zip(*pieza))] = True
	img[chispas] = mio[chispas]

	# Lava animada: los mismos píxeles, que ondulan en bucle.
	fuente = img.copy()
	ys, xs = np.nonzero(liquido)
	orilla = pintar_mapas.distancia(np.pad(liquido, 16), 8)[16:-16, 16:-16]
	for y, x in zip(*np.nonzero((orilla > 0) & (orilla < 8))):
		i = np.argmin((ys - y) ** 2 + (xs - x) ** 2)
		fuente[y, x] = img[ys[i], xs[i]]
	tira = np.zeros((ALTO, ANCHO * CUADROS_LAVA, 3), dtype=np.uint8)
	for i in range(CUADROS_LAVA):
		t = 2 * np.pi * i / CUADROS_LAVA
		sy = np.rint(yy + 1.6 * np.sin(t + xx / 9.0)).astype(int).clip(0, ALTO - 1)
		sx = np.rint(xx + 1.6 * np.cos(t + yy / 7.0)).astype(int).clip(0, ANCHO - 1)
		tira[:, i * ANCHO:(i + 1) * ANCHO] = fuente[sy, sx]
	Image.fromarray(tira).save(SALIDA.parent / "efectos" / ("lava_%s.png" % escena))
	img = np.dstack([img, np.where(liquido, 0, 255)])
	img[liquido] = 0
	Image.fromarray(img.astype(np.uint8)).save(SALIDA.parent / (escena + ".png"))


def efectos() -> None:
	"""Llamas (4 cuadros de 12x16) con los píxeles de la fogata, dinos a la mitad y la piedra."""
	destino = SALIDA.parent / "efectos"
	destino.mkdir(parents=True, exist_ok=True)
	fogata = Image.open(SALIDA / "fogata.png").convert("RGBA")
	llama = Image.new("RGBA", fogata.size, (0, 0, 0, 0))
	for y in range(fogata.height):
		for x in range(fogata.width):
			r, g, b, a = fogata.getpixel((x, y))
			if a and x > 2 and (r > 190 and r - b > 120 or r > 235 and g > 215):
				llama.putpixel((x, y), (r, g, b, 255))
	llama = pieza_principal(llama)
	llama = llama.crop(llama.getbbox())
	alta = llama.resize((llama.width, llama.height + 3), Image.Resampling.NEAREST)
	espejo = Image.Transpose.FLIP_LEFT_RIGHT
	tira = Image.new("RGBA", (48, 16), (0, 0, 0, 0))
	for i, img in enumerate((llama, alta, llama.transpose(espejo), alta.transpose(espejo))):
		tira.paste(img, (i * 12 + (12 - img.width) // 2, 16 - img.height), img)
	tira.save(destino / "llama.png")

	for dino in ("dracobeast", "saberbeast", "mamuthus", "arctodus"):
		grande = np.array(Image.open(RAIZ / "assets/sprites/dinos" / (dino + ".png")).convert("RGBA"))
		Image.fromarray(a_la_mitad(grande)).save(destino / (dino + ".png"))

	# Piedra del cara o cruz: la roca de la referencia de frente, de canto y por detrás (3 cuadros de 16x16).
	roca = Image.open(SALIDA / "roca.png").convert("RGBA")
	canto = roca.resize((roca.width, 6), Image.Resampling.NEAREST)
	marcas = {
		0: ["KK..KK", "KK..KK", "......", "K....K", "KK..KK", ".KKKK."],
		2: ["KK..KK", "KKKKKK", ".KKKK.", ".KKKK.", "KKKKKK", "KK..KK"],
	}
	piedra = Image.new("RGBA", (48, 16), (0, 0, 0, 0))
	for i, img in enumerate((roca, canto, roca)):
		x0, y0 = i * 16 + (16 - img.width) // 2, (16 - img.height) // 2
		piedra.paste(img, (x0, y0), img)
		for y, fila in enumerate(marcas.get(i, [])):
			for x, c in enumerate(fila):
				if c == "K":
					piedra.putpixel((i * 16 + 5 + x, 5 + y), (40, 28, 24, 255))
	piedra.save(destino / "piedra.png")


def main(carpeta: Path) -> None:
	titulo = fondo_titulo(reducir(carpeta / TITULO))
	titulo.save(RAIZ / "assets/sprites/ui/titulo_fondo.png")

	SALIDA.mkdir(parents=True, exist_ok=True)
	nativas = {clave: reducir(carpeta / archivo) for clave, archivo in IMAGENES.items()}
	fondo_prado(nativas["prado"]).save(SALIDA.parent / "nivel_0_prado.png")
	fondo_aldea(nativas["aldea"]).save(SALIDA.parent / "nivel_1_guanaco.png")
	for nombre, (imagen, caja, opciones) in OBJETOS.items():
		fondo = (lambda c: es_cesped(c) or es_resplandor(c)) if nombre == "fogata" else es_cesped
		protegidos = None
		if "silueta" in opciones:
			protegidos = Image.new("1", (caja[2] - caja[0], caja[3] - caja[1]))
			ImageDraw.Draw(protegidos).polygon([(x - caja[0], y - caja[1]) for x, y in opciones["silueta"]], fill=1)
		objeto = quitar_cesped(nativas[imagen].crop(caja), fondo, protegidos)
		if not opciones.get("islas"):
			objeto = pieza_principal(objeto)
		objeto = pocos_colores(objeto)
		objeto = objeto.crop(objeto.getbbox())
		objeto.save(SALIDA / (nombre + ".png"))
		print("%-16s %dx%d" % (nombre, *objeto.size))
	objetos_ladera(carpeta / LADERA)
	efectos()
	for nombre, escena, mapa in pintar_mapas.leer_niveles():
		if nombre in RETOQUES:
			retocar(nombre, escena, mapa, carpeta)


if __name__ == "__main__":
	main(Path(sys.argv[1]))
