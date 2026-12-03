"""Genera los sprites del mapa (pixel art original, paleta ocre del GDD 6).

Uso (desde la raíz del proyecto):  python tests/herramientas/generar_sprites_mapa.py
Salida:
  assets/sprites/tiles/prado.png            atlas de casillas 16x16 (8 columnas x 6 filas)
                                            filas 0-1: casillas sueltas (ver CASILLAS)
                                            filas 2-3: camino con bordes (16 variantes)
                                            filas 4-5: agua con orilla (16 variantes)
  assets/sprites/tiles/esqueleto_bolsa.png  esqueleto humano con la bolsa (32x24)
  assets/sprites/tiles/cartel.png           cartel de madera (16x16)
  assets/sprites/personajes/hombre.png      jugador: 3 cuadros x 4 direcciones de 16x32
  assets/sprites/personajes/mujer.png       (filas: abajo, arriba, izquierda, derecha;
                                             columnas: quieto, paso A, paso B)
  assets/sprites/personajes/{arthur,josefina,steller}.png   NPC del Nivel 1, misma
                                             distribución (Arthur: cuadros de 22x32 por el bastón)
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


# Tienda de pieles de los neandertales (2x2 casillas): palos cruzados arriba, pieles
# cosidas y la entrada oscura abajo. Se corta en 4 casillas del atlas (11-14).
PIEL_TIENDA = (0xC8, 0x9A, 0x60, 255)
PIEL_TIENDA_SOMBRA = (0xA0, 0x74, 0x44, 255)
PIEL_TIENDA_CLARA = (0xDC, 0xB4, 0x7C, 255)
ENTRADA = (0x3A, 0x24, 0x16, 255)


def imagen_tienda() -> Image.Image:
	img = Image.new("RGBA", (2 * T, 2 * T), TRANSPARENTE)
	d = ImageDraw.Draw(img)
	# Sombra en el suelo.
	d.ellipse([1, 26, 30, 31], fill=(0x4A, 0x52, 0x26, 140))
	# Palos que sobresalen por arriba.
	d.line([11, 0, 17, 8], fill=CONTORNO, width=3)
	d.line([20, 0, 14, 8], fill=CONTORNO, width=3)
	d.line([12, 1, 16, 7], fill=TIERRA)
	d.line([19, 1, 15, 7], fill=TIERRA)
	# Cuerpo de la tienda: mitad izquierda iluminada y mitad derecha en sombra.
	d.polygon([(15, 4), (16, 4), (31, 29), (0, 29)], fill=PIEL_TIENDA, outline=CONTORNO)
	d.polygon([(16, 5), (30, 28), (17, 28)], fill=PIEL_TIENDA_SOMBRA)
	# Costuras entre pieles.
	for (x0, y0, x1, y1) in [(9, 16, 5, 27), (23, 16, 26, 27), (13, 10, 11, 16), (19, 10, 21, 16)]:
		d.line([x0, y0, x1, y1], fill=PIEL_TIENDA_SOMBRA if x0 < 16 else ENTRADA)
	for (x, y) in [(6, 20), (8, 24), (4, 26), (11, 14)]:
		img.putpixel((x, y), PIEL_TIENDA_CLARA)
	# Manchas del pelaje.
	for (x, y) in [(10, 21), (7, 25), (22, 22), (25, 25), (13, 12)]:
		img.putpixel((x, y), TIERRA)
		img.putpixel((x + 1, y), TIERRA)
	# Entrada con la solapa recogida.
	d.polygon([(16, 13), (21, 28), (11, 28)], fill=ENTRADA, outline=CONTORNO)
	d.line([16, 13, 20, 28], fill=PIEL_TIENDA_CLARA)
	d.line([0, 29, 31, 29], fill=CONTORNO)
	return img


def casilla_fogata() -> Image.Image:
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	d = ImageDraw.Draw(img)
	d.ellipse([1, 8, 14, 15], fill=(0x4A, 0x52, 0x26, 140))
	# Anillo de piedras.
	for (x, y) in [(1, 11), (4, 13), (8, 14), (12, 13), (14, 10), (3, 9), (12, 8)]:
		d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=ROCA, outline=CONTORNO)
	# Leños cruzados.
	d.line([4, 12, 11, 9], fill=CONTORNO, width=3)
	d.line([4, 9, 11, 12], fill=CONTORNO, width=3)
	d.line([5, 12, 10, 10], fill=TIERRA)
	d.line([5, 9, 10, 11], fill=TIERRA)
	# Llama.
	d.polygon([(8, 1), (11, 7), (10, 10), (6, 10), (5, 7)], fill=(0xD8, 0x64, 0x2A, 255), outline=CONTORNO)
	d.polygon([(8, 4), (9, 8), (7, 9), (6, 8)], fill=(0xF0, 0xC0, 0x40, 255))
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
	tienda = imagen_tienda()
	for (cx, cy) in [(0, 0), (1, 0), (0, 1), (1, 1)]:   # 11-14 tienda (bloquea)
		sueltas.append(tienda.crop((cx * T, cy * T, cx * T + T, cy * T + T)))
	sueltas.append(casilla_fogata())             # 15 fogata (bloquea)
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

# Esqueleto tendido con la bolsa de piel, dibujado a mano siguiendo la imagen del autor:
# cráneo arriba, costillas en diagonal, un brazo estirado, la mano sobre la bolsa
# (con solapa y hebillas) y las piernas hacia abajo a la derecha.
ESQUELETO = [
	"..........KKKKK.................",
	"........KKBBBBBKK...............",
	".......KBBBBBBBBBK..............",
	".......KBBBBBBBBbK..............",
	"......KBKKKBBKKKBK..............",
	"......KBKKKBBKKKbK..............",
	"......KBBBBKKBBBbK..............",
	".......KBKBKBKBbK..KKKK.........",
	"........KKKKKKKKKKBBBBKKKK......",
	".......KBK..KBBKBKBKBBBBBBKK....",
	"......KBK..KBKBKBKBK.KKKBBBBK...",
	".....KBK...KBKBKBKBK....KKKBBK..",
	"..KKKKBKK..KBKBKBKBKK......KBBK.",
	".KTTTTBTKK..KKBKBKBBBKK....KKK..",
	"KTTTTTKKTTK...KKKKBBBBBK........",
	"KtttttttttK.....KBBKKBBBKK......",
	"KTThTTTThTK.....KBK..KKBBBKK....",
	"KTThTTTThTTK....KBBK...KKBBBKK..",
	"KtTTTTTTTTtK.....KBBK....KKBBBK.",
	"KTTTTTTTTTTK......KBBK.....KBBK.",
	".KtttttttttK.......KBBKK...KKBK.",
	"..KKKKKKKKK.........KKBBK...KK..",
	"......sssssssssssssssssKKs......",
	"................................",
]


def generar_esqueleto() -> None:
	"""Esqueleto con la bolsa: 32x24, ocupa 2 casillas y sobresale 8 px hacia arriba."""
	comprobar(ESQUELETO, 32, "esqueleto")
	img = Image.new("RGBA", (32, len(ESQUELETO)), TRANSPARENTE)
	rejilla(img, ESQUELETO, {"K": CONTORNO, "B": HUESO, "b": HUESO_SOMBRA, "T": TIERRA,
			"t": TIERRA_OSCURA, "h": (0xD8, 0xB0, 0x60, 255), "s": (0x4A, 0x52, 0x26, 110)})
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

# ---------------------------------------------------------------- NPC del Nivel 1 (GDD 4.2)

# Arthur: anciano calvo con barba blanca larga, ropa de pieles y bastón con un cráneo
# pequeño de tricerátops (cuadros de 22 px de ancho para que quepa el bastón).
CABEZA_ARTHUR = {
	"abajo": [
		"................",
		"....KKKKKKKK....",
		"...KSSSSSSSSK...",
		"..KSSSSSSSSSsK..",
		".KWSSSSSSSSSsWK.",
		".KWWWWSSSSWWWWK.",
		".KWSSKSSSSKSSWK.",
		".KWSSSSssSSSSWK.",
		".KWWWWWWWWWWWWK.",
		".KWWWWKKKKWWWWK.",
		"..KWWWWWWWWWWK..",
		"...KWWWwWWWWK...",
	],
	"arriba": [
		"................",
		"....KKKKKKKK....",
		"...KSSSSSSSSK...",
		"..KSSSSSSSSSSK..",
		".KWSSSSSSSSSSWK.",
		".KWSSSSSSSsSSWK.",
		".KWWSSSSSSSSWWK.",
		".KWWWWWWWWWWWWK.",
		".KWWWWWWWWWWWWK.",
		".KWWWwWWWWwWWWK.",
		"..KWWWWWWWWWWK..",
		"...KKWWWWWWKK...",
	],
	"izquierda": [
		"................",
		".....KKKKKKK....",
		"....KSSSSSSSK...",
		"...KSSSSSSSSsK..",
		"..KSSSSSSSSSWWK.",
		"..KWWWSSSSSWWWK.",
		".KSKSSSSSSSWWWK.",
		"KSSSSSSSSSWWWK..",
		"KWWWWWSSSSWWWK..",
		"KWWWWWWWSSWWK...",
		".KWWWWWWWWWK....",
		"..KWWWwWWWK.....",
	],
}
CUERPO_ARTHUR = {
	"abajo": [
		"..KRRKWWWWKRRK..",
		".KRRRRKWWKRRRRK.",
		".KSKRRRKKRRRKSK.",
		".KSKRrRRRRrRKSK.",
		"..KKRRRRRRRRKK..",
		"..KRRrRRRRrRRK..",
	],
	"arriba": [
		"..KRRRRRRRRRRK..",
		".KRRRRRRRRRRRRK.",
		".KSKRRRrRRRRKSK.",
		".KSKRRRRRRRRKSK.",
		"..KKRRRRrRRRKK..",
		"..KRRrRRRRrRRK..",
	],
	"izquierda": [
		".....KWWWRRK....",
		"....KWWWKRRRK...",
		"....KSKRRRRRK...",
		"....KSKRrRRRK...",
		"....KRRRRRRRK...",
		"....KRrRRRrRK...",
	],
}
# La túnica llega a los pies.
PIERNAS_TUNICA = {
	"frente": [
		["..KRRRRRRRRRRK..", "..KrRRrRRrRRrK..", "...KTTK..KTTK...", "...KKKK..KKKK..."],
		["..KRRRRRRRRRRK..", "..KrRRrRRrRRrK..", "...KTTK..KKKK...", "...KKKK........."],
	],
	"lado": [
		["....KRRRRRRK....", "....KrRRrRRK....", "....KTTTTK......", "....KKKKKK......"],
		["...KRRRRRRRK....", "...KrRRrRRrK....", "...KTTK.KTTK....", "...KKKK.KKKK...."],
		["....KRRRRRRK....", "....KRrRRrRK....", "....KTTKKTTK....", "....KKKK.KKK...."],
	],
}
ANCHO_ARTHUR = 22
# Bastón a la izquierda del cuerpo, con el cráneo (cuernos y gola) arriba.
BASTON = [
	"K...K.................",
	"KBKKBK................",
	".KBBBK................",
	"KBKBKBK...............",
	"KBBBBBK...............",
	".KBBBK................",
	"..KtK.................",
] + ["..KtK................."] * 23 + ["..KKK.................", "......................"]
PALETA_ARTHUR = {**PIEL, "W": (0xEC, 0xE8, 0xDE, 255), "w": (0xB8, 0xB2, 0xA6, 255),
		"R": (0x9A, 0x6A, 0x3A, 255), "r": (0x6A, 0x44, 0x22, 255), "t": (0x7A, 0x4A, 0x26, 255),
		"B": HUESO}

# Josefina: rubia con moño, piel clara y vestido blanco con manchas marrones (jirafa).
CABEZA_JOSEFINA = {
	"abajo": [
		"......KKKK......",
		".....KYYYyK.....",
		"....KKYYYYKK....",
		"...KYYKKKKYYK...",
		"..KYYYYYYYYYYK..",
		".KYYYYYyYYYYYYK.",
		".KYSSSSSSSSSSYK.",
		".KYSSKSSSSKSSYK.",
		".KySSKSSSSKSSyK.",
		"..KsSSSSSSSSsK..",
		"...KsSSmmSSsK...",
		"....KKssssKK....",
	],
	"arriba": [
		"......KKKK......",
		".....KYYYyK.....",
		"....KKYYYYKK....",
		"...KYYKKKKYYK...",
		"..KYYYYYYYYYYK..",
		".KYYYYYyYYYYYYK.",
		".KYYYYYYYYYYYYK.",
		".KYYYyYYYYYyYYK.",
		".KyYYYYYYYYYYyK.",
		"..KyYYYYYYYYyK..",
		"...KKSSSSSSKK...",
		"....KKSSSSKK....",
	],
	"izquierda": [
		".......KKKK.....",
		"......KYYYyK....",
		".....KKYYYYKK...",
		"....KYYKKKKYK...",
		"...KYYYYYYYYYK..",
		"..KYYYYYYyYYYYK.",
		"..KSSSSYYYYYYYK.",
		".KSKSSSSYYYYYYK.",
		".KSKSSSSSYYYYK..",
		"KSSSSSSSSYYYK...",
		".KKmSSSSSKyK....",
		"..KKKssSSKK.....",
	],
}
CUERPO_JOSEFINA = {
	"abajo": [
		"....KSSVVVSK....",
		".KSKVVVVvVVVKSK.",
		".KSKVvVVVVVVKSK.",
		".KsKVVVVVvVVKsK.",
		"...KVVvVVVVVK...",
		"..KVVVVVVvVVVK..",
	],
	"izquierda": [
		".....KSSVVK.....",
		"....KVVVVvVK....",
		"....KSSVVVVK....",
		"....KsSVvVVK....",
		"....KVVVVvVK....",
		"...KVVvVVVVVK...",
	],
}
PALETA_JOSEFINA = {**PIEL, "S": (0xF0, 0xC8, 0x9E, 255), "s": (0xC8, 0x9A, 0x70, 255),
		"Y": (0xF0, 0xB8, 0x58, 255), "y": (0xC8, 0x84, 0x34, 255),
		"V": (0xF4, 0xEE, 0xE0, 255), "v": (0x9A, 0x5A, 0x2A, 255), "m": (0xB8, 0x48, 0x38, 255)}

# Steller: casco hecho con el cráneo de un dinosaurio carnívoro, barba y pieles.
CABEZA_STELLER = {
	"abajo": [
		"...KK......KK...",
		"..KBBK.KK.KBBK..",
		"..KBBKKBBKKBBK..",
		".KBBBBBBBBBBBBK.",
		".KBKKBBBBBBKKBK.",
		".KBKKBbBBbBKKBK.",
		"KBBBBBBBBBBBBBBK",
		"KKBKBKBKBKBKBKKK",
		".KSSKSSSSSSKSSK.",
		".KSSSSSssSSSSSK.",
		".KHHHHKKKKHHHHK.",
		"..KHHHHHHHHHHK..",
	],
	"arriba": [
		"...KK......KK...",
		"..KBBK.KK.KBBK..",
		"..KBBKKBBKKBBK..",
		".KBBBBBBBBBBBBK.",
		".KBBBBBbBBBBBBK.",
		".KBbBBBBBBBBbBK.",
		"KBBBBBBBBBBBBBBK",
		"KbBBBBBbBBBBBBbK",
		".KHHHHHHHHHHHHK.",
		".KHHhHHHHHHhHHK.",
		"..KHHHHHHHHHHK..",
		"...KKSSSSSSKK...",
	],
	"izquierda": [
		"..........KK....",
		"......KK.KBBK...",
		"..KKKKBBKKBBK...",
		".KBBBBBBBBBBBK..",
		"KBKKBBBBBBBBBBK.",
		"KBKKBBBbBBBbBBK.",
		"KBBBBBBBBBBBBBK.",
		"KBKBKBKBBBBBBBK.",
		".KSKSSSSHHHHHK..",
		"KSSSSSSSHHHHK...",
		".KHHHKSSHHHHK...",
		"..KHHHHHHHHK....",
	],
}
CUERPO_STELLER = {
	"abajo": [
		"..KFFfFFFFfFFK..",
		".KSKFFFFFFFFKSK.",
		".KSKFfFFFFfFKSK.",
		".KSKFFFFfFFFKSK.",
		"..KKTTTTTTTTKK..",
		"..KfFfKffKfFfK..",
	],
	"izquierda": [
		".....KFFFFK.....",
		"....KFFfFFFK....",
		"....KSSFFFFK....",
		"....KsSFfFFK....",
		"....KTTTTTTK....",
		"....KfFKfFfK....",
	],
}
PALETA_STELLER = {**PIEL, "S": (0xC8, 0x8C, 0x5E, 255), "s": (0x98, 0x62, 0x3C, 255),
		"B": HUESO, "b": HUESO_SOMBRA, "H": (0x3A, 0x24, 0x16, 255), "h": (0x5E, 0x3E, 0x26, 255),
		"F": (0x7A, 0x5A, 0x3A, 255), "f": (0x4E, 0x38, 0x22, 255), "T": (0x5A, 0x34, 0x18, 255)}


# ---------------------------------------------------------------- cartel

CARTEL = [
	"................",
	"................",
	".KKKKKKKKKKKKKK.",
	"KMMMMMMMMMMMMMMK",
	"KMmKKmMKKKMmKmMK",
	"KMMMMMMMMMMMMMMK",
	"KMmKKKmMKKmKKMMK",
	"KMMMMMMMMMMMMMMK",
	"KmmmmmmmmmmmmmmK",
	".KKKKKKKKKKKKKK.",
	"......KMmK......",
	"......KMmK......",
	"......KMmK......",
	"......KMmK......",
	".....sKMmKs.....",
	"......KKKK......",
]


def generar_cartel() -> None:
	comprobar(CARTEL, T, "cartel")
	img = Image.new("RGBA", (T, T), TRANSPARENTE)
	rejilla(img, CARTEL, {"K": CONTORNO, "M": TIERRA, "m": TIERRA_OSCURA, "s": (0x4A, 0x52, 0x26, 140)})
	guardar(img, "assets/sprites/tiles/cartel.png")


def espejo(filas: list[str]) -> list[str]:
	return [f[::-1] for f in filas]


def cuadro(cabeza: list[str], cuerpo: list[str], piernas: list[str]) -> list[str]:
	filas = ["." * T] * (32 - len(cabeza) - len(cuerpo) - len(piernas)) + cabeza + cuerpo + piernas
	comprobar(filas, T, "cuadro")
	assert len(filas) == 32, len(filas)
	return filas


def generar_personaje(nombre: str, cabezas: dict, cuerpos: dict, paleta: dict, piernas_propias: dict | None = None,
		ancho: int = T, extras: dict | None = None) -> None:
	"""Hoja de 3 cuadros x 4 direcciones. `extras` (rejillas de ancho x 32 por dirección,
	como el bastón de Arthur) se pinta encima; el cuerpo va centrado en el cuadro."""
	piernas_todas = piernas_propias or PIERNAS
	cuerpo_arriba = cuerpos.get("arriba", espejo(cuerpos["abajo"]))
	frente = piernas_todas["frente"]
	direcciones = [
		("abajo", cabezas["abajo"], cuerpos["abajo"], [frente[0], frente[1], espejo(frente[1])]),
		("arriba", cabezas["arriba"], cuerpo_arriba, [frente[0], espejo(frente[1]), frente[1]]),
		("izquierda", cabezas["izquierda"], cuerpos["izquierda"], piernas_todas["lado"]),
	]
	margen = (ancho - T) // 2
	extras = extras or {}
	if "abajo" in extras and "arriba" not in extras:
		extras["arriba"] = espejo(extras["abajo"])
	for direccion, rejilla_extra in extras.items():
		comprobar(rejilla_extra, ancho, f"{nombre} extra {direccion}")
	img = Image.new("RGBA", (ancho * 3, 32 * 4), TRANSPARENTE)
	for fila, (direccion, cabeza, cuerpo, piernas) in enumerate(direcciones):
		for col, pierna in enumerate(piernas):
			filas = ["." * margen + f + "." * margen for f in cuadro(cabeza, cuerpo, pierna)]
			if direccion in extras:
				filas = [encima(a, b) for a, b in zip(filas, extras[direccion])]
			rejilla(img, filas, paleta, col * ancho, fila * 32)
			if fila == 2:  # derecha = izquierda en espejo
				rejilla(img, espejo(filas), paleta, col * ancho, 3 * 32)
	guardar(img, f"assets/sprites/personajes/{nombre}.png")


def encima(fondo: str, frente: str) -> str:
	return "".join(b if b != "." else a for a, b in zip(fondo, frente))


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
	generar_personaje("arthur", CABEZA_ARTHUR, CUERPO_ARTHUR, PALETA_ARTHUR, PIERNAS_TUNICA, ANCHO_ARTHUR,
			{"abajo": BASTON, "izquierda": BASTON})
	generar_personaje("josefina", CABEZA_JOSEFINA, CUERPO_JOSEFINA, PALETA_JOSEFINA)
	generar_personaje("steller", CABEZA_STELLER, CUERPO_STELLER, PALETA_STELLER)
	generar_cartel()
