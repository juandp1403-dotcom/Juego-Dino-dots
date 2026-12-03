"""Importa los dinos y los retratos desde las imágenes del autor, en su resolución nativa.

Uso (desde la raíz del proyecto):
    python tests/herramientas/importar_arte_gemini.py "C:/Users/ASUS/Pictures/Imagenes Dino-dots"

Salida:
  assets/sprites/dinos/<id>.png             píxeles originales (o exactamente la mitad), mirando a la
                                            izquierda; el dino del jugador se dibuja reflejado
  assets/sprites/dinos/mini/<id>.png        los mismos, en pequeño, para la lista del equipo
  assets/sprites/personajes/retratos/*.png  cuerpo entero del jugador y de los NPC (combate y menús)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from referencias import PREFIJO, a_la_mitad, nativa, recortada, reducida, sin_cuadros

RAIZ = Path(__file__).resolve().parents[2]
P = "pwsizwpwsizwpwsi"
# id: (archivo sin prefijo, tamaño de su píxel, reducir a la mitad (o el factor), opciones de sin_cuadros)
DINOS = {
	"t_rey": ("qsphenqsphenqsph.jpg", 20.48, False, {}),
	"veloraz": (P + ".jpg", 11.38, True, {"minimo": 0.002}),
	"carnivex": (P + " (1).jpg", 10.24, True, {}),
	"dracobeast": (P + " (2).jpg", 10.24, True, {}),
	"mozza": (P + " (3).jpg", 10.24, True, {}),
	"ictiorey": (P + " (4).jpg", 10.24, True, {"huecos": ((134, 116),)}),
	"dunkletipus": (P + " (5).jpg", 11.38, True, {}),
	"spirokraken": (P + " (6).jpg", 17.07, False, {"huecos": ((29, 58), (93, 80), (66, 83))}),
	"trice": (P + " (7).jpg", 22.75, False, {}),
	"parasiphon": (P + " (12).jpg", 10.24, True, {}),
	"brontopress": (P + " (8).jpg", 10.24, True, {"huecos": ((154, 135), (126, 140))}),
	"estegostrius": (P + " (9).jpg", 20.48, False, {}),
	"saberbeast": (P + " (10).jpg", 10.24, True, {}),
	"mamuthus": (P + " (11).jpg", 10.24, True, {}),
	"arctodus": ("loddoqloddoqlodd.jpg", 10.75, 74 / 129, {}),   # de pie: el más alto que cabe en combate
}
MIRAN_A_LA_DERECHA = ["trice"]
# Filas con el nombre escrito que se borran antes: id -> (desde, hasta).
TEXTOS = {"ictiorey": (158, 200), "dunkletipus": (0, 20)}

MINI = (30, 21)   # tamaño máximo

NPC = "r0t2j0r0t2j0r0t2.jpg"
PAREJA = "68y85k68y85k68y8.jpg"
# nombre: (archivo, tamaño de su píxel, reducir, recorte nativo x0 y0 x1 y1 o None, opciones)
RETRATOS = {
	"steller": ("iq0g62iq0g62iq0g.jpg", 10.24, True, None, {"torso": 88}),
	"josefina": ("iq0g62iq0g62iq0g (1).jpg", 10.24, True, None, {"huecos": ((115, 93),)}),
	"arthur": ("iq0g62iq0g62iq0g (2).jpg", 12.8, True, None, {}),
	"hombre": (PAREJA, 11.47, True, (20, 2, 110, 134), {"suelo": 112, "torso": 50}),
	"mujer": (PAREJA, 11.47, True, (140, 2, 220, 134), {"suelo": 112, "torso": 50}),
	"subordinado": (NPC, 5.12, False, (8, 10, 66, 97), {"suelo": 76, "torso": 40}),
	"albeiro": (NPC, 5.12, False, (80, 9, 121, 97), {"suelo": 76, "torso": 38}),
	"rosendo": (NPC, 5.12, False, (136, 9, 193, 97), {"suelo": 76}),
	"kelvin": (NPC, 5.12, False, (8, 102, 64, 190), {"suelo": 76, "torso": 34}),
	"lucia": (NPC, 5.12, False, (64, 107, 102, 190), {"suelo": 70, "torso": 28}),
	"alfi": (NPC, 5.12, False, (101, 104, 148, 190), {"suelo": 74, "torso": 30}),
	"sekita": (NPC, 5.12, False, (148, 112, 190, 190), {"suelo": 66, "torso": 30}),
}


def guardar(img: np.ndarray, ruta: str) -> None:
	final = recortada(img)
	final.save(RAIZ / ruta)
	print("%-52s %dx%d" % (ruta, *final.size))


def miniaturas() -> None:
	(RAIZ / "assets/sprites/dinos/mini").mkdir(exist_ok=True)
	for nombre in DINOS:
		img = np.array(Image.open(RAIZ / "assets/sprites/dinos" / (nombre + ".png")).convert("RGBA"))
		guardar(reducida(img, min(MINI[0] / img.shape[1], MINI[1] / img.shape[0])), "assets/sprites/dinos/mini/%s.png" % nombre)


def main(carpeta: Path) -> None:
	leidas = {}

	def leer(archivo: str, celda: float) -> np.ndarray:
		if archivo not in leidas:
			leidas[archivo] = nativa(carpeta / (PREFIJO + archivo), celda)
		return leidas[archivo]

	for nombre, (archivo, celda, mitad, opciones) in DINOS.items():
		a = leer(archivo, celda).copy()
		if nombre in TEXTOS:
			a[slice(*TEXTOS[nombre])] = 160
		img = sin_cuadros(a, **opciones)
		if mitad:
			if nombre == "arctodus":   # en el mapa va un poco más grande que la mitad
				Image.fromarray(a_la_mitad(reducida(np.array(recortada(img)), 2 / 3))).save(RAIZ / "assets/sprites/mapas/efectos/arctodus.png")
			img = a_la_mitad(img) if mitad is True else reducida(np.array(recortada(img)), mitad)
		if nombre in MIRAN_A_LA_DERECHA:
			img = img[:, ::-1]
		guardar(img, "assets/sprites/dinos/%s.png" % nombre)
	miniaturas()
	for nombre, (archivo, celda, mitad, recorte, opciones) in RETRATOS.items():
		a = leer(archivo, celda)
		if recorte:
			x0, y0, x1, y1 = recorte
			a = a[y0:y1, x0:x1]
		img = sin_cuadros(a, **opciones)
		guardar(a_la_mitad(img) if mitad else img, "assets/sprites/personajes/retratos/%s.png" % nombre)


if __name__ == "__main__":
	if len(sys.argv) < 2:
		print(__doc__)
		sys.exit(1)
	main(Path(sys.argv[1]))
