"""Genera los marcos de la interfaz, el logo y el fondo de combate (pixel art original).

Uso (desde la raíz del proyecto):  python tests/herramientas/generar_ui.py
Salida en assets/sprites/ui/ (los marcos se usan como StyleBoxTexture en assets/tema_dino.tres):
  panel.png          marco de piedra de las cajas (texto, combate, listas)
  marco.png          marco de madera con esquinas de piedra (menús importantes; variación "Marco")
  tecla.png          tecla con relieve (variación "Tecla")
  logo.png           título DINO-DOTS
  combate_fondo.png  cielo, montes, prado y plataformas del combate
  combate_<escena>.png  el fondo de combate propio de cada escenario (tabla FONDOS)
"""
import math
import random
import re
from pathlib import Path
from PIL import Image, ImageColor, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
UI = RAIZ / "assets/sprites/ui"
TINTA = (0x2B, 0x1D, 0x12)
PAPEL, PAPEL_SOMBRA = (0xEC, 0xDC, 0xB4), (0xD2, 0xB0, 0x88)
PIEDRA, PIEDRA_LUZ, PIEDRA_SOMBRA = (0x8A, 0x7C, 0x6C), (0xB0, 0xA2, 0x8E), (0x62, 0x56, 0x4C)
MADERA, MADERA_LUZ, MADERA_SOMBRA = (0x8A, 0x5A, 0x38), (0xAE, 0x78, 0x4C), (0x64, 0x3C, 0x24)


def redondeado(d: ImageDraw.ImageDraw, lado: int, margen: int, color: tuple, esquina: int) -> None:
	"""Cuadrado con las esquinas cortadas en escalera."""
	for y in range(margen, lado - margen):
		borde = min(y - margen, lado - margen - 1 - y)
		corte = max(0, esquina - borde)
		d.line([margen + corte, y, lado - margen - 1 - corte, y], fill=color)


def marco_base(capas: list, lado: int = 24) -> Image.Image:
	img = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	for margen, color, esquina in capas:
		redondeado(d, lado, margen, (*color, 255), esquina)
	return img


def panel() -> Image.Image:
	img = marco_base([(0, TINTA, 2), (1, PIEDRA, 1), (2, TINTA, 1), (3, PAPEL, 0)])
	d = ImageDraw.Draw(img)
	d.line([3, 1, 20, 1], fill=PIEDRA_LUZ)
	d.line([1, 3, 1, 12], fill=PIEDRA_LUZ)
	d.line([3, 22, 20, 22], fill=PIEDRA_SOMBRA)
	d.line([22, 12, 22, 20], fill=PIEDRA_SOMBRA)
	return img


def marco() -> Image.Image:
	img = marco_base([(1, TINTA, 1), (2, MADERA, 0), (5, TINTA, 1), (6, PAPEL_SOMBRA, 1), (7, PAPEL, 0)], 32)
	d = ImageDraw.Draw(img)
	for a, b in [((2, 2, 29, 2), (2, 2, 2, 29))]:
		d.line(a, fill=MADERA_LUZ)
		d.line(b, fill=MADERA_LUZ)
	d.line([3, 29, 29, 29], fill=MADERA_SOMBRA)
	d.line([29, 3, 29, 29], fill=MADERA_SOMBRA)
	# Esquinas de piedra reforzadas.
	esquina = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
	e = ImageDraw.Draw(esquina)
	e.polygon([(1, 0), (8, 0), (8, 5), (6, 5), (5, 6), (5, 8), (0, 8), (0, 1)], fill=PIEDRA, outline=TINTA)
	for p in [(2, 1), (3, 1), (4, 1), (5, 1), (6, 1), (1, 2), (1, 3), (1, 4), (1, 5)]:
		esquina.putpixel(p, (*PIEDRA_LUZ, 255))
	for p in [(4, 4), (6, 3), (3, 6), (4, 5), (5, 4)]:
		esquina.putpixel(p, (*PIEDRA_SOMBRA, 255))
	for giro_x, giro_y in [(False, False), (True, False), (False, True), (True, True)]:
		pieza = esquina
		if giro_x:
			pieza = pieza.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
		if giro_y:
			pieza = pieza.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
		img.alpha_composite(pieza, (23 if giro_x else 0, 23 if giro_y else 0))
	return img


def tecla() -> Image.Image:
	img = marco_base([(0, TINTA, 2), (1, PAPEL, 1)], 16)
	d = ImageDraw.Draw(img)
	d.line([2, 14, 13, 14], fill=(0xB0, 0x86, 0x66))
	d.line([1, 13, 14, 13], fill=PAPEL_SOMBRA)
	d.line([2, 1, 13, 1], fill=(0xFA, 0xF0, 0xD4))
	return img


def escrito(texto: str) -> Image.Image:
	"""El texto con la fuente del juego, como máscara (11 de alto)."""
	fuente = Image.open(RAIZ / "assets/fuentes/dino_pixel.png").convert("RGBA")
	letras = {}
	for linea in (RAIZ / "assets/fuentes/dino_pixel.fnt").read_text(encoding="utf-8").splitlines():
		if linea.startswith("char id"):
			v = {k: int(n) for k, n in re.findall(r"(\w+)=(-?\d+)", linea)}
			letras[chr(v["id"])] = v
	mascara = Image.new("L", (sum(letras[c]["xadvance"] for c in texto), 11), 0)
	x = 0
	for c in texto:
		v = letras[c]
		mascara.paste(fuente.getchannel("A").crop((v["x"], v["y"], v["x"] + v["width"], v["y"] + v["height"])), (x + v["xoffset"], v["yoffset"]))
		x += v["xadvance"]
	return mascara


def logo(texto: str = "DINO-DOTS") -> Image.Image:
	"""Título con la fuente del juego al doble: rojo con luz, contorno y canto de piedra."""
	mascara = escrito(texto)
	mascara = mascara.crop(mascara.getbbox())
	e = 2
	w, h = mascara.width * e, mascara.height * e
	letra = {(i, j) for i in range(w) for j in range(h) if mascara.getpixel((i // e, j // e)) > 128}
	img = Image.new("RGBA", (w + 4, h + 7), (0, 0, 0, 0))

	def poner(puntos: set, dx: int, dy: int, color, borde: int = 0) -> None:
		for (i, j) in puntos:
			for a in range(-borde, borde + 1):
				for b in range(-borde, borde + 1):
					img.putpixel((i + dx + a + 2, j + dy + b + 2), color)

	for dy in (3, 2, 1):
		poner(letra, 0, dy, (*TINTA, 255), 1)
	poner(letra, 0, 3, (0x6E, 0x62, 0x56, 255))
	poner(letra, 0, 0, (*TINTA, 255), 1)
	for (i, j) in letra:
		luz = (i, j - 1) not in letra
		color = (0xF0, 0x78, 0x50) if luz else (0xDA, 0x46, 0x32) if j < h * 0.5 else (0xB0, 0x2A, 0x28)
		img.putpixel((i + 2, j + 2), (*color, 255))
	return img


# Fondo de combate de cada escenario: `cielo` (arriba, abajo), `montes` (luz, sombra), `seto` (dos tonos y
# luz; None = pared de rocas), `suelo` (4 franjas, del fondo al frente), `motas` (clara, oscura), `sombra` y
# `tierra` de las plataformas y `objetos` del fondo: (nombre, centro x, base y), en los huecos que dejan los
# dinos y las cajas.
FONDOS = {
	"combate_fondo": {
		"cielo": ((0xD6, 0xA8, 0x66), (0xF2, 0xDC, 0xA2)), "montes": ((0xC2, 0x9C, 0x70), (0xAC, 0x86, 0x62)),
		"seto": ((0x3C, 0x6E, 0x38), (0x35, 0x60, 0x34), (0x4C, 0x80, 0x3E)),
		"suelo": ((0x56, 0x8D, 0x3E), (0x62, 0x98, 0x3E), (0x70, 0xA2, 0x3E), (0x7C, 0xAC, 0x3F)),
		"motas": ((0xA2, 0xC4, 0x50), (0x55, 0x86, 0x36)), "sombra": (0x3C, 0x5E, 0x30),
		"tierra": ((0x93, 0x70, 0x3E), (0xD3, 0xA5, 0x62), (0xDF, 0xB6, 0x74), (0xB4, 0x84, 0x4A)), "objetos": [],
	},
	"combate_nivel_1_guanaco": {
		"cielo": ((0x7C, 0xB8, 0xCC), (0xD6, 0xEA, 0xD8)), "montes": ((0x8C, 0xB0, 0x9C), (0x74, 0x9A, 0x8C)),
		"seto": ((0x2E, 0x62, 0x34), (0x28, 0x54, 0x30), (0x46, 0x80, 0x3C)),
		"suelo": ((0x56, 0x8D, 0x3E), (0x62, 0x98, 0x3E), (0x70, 0xA2, 0x3E), (0x7C, 0xAC, 0x3F)),
		"motas": ((0xA2, 0xC4, 0x50), (0x55, 0x86, 0x36)), "sombra": (0x3C, 0x5E, 0x30),
		"tierra": ((0x93, 0x70, 0x3E), (0xD3, 0xA5, 0x62), (0xDF, 0xB6, 0x74), (0xB4, 0x84, 0x4A)),
		"objetos": [("tienda", 116, 70), ("arbol", 140, 64), ("tienda", 226, 64)],
	},
	"combate_nivel_2_tesos": {
		"cielo": ((0xE2, 0x9A, 0x4E), (0xFA, 0xDC, 0x92)), "montes": ((0xC8, 0x80, 0x50), (0xA6, 0x64, 0x46)),
		"seto": ((0x5E, 0x78, 0x2C), (0x4C, 0x66, 0x2A), (0x7C, 0x94, 0x36)),
		"suelo": ((0xB0, 0x8C, 0x46), (0xC2, 0x9E, 0x52), (0xD0, 0xAE, 0x60), (0xDC, 0xBC, 0x6E)),
		"motas": ((0xF0, 0xD8, 0x92), (0xA4, 0x80, 0x40)), "sombra": (0x8A, 0x66, 0x34),
		"tierra": ((0x6C, 0x62, 0x2C), (0x96, 0x90, 0x3E), (0xA8, 0xA2, 0x4A), (0x78, 0x72, 0x32)),
		"objetos": [("arbol", 112, 64), ("craneo", 130, 73), ("arbol", 144, 62), ("arbol", 230, 62)],
	},
	"combate_nivel_3_ladera": {
		"cielo": ((0x4A, 0x32, 0x46), (0xD8, 0x6E, 0x3E)), "montes": ((0x5C, 0x3E, 0x4C), (0x44, 0x2E, 0x3E)),
		"seto": None,
		"suelo": ((0x8C, 0x64, 0x44), (0x9E, 0x72, 0x4A), (0xAE, 0x80, 0x50), (0xBC, 0x8E, 0x58)),
		"motas": ((0xD6, 0xAC, 0x74), (0x86, 0x5E, 0x42)), "sombra": (0x5E, 0x42, 0x38),
		"tierra": ((0x3C, 0x30, 0x3A), (0x6A, 0x58, 0x62), (0x7A, 0x66, 0x70), (0x52, 0x44, 0x50)),
		"objetos": [("tronco_ardiendo", 112, 72), ("hoguera", 136, 72), ("tronco_ardiendo", 229, 64)],
	},
	"combate_nivel_5_cima": {
		"cielo": ((0x1E, 0x16, 0x2A), (0x8E, 0x2A, 0x2C)), "montes": ((0x3E, 0x28, 0x38), (0x2C, 0x1E, 0x2E)),
		"seto": None, "lava": True,
		"suelo": ((0x3E, 0x36, 0x46), (0x4A, 0x40, 0x50), (0x56, 0x4C, 0x5C), (0x62, 0x58, 0x68)),
		"motas": ((0x84, 0x78, 0x88), (0x38, 0x30, 0x40)), "sombra": (0x2A, 0x22, 0x30),
		"tierra": ((0x74, 0x34, 0x24), (0xB0, 0x78, 0x50), (0xC2, 0x8A, 0x5E), (0x8E, 0x58, 0x3E)),
		"objetos": [],
	},
}
LAVA = ((0x9C, 0x24, 0x1A), (0xE0, 0x50, 0x1E), (0xF8, 0x94, 0x28), (0xFF, 0xD4, 0x5A))


def combate(ambiente: dict) -> Image.Image:
	rng = random.Random(5)
	img = Image.new("RGB", (240, 160))
	d = ImageDraw.Draw(img)
	arriba, abajo = ambiente["cielo"]
	for i in range(7):
		t = i / 6
		d.rectangle([0, i * 8, 239, i * 8 + 7], fill=tuple(round(a + (b - a) * t) for a, b in zip(arriba, abajo)))

	def cordillera(base: int, alto: int, periodo: float, fase: float, color: tuple, sombra: tuple) -> None:
		for x in range(240):
			u = (x / periodo + fase) % 2
			v = abs(u - 1)
			y = round(base - alto * v - 2 * math.sin(x * 0.7) * v)
			d.line([x, y, x, 70], fill=sombra)
			# Ladera iluminada a la izquierda, con una arista irregular.
			if u > 1:
				d.line([x, y, x, 70], fill=color)
			elif v > 0.55:
				d.line([x, y, x, min(70, y + round(4 * math.sin(x) + 5 * v))], fill=color if u < 0.12 else sombra)
	cordillera(54, 26, 46, 0.3, *ambiente["montes"])
	# Línea de arbustos o de rocas y suelo en franjas, más claro hacia el frente.
	suelo = ambiente["suelo"]
	d.rectangle([0, 56, 239, 160], fill=suelo[0])
	if ambiente["seto"]:
		for x in range(0, 240, 5):
			r = rng.choice([4, 5, 6])
			d.ellipse([x - r, 55 - r, x + r, 55 + r], fill=rng.choice(ambiente["seto"][:2]))
			d.ellipse([x - r + 1, 55 - r + 1, x, 55 - 1], fill=ambiente["seto"][2])
	else:
		if ambiente.get("lava"):   # la boca del volcán, detrás de las rocas
			for i, color in enumerate(LAVA):
				for x in range(240):
					d.line([x, 44 + i * 2 + round(1.5 * math.sin(x * 0.21 + i * 1.7)), x, 60], fill=color)
		for fila in range(2):
			x = -6 + fila * 5
			while x < 240:
				pieza = objeto(rng.choice(["roca", "rocas", "roca_grande"]), (0.66, 0.56, 0.66))
				img.paste(pieza, (x, 62 - pieza.height + fila * 4), pieza)
				x += pieza.width - 3
	for y, color in zip((62 if ambiente["seto"] else 66, 72, 86), suelo[1:]):
		d.rectangle([0, y, 239, 160], fill=color)
		for x in range(0, 240, 4):
			if rng.random() < 0.5:
				d.rectangle([x, y - 1, x + 2, y - 1], fill=color)
	clara, oscura = ambiente["motas"]
	for _ in range(150):
		x, y = rng.randrange(1, 238), rng.randrange(67, 112)
		for dx, dy, c in [(0, 0, clara), (-1, 1, oscura), (1, 1, oscura)]:
			img.putpixel((x + dx, y + dy), c)
	for nombre, cx, base in ambiente["objetos"]:
		pieza = objeto(nombre)
		d.ellipse([cx - pieza.width // 2, base - 3, cx + pieza.width // 2, base + 1], fill=ambiente["sombra"])
		img.paste(pieza, (cx - pieza.width // 2, base - pieza.height), pieza)
	texto = (RAIZ / "scripts/combate/pantalla_combate.gd").read_text(encoding="utf-8")
	borde, medio, centro, grano = ambiente["tierra"]
	for lado in ("RIVAL", "JUGADOR"):
		cx, cy = (float(n) for n in re.search(r"CENTRO_PLATAFORMA_%s: Vector2 = Vector2\((.*?)\)" % lado, texto)[1].split(","))
		rx, ry = (float(n) for n in re.search(r"RADIOS_PLATAFORMA_%s: Vector2 = Vector2\((.*?)\)" % lado, texto)[1].split(","))
		for extra, dy, color in [(1, 2, ambiente["sombra"]), (0, 0, borde), (-2, 0, medio), (-8, -1, centro)]:
			d.ellipse([cx - rx - extra, cy - ry - extra * 0.5 + dy, cx + rx + extra, cy + ry + extra * 0.5 + dy], fill=color)
		for _ in range(26):
			a, r = rng.random() * math.tau, rng.random() ** 0.5 * 0.85
			img.putpixel((int(cx + math.cos(a) * rx * r), int(cy + math.sin(a) * ry * r)), grano)
	return img


def objeto(nombre: str, tinte: tuple = (1, 1, 1)) -> Image.Image:
	"""Objeto del mapa (píxeles de las referencias del autor), con un tinte opcional."""
	img = Image.open(RAIZ / "assets/sprites/mapas/objetos" / (nombre + ".png")).convert("RGBA")
	r, g, b, a = img.split()
	return Image.merge("RGBA", [c.point(lambda v, f=f: int(v * f)) for c, f in zip((r, g, b), tinte)] + [a])


# Lo que salta al golpear con cada tipo de ataque (golpe_<tipo>.png): 9×9 píxeles.
GOLPES = {
	"normal": ({"#": "#FFFFFF", "o": "#FFE27A", "x": "#B4641E"}, """
....x....
...xox...
...x#x...
.xxo#oxx.
xo#####ox
.xxo#oxx.
...x#x...
...xox...
....x...."""),
	"fuego": ({"#": "#FFF0A0", "o": "#FFA028", "x": "#D8401E"}, """
....x....
...xx....
...xox.x.
..xoox.x.
.xxooxxx.
.xoo#oox.
.xo###ox.
.xxo#oxx.
...xxx..."""),
	"agua": ({"#": "#E8FBFF", "o": "#58B8F0", "x": "#1E5AA8"}, """
....x....
....x....
...xox...
...xox...
..xooox..
.xo#ooox.
.xo#ooox.
.xxooox..
...xxx..."""),
	"planta": ({"#": "#C8F078", "o": "#58B030", "x": "#1E5A28"}, """
......xxx
....xxoox
..xxooo#x
.xooo#oox
.xoo#ooox
xoo#ooox.
xo#ooox..
x#xxxx...
x........"""),
	"tierra": ({"#": "#D8B07C", "o": "#9A6C40", "x": "#4A2E1C"}, """
...xxxx..
.xx##oox.
.x##oooox
x##ooooox
x#oooooox
xoooooxox
.xoooooox
.xxoooxx.
...xxx..."""),
}


def golpe(tipo: str) -> Image.Image:
	colores, dibujo = GOLPES[tipo]
	img = Image.new("RGBA", (9, 9))
	for y, fila in enumerate(dibujo.split()):
		for x, letra in enumerate(fila):
			if letra != ".":
				img.putpixel((x, y), ImageColor.getrgb(colores[letra]) + (255,))
	return img


if __name__ == "__main__":
	UI.mkdir(parents=True, exist_ok=True)
	for dibujo in (panel, marco, tecla, logo):
		dibujo().save(UI / (dibujo.__name__ + ".png"))
	for tipo in GOLPES:
		golpe(tipo).save(UI / ("golpe_%s.png" % tipo))
	for nombre, ambiente in FONDOS.items():
		combate(ambiente).save(UI / (nombre + ".png"))
	print("Interfaz generada en", UI)
