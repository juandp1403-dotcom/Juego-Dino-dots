"""Pinta los fondos de los dos finales (GDD 7.8) con las piezas del juego.

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_finales.py
Salida en assets/sprites/cinematica/:
  final_{atardecer,naranja,renacer,ruina}.png   el prado del Nivel 0 visto de lado (240x160)
  final_destrozado.png   el Nivel 0 arrasado, visto desde arriba (240x160)
"""
import random
import numpy as np
from PIL import Image, ImageDraw
import pintar_cinematica as pc
from pintar_cinematica import objeto, poner, sombra
from pintar_mapas import quemar
from referencias import reducida

pc.ALTO = 160
SOL = (120, 76)
# Cada panorama: cielo (bandas, de arriba al horizonte), halo y disco del sol (o None), nubes, montañas,
# matorral, hierba, tinte de los árboles y cuáles están quemados.
PANORAMAS = {
	"atardecer": {
		"cielo": ["3A2A5E", "543068", "78386A", "9E4262", "C45254", "E06A44", "F0883E", "F8A848", "FCC662"],
		"sol": ("FED470", "FFE68C", "FFF6C4"), "nubes": ("F6A26A", "C06266"), "montes": ("9A5056", "6E3A52"),
		"matorral": ["2C3230", "404A32", "646836", "B08C46"],
		"hierba": [("7E7C3A", "5C5E34", "B49846"), ("586238", "424C34", "7E7C3C"), ("3A4636", "2C3630", "586238")],
		"arboles": (0.86, 0.6, 0.56), "quemados": [],
	},
	"naranja": {
		"cielo": ["B23C2C", "C84A2C", "DC5C2C", "EA702E", "F48632", "FA9C38", "FEB044", "FFC254", "FFD26A"],
		"sol": ("FFE07A", "FFEE9C", "FFFADC"), "nubes": ("FFC878", "E8883E"), "montes": ("B8583A", "8A3E36"),
		"matorral": ["3C3A28", "58562C", "8A7C34", "D8A040"],
		"hierba": [("A09440", "7A7036", "D0B04C"), ("788038", "5A6232", "A09440"), ("505C34", "3C482E", "788038")],
		"arboles": (1.0, 0.74, 0.54), "quemados": [],
	},
	"renacer": {
		"cielo": ["4E6496", "5C72A2", "6C82AE", "8092B6", "98A4BC", "B4B6C0", "D0C6C0", "E8D6BE", "FAE6C0"],
		"sol": ("FFF0C8", "FFF4D4", "FFFCEE"), "nubes": ("BCB4C4", "9A98B0"), "montes": ("8C8494", "6A6478"),
		"matorral": ["3A3438", "524848", "6E7048", "94A052"],
		"hierba": [("7C7278", "625A62", "968C8E"), ("7A9A48", "5C7C3E", "A0BA5C"), ("5A5258", "464046", "7C7278")],
		"arboles": (0.96, 0.98, 0.96), "quemados": [8, 208],
	},
	"ruina": {
		"cielo": ["1C1218", "2A161C", "3C1A20", "521E22", "6C2422", "882C22", "A63A24", "C24C28", "D8622E"],
		"sol": None, "nubes": ("4A3236", "2C1E26"), "montes": ("4C2E34", "30202A"),
		"matorral": ["1A1216", "2A1C20", "3C2828", "6E3426"],
		"hierba": [("54484E", "3E343C", "6A5C60"), ("443A42", "322A32", "584C52"), ("342C34", "262028", "443A42")],
		"arboles": (0.8, 0.7, 0.74), "quemados": [8, 234, 34, 208],
	},
}


def rgb(hexa: str) -> tuple:
	return tuple(int(hexa[i:i + 2], 16) for i in (0, 2, 4))


def tenir(img: Image.Image, color: tuple) -> Image.Image:
	a = np.array(img).astype(float)
	a[..., :3] *= np.array(color)
	return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def panorama(nombre: str) -> Image.Image:
	"""El prado del Nivel 0 visto de lado."""
	p = PANORAMAS[nombre]
	rng = random.Random(3)
	img = Image.new("RGBA", (240, 160), (*rgb(p["cielo"][-1]), 255))
	d = ImageDraw.Draw(img)
	for i, color in enumerate(p["cielo"]):
		d.rectangle([0, i * 9, 240, i * 9 + 9], fill=(*rgb(color), 255))
	if p["sol"]:   # con un halo en escalones
		halo, disco, centro = (rgb(c) for c in p["sol"])
		for r, mezcla in [(40, 0.18), (32, 0.35), (25, 0.6)]:
			a = np.array(img).astype(float)
			y, x = np.mgrid[0:160, 0:240]
			dentro = (x - SOL[0]) ** 2 + (y - SOL[1]) ** 2 <= r * r
			a[dentro, :3] += (np.array(halo) - a[dentro, :3]) * mezcla
			img = Image.fromarray(a.astype(np.uint8))
		d = ImageDraw.Draw(img)
		d.ellipse([SOL[0] - 18, SOL[1] - 18, SOL[0] + 18, SOL[1] + 18], fill=(*disco, 255))
		d.ellipse([SOL[0] - 15, SOL[1] - 16, SOL[0] + 13, SOL[1] + 12], fill=(*centro, 255))
	for (cx, base, ancho) in [(30, 58, 44), (214, 50, 40), (176, 66, 22)]:
		pc.nube(img, cx, base, ancho, rng, rgb(p["nubes"][0]), rgb(p["nubes"][1]))
	for (x, cima, pendiente) in [(12, 62, 1.2), (66, 68, 1.4), (178, 66, 1.3), (232, 60, 1.2)]:
		pc.pico(img, x, cima, 88, pendiente, rgb(p["montes"][0]), rgb(p["montes"][1]), rng)
	pc.espesura(img, 92, 12, rng, [rgb(c) for c in p["matorral"]])
	pc.prado(img, 91, rng, [tuple(rgb(c) for c in tono) for tono in p["hierba"]])
	for nombre_objeto, cx, base in [("roble", 8, 110), ("roble", 234, 108), ("arbol", 34, 100), ("arbol", 208, 99)]:
		arbol = objeto(nombre_objeto)
		sombra(img, cx, base, 11, 3)
		poner(img, tenir(quemar(arbol) if cx in p["quemados"] else arbol, p["arboles"]), cx, base)
	if nombre == "ruina":
		d = ImageDraw.Draw(img)
		for x, y, dx in [(16, 128, 1), (222, 126, -1), (96, 106, 1), (70, 154, 1), (160, 116, 1)]:
			puntos = [(x, y)]
			for _ in range(10):
				x, y = x + dx * rng.choice([2, 3]), y + rng.choice([-1, 0, 1])
				puntos.append((x, y))
			for color, grueso in [((0x1C, 0x10, 0x16, 255), 4), ((0xC8, 0x38, 0x1C, 255), 2), ((0xFF, 0xB0, 0x40, 255), 1)]:
				d.line(puntos, fill=color, width=grueso)
		for nombre_objeto, cx, base in [("tronco_ardiendo", 88, 98), ("hoguera", 150, 100)]:
			poner(img, objeto(nombre_objeto), cx, base)
	for nombre_objeto, cx, base in [("roca_grande", 14, 156), ("arbusto_quemado" if nombre == "ruina" else "mata", 226, 154)]:
		poner(img, tenir(objeto(nombre_objeto), tuple(v * 1.08 for v in p["arboles"])), cx, base)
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
