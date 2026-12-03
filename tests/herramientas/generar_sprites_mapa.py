"""Genera los sprites provisionales del mapa (pixel art original, paleta ocre del GDD 6).

Uso (desde la raíz del proyecto):  python tests/herramientas/generar_sprites_mapa.py
Salida:
  assets/sprites/tiles/prado.png            atlas de casillas 16x16 (4 columnas x 3 filas)
  assets/sprites/tiles/esqueleto_bolsa.png  esqueleto humano con la bolsa (32x20)
  assets/sprites/personajes/hombre.png      jugador: 3 cuadros x 4 direcciones de 16x32
  assets/sprites/personajes/mujer.png       (filas: abajo, arriba, izquierda, derecha;
                                             columnas: quieto, paso A, paso B)
Son provisionales hasta el Hito 10 (arte definitivo).
"""
import random
from pathlib import Path
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
T = 16

# Paleta base del GDD (sección 6) y algunos tonos derivados.
CONTORNO = (0x2B, 0x1D, 0x12, 255)
PASTO = (0x8C, 0x8A, 0x3E, 255)
PASTO_OSCURO = (0x74, 0x72, 0x31, 255)
PASTO_CLARO = (0xA6, 0xA2, 0x4E, 255)
SOMBRA_VEG = (0x4A, 0x52, 0x26, 255)
VEG_MEDIA = (0x62, 0x6B, 0x30, 255)
VEG_CLARA = (0x7E, 0x86, 0x3C, 255)
ARENA = (0xD9, 0xB2, 0x6F, 255)
ARENA_OSCURA = (0xC2, 0x98, 0x58, 255)
TIERRA = (0x8A, 0x5A, 0x2B, 255)
TIERRA_OSCURA = (0x5A, 0x3A, 0x1E, 255)
HUESO = (0xE8, 0xD9, 0xB5, 255)
HUESO_SOMBRA = (0xB8, 0xA5, 0x7E, 255)
ROCA = (0xA8, 0x98, 0x78, 255)
ROCA_OSCURA = (0x7A, 0x6C, 0x55, 255)
AGUA = (0x5E, 0x7F, 0x78, 255)
AGUA_CLARA = (0x7E, 0xA0, 0x96, 255)
TRANSPARENTE = (0, 0, 0, 0)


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

def casilla_pasto(rng: random.Random, flores: bool = False) -> Image.Image:
	img = Image.new("RGBA", (T, T), PASTO)
	for _ in range(14):
		x, y = rng.randrange(T), rng.randrange(T - 1)
		img.putpixel((x, y), PASTO_OSCURO)
		img.putpixel((x, y + 1), PASTO_OSCURO)
	for _ in range(6):
		img.putpixel((rng.randrange(T), rng.randrange(T)), PASTO_CLARO)
	if flores:
		for (x, y) in [(3, 4), (11, 2), (7, 10), (13, 12), (2, 13)]:
			img.putpixel((x, y), HUESO)
			img.putpixel((x + 1, y), ARENA)
			img.putpixel((x, y + 1), ARENA_OSCURA)
	return img


def casilla_camino(rng: random.Random) -> Image.Image:
	img = Image.new("RGBA", (T, T), ARENA)
	for _ in range(12):
		img.putpixel((rng.randrange(T), rng.randrange(T)), ARENA_OSCURA)
	for _ in range(3):
		x, y = rng.randrange(1, T - 2), rng.randrange(1, T - 2)
		img.putpixel((x, y), ROCA)
		img.putpixel((x + 1, y), ROCA_OSCURA)
	return img


def copa(img: Image.Image, dy: int = 0, densa: bool = False) -> None:
	"""Copa de árbol redondeada en la casilla (sobre fondo transparente)."""
	d = ImageDraw.Draw(img)
	if densa:
		d.rectangle([0, 0 + dy, T - 1, T - 1 + dy], fill=SOMBRA_VEG)
		for cx, cy in [(4, 4), (12, 4), (8, 11), (0, 11), (16, 11)]:
			d.ellipse([cx - 5, cy - 5 + dy, cx + 4, cy + 4 + dy], fill=VEG_MEDIA, outline=CONTORNO)
			d.ellipse([cx - 3, cy - 4 + dy, cx, cy - 1 + dy], fill=VEG_CLARA)
		return
	d.ellipse([0, 1 + dy, T - 1, T + 4 + dy], fill=VEG_MEDIA, outline=CONTORNO)
	d.ellipse([2, 3 + dy, 8, 8 + dy], fill=VEG_CLARA)
	d.ellipse([9, 7 + dy, 13, 11 + dy], fill=SOMBRA_VEG)


def casilla_arbol_copa() -> Image.Image:
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	copa(img)
	return img


def casilla_arbol_tronco() -> Image.Image:
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	d = ImageDraw.Draw(img)
	d.ellipse([-1, -12, T, 6], fill=VEG_MEDIA, outline=CONTORNO)   # parte baja de la copa
	d.ellipse([8, -6, 13, 3], fill=SOMBRA_VEG)
	d.rectangle([5, 5, 10, 14], fill=TIERRA, outline=CONTORNO)
	d.line([7, 7, 7, 13], fill=TIERRA_OSCURA)
	d.line([3, 15, 12, 15], fill=SOMBRA_VEG)                     # sombra en el suelo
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


def casilla_agua(rng: random.Random) -> Image.Image:
	img = Image.new("RGBA", (T, T), AGUA)
	for _ in range(4):
		x, y = rng.randrange(0, T - 4), rng.randrange(T)
		for i in range(3):
			img.putpixel((x + i, y), AGUA_CLARA)
	return img


def generar_atlas() -> None:
	rng = random.Random(7)
	casillas = [
		casilla_pasto(rng),                      # 0 pasto
		casilla_pasto(rng, flores=True),         # 1 pasto con flores
		casilla_camino(rng),                     # 2 camino de arena
		casilla_agua(rng),                       # 3 agua turbia (bloquea)
		casilla_arbol_copa(),                    # 4 copa de árbol (bloquea)
		casilla_arbol_tronco(),                  # 5 tronco (bloquea)
		casilla_copa_densa(),                    # 6 bosque denso (bloquea)
		casilla_roca(),                          # 7 roca (bloquea)
		casilla_arbusto(),                       # 8 arbusto (bloquea)
		casilla_rejilla(COSTILLAS, "costillas"),  # 9 costillas de dino (bloquea)
		casilla_rejilla(CRANEO, "craneo"),        # 10 cráneo de dino (bloquea)
		casilla_rejilla(HUEVO_ROTO, "huevo"),     # 11 huevo roto (decorado, no bloquea)
	]
	atlas = Image.new("RGBA", (T * 4, T * 3), TRANSPARENTE)
	for i, casilla in enumerate(casillas):
		atlas.paste(casilla, ((i % 4) * T, (i // 4) * T))
	guardar(atlas, "assets/sprites/tiles/prado.png")


def hueso(d: ImageDraw.ImageDraw, a: tuple, b: tuple) -> None:
	"""Hueso de 2 px de grosor con contorno."""
	d.line([a, b], fill=CONTORNO, width=4)
	d.line([a, b], fill=HUESO, width=2)


def generar_esqueleto() -> None:
	"""Esqueleto humano tendido (cabeza a la izquierda) que alarga el brazo hacia una bolsa de piel.
	Mide 32x20: ocupa 2 casillas y sobresale 4 px hacia arriba."""
	img = Image.new("RGBA", (32, 20), TRANSPARENTE)
	d = ImageDraw.Draw(img)
	oy = 4
	d.ellipse([3, 14 + oy, 29, 16 + oy], fill=(0, 0, 0, 50))           # sombra
	hueso(d, (9, 8 + oy), (21, 8 + oy))                                 # columna
	for x in (11, 14, 17):                                              # costillas
		hueso(d, (x, 3 + oy), (x + 1, 13 + oy))
	hueso(d, (17, 3 + oy), (23, 1 + oy))                                # brazo hacia la bolsa
	hueso(d, (21, 7 + oy), (30, 6 + oy))                                # piernas
	hueso(d, (21, 9 + oy), (30, 12 + oy))
	d.ellipse([19, 5 + oy, 24, 11 + oy], fill=HUESO, outline=CONTORNO)  # pelvis
	d.ellipse([0, 4 + oy, 8, 12 + oy], fill=HUESO, outline=CONTORNO)    # cráneo
	for x, y in [(2, 7), (3, 7), (5, 7), (6, 7), (4, 9)]:
		img.putpixel((x, y + oy), CONTORNO)
	# Bolsa de piel atada, arriba a la derecha (junto a la mano).
	d.ellipse([23, 0, 31, 7], fill=TIERRA, outline=CONTORNO)
	d.line([25, 2, 29, 2], fill=TIERRA_OSCURA)
	d.point([(27, 1), (26, 4), (28, 5)], fill=(0xC0, 0x8A, 0x4E, 255))
	guardar(img, "assets/sprites/tiles/esqueleto_bolsa.png")


# ---------------------------------------------------------------- personajes
# Cada cuadro de 16x32: cabeza (11 filas) desde la fila 7, cuerpo (8) y piernas (6).

CABEZA_H = {
	"abajo": [
		".....KKKKKK.....",
		"...KKHHHHHHKK...",
		"..KHHHHHHHHHHK..",
		"..KHHHHHHHHHHK..",
		".KHHSSSSSSSSHHK.",
		".KHSSSSSSSSSSHK.",
		".KSSSKSSSSKSSSK.",
		".KSSSKSSSSKSSSK.",
		"..KSSSSSSSSSSK..",
		"..KsSSSKKSSSsK..",
		"...KKsSSSSsKK...",
	],
	"arriba": [
		".....KKKKKK.....",
		"...KKHHHHHHKK...",
		"..KHHHHHHHHHHK..",
		"..KHHHHHHHHHHK..",
		".KHHHHHHHHHHHHK.",
		".KHHHHHHHHHHHHK.",
		".KHHHHHHHHHHHHK.",
		".KSHHHHHHHHHHSK.",
		"..KSHHHHHHHHSK..",
		"..KsSHHHHHHSsK..",
		"...KKsSSSSsKK...",
	],
	"izquierda": [
		"......KKKKK.....",
		"....KKHHHHHKK...",
		"...KHHHHHHHHHK..",
		"..KHHHHHHHHHHK..",
		"..KHSSSSHHHHHHK.",
		".KSSSSSSSHHHHHK.",
		".KSKSSSSSSHHHHK.",
		".KSKSSSSSSSHHK..",
		"KSSSSSSSSSSHHK..",
		".KKsSSSSSSSSK...",
		"...KKsSSSSKK....",
	],
}

CABEZA_M = {
	"abajo": [
		".....KKKKKK.....",
		"...KKHHHHHHKK...",
		"..KHHHHHHHHHHK..",
		"..KHHHhHHHHHHK..",
		".KHHSSSSSSSSHHK.",
		".KHSSSSSSSSSSHK.",
		".KHSSKSSSSKSSHK.",
		".KHSSKSSSSKSSHK.",
		".KHHSSSSSSSSHHK.",
		".KHHKsSSSSsKHHK.",
		".KHK.KKKKKK.KHK.",
	],
	"arriba": [
		".....KKKKKK.....",
		"...KKHHHHHHKK...",
		"..KHHHHHHHHHHK..",
		"..KHHHhHHHHHHK..",
		".KHHHHHHHHHHHHK.",
		".KHHHHHHHHHHHHK.",
		".KHHHHHHHHhHHHK.",
		".KHHHHHHHHHHHHK.",
		".KHHHHHHHHHHHHK.",
		".KHHHHHHHHHHHHK.",
		".KHHHHHHHHHHHHK.",
	],
	"izquierda": [
		"......KKKKK.....",
		"....KKHHHHHKK...",
		"...KHHHHHHHHHK..",
		"..KHHHHHHhHHHHK.",
		"..KHSSSSHHHHHHK.",
		".KSSSSSSSHHHHHK.",
		".KSKSSSSSSHHHHK.",
		".KSKSSSSSSHHHHK.",
		"KSSSSSSSSSHHHHK.",
		".KKsSSSSSSKHHHK.",
		"...KKsSSSKKHHK..",
	],
}

CUERPO_H = {
	"abajo": [
		"...KSSSSSSFFK...",
		"..KSSSSSSFFFFK..",
		".KSKSSSSFFFFKSK.",
		".KSKFFFFFFFFKSK.",
		".KSKFFdFFFFdKSK.",
		".KsKFFFFFFFFKsK.",
		"..KKfFfFFfFfKK..",
		"...KfKfKKfKfK...",
	],
	"izquierda": [
		".....KSSSSFK....",
		"....KSSSSFFFK...",
		"....KSFFFFFFK...",
		"....KSKFFFFFK...",
		"....KSKFFdFFK...",
		"....KsKFFFFFK...",
		"....KKfFfFfFK...",
		".....KfKfKfK....",
	],
}

CUERPO_M = {
	"abajo": [
		".KHKKSSSSSSKKHK.",
		".KHKSSSSSSSSKHK.",
		".KKSFFFFFFFFSKK.",
		"..KSFFFFFFFFSK..",
		"..KsFFdFFFFdsK..",
		"..KKFFFFFFFFKK..",
		"..KfFfFFfFfFfK..",
		"...KfKfKKfKfK...",
	],
	"arriba": [
		".KHHHHHHHHHHHHK.",
		".KSHHHHHHHHHHSK.",
		".KKSKHHHHHHKSKK.",
		"..KSFFFFFFFFSK..",
		"..KsFFFFFFFFsK..",
		"..KKFFFFFFFFKK..",
		"..KfFfFFfFfFfK..",
		"...KfKfKKfKfK...",
	],
	"izquierda": [
		".....KSSSKHHK...",
		"....KSSSFFHHK...",
		"....KSFFFFFFK...",
		"....KSKFFFFFK...",
		"....KSKFFdFFK...",
		"....KsKFFFFFK...",
		"...KfFfFfFfFK...",
		"....KfKfKfKfK...",
	],
}

PIERNAS = {
	"frente": [
		[
			"....KSSKKSSK....",
			"....KSSKKSSK....",
			"....KSSKKSSK....",
			"....KsSKKSsK....",
			"...KssK..KssK...",
			"...KKKK..KKKK...",
		],
		[
			"....KSSKKSSK....",
			"....KSSKKSSK....",
			"...KssK.KSSK....",
			"...KKKK.KSsK....",
			".........KssK...",
			".........KKKK...",
		],
	],
	"lado": [
		[
			".....KSSSSK.....",
			".....KSSSSK.....",
			".....KSSSSK.....",
			".....KsSSsK.....",
			"....KssssK......",
			"....KKKKKK......",
		],
		[
			".....KSSSSK.....",
			"....KSSKKSSK....",
			"...KSSK..KSSK...",
			"..KsSK....KsSK..",
			".KssK....KssK...",
			".KKKK....KKKK...",
		],
		[
			".....KSSSSK.....",
			".....KSSSSK.....",
			"....KSSKSSK.....",
			"...KsSKKsSK.....",
			"..KssK.KssK.....",
			"..KKKK.KKKK.....",
		],
	],
}

PIEL = {"S": (0xD9, 0xA0, 0x6A, 255), "s": (0xB0, 0x76, 0x46, 255), "K": CONTORNO}
PALETA_H = {**PIEL, "H": (0x3E, 0x2A, 0x1A, 255), "h": (0x5A, 0x40, 0x28, 255),
			"F": TIERRA, "f": (0xC0, 0x8A, 0x4E, 255), "d": TIERRA_OSCURA}
PALETA_M = {**PIEL, "H": (0x7A, 0x4A, 0x26, 255), "h": (0xA0, 0x68, 0x3A, 255),
			"F": (0xA8, 0x70, 0x40, 255), "f": (0xD0, 0xA0, 0x60, 255), "d": TIERRA_OSCURA}


def espejo(filas: list[str]) -> list[str]:
	return [f[::-1] for f in filas]


def cuadro(cabeza: list[str], cuerpo: list[str], piernas: list[str]) -> list[str]:
	filas = ["." * T] * 7 + cabeza + cuerpo + piernas
	comprobar(filas, T, "cuadro")
	assert len(filas) == 32, len(filas)
	return filas


def generar_personaje(nombre: str, cabezas: dict, cuerpos: dict, paleta: dict) -> None:
	cuerpo_arriba = cuerpos.get("arriba", espejo(cuerpos["abajo"]))
	frente = PIERNAS["frente"]
	lado = PIERNAS["lado"]
	direcciones = [
		# (cabeza, cuerpo, [piernas quieto, paso A, paso B])
		(cabezas["abajo"], cuerpos["abajo"], [frente[0], frente[1], espejo(frente[1])]),
		(cabezas["arriba"], cuerpo_arriba, [frente[0], espejo(frente[1]), frente[1]]),
		(cabezas["izquierda"], cuerpos["izquierda"], lado),
	]
	img = Image.new("RGBA", (T * 3, 32 * 4), TRANSPARENTE)
	for fila, (cabeza, cuerpo, piernas) in enumerate(direcciones):
		for col, pierna in enumerate(piernas):
			filas = cuadro(cabeza, cuerpo, pierna)
			rejilla(img, filas, paleta, col * T, fila * 32)
			# derecha = izquierda en espejo
			if fila == 2:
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
