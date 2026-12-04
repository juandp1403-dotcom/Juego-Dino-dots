"""Pinta los fondos de los finales (GDD 7.8) con las piezas del juego.

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_finales.py
Salida en assets/sprites/cinematica/:
  final_{atardecer,naranja,renacer,ruina}.png   el lago del prado, visto desde una loma (240x160)
  final_destrozado.png   el Nivel 0 arrasado, visto desde arriba (240x160)
"""
import math
import random
import numpy as np
from PIL import Image, ImageDraw
import pintar_cinematica as pc
from pintar_cinematica import objeto, poner, sombra
from pintar_mapas import quemar
from referencias import reducida

pc.ALTO = 160
SOL = (120, 80)
HORIZONTE = 82
ORILLA = 112
# Cada panorama: cielo (de arriba al horizonte), disco del sol (halo, borde y centro, o None), nubes (luz y
# sombra), montañas de lejos y de cerca (luz y sombra), tinte del agua, hierba, flores y tinte de los árboles.
PANORAMAS = {
	"atardecer": {
		"cielo": ["241C4A", "3A2A5E", "58306C", "7E3A6C", "A84662", "CC5856", "E8744A", "F69A48", "FCC068", "FEDC8C"],
		"sol": ("FFD878", "FFE894", "FFF8D0"), "nubes": ("FFB27C", "B85A70"),
		"montes": [("8E5270", "74406A"), ("6A3A5C", "4E2C50")], "agua": (0.82, 0.74, 0.92),
		"hierba": [("6E7A40", "4E5C38", "C8B458"), ("4C6240", "3A4C38", "7E8C48"), ("344A3C", "283A34", "506648")],
		"flores": ["FFD06A", "F08A7A", "FFF0C0"], "arboles": (0.8, 0.6, 0.64),
	},
	"naranja": {
		"cielo": ["A8342E", "C0402C", "D4522C", "E4662E", "F07C32", "F8923A", "FCA844", "FEBC54", "FFCE68", "FFE08A"],
		"sol": ("FFE488", "FFF0A8", "FFFCE4"), "nubes": ("FFD08A", "E07A40"),
		"montes": [("D0764A", "B45C42"), ("A84C3A", "82383A")], "agua": (0.92, 0.82, 0.78),
		"hierba": [("98984A", "727A3C", "F0C860"), ("6E8444", "526838", "A8A44E"), ("4A6440", "3A5038", "6E8444")],
		"flores": ["FFE27A", "FF8E5A", "FFF6D8"], "arboles": (1.0, 0.76, 0.58),
	},
	"renacer": {
		"cielo": ["3E6CB0", "4E7EBE", "6292CA", "7AA6D4", "94BADC", "B0CCE0", "CADCE0", "E2E8DC", "F6F0D4", "FFF6CC"],
		"sol": ("FFF4C0", "FFF8D8", "FFFFF2"), "nubes": ("FFFFFF", "C6D2E4"),
		"montes": [("A4B4C8", "8A9CB8"), ("7C98A0", "607E8C")], "agua": (0.78, 0.94, 0.98),
		"hierba": [("8CC452", "68A046", "C8E678"), ("68A84C", "508C42", "96CC5C"), ("4A8848", "3C7040", "6CAC50")],
		"flores": ["FF8EB0", "FFE66A", "FFFFFF", "B89CF0"], "arboles": (1.04, 1.06, 1.0),
	},
	"ruina": {
		"cielo": ["120C14", "1C1018", "2A141C", "3C1A20", "522022", "6C2822", "8A3424", "AC4426", "CC582A", "E87434"],
		"sol": None, "nubes": ("5A3A3C", "2A1C24"),
		"montes": [("5E3234", "44262E"), ("3A2028", "28161E")], "agua": (0.74, 0.5, 0.52),
		"hierba": [("544A50", "3C343C", "8A5A4A"), ("423A42", "302A32", "5A5056"), ("322C34", "241F28", "463E46")],
		"flores": [], "arboles": (0.72, 0.6, 0.64),
	},
}


def rgb(hexa: str) -> tuple:
	return tuple(int(hexa[i:i + 2], 16) for i in (0, 2, 4))


def tenir(img: Image.Image, color: tuple) -> Image.Image:
	a = np.array(img).astype(float)
	a[..., :3] *= np.array(color)
	return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def orilla(x: int) -> int:
	"""Altura del borde de la loma: sube hacia los lados y deja ver el agua en el centro."""
	return ORILLA - round(((x - 120) / 120) ** 2 * 9 + math.sin(x / 17) * 1.2)


def panorama(nombre: str) -> Image.Image:
	"""El lago del prado visto desde una loma, con el cielo reflejado en el agua."""
	p = PANORAMAS[nombre]
	rng = random.Random(3)
	img = Image.new("RGBA", (240, 160), (*rgb(p["cielo"][-1]), 255))
	d = ImageDraw.Draw(img)
	alto = HORIZONTE / len(p["cielo"])
	for i, color in enumerate(p["cielo"]):
		y = round(i * alto)
		d.rectangle([0, y, 240, HORIZONTE], fill=(*rgb(color), 255))
		if i:   # las franjas se mezclan con líneas sueltas
			d.line([0, y - 2, 240, y - 2], fill=(*rgb(color), 255))
			d.line([0, y + 1, 240, y + 1], fill=(*rgb(p["cielo"][i - 1]), 255))
	if nombre in ("atardecer", "ruina"):
		for _ in range(34 if nombre == "atardecer" else 0):
			d.point([rng.randrange(240), rng.randrange(26)], fill=rng.choice([(0xFF, 0xF0, 0xD0, 255), (0x8A, 0x74, 0xA8, 255)]))
	if p["sol"]:
		halo, disco, centro = (rgb(c) for c in p["sol"])
		y, x = np.mgrid[0:160, 0:240]
		for r, mezcla in [(52, 0.14), (40, 0.24), (30, 0.4)]:
			a = np.array(img).astype(float)
			dentro = (x - SOL[0]) ** 2 + (y - SOL[1]) ** 2 <= r * r
			a[dentro, :3] += (np.array(halo) - a[dentro, :3]) * mezcla
			img = Image.fromarray(a.astype(np.uint8))
		d = ImageDraw.Draw(img)
		d.ellipse([SOL[0] - 20, SOL[1] - 20, SOL[0] + 20, SOL[1] + 20], fill=(*disco, 255))
		d.ellipse([SOL[0] - 17, SOL[1] - 18, SOL[0] + 15, SOL[1] + 14], fill=(*centro, 255))
	for (cx, y, ancho) in [(36, 46, 64), (206, 40, 70), (172, 58, 40), (66, 62, 34), (214, 66, 30)]:   # nubes finas y largas
		for k, (dy, parte) in enumerate([(0, 0.6), (1, 1.0), (2, 0.8), (3, 0.4)]):
			corre = rng.randrange(-4, 5)
			d.line([cx + corre - ancho * parte / 2, y + dy, cx + corre + ancho * parte / 2, y + dy], fill=(*rgb(p["nubes"][0 if k < 2 else 1]), 255))
	for (luz, sombra_), cimas in zip(p["montes"], [[(18, 50, 1.2), (62, 60, 1.3), (184, 58, 1.3), (226, 48, 1.2)], [(0, 60, 1.5), (42, 68, 1.8), (204, 67, 1.8), (240, 58, 1.5)]]):
		for (x, cima, pendiente) in cimas:
			pc.pico(img, x, cima, HORIZONTE, pendiente, rgb(luz), rgb(sombra_), rng)
	if nombre == "ruina":   # el volcán, en erupción
		v = tenir(pc.volcan(), (0.8, 0.56, 0.6))
		poner(img, v, 120, HORIZONTE + 1)
	# El lago: el cielo del revés, ondulado y con su tinte.
	a = np.array(img).astype(float)
	for y in range(HORIZONTE, 160):
		fondo = y - HORIZONTE
		fila = a[max(0, round(HORIZONTE - 1 - fondo * 1.7)), :, :3]
		a[y, :, :3] = np.roll(fila, round(math.sin(y * 1.9) * (1 + fondo / 12)), axis=0) * np.array(p["agua"])
		if fondo in (0, 1):
			a[y, :, :3] = a[y, :, :3] * 0.4 + np.array(rgb(p["cielo"][-1])) * 0.6
	img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
	# La loma, con el borde iluminado por detrás.
	tonos = [tuple(rgb(c) for c in tono) for tono in p["hierba"]]
	loma = Image.new("RGBA", img.size)
	pc.prado(loma, 96, rng, tonos)
	mascara = Image.new("L", img.size)
	dm = ImageDraw.Draw(mascara)
	for x in range(240):
		dm.line([x, orilla(x), x, 160], fill=255)
	img.paste(loma, (0, 0), mascara)
	d = ImageDraw.Draw(img)
	for x in range(240):
		y = orilla(x)
		d.point([x, y], fill=(*tonos[0][2], 255))
		if x % 3 == 0 or rng.random() < 0.3:   # briznas contra la luz
			d.line([x, y - rng.choice([1, 2, 2, 3]), x, y], fill=(*tonos[rng.choice([0, 0, 1])][2], 255))
	for _ in range(46 if p["flores"] else 0):
		x, y = rng.randrange(3, 237), rng.randrange(122, 158)
		color = (*rgb(rng.choice(p["flores"])), 255)
		d.line([x, y + 1, x, y + 2], fill=(*tonos[2][0], 255))
		d.point([(x - 1, y), (x + 1, y), (x, y - 1), (x, y)], fill=color)
	for cx, base in [(3, 106), (237, 106)]:
		hojas = Image.new("RGBA", img.size)
		if nombre == "ruina":
			poner(hojas, quemar(objeto("roble")), cx, base + 6)
		else:
			pc.helecho(hojas, cx, base + 4, 34, 19, rng)
		img.alpha_composite(tenir(hojas, p["arboles"]))
	if nombre == "ruina":
		for x, y, dx in [(72, 150, 1), (166, 128, 1), (84, 124, -1), (196, 156, -1)]:
			puntos = [(x, y)]
			for _ in range(9):
				x, y = x + dx * rng.choice([2, 3]), y + rng.choice([-1, 0, 1])
				puntos.append((x, y))
			for color, grueso in [((0x1C, 0x10, 0x16, 255), 4), ((0xC8, 0x38, 0x1C, 255), 2), ((0xFF, 0xB0, 0x40, 255), 1)]:
				d.line(puntos, fill=color, width=grueso)
	return img


def destrozado() -> Image.Image:
	rng = random.Random(6)
	a = np.array(pc.abrir("mapas/nivel_0_prado.png")).astype(float)
	r, g, b = a[..., 0], a[..., 1], a[..., 2]
	luz = (a[..., :3] @ np.array([0.3, 0.6, 0.1]))[..., None] / 150
	agua = (b > r + 12) & (b > g * 0.82)
	camino = (r > g + 14) & (r > 130) & (np.abs(np.mgrid[0:160, 0:240][1] - 120) < 10)
	y, x = np.mgrid[0:160, 0:240]
	en_borde = (x < 16) | (x >= 224) | (y >= 144)
	seto = ((r > g * 0.75) & (b < g * 0.9) & (g < 170) | en_borde) & ~camino & ~agua   # hojas y troncos
	nuevo = np.array([40, 34, 48]) + luz * np.array([66, 54, 66])                       # ceniza
	nuevo[seto] = (np.array([22, 16, 22]) + luz * np.array([62, 40, 40]))[seto]           # bosque carbonizado
	nuevo[camino] = (np.array([30, 18, 12]) + luz * np.array([98, 70, 46]))[camino]
	hueso = (r > 190) & (g > 180) & (b > 130)
	nuevo[hueso] = a[hueso][:, :3] * 0.8
	# La charca, seca: barro agrietado.
	celdas = [(rng.randrange(14, 70), rng.randrange(76, 130)) for _ in range(46)]
	lejos = np.sort(np.stack([np.hypot(x - cx, (y - cy) * 1.3) for cx, cy in celdas]), axis=0)
	grieta = lejos[1] - lejos[0] < 1.3
	barro = np.array([(0xB0, 0x86, 0x58), (0x9C, 0x74, 0x4C)])[(np.argmin(np.stack([np.hypot(x - cx, (y - cy) * 1.3) for cx, cy in celdas]), axis=0) % 2)]
	nuevo[agua] = barro[agua]
	nuevo[agua & grieta] = (0x50, 0x36, 0x2A)
	a[..., :3] = np.clip(nuevo, 0, 255)
	img = Image.fromarray(a.astype(np.uint8))
	d = ImageDraw.Draw(img)
	# Grietas con lava.
	for x, y, largo, dx in [(44, 132, 11, 1), (150, 48, 9, 1), (84, 62, 9, -1), (138, 112, 9, 1), (214, 84, 8, -1)]:
		puntos = [(x, y)]
		for _ in range(largo):
			x, y = x + dx * rng.choice([1, 2, 3]), y + rng.choice([-2, -1, 1, 2, 2])
			puntos.append((x, y))
		d.line(puntos, fill=(0x1C, 0x10, 0x16, 255), width=4)
		d.line(puntos, fill=(0xC8, 0x38, 0x1C, 255), width=2)
		d.line(puntos, fill=(0xFF, 0xB0, 0x40, 255), width=1)
	for nombre, cx, base in [("tronco_ardiendo", 176, 76), ("hoguera", 100, 56), ("arbusto_quemado", 70, 122), ("arbusto_quemado", 210, 112),
			("tronco_ardiendo", 90, 140), ("rocas", 60, 72), ("arbusto_quemado", 160, 134), ("hoguera", 140, 64), ("craneo", 34, 96), ("costillas", 50, 114), ("costillas", 92, 92), ("craneo", 196, 142), ("costillas", 178, 140),
			("craneo", 88, 112)]:
		sombra(img, cx, base, 8, 2)
		poner(img, objeto(nombre), cx, base)
	return img


def monton(tam: tuple, piezas: list) -> Image.Image:
	img = Image.new("RGBA", tam)
	for nombre, cx, base in piezas:
		poner(img, objeto(nombre), cx, base)
	return img.crop(img.getbbox())


def piezas_postgame() -> None:
	"""Trono de piedra de Sekita, roca que sale de la lava y los dinos que trae Arctodus en la boca."""
	destino = pc.SPRITES / "mapas/efectos"
	monton((48, 56), [("roca_grande", 16, 24), ("roca_grande", 32, 25), ("rocas", 24, 20), ("roca_grande", 15, 35), ("roca_grande", 33, 36),
		("roca_grande", 24, 31), ("roca_grande", 11, 47), ("roca_grande", 37, 47), ("roca_grande", 24, 44), ("craneo", 24, 20)]).save(destino / "trono.png")
	monton((60, 40), [("roca_grande", 20, 16), ("roca_grande", 38, 17), ("roca_grande", 12, 27), ("roca_grande", 30, 26), ("roca_grande", 48, 28)]).save(destino / "roca_arctodus.png")
	for dino in ("dracobeast", "brontopress", "spirokraken"):
		grande = np.array(pc.abrir("dinos/%s.png" % dino))
		Image.fromarray(reducida(grande, 1 / 3)).save(destino / ("boca_%s.png" % dino))


if __name__ == "__main__":
	for nombre in PANORAMAS:
		panorama(nombre).convert("RGB").save(pc.SALIDA / ("final_%s.png" % nombre))
	destrozado().convert("RGB").save(pc.SALIDA / "final_destrozado.png")
	piezas_postgame()
	print("Finales pintados en", pc.SALIDA)
