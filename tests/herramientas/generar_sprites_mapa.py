"""Genera los sprites del mapa (pixel art original, paleta ocre del GDD 6).

Uso (desde la raíz del proyecto):  python tests/herramientas/generar_sprites_mapa.py
Salida:
  assets/sprites/tiles/prado.png            atlas de casillas 16x16 (8 columnas x 6 filas)
                                            filas 0-1: casillas sueltas (ver CASILLAS)
                                            filas 2-3: camino con bordes (16 variantes)
                                            filas 4-5: agua con orilla (16 variantes)
  assets/sprites/tiles/esqueleto_bolsa.png  esqueleto humano con la bolsa (32x20)
  assets/sprites/personajes/hombre.png      jugador: 3 cuadros x 4 direcciones de 16x32
  assets/sprites/personajes/mujer.png       (filas: abajo, arriba, izquierda, derecha;
                                             columnas: quieto, paso A, paso B)
Variantes con bordes: índice = máscara de vecinos del mismo tipo (N=1, E=2, S=4, O=8).
Los personajes siguen la guía de diseño del autor (imágenes de Gemini) con proporciones
de RPG de GBA: cabeza grande, cuerpo corto (unos 22 px de alto en una celda de 16x32).
"""
import random
from pathlib import Path
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
T = 16
COLUMNAS_ATLAS = 8

# Paleta base del GDD (sección 6) y tonos derivados.
CONTORNO = (0x2B, 0x1D, 0x12, 255)
PASTO = (0x8C, 0x8A, 0x3E, 255)
PASTO_OSCURO = (0x6E, 0x6C, 0x2E, 255)
PASTO_CLARO = (0xA8, 0xA4, 0x50, 255)
SOMBRA_VEG = (0x4A, 0x52, 0x26, 255)
VEG_MEDIA = (0x62, 0x6B, 0x30, 255)
VEG_CLARA = (0x80, 0x8A, 0x3C, 255)
ARENA = (0xD9, 0xB2, 0x6F, 255)
ARENA_OSCURA = (0xBE, 0x94, 0x56, 255)
ARENA_CLARA = (0xE8, 0xC8, 0x8A, 255)
TIERRA = (0x8A, 0x5A, 0x2B, 255)
TIERRA_OSCURA = (0x5A, 0x3A, 0x1E, 255)
HUESO = (0xE8, 0xD9, 0xB5, 255)
HUESO_SOMBRA = (0xB8, 0xA5, 0x7E, 255)
ROCA = (0xA8, 0x98, 0x78, 255)
ROCA_OSCURA = (0x7A, 0x6C, 0x55, 255)
AGUA = (0x5E, 0x7F, 0x78, 255)
AGUA_OSCURA = (0x48, 0x66, 0x60, 255)
AGUA_CLARA = (0x8A, 0xAC, 0xA0, 255)
TRANSPARENTE = (0, 0, 0, 0)

N, E, S, O = 1, 2, 4, 8


def rejilla(img: Image.Image, filas: list[str], paleta: dict, x0: int = 0, y0: int = 0) -> None:
	"""Pinta una rejilla de caracteres ('.' = transparente) en (x0, y0)."""
	for y, fila in enumerate(filas):
		for x, c in enumerate(fila):
			if c != ".":
				img.putpixel((x0 + x, y0 + y), paleta[c])


def comprobar(filas: list[str], ancho: int, nombre: str) -> None:
	for i, fila in enumerate(filas):
		assert len(fila) == ancho, f"{nombre}: la fila {i} mide {len(fila)} y no {ancho}: {fila!r}"


# ---------------------------------------------------------------- casillas

MATAS = [(2, 3), (9, 1), (12, 7), (5, 9), (1, 13), (10, 13), (14, 11)]


def pintar_pasto(img: Image.Image, rng: random.Random, x0: int = 0, y0: int = 0, w: int = T, h: int = T) -> None:
	"""Pasto con matitas en forma de "v" (como los prados de los RPG de GBA)."""
	d = ImageDraw.Draw(img)
	d.rectangle([x0, y0, x0 + w - 1, y0 + h - 1], fill=PASTO)
	for (mx, my) in MATAS:
		x, y = mx + rng.randint(-1, 0), my
		for px, py, color in [(x, y, PASTO_OSCURO), (x + 1, y + 1, PASTO_OSCURO), (x + 2, y, PASTO_OSCURO),
				(x + 1, y - 1, PASTO_CLARO)]:
			if 0 <= px - 0 < w and 0 <= py < h:
				img.putpixel((x0 + px, y0 + py), color)


def casilla_pasto(rng: random.Random, flores: bool = False) -> Image.Image:
	img = Image.new("RGBA", (T, T))
	pintar_pasto(img, rng)
	if flores:
		for (x, y) in [(4, 5), (11, 3), (7, 11), (13, 13)]:
			img.putpixel((x, y), HUESO)
			img.putpixel((x + 1, y), HUESO)
			img.putpixel((x, y + 1), HUESO)
			img.putpixel((x + 1, y + 1), (0xD8, 0x64, 0x2A, 255))
	return img


def casilla_con_bordes(mascara: int, rng: random.Random, base, oscuro, claro, borde_externo, linea) -> Image.Image:
	"""Casilla de camino/agua: donde el vecino no es del mismo tipo, dibuja el borde
	(una franja de pasto con orilla irregular y una línea interior)."""
	img = Image.new("RGBA", (T, T), base)
	for _ in range(10):
		img.putpixel((rng.randrange(T), rng.randrange(T)), oscuro)
	for _ in range(4):
		x, y = rng.randrange(1, T - 3), rng.randrange(1, T - 1)
		for i in range(2):
			img.putpixel((x + i, y), claro)
	d = ImageDraw.Draw(img)
	lados = {
		N: lambda k: [(i, k) for i in range(T)],
		S: lambda k: [(i, T - 1 - k) for i in range(T)],
		O: lambda k: [(k, i) for i in range(T)],
		E: lambda k: [(T - 1 - k, i) for i in range(T)],
	}
	for lado, puntos in lados.items():
		if mascara & lado:
			continue
		# Franja exterior de 2 px con dientes, y línea interior.
		for j, (x, y) in enumerate(puntos(0)):
			img.putpixel((x, y), borde_externo)
		for j, (x, y) in enumerate(puntos(1)):
			img.putpixel((x, y), borde_externo if j % 4 in (1, 2) else linea)
		for j, (x, y) in enumerate(puntos(2)):
			if j % 4 in (1, 2):
				img.putpixel((x, y), linea)
	return img


def copa(img: Image.Image, densa: bool = False) -> None:
	d = ImageDraw.Draw(img)
	if densa:
		d.rectangle([0, 0, T - 1, T - 1], fill=SOMBRA_VEG)
		for cx, cy in [(4, 4), (12, 4), (8, 11), (0, 11), (16, 11)]:
			d.ellipse([cx - 5, cy - 5, cx + 4, cy + 4], fill=VEG_MEDIA, outline=CONTORNO)
			d.ellipse([cx - 3, cy - 4, cx, cy - 1], fill=VEG_CLARA)
		return
	d.ellipse([0, 1, T - 1, T + 4], fill=VEG_MEDIA, outline=CONTORNO)
	d.ellipse([2, 3, 8, 8], fill=VEG_CLARA)
	d.ellipse([9, 7, 13, 11], fill=SOMBRA_VEG)


def casilla_arbol_copa() -> Image.Image:
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	copa(img)
	return img


def casilla_arbol_tronco() -> Image.Image:
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	d = ImageDraw.Draw(img)
	d.ellipse([-1, -12, T, 6], fill=VEG_MEDIA, outline=CONTORNO)
	d.ellipse([8, -6, 13, 3], fill=SOMBRA_VEG)
	d.rectangle([5, 5, 10, 14], fill=TIERRA, outline=CONTORNO)
	d.line([7, 7, 7, 13], fill=TIERRA_OSCURA)
	d.line([3, 15, 12, 15], fill=SOMBRA_VEG)
	return img


def casilla_copa_densa() -> Image.Image:
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	copa(img, densa=True)
	return img


def casilla_roca() -> Image.Image:
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	d = ImageDraw.Draw(img)
	d.ellipse([1, 4, 14, 15], fill=ROCA_OSCURA)
	d.ellipse([1, 2, 14, 13], fill=ROCA, outline=CONTORNO)
	d.line([4, 5, 7, 5], fill=HUESO)
	d.line([9, 9, 11, 11], fill=ROCA_OSCURA)
	return img


def casilla_arbusto() -> Image.Image:
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	d = ImageDraw.Draw(img)
	for x0 in (0, 6):
		d.ellipse([x0, 4, x0 + 9, 15], fill=VEG_MEDIA, outline=CONTORNO)
	d.ellipse([3, 1, 12, 11], fill=VEG_MEDIA, outline=CONTORNO)
	d.ellipse([5, 3, 8, 6], fill=VEG_CLARA)
	return img


COSTILLAS = [
	"................",
	"...KK......KK...",
	"..KBBK....KBBK..",
	"..KBK......KBK..",
	".KBK........KBK.",
	".KBK........KBK.",
	".KBK..KKKK..KBK.",
	"KBK..KBBBBK..KBK",
	"KBK..KBbbBK..KBK",
	"KBK...KBBK...KBK",
	"KBK...KBBK...KBK",
	"KBbK..KBBK..KbBK",
	".KBK..KBBK..KBK.",
	".KbK.KBBBBK.KbK.",
	"..K..KKKKKK..K..",
	"................",
]

CRANEO = [
	"................",
	"................",
	".....KKKKKK.....",
	"...KKBBBBBBKK...",
	"..KBBBBBBBBBBK..",
	".KBBKKBBBBBBBBK.",
	".KBKKKBBBBBBBBK.",
	".KBBKKBBBBBbBBK.",
	"KBBBBBBBBBbbBBK.",
	"KBBKBKBKBBBBBK..",
	"KBK.K.K.KBBBK...",
	".K.......KBK....",
	"..KBKBKBKBBK....",
	"...KKKKKKKK.....",
	"................",
	"................",
]

HUEVO_ROTO = [
	"................",
	"................",
	"................",
	"................",
	"................",
	"................",
	"......K.K.......",
	".....KBKBK.K....",
	"....KBBBBBKBK...",
	"....KBbBBBBBK...",
	"....KBBBBbBBK...",
	".....KBBBBBK....",
	"..KK..KKKKK..K..",
	".KBbK.......KbK.",
	"..KK.........K..",
	"................",
]


def casilla_rejilla(filas: list[str], nombre: str) -> Image.Image:
	comprobar(filas, T, nombre)
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	rejilla(img, filas, {"K": CONTORNO, "B": HUESO, "b": HUESO_SOMBRA})
	return img


def generar_atlas() -> None:
	rng = random.Random(7)
	sueltas = [
		casilla_pasto(rng),                       # 0 pasto
		casilla_pasto(rng, flores=True),          # 1 pasto con flores
		casilla_pasto(random.Random(11)),         # 2 pasto (variante)
		casilla_arbol_copa(),                     # 3 copa de árbol (bloquea)
		casilla_arbol_tronco(),                   # 4 tronco (bloquea)
		casilla_copa_densa(),                     # 5 bosque denso (bloquea)
		casilla_roca(),                           # 6 roca (bloquea)
		casilla_arbusto(),                        # 7 arbusto (bloquea)
		casilla_rejilla(COSTILLAS, "costillas"),  # 8 costillas de dino (bloquea)
		casilla_rejilla(CRANEO, "craneo"),        # 9 cráneo de dino (bloquea)
		casilla_rejilla(HUEVO_ROTO, "huevo"),     # 10 huevo roto (decorado)
	]
	atlas = Image.new("RGBA", (T * COLUMNAS_ATLAS, T * 6), TRANSPARENTE)
	for i, casilla in enumerate(sueltas):
		atlas.paste(casilla, ((i % COLUMNAS_ATLAS) * T, (i // COLUMNAS_ATLAS) * T))
	for mascara in range(16):
		camino = casilla_con_bordes(mascara, random.Random(100 + mascara), ARENA, ARENA_OSCURA, ARENA_CLARA, PASTO, PASTO_OSCURO)
		agua = casilla_con_bordes(mascara, random.Random(200 + mascara), AGUA, AGUA_OSCURA, AGUA_CLARA, ARENA_CLARA, ARENA_OSCURA)
		atlas.paste(camino, ((mascara % COLUMNAS_ATLAS) * T, (2 + mascara // COLUMNAS_ATLAS) * T))
		atlas.paste(agua, ((mascara % COLUMNAS_ATLAS) * T, (4 + mascara // COLUMNAS_ATLAS) * T))
	guardar(atlas, "assets/sprites/tiles/prado.png")


# ---------------------------------------------------------------- esqueleto

def hueso(d: ImageDraw.ImageDraw, a: tuple, b: tuple) -> None:
	d.line([a, b], fill=CONTORNO, width=4)
	d.line([a, b], fill=HUESO, width=2)


def generar_esqueleto() -> None:
	"""Esqueleto humano tendido junto a una bolsa de piel (guía: imagen del autor).
	Mide 32x20: ocupa 2 casillas y sobresale 4 px hacia arriba."""
	img = Image.new("RGBA", (32, 20), TRANSPARENTE)
	d = ImageDraw.Draw(img)
	oy = 4
	d.ellipse([2, 13 + oy, 30, 16 + oy], fill=(0x4A, 0x52, 0x26, 120))      # sombra
	# Bolsa de piel con correa, a la izquierda (debajo del brazo).
	d.ellipse([0, 4 + oy, 11, 13 + oy], fill=TIERRA, outline=CONTORNO)
	d.rectangle([2, 4 + oy, 9, 6 + oy], fill=TIERRA_OSCURA)
	d.line([1, 6 + oy, 10, 6 + oy], fill=CONTORNO)
	d.point([(4, 9 + oy), (7, 10 + oy)], fill=(0xC0, 0x8A, 0x4E, 255))
	d.arc([3, -2 + oy, 14, 8 + oy], 180, 300, fill=CONTORNO)               # correa
	hueso(d, (13, 7 + oy), (22, 9 + oy))                                     # columna
	for x in (14, 17, 20):                                                   # costillas
		hueso(d, (x, 3 + oy), (x + 1, 12 + oy))
	hueso(d, (14, 4 + oy), (8, 8 + oy))                                      # brazo sobre la bolsa
	hueso(d, (22, 8 + oy), (31, 5 + oy))                                     # piernas
	hueso(d, (22, 10 + oy), (30, 13 + oy))
	d.ellipse([20, 6 + oy, 25, 12 + oy], fill=HUESO, outline=CONTORNO)        # pelvis
	d.ellipse([9, -1 + oy, 17, 7 + oy], fill=HUESO, outline=CONTORNO)         # cráneo
	for x, y in [(11, 2), (12, 2), (14, 2), (15, 2), (13, 4)]:
		img.putpixel((x, y + oy), CONTORNO)
	guardar(img, "assets/sprites/tiles/esqueleto_bolsa.png")


# ---------------------------------------------------------------- personajes
# Celda de 16x32: cabeza (12 filas) desde la fila 10, cuerpo (6) y piernas (4).

CABEZA_H = {
	"abajo": [
		"....K.KK.K......",
		"...KHKHHKHK.K...",
		"..KHHHHHHHHKHK..",
		".KHHHHHHHHHHHHK.",
		".KHHHHhHHHHhHHK.",
		"KHHHHSSSSSSHHHHK",
		"KHHHSSSSSSSSHHHK",
		".KHSSKSSSSKSSHK.",
		".KHSSKSSSSKSSHK.",
		".KHsSSSSSSSSsHK.",
		"..KKsSSKSSSsKK..",
		"...KKssSSssKK...",
	],
	"arriba": [
		"....K.KK.K......",
		"...KHKHHKHK.K...",
		"..KHHHHHHHHKHK..",
		".KHHHHHHHHHHHHK.",
		".KHHHhHHHHhHHHK.",
		"KHHHHHHHHHHHHHHK",
		"KHHHHHHhHHHHHHHK",
		".KHHHHHHHHHHHHK.",
		".KHHHhHHHHHhHHK.",
		".KHHHHHHHHHHHHK.",
		"..KKSHHHHHHSKK..",
		"...KKSSSSSSKK...",
	],
	"izquierda": [
		".....K.KK.K.....",
		"....KHKHHKHK.K..",
		"...KHHHHHHHHKHK.",
		"..KHHHHHHHHHHHK.",
		"..KHHHHHHHhHHHHK",
		".KHSSSSHHHHHHHHK",
		".KSSSSSSHHHHHHK.",
		"KSKSSSSSSHHHHHK.",
		"KSKSSSSSSHHHHK..",
		"KSSSSSSSSSHHHK..",
		".KKsSSSSSSKHK...",
		"..KKKssSSsKK....",
	],
}

CABEZA_M = {
	"abajo": [
		".....KKKKKK.....",
		"...KKHHHHHHKK...",
		"..KHHHHHHHHHHK..",
		".KHHHHHHHhHHHHK.",
		".KHHHHHHHHHHHHK.",
		"KHHHSSSSSSSSHHHK",
		"KHHSSSSSSSSSSHHK",
		"KHHSSKSSSSKSSHHK",
		"KHHSSKSSSSKSSHHK",
		"KHHsSSSSSSSSsHHK",
		"KHHKsSSKSSSsKHHK",
		"KHHHKKssssKKHHHK",
	],
	"arriba": [
		".....KKKKKK.....",
		"...KKHHHHHHKK...",
		"..KHHHHHHHHHHK..",
		".KHHHHHHHhHHHHK.",
		".KHHHHHHHHHHHHK.",
		"KHHHHHHHHHHHHHHK",
		"KHHHHHHHhHHHHHHK",
		"KHHHHHHHHHHHHHHK",
		"KHHHHhHHHHHHHHHK",
		"KHHHHHHHHHHhHHHK",
		"KHHHHHHHHHHHHHHK",
		"KHHHHHHHHHHHHHHK",
	],
	"izquierda": [
		"......KKKKK.....",
		"....KKHHHHHKK...",
		"...KHHHHHHHHHK..",
		"..KHHHHHHHhHHHK.",
		"..KHHHHHHHHHHHHK",
		".KHSSSSHHHHHHHHK",
		".KSSSSSSHHHHHHHK",
		"KSKSSSSSSHHHHHHK",
		"KSKSSSSSSHHHHHHK",
		"KSSSSSSSSHHHHHHK",
		".KKsSSSSKHHHHHHK",
		"..KKKssKHHHHHHK.",
	],
}

CUERPO_H = {
	"abajo": [
		"...KSSLLLLdSK...",
		"..KSKLLdLLLLKSK.",
		"..KSKLLLLdLLKSK.",
		"..KsKLdLLLLdKsK.",
		"...KKLLLLdLLKK..",
		"...KLdLKKLLdLK..",
	],
	"izquierda": [
		".....KSSLLK.....",
		"....KLLLLdLK....",
		"....KSSLLLLK....",
		"....KsSLdLLK....",
		"....KKLLLLdK....",
		"....KLdLKLdK....",
	],
}

CUERPO_M = {
	"abajo": [
		".KHKSDDDDDDSKHK.",
		".KKSKDDDDDDKSKK.",
		"..KSKBBBBBBKSK..",
		"..KsKDDdDDDKsK..",
		"...KDDDDDdDDK...",
		"...KDdKDDKdDK...",
	],
	"arriba": [
		".KHHHHHHHHHHHHK.",
		".KSKHHHHHHHHKSK.",
		"..KSKBBBBBBKSK..",
		"..KsKDDDDDDKsK..",
		"...KDDDDDdDDK...",
		"...KDdKDDKdDK...",
	],
	"izquierda": [
		".....KSSKHHHHK..",
		"....KDDDDKHHHK..",
		"....KSSBBBKHK...",
		"....KsSDDDDK....",
		"....KDDDDdDK....",
		"....KDdKDdDK....",
	],
}

PIERNAS = {
	"frente": [
		[
			"....KSSKKSSK....",
			"....KSSKKSSK....",
			"...KTTK..KTTK...",
			"...KKKK..KKKK...",
		],
		[
			"....KSSKKSSK....",
			"...KTTK..KSSK...",
			"...KKKK..KTTK...",
			".........KKKK...",
		],
	],
	"lado": [
		[
			".....KSSSK......",
			".....KSSSK......",
			"....KTTTTK......",
			"....KKKKKK......",
		],
		[
			".....KSSSK......",
			"....KSKKSSK.....",
			"...KTTK.KTTK....",
			"...KKKK.KKKK....",
		],
		[
			".....KSSSK......",
			".....KSSKSK.....",
			"....KTTKKTTK....",
			"....KKKK.KKK....",
		],
	],
}

PIEL = {"S": (0xE0, 0xA8, 0x78, 255), "s": (0xB8, 0x7A, 0x50, 255), "K": CONTORNO,
		"T": (0x7A, 0x4A, 0x26, 255)}
# Hombre: pelo revuelto oscuro y túnica de piel moteada de un hombro.
PALETA_H = {**PIEL, "H": (0x3A, 0x24, 0x16, 255), "h": (0x5E, 0x3E, 0x26, 255),
			"L": (0xD0, 0x8A, 0x3A, 255), "d": (0x5A, 0x34, 0x18, 255)}
# Mujer: pelo largo castaño y vestido corto de piel clara con cinturón.
PALETA_M = {**PIEL, "H": (0x6E, 0x3E, 0x1E, 255), "h": (0x9A, 0x5E, 0x30, 255),
			"D": (0xC8, 0xA0, 0x70, 255), "d": (0x9A, 0x74, 0x48, 255), "B": (0x5A, 0x34, 0x18, 255)}


def espejo(filas: list[str]) -> list[str]:
	return [f[::-1] for f in filas]


def cuadro(cabeza: list[str], cuerpo: list[str], piernas: list[str]) -> list[str]:
	filas = ["." * T] * (32 - len(cabeza) - len(cuerpo) - len(piernas)) + cabeza + cuerpo + piernas
	comprobar(filas, T, "cuadro")
	assert len(filas) == 32, len(filas)
	return filas


def generar_personaje(nombre: str, cabezas: dict, cuerpos: dict, paleta: dict) -> None:
	cuerpo_arriba = cuerpos.get("arriba", espejo(cuerpos["abajo"]))
	frente = PIERNAS["frente"]
	direcciones = [
		(cabezas["abajo"], cuerpos["abajo"], [frente[0], frente[1], espejo(frente[1])]),
		(cabezas["arriba"], cuerpo_arriba, [frente[0], espejo(frente[1]), frente[1]]),
		(cabezas["izquierda"], cuerpos["izquierda"], PIERNAS["lado"]),
	]
	img = Image.new("RGBA", (T * 3, 32 * 4), TRANSPARENTE)
	for fila, (cabeza, cuerpo, piernas) in enumerate(direcciones):
		for col, pierna in enumerate(piernas):
			filas = cuadro(cabeza, cuerpo, pierna)
			rejilla(img, filas, paleta, col * T, fila * 32)
			if fila == 2:  # derecha = izquierda en espejo
				rejilla(img, espejo(filas), paleta, col * T, 3 * 32)
	guardar(img, f"assets/sprites/personajes/{nombre}.png")


def guardar(img: Image.Image, ruta: str) -> None:
	destino = RAIZ / ruta
	destino.parent.mkdir(parents=True, exist_ok=True)
	img.save(destino)
	print("Generado", ruta)


if __name__ == "__main__":
	generar_atlas()
	generar_esqueleto()
	generar_personaje("hombre", CABEZA_H, CUERPO_H, PALETA_H)
	generar_personaje("mujer", CABEZA_M, CUERPO_M, PALETA_M)
