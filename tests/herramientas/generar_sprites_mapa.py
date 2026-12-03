"""Genera los personajes del mapa (pixel art original) y las casillas de colisión.

Uso (desde la raíz del proyecto):  python tests/herramientas/generar_sprites_mapa.py
Salida:
  assets/sprites/tiles/prado.png            atlas de casillas 16x16 de colores planos (colisiones)
  assets/sprites/personajes/hombre.png      jugador: 3 cuadros x 4 direcciones de 16x32
  assets/sprites/personajes/mujer.png       (filas: abajo, arriba, izquierda, derecha;
                                             columnas: quieto, paso A, paso B)
  assets/sprites/personajes/{arthur,josefina,steller}.png   NPC del Nivel 1, misma
                                             distribución (Arthur: cuadros de 22x32 por el bastón)
Los personajes siguen la guía de diseño del autor (imágenes de Gemini) con proporciones
de RPG de GBA: cabeza grande, cuerpo corto (unos 22 px de alto en una celda de 16x32).
"""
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

def generar_atlas() -> None:
	"""Casillas de colores planos: en el juego están ocultas y solo ponen las colisiones
	(lo que se ve lo pinta pintar_mapas.py). En el editor sirven de guía."""
	sueltas = ["#7CAC3F", "#A2C450", "#7CAC3F", "#3C6E38", "#5A3A1E", "#28402A", "#8A8078", "#4C803E",
		"#E8D9B5", "#F0E4C4", "#D8C8A0", "#A0744C", "#A0744C", "#8A5A2B", "#8A5A2B", "#E0843A"]
	atlas = Image.new("RGBA", (T * COLUMNAS_ATLAS, T * 6), TRANSPARENTE)
	d = ImageDraw.Draw(atlas)
	for i, color in enumerate(sueltas + ["#D3A562"] * 16 + ["#1F8F91"] * 16):
		x, y = (i % COLUMNAS_ATLAS) * T, (i // COLUMNAS_ATLAS) * T
		d.rectangle([x, y, x + T - 1, y + T - 1], fill=color)
	guardar(atlas, "assets/sprites/tiles/prado.png")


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
		"F": (0x78, 0x6E, 0x60, 255), "f": (0x4A, 0x42, 0x38, 255), "T": (0x5A, 0x34, 0x18, 255)}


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
			for destino, dibujo in [(fila, filas)] + ([(3, espejo(filas))] if fila == 2 else []):  # derecha = izquierda en espejo
				celda = Image.new("RGBA", (ancho, 32), TRANSPARENTE)
				rejilla(celda, dibujo, paleta)
				img.paste(con_sombra(dar_volumen(celda, paleta.get("H", CONTORNO)), ancho / 2), (col * ancho, destino * 32))
	guardar(img, f"assets/sprites/personajes/{nombre}.png")


def tono(c: tuple, factor: float) -> tuple:
	"""Más claro y cálido, o más oscuro y frío."""
	r, g, b = (min(255, int(v * factor)) for v in c[:3])
	return (r, g, b if factor > 1 else min(255, b + 6), 255)


def dar_volumen(img: Image.Image, pelo: tuple) -> Image.Image:
	"""Sombreado común de los personajes: luz arriba a la izquierda, sombra abajo a la derecha,
	sombra del pelo sobre la cara, mechones y sombra en el suelo."""
	w, h = img.size
	px = lambda x, y: img.getpixel((x, y)) if 0 <= x < w and 0 <= y < h else TRANSPARENTE
	borde = {(x, y) for x in range(w) for y in range(h) if px(x, y) == CONTORNO
		and any(px(x + i, y + j)[3] == 0 for i in (-1, 0, 1) for j in (-1, 0, 1))}
	salida = Image.new("RGBA", img.size, TRANSPARENTE)
	for y in range(h):
		for x in range(w):
			c = px(x, y)
			if c[3] == 0 or c == CONTORNO:
				if c[3]:
					salida.putpixel((x, y), c)
				continue
			factor = 1.0
			if (x + 1, y) in borde or (x, y + 1) in borde:
				factor = 0.76
			elif (x - 1, y) in borde or (x, y - 1) in borde:
				factor = 1.16
			elif px(x, y - 1) == pelo != c:
				factor = 0.84
			elif c == pelo:
				factor = 1.32 if (x * 3 + y * 5) % 8 < 2 and y < 18 and x < w * 0.6 else 1.0
			salida.putpixel((x, y), tono(c, factor))
	return salida


def con_sombra(img: Image.Image, centro: float) -> Image.Image:
	base = Image.new("RGBA", img.size, TRANSPARENTE)
	for y, medio in ((h, m) for h, m in ((29, 6), (30, 7), (31, 6))):
		for x in range(img.width):
			if abs(x + 0.5 - centro) <= medio:
				base.putpixel((x, y), (0x18, 0x24, 0x14, 90))
	base.alpha_composite(img)
	return base


def encima(fondo: str, frente: str) -> str:
	return "".join(b if b != "." else a for a, b in zip(fondo, frente))


def guardar(img: Image.Image, ruta: str) -> None:
	destino = RAIZ / ruta
	destino.parent.mkdir(parents=True, exist_ok=True)
	img.save(destino)
	print("Generado", ruta)


if __name__ == "__main__":
	generar_atlas()
	generar_personaje("hombre", CABEZA_H, CUERPO_H, PALETA_H)
	generar_personaje("mujer", CABEZA_M, CUERPO_M, PALETA_M)
	generar_personaje("arthur", CABEZA_ARTHUR, CUERPO_ARTHUR, PALETA_ARTHUR, PIERNAS_TUNICA, ANCHO_ARTHUR,
			{"abajo": BASTON, "izquierda": BASTON})
	generar_personaje("josefina", CABEZA_JOSEFINA, CUERPO_JOSEFINA, PALETA_JOSEFINA)
	generar_personaje("steller", CABEZA_STELLER, CUERPO_STELLER, PALETA_STELLER)
