"""Hojas de los personajes del mapa (3 cuadros x 4 direcciones) desde las referencias del autor.

Uso (desde la raíz del proyecto):
    python tests/herramientas/importar_personajes.py "C:/Users/ASUS/Pictures/Imagenes Dino-dots"

Hombre, Mujer, Steller, Arthur y Josefina son los píxeles exactos de las referencias del prado y de la
aldea. Lo que no está en ellas se completa aquí: los pasos al caminar, el perfil y la espalda de los NPC
(cabezas en rejillas de letras sobre los mismos cuerpos) y los NPC que el autor solo dibujó de cuerpo entero.
Salida: assets/sprites/personajes/<nombre>.png; filas: abajo, arriba, izquierda, derecha.
"""
import sys
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw
from referencias import PREFIJO, nativa

RAIZ = Path(__file__).resolve().parents[2]
SALIDA = RAIZ / "assets/sprites/personajes"
ANCHO, ALTO, SUELO = 24, 32, 30      # tamaño del cuadro y primera fila libre bajo los pies
CLARO = (0, 0, 0, 0)
K = (28, 18, 12)
ARCHIVOS = {
	"h_frente": ("s7j3q9s7j3q9s7j3.jpg", 10.58), "h_perfil": ("c593wjc593wjc593.jpg", 10.58),
	"m_frente": ("c593wjc593wjc593 (1).jpg", 10.58), "m_perfil": ("c593wjc593wjc593 (2).jpg", 10.58),
	"h_espalda": ("qulgimqulgimqulg.jpg", 5.26), "m_espalda": ("qqrachqqrachqqra.jpg", 5.26),
	"aldea": ("ndyc9tndyc9tndyc.jpg", 5.26),
}
PRADO = (108, 64, 127, 96)
# nombre: (archivo, recorte nativo, zonas que se conservan siempre, zonas que se borran)
CORTES = {
	"h_frente": ("h_frente", PRADO, [], []),
	"h_perfil": ("h_perfil", PRADO, [], []),
	"h_espalda": ("h_espalda", PRADO, [], []),
	"m_frente": ("m_frente", PRADO, [], []),
	"m_perfil": ("m_perfil", (108, 64, 129, 96), [], [(18, 18, 21, 32)]),
	"m_espalda": ("m_espalda", PRADO, [(7, 19, 14, 23)], []),
	"steller": ("aldea", (108, 9, 127, 37), [], [(8, 23, 11, 28), (0, 26, 19, 28), (0, 0, 19, 1)]),
	"arthur": ("aldea", (54, 49, 80, 83), [], [(0, 12, 6, 33), (7, 33, 9, 33)]),
	"josefina": ("aldea", (160, 57, 176, 83), [], []),
}
# Colores de las rejillas.
TINTAS = {
	"K": K, "h": (58, 36, 24), "p": (82, 52, 34), "q": (112, 72, 40),
	"a": (250, 172, 134), "s": (232, 150, 116), "d": (190, 118, 92), "e": (128, 74, 60), "W": (250, 242, 224),
	"i": (236, 220, 182), "j": (196, 176, 134), "J": (150, 130, 96),
	"y": (255, 210, 92), "Y": (236, 162, 54), "z": (176, 104, 34),
	"w": (236, 236, 240), "g": (186, 188, 196),
	"M": (74, 72, 42), "N": (108, 106, 60), "O": (150, 146, 88),
	"R": (196, 58, 48), "T": (44, 128, 142), "f": (44, 40, 42), "F": (76, 70, 72), "o": (226, 150, 52), "n": (172, 100, 40),
	"b": (34, 36, 48), "B": (78, 86, 106), "u": (190, 168, 130), "U": (142, 122, 94),
	"V": (156, 60, 46), "v": (112, 42, 36), "r": (236, 104, 84),
}

PERFILES = {   # cabezas de perfil, mirando a la derecha
	"steller": [
		"......KKKKK.....", "....KKWWiiWKK...", "...KWWiiiiiiWKK.", "..KWiiiiKKiiiiiK", "..KjiiiiKKKijjiK", "..KjjiijijiiijjK",
		"..KKjjjjjKWKWKWK", "..KhKKjKKKKKKKK.", "..KhhhKddsKWKK..", "..KhhhhdssssssK.", "..KKhhhhhssddK..", "...KhhhhhhhhhK..", "....KKhhhhhKK...",
	],
	"josefina": [
		"...KKK..........", "..KyYYK.KKKKK...", "..KYyyKKyyyyyK..", "..KzYYKyyyyyyyK.", "...KKKyyyYYyyyK.", "...KYyyyYYyyYYK.",
		"...KYyyYYsaaaaK.", "...KzYyYdsaaaaK.", "....KYYsdsaKWaK.", "....KzYssaaKKaaK", ".....KKdsaaaaaK.", "......KdsaaadK..", ".......KKKKKK...",
	],
	"arthur": [
		"....KKKKKKK.....", "...KaaaaaaaKK...", "..KsaaaaaaaaaK..", ".KgwssaaaaaaaK..", ".KwwwssaawwwwK..", ".KwwwgssaaKWKK..",
		".KgwwgdssaaaaaK.", "..KgwwwwssdaaK..", "..KKgwwwwwwwwK..", "....KwwwwwKKwK..", "....KgwwwwwwwK..", ".....KgwwwwwK...", "......KgwwwK....",
	],
	"subordinado": [
		".....KKKKKK.....", "...KKNOONNMKK...", "..KMNOOKNNNNNK..", "..KMNNKNNNKNNNK.", ".KMMNNNKNOONKNK.", ".KMMNMMNNMNNNMNK",
		".KKKKKKKKKKKKKKK", "..KhhhKKsssKKKK.", "..KhhsdKsssKWsK.", "..KhhddssssssssK", "...KhhddsssssdK.", "...KKhdddssKKeK.", ".....KKdddssdK..", ".......KKKKKK...",
	],
	"albeiro": [
		"..KRK.KRK.......", ".KTWWKTWWKKK....", "KRKWWKKWWWTWKK..", "KWWKWWjWWWWWWRK.", ".KWWjWWjWWKWWWK.", "KRWWWjWWjWWjWWK.",
		"KTWKjnnonnonnnK.", ".KWWKhhhhhhhhhK.", "KRWKhhhsKssKKKK.", ".KTWKhsdsssKWsK.", "..KWKhhdsssssssK", "...KKhhhdsssssK.", ".....KhhdddssdK.", "......KKKKKKKK..",
	],
	"alfi": [
		".....KKKKKK.....", "...KKhhphhhKK...", "..KhhphhhphhhK..", "..KhhhhhphhhhK..", "..KhphhhhhhssK..", "..KhhhhsssKKKK..", "..KhhdssssKWsK..",
		"...KhdssrrssssK.", "...KKdssrrsssK..", "....KKdssssKeK..", ".....KKdhhhdK...", ".......KKKKK....",
	],
	"rosendo": [
		"..KKK....K..K...", ".KWiWKK.KWKKWK..", "KWiiiiWKKiKKiK..", "KiijiiiiWiKiiKK.", "KijiijiiiiiiiiWK", "KjiiiiKKiiiiijWK",
		".KjjiiKKKiiiijK.", ".KKjjjiijjjiKKK.", "..KddKKKKKKKKK..", "..KddddsssKWsK..", "..KfddfssssssdK.", "..KfffffFffffK..", "..KffFfffFffK...", "...KffffFffK....",
	],
	"sekita": [
		".....KKKKKK.....", "...KKbBBbbbKK...", "..KbbbbBBbbbbK..", ".KbbbbbbbBBbbK..", ".KbbbbbbbbbssK..", ".KbbbbsssssssK..", ".KbbbdssKKKKKK..",
		"..KbKdsKKgwKgwK.", "..KKKdssKKKsKK..", "...KKddsssssssK.", "....KKddssKKKK..", "......KKddddK...", "........KKKK....",
	],
}
ESPALDAS = {
	"sekita": [
		"....KKKKKKKK....", "...KbbBBbbbbK...", "..KbbbbBBbbbbK..", "..KbBbbbbBBbbK..", "..KbbBbbbbbbbK..", "..KbbbBBbbbbbK..", "..KsbbbbBbbbsK..",
		"..KdbbbbbbbbdK..", "...KbbbbbbbbK...", "...KKbbbbbbKK...", "....KdssssdK....", ".....KdssdK.....",
	],
	"steller": [
		".....KKKKKK.....", "...KKWiiiiWKK...", "..KWiiiiiiiijK..", "..KiiijiiijiijK.", "..KjiiiiiiiijjK.", "..KjjiijjiijjjK.",
		"..KKjjjKKjjjKKK.", "..KhhKKhhKKhhhK.", "..KhhhhhhhhhhhK.", "..KhhphhhhphhhK.", "...KhhhphhhhhK..", "...KKhhhhhhhKK..", "....KKhKhhKhK...",
	],
	"josefina": [
		".........KKK....", "...KKKKKKyYYK...", "..KyyyyyKYyyK...", ".KyyyYyyyKKK....", ".KyYYyyyyyYyK...", ".KyyyyYYyyyYK...",
		".KYyYyyyyYyYK...", ".KzYyyYyyyYzK...", "..KYYyyYYyYzK...", "..KzYYYYYYzK....", "...KKzzzzKK.....", "....KssssK......",
	],
	"arthur": [
		"...KKKKKKKK.....", "..KaaaaaaaaK....", ".KssaaaaaaasK...", "KgsssssssssdgK..", "KwgssssssssgwK..", "KwwggssssggwwK..",
		"KwwwwwwwwwwwwK..", "KgwwwgwwgwwwgK..", ".KgwwwwwwwwgK...", ".KKgwwgwwwgKK...", "...KgggwggK.....", "....KKKKKK......",
	],
	"subordinado": [
		".....KKKKKK.....", "...KKNOONNMKK...", "..KNOONKNNNMMK..", "..KNNKNNNKNNMK..", ".KNOONNKNNNNMMK.", ".KNNKNNNNNKNMMK.",
		".KMNNNKKKNNNMMK.", ".KKMMMMMMMMMMKK.", "..KKKKKKKKKKKK..", "..KhhphhhhphhK..", "...KhhhphhhhK...", "...KKhhhhhhKK...", ".....KdssdK.....",
	],
	"albeiro": [
		"..KRK.KTK.KRK...", ".KTWKKRWRKKWTK..", "KRKWWKWWWKWWKRK.", "KWWKWWjWjWWKWWK.", ".KWWjWWjWWjWWK..", "KRWWWjWWWjWWWRK.",
		"KTWjWWjWjWWjWTK.", ".KWWWjWWWjWWWK..", "..KnnonnnonnK...", "..KhhhhhhhhhK...", "..KhhphhhphhK...", "..KhhhhphhhhK...", "...KKhhhhhKK....",
	],
	"alfi": [
		"....KKKKKKKK....", "...KhhphhphhK...", "..KhphhhhhhphK..", "..KhhhphhphhhK..", "..KhhhhhhhhhhK..", "..KhphhhhhhphK..", "..KshhphhphhsK..",
		"..KdhhhhhhhhdK..", "...KhhhhhhhhK...", "...KKhhhhhhKK...", "....KdssssdK....", ".....KdssdK.....",
	],
	"rosendo": [
		"...K..KKKK..K...", "..KWKKWiiWKKWK..", "..KiKWiiiiWKiK..", ".KKiiiiiiiiiiKK.", ".KWiijiiiijiiWK.", "KWiiiiiiiiiiiijK",
		"KijiiijiijiiijjK", "KWiiiiiiiiiiiijK", ".KjijiiijiiijjK.", ".KKjjjjjjjjjjKK.", "..KKKddssddKKK..", "...KKdddsddKK...", "....KKKKKKKK....",
	],
}
FRENTES = {
	"sekita": [
		"....KKKKKKKK....", "...KbbBBbbbbK...", "..KbbBBbbbBbbK..", "..KbBbbbBBbbbK..", "..KbbsssssbbbK..", "..KbsssssssbbK..", "..KKKKKKKKKKKK..",
		"..KsKgwKKgwKsK..", "..KdKwgKKwgKdK..", "...KsKKssKKsK...", "...KdsssdsssK...", "....KdKKKKdK....", ".....KddddK.....",
	],
	"subordinado": [
		".....KKKKKK.....", "...KKNOONNMKK...", "..KNOONKNNNMMK..", "..KNNKNNNKNNMK..", ".KNOONNKNNNNMMK.", ".KMNNMNNMMNMMMK.",
		".KKKKKKKKKKKKKK.", "..KhKKKssKKKhK..", "..KhsWKssKWshK..", "..KKssssssssKK..", "...KsssddsssK...", "...KdsKKKKsdK...", "....KddssddK....", "...WKWKKKKWKW...",
	],
	"albeiro": [
		"...KRK.KK.KTK...", "..KTWKKRWKKWRK..", ".KRKWWKWWKWWKTK.", ".KWWKWWjjWWKWWK.", "KTWWjWWWWWWjWWRK", "KWWjWWjWWjWWjWWK",
		".KWKnonnonnonKK.", ".KTKhhhhhhhhKTK.", ".KWKhKsssKKhKWK.", "..KhsWKssKWshK..", "..KhssssssssdK..", "...KhsssdssdK...", "....KdsssddK....", ".....KKKKKK.....",
	],
	"alfi": [
		"....KKKKKKKK....", "...KhhphhphhK...", "..KhhphhhhphhK..", "..KhhhhhhhhhhK..", "..KhhKhhhhKhhK..", "..KhsssssssshK..", "..KsKKKssKKKsK..",
		"..KssWKssKWssK..", "..KsrrssssrrsK..", "...KrsssdsrsK...", "...KdsKKKKsdK...", "....KddssddK....",
	],
	"rosendo": [
		"..K..........K..", ".KWK..KKKK..KWK.", ".KiWKKWiiWKKWiK.", "..KiiiiiiiiiiK..", ".KWiijiiiijiiWK.", "KWiiiKKiiKKiiijK",
		"KijiiKKiiKKiijjK", ".KjjiiijjiiijjK.", "..KKKKKjjKKKKK..", "..KdKKKssKKKdK..", "..KdsWKssKWsdK..", "..KfdsssdssdfK..", "..KffFKKKKFffK..", "...KfffFfFffK...", "....KffFfffK....",
	],
}

# Cráneo de velociraptor que Kelvin lleva como gorra: frente, espalda y perfil (mirando a la derecha).
GORRAS = {
	"frente": ["....KKKKKKK....", "..KKWiiiiiWKK..", ".KWiiiiiiiiijK.", ".KiiKKiiiKKijK.", ".KjiKKijiKKjjK.", ".KKjijKiKjijKK.", "..KKWKWKWKWKK.."],
	"espalda": ["....KKKKKKK....", "..KKWiiiiiWKK..", ".KWiiiijiiiijK.", ".KiiijiiiijijK.", ".KjiiiijiiijjK.", "..KKjjjjjjjKK..", "....KKKKKKK...."],
	"perfil": ["...KKKKKK........", ".KKWiiiiWKKK.....", ".KWiiiiKKiiiKKK..", ".KiiijiKKiiiiiWK.", ".KjjiiiijjjijKiK.", "..KKjjjjKWKWKWKK.", "....KKKKKKKKKK..."],
}


def es_fondo(c: tuple, camino: bool = True) -> bool:
	r, g, b = c[:3]
	luz = 0.3 * r + 0.6 * g + 0.1 * b
	if g > r + 5 and g > b + 15 and luz > 45:
		return True
	if 55 < luz < 135 and g > r - 14 and g - b > 22:   # pasto en la sombra
		return True
	return camino and luz > 70 and r > g > b and r - b > 55 and (g - b) > (r - g) * 0.95


def cortar(nombre: str, hojas: dict) -> Image.Image:
	archivo, caja, conservar, borrar = CORTES[nombre]
	img = hojas[archivo].convert("RGBA").crop(caja)
	w, h = img.size
	protegido = Image.new("1", (w, h))
	for z in conservar:
		ImageDraw.Draw(protegido).rectangle(z, fill=1)
	en_camino = nombre not in ("arthur", "josefina")
	cola = deque((x, y) for x in range(w) for y in range(h) if x in (0, w - 1) or y in (0, h - 1))
	fuera = set()
	while cola:
		x, y = cola.popleft()
		if (x, y) in fuera or not (0 <= x < w and 0 <= y < h) or protegido.getpixel((x, y)):
			continue
		color = img.getpixel((x, y))
		tierra = nombre == "steller" and color[0] > 140 and 30 < color[0] - color[1] < 70 and color[1] - color[2] > 22
		if not es_fondo(color, en_camino) and not tierra:
			continue
		fuera.add((x, y))
		cola.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
	for z in borrar:
		fuera.update((x, y) for x in range(z[0], z[2] + 1) for y in range(z[1], z[3] + 1)
			if x < w and y < h and (max(img.getpixel((x, y))[:3]) > 48 or nombre == "arthur"))
	for p in fuera:
		img.putpixel(p, CLARO)
	# Solo la pieza conectada por los lados más grande (fuera matas sueltas).
	vistos, mejor = set(), []
	for inicio in ((x, y) for y in range(h) for x in range(w)):
		if inicio in vistos or not img.getpixel(inicio)[3]:
			continue
		vistos.add(inicio)
		pila, pieza = [inicio], []
		while pila:
			x, y = pila.pop()
			pieza.append((x, y))
			for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
				if 0 <= q[0] < w and 0 <= q[1] < h and q not in vistos and img.getpixel(q)[3]:
					vistos.add(q)
					pila.append(q)
		if len(pieza) > len(mejor):
			mejor = pieza
	salida = Image.new("RGBA", (w, h), CLARO)
	for p in mejor:
		salida.putpixel(p, img.getpixel(p))
	return salida.crop(salida.getbbox())


def rejilla(filas: list) -> Image.Image:
	img = Image.new("RGBA", (len(filas[0]), len(filas)), CLARO)
	for y, fila in enumerate(filas):
		for x, c in enumerate(fila):
			if c in TINTAS:
				img.putpixel((x, y), (*TINTAS[c], 255))
	return img


def luz(c: tuple) -> float:
	return (0.3 * c[0] + 0.6 * c[1] + 0.1 * c[2]) / 255


def es_piel(c: tuple) -> bool:
	r, g, b = c[:3]
	return r > 110 and r - g > 28 and b > 40 and b > g * 0.6


def tenir(img: Image.Image, oscuro: tuple, claro: tuple, piel: bool = False) -> Image.Image:
	"""Cambia el color de la ropa (o de la piel, si `piel`) conservando sus luces y el contorno."""
	img = img.copy()
	for y in range(img.height):
		for x in range(img.width):
			c = img.getpixel((x, y))
			if c[3] and max(c[:3]) > 62 and es_piel(c) == piel:
				t = min(1.0, max(0.0, (luz(c) - 0.2) / 0.5))
				img.putpixel((x, y), (*(round(a + (b - a) * t) for a, b in zip(oscuro, claro)), 255))
	return img


def tenir_pelo(img: Image.Image, oscuro: tuple, claro: tuple, filas: int) -> Image.Image:
	"""Cambia el color del pelo en las primeras `filas`."""
	img = img.copy()
	for y in range(min(filas, img.height)):
		for x in range(img.width):
			c = img.getpixel((x, y))
			if c[3] and max(c[:3]) > 44 and not (es_piel(c) and max(c[:3]) > 150):
				t = min(1.0, max(0.0, (luz(c) - 0.13) / 0.22))
				img.putpixel((x, y), (*(round(a + (b - a) * t) for a, b in zip(oscuro, claro)), 255))
	return img


def con_gorra(img: Image.Image, gorra: list, dx: int) -> Image.Image:
	"""Pone la gorra de hueso sobre el pelo, 2 filas más arriba."""
	g = rejilla(gorra)
	lienzo = Image.new("RGBA", (max(img.width, g.width) + 4, img.height + 1), CLARO)
	lienzo.paste(img, (2, 1), img)
	lienzo.alpha_composite(g, (2 + dx, 0))
	return lienzo.crop(lienzo.getbbox())


def sin_filas(img: Image.Image, filas: tuple) -> Image.Image:
	quedan = [y for y in range(img.height) if y not in filas]
	salida = Image.new("RGBA", (img.width, len(quedan)), CLARO)
	for nuevo, y in enumerate(quedan):
		salida.paste(img.crop((0, y, img.width, y + 1)), (0, nuevo))
	return salida


def ensanchar(img: Image.Image, columnas: int) -> Image.Image:
	m = img.width // 2
	salida = Image.new("RGBA", (img.width + columnas, img.height), CLARO)
	salida.paste(img.crop((0, 0, m, img.height)), (0, 0))
	for i in range(columnas):
		salida.paste(img.crop((m - 1 + i % 2, 0, m + i % 2, img.height)), (m + i, 0))
	salida.paste(img.crop((m, 0, img.width, img.height)), (m + columnas, 0))
	return salida


def montar(cabeza: list, cuerpo: Image.Image, dx: int, solape: int) -> Image.Image:
	"""Cabeza (rejilla) sobre un cuerpo: `dx` la mueve a la derecha; `solape`: filas que tapa."""
	c = rejilla(cabeza)
	lienzo = Image.new("RGBA", (40, c.height + cuerpo.height - solape), CLARO)
	lienzo.paste(cuerpo, (12, c.height - solape), cuerpo)
	lienzo.alpha_composite(c, (12 + dx, 0))
	return lienzo.crop(lienzo.getbbox())


def pasos_frente(img: Image.Image, igualar: bool = False, patas: int = 5) -> list:
	"""Quieto y dos pasos: en cada uno se levanta un pie. `igualar`: la referencia ya está dando un paso."""
	w, h = img.size
	m = w // 2
	if igualar:
		izquierda = img.crop((0, h - patas, m, h))
		img = img.copy()
		img.paste(izquierda.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (w - m, h - patas))
	cuadros = [img]
	for x0, x1 in ((0, m), (m, w)):
		paso = img.copy()
		paso.paste(CLARO, (x0, h - 1, x1, h))
		paso.paste(img.crop((x0, h - patas + 2, x1, h)), (x0, h - patas + 1))
		cuadros.append(paso)
	return cuadros


def pasos_perfil(img: Image.Image, pierna: Image.Image, x: int, patas: int = 3) -> list:
	"""Quieto con las piernas juntas y dos pasos con las piernas abiertas."""
	base = img.copy()
	base.paste(CLARO, (0, img.height - patas + 1, img.width, img.height))
	lejos = Image.eval(pierna.convert("RGB"), lambda v: int(v * 0.72)).convert("RGBA")
	lejos.putalpha(pierna.getchannel("A"))
	cuadros = []
	for atras, delante, orden in ((0, 0, False), (-2, 2, False), (-2, 2, True)):
		cuadro = Image.new("RGBA", (img.width + 4, img.height), CLARO)
		piezas = [(lejos, delante if orden else atras), (pierna, atras if orden else delante)]
		for pieza, dx in piezas:
			cuadro.alpha_composite(pieza, (max(0, 2 + x + dx), img.height - pierna.height))
		cuadro.alpha_composite(base, (2, 0))
		cuadros.append(cuadro)
	return cuadros


def hoja(nombre: str, frente: list, espalda: list, perfil: list, ancho: int = ANCHO, centro: float = None) -> None:
	salida = Image.new("RGBA", (ancho * 3, ALTO * 4), CLARO)
	espejo = [i.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for i in perfil]
	for fila, cuadros in enumerate((frente, espalda, espejo, perfil)):
		for columna, img in enumerate(cuadros):
			capa = Image.new("RGBA", (ancho, ALTO), CLARO)
			ImageDraw.Draw(capa).ellipse([ancho // 2 - 7, SUELO - 3, ancho // 2 + 6, SUELO + 1], fill=(24, 34, 18, 88))
			medio = img.width / 2
			if centro is not None:
				medio = centro if fila in (0, 3) else img.width - centro
			capa.alpha_composite(img, (round(ancho / 2 - medio), SUELO - img.height))
			salida.paste(capa, (columna * ancho, fila * ALTO))
	salida.save(SALIDA / (nombre + ".png"))
	print("%-12s %dx%d" % (nombre, *salida.size))


def con_hombreras(img: Image.Image, y: int) -> Image.Image:
	"""Cráneos de hueso en los hombros del Jefe Rosendo."""
	img = img.copy()
	pieza = rejilla([".KK..", "KWiK.", "KiKiK", "KjiiK", ".KKK."])
	img.alpha_composite(pieza, (0, y))
	img.alpha_composite(pieza.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (img.width - 5, y))
	return img


def baston(img: Image.Image, x: int) -> Image.Image:
	"""Bastón de Arthur con el cráneo de tricerátops, para el perfil y la espalda."""
	lienzo = Image.new("RGBA", (img.width + 6, 31), CLARO)
	lienzo.alpha_composite(img, (3, 31 - img.height))
	craneo = rejilla([".KWKWK.", "KWiiiWK", "KiKiiiK", "KiiijjK", ".KKjKK."])
	palo = rejilla(["KqK", "KpK"] * 12)
	lienzo.alpha_composite(palo, (x, 5))
	lienzo.alpha_composite(craneo, (max(0, x - 2), 0))
	return lienzo


def main(carpeta: Path) -> None:
	hojas = {k: Image.fromarray(nativa(carpeta / (PREFIJO + f), c)) for k, (f, c) in ARCHIVOS.items()}
	c = {k: cortar(k, hojas) for k in CORTES}
	for x, y in ((2, 24), (6, 25), (11, 21), (11, 22), (11, 24)):   # tierra pegada a los pies
		c["h_espalda"].putpixel((x, y), CLARO)
	c["m_perfil"] = sin_filas(c["m_perfil"], (4, 9, 18, 21))
	c["m_espalda"] = sin_filas(c["m_espalda"], (5, 9, 13, 25))
	ph = c["h_perfil"]
	pierna = ph.crop((4, ph.height - 3, 10, ph.height))

	hoja("hombre", pasos_frente(c["h_frente"]), pasos_frente(c["h_espalda"], True), pasos_perfil(ph, pierna, 4))
	hoja("mujer", pasos_frente(c["m_frente"]), pasos_frente(c["m_espalda"], True), pasos_perfil(c["m_perfil"], pierna, 4))

	# Cuerpos sin cabeza para los NPC.
	frente, espalda, perfil = (c[k].crop((0, 13, c[k].width, c[k].height)) for k in ("h_frente", "h_espalda", "h_perfil"))

	def npc(nombre: str, cuadros_frente: list, ropa: tuple, dx: tuple = (-1, -1), piel: tuple = None, perfil_=None, espalda_=None, hombreras: bool = False) -> None:
		e, p = tenir(espalda_ or espalda, *ropa), tenir(perfil_ or perfil, *ropa)
		if hombreras:
			e = con_hombreras(e, 0)
			p.alpha_composite(rejilla([".KK..", "KWiK.", "KiKiK", "KjiiK", ".KKK."]), (4, 1))
		pierna_ = p.crop((4, p.height - 3, 10, p.height))
		e, p = montar(ESPALDAS[nombre], e, dx[0], 2), montar(PERFILES[nombre], p, dx[1], 2)
		x = next(i for i in range(p.width) if p.getpixel((i, p.height - 3))[3])
		hoja(nombre, cuadros_frente, pasos_frente(e, True), pasos_perfil(p, pierna_, x - 1))

	npc("steller", pasos_frente(c["steller"], patas=4), ((66, 58, 52), (150, 136, 118)))
	npc("josefina", pasos_frente(c["josefina"], patas=4), ((190, 170, 150), (255, 252, 244)))
	npc("subordinado", pasos_frente(montar(FRENTES["subordinado"], frente, -1, 1)), ((120, 66, 30), (232, 152, 52)))
	npc("albeiro", pasos_frente(montar(FRENTES["albeiro"], frente, -1, 1)), ((170, 110, 40), (250, 196, 92)))
	oscuro = ((36, 34, 38), (104, 98, 102))
	jefe = con_hombreras(ensanchar(tenir(c["steller"].crop((0, 13, c["steller"].width, c["steller"].height)), *oscuro), 2), 0)
	npc("rosendo", pasos_frente(montar(FRENTES["rosendo"], jefe, 1, 3), patas=4), oscuro, (-1, -1), None, None, None, True)

	# Alfi: chaleco rojizo abierto.
	rojo = ((96, 36, 32), (178, 74, 56))
	torso = tenir(frente, *rojo)
	torso.alpha_composite(rejilla(["VVsasasVV", "VVassasVV", "KVsadasVK", "KVdsdsdVK", "KjjiijijK"]), (3, 0))
	npc("alfi", pasos_frente(montar(FRENTES["alfi"], torso, -1, 1)), rojo)

	# Sekita: bata raída abierta sobre la túnica naranja.
	bata = ((88, 72, 56), (196, 174, 136))
	torso = tenir(tenir(frente, *bata), *bata, True)
	torso.alpha_composite(rejilla(["uKsdsKu", "uKnooKu", "uKonnKu", "uKKKKKu", "UKnonKU", "UKKnKKU"]), (4, 0))
	npc("sekita", pasos_frente(montar(FRENTES["sekita"], torso, -1, 1)), bata,
		perfil_=tenir(perfil, *bata, True), espalda_=tenir(espalda, *bata, True))

	# Kelvin: el Hombre de la referencia con la ropa gastada y el cráneo de velociraptor.
	gastada = ((62, 50, 40), (142, 118, 88))
	k = {v: tenir(c[f"h_{v}"], *gastada) for v in ("frente", "espalda", "perfil")}
	for v in k:
		k[v].paste(c[f"h_{v}"].crop((0, 0, c[f"h_{v}"].width, 12)), (0, 0))
	pierna_k = k["perfil"].crop((4, 22, 10, 25))
	perfil_k = con_gorra(k["perfil"], GORRAS["perfil"], 0)
	x = next(i for i in range(perfil_k.width) if perfil_k.getpixel((i, perfil_k.height - 3))[3])
	hoja("kelvin", pasos_frente(con_gorra(k["frente"], GORRAS["frente"], 0)), pasos_frente(con_gorra(k["espalda"], GORRAS["espalda"], 0), True),
		pasos_perfil(perfil_k, pierna_k, x - 1))

	# Lucía: la Mujer de la referencia con el pelo rubio opaco y quemaduras en el vestido.
	rubio = ((112, 80, 44), (206, 166, 96))
	m = {v: tenir_pelo(c[f"m_{v}"], *rubio, 13 if v == "frente" else 15) for v in ("frente", "espalda", "perfil")}
	for x, y in ((6, 18), (9, 19), (8, 14)):
		m["frente"].putpixel((x, y), (74, 44, 30, 255))
	hoja("lucia", pasos_frente(m["frente"]), pasos_frente(m["espalda"], True), pasos_perfil(m["perfil"], pierna, 4))

	# Arthur: túnica con mangas y bastón.
	tunica = ((84, 54, 30), (190, 140, 84))
	e = tenir(tenir(espalda, *tunica), *tunica, True)
	p = tenir(tenir(perfil, *tunica), *tunica, True)
	e, p = montar(ESPALDAS["arthur"], pasos_frente(e, True)[0], 1, 2), montar(PERFILES["arthur"], p, -2, 2)
	e, p = baston(e, e.width + 2), baston(p, p.width + 2)
	hoja("arthur", [c["arthur"]] * 3, [e] * 3, [p] * 3, 32, 12)


if __name__ == "__main__":
	if len(sys.argv) < 2:
		print(__doc__)
		sys.exit(1)
	main(Path(sys.argv[1]))
