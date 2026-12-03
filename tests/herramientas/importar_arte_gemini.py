"""Importa el arte de referencia del autor (imágenes de Gemini) al tamaño del juego.

Uso (desde la raíz del proyecto):
    python tests/herramientas/importar_arte_gemini.py "C:/Users/ASUS/Pictures/Imagenes Dino-dots"

Las imágenes originales (JPG de 2048 px) NO se copian al repositorio: este script solo
guarda las versiones reducidas:
  assets/sprites/dinos/<id>.png             64x64, mirando a la izquierda (combate y cartas);
                                            el dino del jugador se dibuja reflejado
  assets/sprites/personajes/retratos/*.png  64x64 (Hombre, Mujer, Arthur, Josefina, Steller)

Pasos: quita el fondo de cuadros gris (relleno desde los bordes con los grises neutros),
quita los textos y manchas sueltas, recorta, reduce con promedio y limpia la transparencia
y la paleta para que quede como pixel art.
"""
import sys
from collections import deque
from pathlib import Path
from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
PREFIJO = "Gemini_Generated_Image_"

# archivo (sin el prefijo) -> (ruta de salida, tamaño máximo)
DINOS = {
	"qsphenqsphenqsph.jpg": "t_rey",
	"pwsizwpwsizwpwsi.jpg": "veloraz",
	"pwsizwpwsizwpwsi (1).jpg": "carnivex",
	"pwsizwpwsizwpwsi (2).jpg": "dracobeast",
	"pwsizwpwsizwpwsi (3).jpg": "mozza",
	"pwsizwpwsizwpwsi (4).jpg": "ictiorey",
	"pwsizwpwsizwpwsi (5).jpg": "dunkletipus",
	"pwsizwpwsizwpwsi (6).jpg": "spirokraken",
	"pwsizwpwsizwpwsi (7).jpg": "trice",
	"pwsizwpwsizwpwsi (12).jpg": "parasiphon",
	"pwsizwpwsizwpwsi (8).jpg": "brontopress",
	"pwsizwpwsizwpwsi (9).jpg": "estegostrius",
	"pwsizwpwsizwpwsi (10).jpg": "saberbeast",
	"pwsizwpwsizwpwsi (11).jpg": "mamuthus",
}
RETRATOS = {
	"iq0g62iq0g62iq0g (1).jpg": "josefina",
	"iq0g62iq0g62iq0g (2).jpg": "arthur",
	"iq0g62iq0g62iq0g.jpg": "steller",
}
PAREJA = "68y85k68y85k68y8.jpg"        # Hombre (izquierda) y Mujer (derecha)
# El esqueleto con la bolsa (iu5oiaiu5oiaiu5o.jpg) queda borroso reducido al tamaño del mapa:
# se usa solo como guía del dibujado a mano de generar_sprites_mapa.py.

# Ajustes por imagen: "borrar" = rectángulos (en fracciones del ancho/alto) con textos
# que hay que quitar; "brillo_max" = el fondo no pasa de ese brillo (para no borrar blancos).
AJUSTES = {
	"pwsizwpwsizwpwsi (4).jpg": {"borrar": [(0.0, 0.76, 1.0, 1.0)]},     # texto "Ictiorey"
	"pwsizwpwsizwpwsi (5).jpg": {"borrar": [(0.0, 0.0, 0.6, 0.12)]},     # texto "Dunkletipus"
	"iq0g62iq0g62iq0g (1).jpg": {"brillo_max": 241},                     # vestido blanco de Josefina
	"pwsizwpwsizwpwsi (7).jpg": {"espejo": True},                        # Trice: que mire a la izquierda
}

LADO_DINO = 64
LADO_RETRATO = 64
SAT_FONDO = 16        # diferencia máx. entre canales para considerar gris el fondo
BRILLO_FONDO = 105    # brillo mínimo del fondo de cuadros
COLORES = 32


def quitar_fondo(img: Image.Image, brillo_max: int = 256) -> Image.Image:
	"""Rellena desde los bordes los píxeles grises claros y los vuelve transparentes."""
	img = img.convert("RGBA")
	w, h = img.size
	px = img.load()

	def es_fondo(p) -> bool:
		return BRILLO_FONDO <= max(p[:3]) < brillo_max and max(p[:3]) - min(p[:3]) <= SAT_FONDO

	visto = bytearray(w * h)
	cola = deque()
	for x in range(w):
		cola.extend([(x, 0), (x, h - 1)])
	for y in range(h):
		cola.extend([(0, y), (w - 1, y)])
	while cola:
		x, y = cola.popleft()
		i = y * w + x
		if visto[i]:
			continue
		visto[i] = 1
		if not es_fondo(px[x, y]):
			continue
		px[x, y] = (0, 0, 0, 0)
		if x > 0: cola.append((x - 1, y))
		if x < w - 1: cola.append((x + 1, y))
		if y > 0: cola.append((x, y - 1))
		if y < h - 1: cola.append((x, y + 1))
	return img


def quedarse_con_lo_principal(img: Image.Image, fraccion_min: float = 0.02) -> Image.Image:
	"""Borra las piezas sueltas pequeñas (textos, chispas lejanas) comparadas con la mayor."""
	w, h = img.size
	px = img.load()
	etiqueta = [0] * (w * h)
	piezas = []
	for y0 in range(h):
		for x0 in range(w):
			i0 = y0 * w + x0
			if etiqueta[i0] or px[x0, y0][3] == 0:
				continue
			n = len(piezas) + 1
			pila = [(x0, y0)]
			etiqueta[i0] = n
			celdas = []
			while pila:
				x, y = pila.pop()
				celdas.append((x, y))
				for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
					nx, ny = x + dx, y + dy
					if 0 <= nx < w and 0 <= ny < h:
						j = ny * w + nx
						if not etiqueta[j] and px[nx, ny][3] > 0:
							etiqueta[j] = n
							pila.append((nx, ny))
			piezas.append(celdas)
	if not piezas:
		return img
	mayor = max(len(p) for p in piezas)
	for celdas in piezas:
		if len(celdas) < mayor * fraccion_min:
			for x, y in celdas:
				px[x, y] = (0, 0, 0, 0)
	return img


def reducir(img: Image.Image, tam_max: tuple, colores: int = COLORES) -> Image.Image:
	"""Recorta lo visible y lo reduce (promedio con alfa premultiplicado) a tam_max."""
	caja = img.getbbox()
	img = img.crop(caja)
	escala = min(tam_max[0] / img.width, tam_max[1] / img.height)
	nuevo = (max(1, round(img.width * escala)), max(1, round(img.height * escala)))
	premult = img.convert("RGBa").resize(nuevo, Image.BOX).convert("RGBA")
	# Alfa binario: pixel art sin bordes semitransparentes.
	alfa = premult.getchannel("A").point(lambda a: 255 if a >= 110 else 0)
	rgb = premult.convert("RGB").quantize(colors=colores, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
	salida = rgb.convert("RGBA")
	salida.putalpha(alfa)
	return salida


def en_lienzo(img: Image.Image, tam: tuple, abajo: bool = True) -> Image.Image:
	"""Centra la imagen en un lienzo transparente (apoyada abajo si `abajo`)."""
	lienzo = Image.new("RGBA", tam, (0, 0, 0, 0))
	x = (tam[0] - img.width) // 2
	y = tam[1] - img.height if abajo else (tam[1] - img.height) // 2
	lienzo.paste(img, (x, y), img)
	return lienzo


def preparar(ruta: Path, recorte=None) -> Image.Image:
	ajustes = AJUSTES.get(ruta.name.removeprefix(PREFIJO), {})
	img = Image.open(ruta)
	if recorte is not None:
		img = img.crop(recorte)
	# Reducir primero a la mitad acelera el relleno sin perder detalle útil.
	img = img.resize((img.width // 2, img.height // 2), Image.BOX)
	img = quitar_fondo(img, ajustes.get("brillo_max", 256))
	for fx0, fy0, fx1, fy1 in ajustes.get("borrar", []):
		vacio = Image.new("RGBA", (int((fx1 - fx0) * img.width), int((fy1 - fy0) * img.height)), (0, 0, 0, 0))
		img.paste(vacio, (int(fx0 * img.width), int(fy0 * img.height)))
	if ajustes.get("espejo", False):
		img = img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
	return quedarse_con_lo_principal(img)


def guardar(img: Image.Image, ruta: str) -> None:
	destino = RAIZ / ruta
	destino.parent.mkdir(parents=True, exist_ok=True)
	img.save(destino)
	print("Generado", ruta, img.size)


# Cara del Hombre sin barba (GDD 4.1): se pinta sobre la de la imagen, desde (27, 15).
CARA_SIN_BARBA = [
	"DLLLMMLLLMD.",
	"DLLLMLLLLMD.",
	"DMLLKKKKMMD.",
	".DLLMDDMMD..",
	".DMLLLLMMD..",
	"..DMLLMMD...",
	"...DDDDD....",
]
TONOS_CARA = {"L": (0xF9, 0xB0, 0x8C, 255), "M": (0xE0, 0x90, 0x70, 255), "D": (0xA8, 0x62, 0x48, 255), "K": (0x5A, 0x2E, 0x24, 255)}


def limpiar_pareja(img: Image.Image, nombre: str) -> Image.Image:
	"""Quita la sombra gris y el fondo que quedó entre los brazos y las piernas."""
	for y in range(26, img.height):
		for x in range(img.width):
			r, g, b, a = img.getpixel((x, y))
			neutro = max(r, g, b) - min(r, g, b) < 16 and max(r, g, b) > 58
			palido = r > 200 and r - b < 58
			if a and (neutro or palido):
				img.putpixel((x, y), (0, 0, 0, 0))
	img = quedarse_con_lo_principal(img)
	if nombre == "hombre":
		for y, fila in enumerate(CARA_SIN_BARBA):
			for x, c in enumerate(fila):
				if c in TONOS_CARA:
					img.putpixel((27 + x, 15 + y), TONOS_CARA[c])
	return img


def importar_pareja(carpeta: Path) -> None:
	pareja = Image.open(carpeta / (PREFIJO + PAREJA))
	mitad = pareja.width // 2
	for nombre, recorte in (("hombre", (0, 0, mitad, pareja.height)), ("mujer", (mitad, 0, pareja.width, pareja.height))):
		img = reducir(preparar(carpeta / (PREFIJO + PAREJA), recorte), (LADO_RETRATO, LADO_RETRATO))
		img = limpiar_pareja(en_lienzo(img, (LADO_RETRATO, LADO_RETRATO)), nombre)
		guardar(en_lienzo(img.crop(img.getbbox()), (LADO_RETRATO, LADO_RETRATO)), f"assets/sprites/personajes/retratos/{nombre}.png")


def main(carpeta: Path) -> None:
	for archivo, id_dino in DINOS.items():
		img = reducir(preparar(carpeta / (PREFIJO + archivo)), (LADO_DINO, LADO_DINO))
		guardar(en_lienzo(img, (LADO_DINO, LADO_DINO)), f"assets/sprites/dinos/{id_dino}.png")
	for archivo, nombre in RETRATOS.items():
		img = reducir(preparar(carpeta / (PREFIJO + archivo)), (LADO_RETRATO, LADO_RETRATO))
		guardar(en_lienzo(img, (LADO_RETRATO, LADO_RETRATO)), f"assets/sprites/personajes/retratos/{nombre}.png")
	importar_pareja(carpeta)


if __name__ == "__main__":
	if len(sys.argv) < 2:
		print(__doc__)
		sys.exit(1)
	main(Path(sys.argv[1]))
