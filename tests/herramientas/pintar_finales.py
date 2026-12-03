"""Pinta los fondos de los dos finales (GDD 7.8) con las piezas del juego.

Uso (desde la raíz del proyecto):  python tests/herramientas/pintar_finales.py
Salida en assets/sprites/cinematica/:
  final_atardecer.png    el prado del Nivel 0 al atardecer, visto de lado (240x160)
  final_destrozado.png   el Nivel 0 arrasado, visto desde arriba (240x160)
"""
import random
import numpy as np
from PIL import Image, ImageDraw
import pintar_cinematica as pc
from pintar_cinematica import objeto, poner, sombra

pc.ALTO = 160
SOL = (120, 76)
# Bandas del cielo, de arriba al horizonte.
CIELO = [(0x3A, 0x2A, 0x5E), (0x54, 0x30, 0x68), (0x78, 0x38, 0x6A), (0x9E, 0x42, 0x62), (0xC4, 0x52, 0x54),
	(0xE0, 0x6A, 0x44), (0xF0, 0x88, 0x3E), (0xF8, 0xA8, 0x48), (0xFC, 0xC6, 0x62)]
HIERBA = [((0x7E, 0x7C, 0x3A), (0x5C, 0x5E, 0x34), (0xB4, 0x98, 0x46)), ((0x58, 0x62, 0x38), (0x42, 0x4C, 0x34), (0x7E, 0x7C, 0x3C)),
	((0x3A, 0x46, 0x36), (0x2C, 0x36, 0x30), (0x58, 0x62, 0x38))]


def tenir(img: Image.Image, color: tuple) -> Image.Image:
	a = np.array(img).astype(float)
	a[..., :3] *= np.array(color)
	return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def atardecer() -> Image.Image:
	rng = random.Random(3)
	img = Image.new("RGBA", (240, 160), (*CIELO[-1], 255))
	d = ImageDraw.Draw(img)
	for i, color in enumerate(CIELO):
		d.rectangle([0, i * 9, 240, i * 9 + 9], fill=(*color, 255))
	# El sol, con un halo en escalones.
	for r, mezcla in [(40, 0.18), (32, 0.35), (25, 0.6)]:
		a = np.array(img).astype(float)
		y, x = np.mgrid[0:160, 0:240]
		dentro = (x - SOL[0]) ** 2 + (y - SOL[1]) ** 2 <= r * r
		a[dentro, :3] += (np.array([0xFE, 0xD4, 0x70]) - a[dentro, :3]) * mezcla
		img = Image.fromarray(a.astype(np.uint8))
	d = ImageDraw.Draw(img)
	d.ellipse([SOL[0] - 18, SOL[1] - 18, SOL[0] + 18, SOL[1] + 18], fill=(0xFF, 0xE6, 0x8C, 255))
	d.ellipse([SOL[0] - 15, SOL[1] - 16, SOL[0] + 13, SOL[1] + 12], fill=(0xFF, 0xF6, 0xC4, 255))
	for (cx, base, ancho) in [(30, 58, 44), (214, 50, 40), (176, 66, 22)]:
		pc.nube(img, cx, base, ancho, rng, (0xF6, 0xA2, 0x6A), (0xC0, 0x62, 0x66))
		# `nube` borra por debajo de su base solo en su propia capa.
	for (x, cima, p) in [(12, 62, 1.2), (66, 68, 1.4), (178, 66, 1.3), (232, 60, 1.2)]:
		pc.pico(img, x, cima, 88, p, (0x9A, 0x50, 0x56), (0x6E, 0x3A, 0x52), rng)
	pc.espesura(img, 92, 12, rng, [(0x2C, 0x32, 0x30), (0x40, 0x4A, 0x32), (0x64, 0x68, 0x36), (0xB0, 0x8C, 0x46)])
	pc.prado(img, 91, rng, HIERBA)
	for nombre, cx, base in [("roble", 8, 110), ("roble", 234, 108), ("arbol", 34, 100), ("arbol", 208, 99)]:
		sombra(img, cx, base, 11, 3)
		poner(img, tenir(objeto(nombre), (0.86, 0.6, 0.56)), cx, base)
	for nombre, cx, base in [("roca_grande", 14, 156), ("mata", 226, 154)]:
		poner(img, tenir(objeto(nombre), (0.94, 0.7, 0.62)), cx, base)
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
	lava = np.array([(0x7A, 0x1C, 0x1A), (0xC8, 0x38, 0x1C), (0xF0, 0x74, 0x22), (0xFF, 0xC0, 0x48)])
	nuevo[agua] = lava[np.clip((luz[agua, 0] * 4.2 - 1.2).astype(int), 0, 3)]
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
			("tronco_ardiendo", 90, 140), ("rocas", 60, 72), ("arbusto_quemado", 160, 134), ("hoguera", 140, 64)]:
		sombra(img, cx, base, 8, 2)
		poner(img, objeto(nombre), cx, base)
	return img


if __name__ == "__main__":
	atardecer().convert("RGB").save(pc.SALIDA / "final_atardecer.png")
	destrozado().convert("RGB").save(pc.SALIDA / "final_destrozado.png")
	print("Finales pintados en", pc.SALIDA)
