"""Compone la banda sonora (GDD 15.1): tambores, huesos, flautas y cantos neandertales en 8 bits.

Uso (desde la raíz del proyecto):  python tests/herramientas/generar_musica.py [canción]
Salida: assets/audio/musica/<canción>.wav, en bucle.

Notación: "A4:4" es un la de 4 semicorcheas y ".:4" un silencio; cada compás (entre |) suma 16.
En los tambores, cada letra es una semicorchea: x fuerte, o suave, . nada.
"""
import sys
import numpy as np
import chip
from chip import SRX

COMPAS = 16


def leer(partitura: str) -> list:
	notas, paso = [], 0
	for i, compas in enumerate(c for c in partitura.split("|") if c.strip()):
		total = 0
		for pieza in compas.split():
			nota, largo = pieza.split(":")
			if nota != ".":
				notas.append((paso + total, nota, int(largo)))
			total += int(largo)
		assert total % COMPAS == 0, "compás %d: %s suma %d" % (i + 1, compas, total)
		paso += total
	return notas, paso


class Cancion:
	def __init__(self, bpm: float, compases: int):
		self.paso = 60 / bpm / 4
		self.pasos = compases * COMPAS
		self.mezcla = np.zeros(int(round(self.pasos * self.paso * chip.SR)) * chip.X)

	def _poner(self, sonido: np.ndarray, paso: float, volumen: float) -> None:
		"""En círculo: lo que suena después del final se oye al principio."""
		i = int(paso * self.paso * SRX) % len(self.mezcla)
		corte = min(len(sonido), len(self.mezcla) - i)
		self.mezcla[i:i + corte] += sonido[:corte] * volumen
		self.mezcla[:len(sonido) - corte] += sonido[corte:] * volumen

	def voz(self, instrumento, volumen: float, desde: int, partitura: str, eco: float = 0.0, octava: int = 0) -> None:
		"""Toca la partitura a partir del compás `desde` (el primero es el 0)."""
		notas, largo = leer(partitura)
		assert desde * COMPAS + largo <= self.pasos, "la voz se sale de la canción: %s" % partitura[:40]
		for paso, nota, pasos in notas:
			sonido = instrumento(chip.hz(nota) * 2 ** octava, pasos * self.paso * 0.94)
			self._poner(sonido, desde * COMPAS + paso, volumen)
			if eco:
				self._poner(sonido, desde * COMPAS + paso + 3, volumen * eco)
				self._poner(sonido, desde * COMPAS + paso + 6, volumen * eco * eco)

	def ritmo(self, desde: int, veces: int, volumen: float = 1.0, **tambores: str) -> None:
		for nombre, patron in tambores.items():
			patron = patron.replace(" ", "")
			assert len(patron) % COMPAS == 0, nombre + " " + patron
			compases = len(patron) // COMPAS
			for i in range(veces * COMPAS):
				letra = patron[i % len(patron)]
				if letra != ".":
					fuerza = (1.0 if letra == "x" else 0.5) * volumen * MEZCLA[nombre]
					self._poner(chip.TAMBORES[nombre](), desde * COMPAS + i, fuerza)

	def guardar(self, nombre: str, rms: float = 0.2) -> None:
		chip.guardar(chip.comprimir(chip.bajar(self.mezcla, True), rms), "musica/%s.wav" % nombre, True)


MEZCLA = {"bombo": 1.0, "grave": 0.8, "medio": 0.65, "agudo": 0.5, "palos": 0.3, "palmas": 0.5, "sonajero": 0.22, "uh": 0.8}


def titulo() -> Cancion:
	"""Título y cinemática inicial: la tribu alrededor del fuego."""
	c = Cancion(98, 24)
	lento = dict(bombo="x.....x...x.....", grave="......o.....x.x.", palos="....x.......x...")
	lleno = dict(bombo="x..x..x...x.....", grave="......o.x...x.xo", medio="..............ox", palos="....x.......x..o", sonajero="o.x.o.x.o.x.o.x.")
	c.ritmo(0, 4, **lento)
	c.ritmo(4, 8, **lleno)
	c.ritmo(12, 4, bombo="x...x...x...x...", grave="..x...x...x...xx", palmas="....x.......x...", uh="............x...")
	c.ritmo(16, 7, **lleno)
	c.ritmo(23, 1, bombo="x...............", grave="..x.x.x.x.x.....", medio="...........xxxxx")
	tema = """A4:4 C5:2 D5:6 C5:2 A4:2 | G4:4 A4:8 .:4 | F4:4 G4:2 A4:6 G4:2 F4:2 | D4:12 .:4 |
		A4:4 C5:2 D5:6 F5:2 D5:2 | C5:4 D5:8 .:4 | A4:2 C5:2 A4:2 G4:2 F4:4 G4:4 | D4:12 .:4"""
	c.voz(chip.flauta, 0.5, 4, tema, 0.35)
	c.voz(chip.flauta, 0.5, 16, tema, 0.35)
	c.voz(chip.coro, 0.5, 12, """D3:3 .:1 D3:3 .:1 F3:6 .:2 | G3:3 .:1 F3:3 .:1 D3:6 .:2 |
		D3:3 .:1 D3:3 .:1 F3:6 .:2 | G3:3 .:1 A3:3 .:1 D3:6 .:2""")
	c.voz(chip.grunido, 0.36, 16, "D3:14 .:2 | C3:14 .:2 | F3:14 .:2 | D3:14 .:2 | D3:14 .:2 | C3:14 .:2 | F3:8 G3:8 | D3:14 .:2")
	c.voz(chip.tronco, 0.42, 0, "D2:14 .:2 | D2:8 C2:8 |" * 2 + "D2:14 .:2 | C2:14 .:2 | F2:14 .:2 | D2:14 .:2 |" * 2
		+ "D2:14 .:2 | G2:8 D2:8 |" * 2 + "D2:14 .:2 | C2:14 .:2 | F2:14 .:2 | D2:14 .:2 |" * 2)
	c.voz(chip.hueso, 0.3, 4, "D4:4 A4:2 D4:4 A4:2 F4:4 | C4:4 G4:2 C4:4 G4:2 E4:4 | F4:4 C5:2 F4:4 C5:2 A4:4 | D4:4 A4:2 D4:4 A4:2 F4:4 |" * 2)
	return c


def prado() -> Cancion:
	"""Prado inicial: tranquilo, flauta y huesos."""
	c = Cancion(88, 16)
	c.ritmo(0, 16, 0.75, bombo="x.......o.......", medio="......o.....o.o.", sonajero="..o...o...o...o.")
	c.voz(chip.hueso, 0.42, 0, ("C4:2 G4:2 C5:2 G4:2 E4:2 G4:2 C5:2 G4:2 | A3:2 E4:2 A4:2 E4:2 C4:2 E4:2 A4:2 E4:2 |"
		"D4:2 A4:2 D5:2 A4:2 G4:2 A4:2 D5:2 A4:2 | G3:2 D4:2 G4:2 D4:2 A3:2 D4:2 G4:2 D4:2 |") * 4)
	c.voz(chip.flauta, 0.5, 2, ".:8 G4:4 A4:4 | C5:6 A4:2 G4:8", 0.35)
	c.voz(chip.flauta, 0.5, 4, """E5:6 D5:2 C5:4 A4:4 | C5:10 .:2 A4:2 C5:2 | D5:6 C5:2 A4:4 G4:4 | A4:10 .:6 |
		E5:6 D5:2 C5:4 A4:4 | C5:6 E5:2 A5:6 G5:2 | D5:6 E5:2 D5:4 A4:4 | G4:12 .:4 |
		.:4 C5:2 D5:2 E5:6 G5:2 | E5:8 D5:2 C5:2 A4:4 | D5:4 A4:4 G4:4 A4:4 | G4:12 .:4""", 0.35)
	c.voz(chip.tronco, 0.36, 0, "C2:14 .:2 | A2:14 .:2 | D2:14 .:2 | G2:14 .:2 |" * 4)
	return c


def aldea() -> Cancion:
	"""Las dos tribus: alegre, con palmas."""
	c = Cancion(116, 24)
	base = dict(bombo="x.....x.x.......", medio="...o..o....o..oo", palos="x.o.x.o.x.o.x.o.", palmas="....x.......x...")
	c.ritmo(0, 23, 0.8, **base)
	c.ritmo(23, 1, 0.8, bombo="x.......x.......", medio="..x.x.x...x.....", agudo="............xxxx")
	c.voz(chip.hueso, 0.6, 0, """G4:2 B4:2 D5:2 B4:2 E5:4 D5:4 | G4:2 A4:2 B4:2 D5:2 A4:8 | G4:2 B4:2 D5:2 B4:2 E5:4 G5:4 | D5:2 B4:2 A4:2 B4:2 G4:8 |""" * 2
		+ """E5:3 E5:3 D5:2 B4:4 D5:4 | E5:3 E5:3 G5:2 D5:8 | E5:3 E5:3 D5:2 B4:4 A4:4 | B4:2 A4:2 G4:2 A4:2 B4:8 |
		E5:3 E5:3 D5:2 B4:4 D5:4 | E5:3 G5:3 A5:2 G5:8 | E5:2 D5:2 B4:2 D5:2 A4:4 B4:4 | G4:12 .:4 |"""
		+ """G4:2 B4:2 D5:2 B4:2 E5:4 D5:4 | G4:2 A4:2 B4:2 D5:2 A4:8 | G4:2 B4:2 D5:2 B4:2 E5:4 G5:4 | D5:2 B4:2 A4:2 B4:2 G4:8 |""" * 2)
	c.voz(chip.flauta, 0.36, 4, "B4:8 G4:8 | D5:12 .:4 | B4:8 E5:8 | D5:12 .:4", 0.3)
	c.voz(chip.flauta, 0.42, 16, """D5:6 E5:2 G5:8 | E5:4 D5:4 A4:8 | D5:6 E5:2 G5:4 A5:4 | G5:12 .:4 |
		D5:6 E5:2 G5:8 | A5:4 G5:4 E5:8 | D5:4 E5:4 D5:4 B4:4 | G4:12 .:4""", 0.3)
	c.voz(chip.grunido, 0.36, 8, "E3:4 .:4 E3:4 .:4 | G3:4 .:4 G3:4 .:4 | E3:4 .:4 E3:4 .:4 | D3:4 .:4 D3:4 .:4 |" * 2)
	c.voz(chip.cuerda, 0.6, 0, "G2:6 G2:2 D2:8 | G2:6 A2:2 D2:8 | G2:6 G2:2 E2:8 | D2:8 G2:8 |" * 2
		+ "E2:6 E2:2 B2:8 | E2:6 G2:2 D2:8 | E2:6 E2:2 B2:8 | D2:8 G2:8 |" * 2 + "G2:6 G2:2 D2:8 | G2:6 A2:2 D2:8 | G2:6 G2:2 E2:8 | D2:8 G2:8 |" * 2)
	return c


def volcan() -> Cancion:
	"""Ladera, cueva y cima: oscuro y tenso."""
	c = Cancion(84, 16)
	c.ritmo(0, 8, bombo="x..o......x.....", grave="........o...x...", sonajero="........o.......")
	c.ritmo(8, 8, bombo="x..o..x...x.....", grave="......o...o.x.x.", medio="..............xo", palos="....o.......o...")
	c.voz(chip.tronco, 0.55, 0, "E2:15 .:1 | E2:8 F2:7 .:1 | E2:15 .:1 | G2:8 F2:7 .:1 |" * 4)
	c.voz(chip.grunido, 0.5, 2, ".:8 E3:4 .:4 | G3:4 F3:8 .:4")
	c.voz(chip.grunido, 0.5, 6, ".:8 E3:4 .:4 | B2:4 E3:8 .:4")
	c.voz(chip.flauta, 0.46, 4, "B4:6 A4:2 G4:4 F4:4 | E4:12 .:4", 0.45)
	c.voz(chip.flauta, 0.46, 8, """E5:8 D5:4 B4:4 | A4:4 B4:8 .:4 | G4:6 A4:2 B4:4 G4:4 | F4:4 E4:8 .:4 |
		E5:8 G5:4 E5:4 | D5:4 B4:8 .:4 | A4:4 G4:4 F4:4 G4:4 | E4:12 .:4""", 0.45)
	c.voz(chip.hueso, 0.28, 8, "E4:3 B4:3 E5:2 B4:3 G4:3 E4:2 | E4:3 B4:3 D5:2 B4:3 G4:3 E4:2 |" * 4)
	return c


def combate() -> Cancion:
	"""Las batallas: tambores a toda velocidad, bajo al galope, cuerno de mamut y gritos. Sin flauta: sonaba a pájaro."""
	c = Cancion(172, 36)
	galope = dict(bombo="x..xx..xx..xx.x.", grave="..x...x...x...x.", palos="x.x.x.x.x.x.x.x.", sonajero="o.o.x.o.o.o.x.o.", palmas="....x.......x...")
	c.ritmo(0, 3, bombo="x.x.x.x.x.x.x.x.", grave="x...x...x...x...", medio="..xx..xx..xx..xx", uh="x...............")
	c.ritmo(3, 1, bombo="x...x...x...x...", grave="xxxx............", medio="....xxxx........", agudo="........xxxxxxxx")
	c.ritmo(4, 15, **galope)
	c.ritmo(19, 1, bombo="x...x...x...x...", grave="x.x.x.x.........", medio="........xxxxxxxx", uh="............x...")
	c.ritmo(20, 7, bombo="x...x...x...x...", grave="..xx..x...xx..x.", medio="......xx......xx", palmas="....x.......x...", uh="x.......x.......")
	c.ritmo(27, 1, bombo="x...x...x...x...", grave="xxxx............", medio="....xxxx........", agudo="........xxxxxxxx")
	c.ritmo(28, 7, **galope)
	c.ritmo(35, 1, bombo="x.......x.......", grave="x.x.x.x.x.x.....", agudo="..........xxxxxx", uh="............x...")
	la, sol, fa, mi = (("{0}:2 {0}:1 {1}:1 {0}:1 {0}:1 {2}:1 {0}:1 " * 2 + "|").format(*notas)
		for notas in (("A2", "A3", "E3"), ("G2", "G3", "D3"), ("F2", "F3", "C3"), ("E2", "E3", "B2")))
	c.voz(chip.cuerda, 0.8, 0, la * 4 + (la * 2 + sol + la + la * 2 + fa + mi) * 2 + (fa + sol + la * 2) * 2 + la * 2 + sol + la + la * 2 + fa + mi)
	tema = """A4:3 A4:1 C5:2 D5:2 E5:6 D5:2 | C5:2 D5:2 C5:2 A4:2 G4:4 A4:4 | B4:3 B4:1 D5:2 E5:2 G5:6 E5:2 | D5:2 E5:2 D5:2 C5:2 A4:8 |
		A4:3 A4:1 C5:2 D5:2 E5:6 G5:2 | A5:6 G5:2 E5:4 D5:4 | F5:4 E5:2 D5:2 C5:4 D5:4 | E5:8 B4:4 E5:4 |"""
	c.voz(chip.cuerno, 0.44, 4, tema, 0.22)
	c.voz(chip.cuerno, 0.44, 12, tema, 0.22)
	c.voz(chip.cuerno, 0.22, 12, tema, 0, -1)
	c.voz(chip.cuerno, 0.46, 28, tema, 0.22)
	c.voz(chip.coro, 0.55, 20, """F3:3 .:1 F3:3 .:1 A3:6 .:2 | G3:3 .:1 G3:3 .:1 B3:6 .:2 | A3:3 .:1 A3:3 .:1 C4:6 .:2 | C4:3 .:1 B3:3 .:1 A3:6 .:2 |""" * 2)
	c.voz(chip.cuerno, 0.4, 24, "A4:2 A4:1 A4:1 G4:2 F4:2 C4:4 F4:4 | B4:2 B4:1 B4:1 A4:2 G4:2 D4:4 G4:4 | C5:2 C5:1 C5:1 A4:2 G4:2 E4:4 A4:4 | A4:2 C5:2 D5:2 E5:2 A4:8", 0.22)
	c.voz(chip.hueso, 0.34, 4, ("A3:2 E4:2 A3:2 E4:2 A3:2 E4:2 C4:2 E4:2 |" * 2 + "G3:2 D4:2 G3:2 D4:2 G3:2 D4:2 B3:2 D4:2 |" + "A3:2 E4:2 A3:2 E4:2 A3:2 E4:2 C4:2 E4:2 |"
		+ "A3:2 E4:2 A3:2 E4:2 A3:2 E4:2 C4:2 E4:2 |" * 2 + "F3:2 C4:2 F3:2 C4:2 F3:2 C4:2 A3:2 C4:2 | E3:2 B3:2 E3:2 B3:2 E3:2 B3:2 G3:2 B3:2 |") * 2)
	return c


def victoria() -> Cancion:
	"""Después de ganar un combate."""
	c = Cancion(126, 8)
	c.ritmo(0, 8, 0.9, bombo="x..x..x.x..x..x.", medio="..o...o...o..xxo", palmas="....x.......x...", sonajero="o.o.o.o.o.o.o.o.")
	c.ritmo(0, 8, 0.8, uh="................x...............")
	c.voz(chip.cuerno, 0.44, 0, """C5:2 C5:1 C5:1 C5:4 A4:2 C5:2 D5:4 | E5:2 D5:2 E5:2 G5:2 E5:8 | C5:2 C5:1 C5:1 C5:4 D5:2 E5:2 G5:4 | A5:2 G5:2 E5:2 D5:2 C5:8 |
		G5:4 E5:4 D5:4 C5:4 | D5:2 E5:2 D5:2 A4:2 G4:8 | C5:2 D5:2 E5:4 G5:4 A5:4 | G5:2 E5:2 D5:2 E5:2 C5:8""", 0.2)
	c.voz(chip.hueso, 0.36, 0, "C4:2 G4:2 C4:2 G4:2 E4:2 G4:2 C4:2 G4:2 | A4:2 E4:2 C4:2 E4:2 G4:2 E4:2 C4:2 E4:2 |" * 4)
	c.voz(chip.cuerda, 0.7, 0, "C3:6 C3:2 G2:8 | A2:8 G2:8 | C3:6 C3:2 G2:8 | F2:8 C3:8 | C3:8 A2:8 | D3:8 G2:8 | C3:8 F2:8 | G2:8 C3:8")
	return c


def final_feliz() -> Cancion:
	"""Los finales buenos: el atardecer en el prado."""
	c = Cancion(76, 16)
	c.ritmo(0, 8, 0.6, bombo="x.......o.......", sonajero="....o.......o...")
	c.ritmo(8, 8, 0.75, bombo="x.....o.x.......", medio="............o.o.", sonajero="..o.o...o.o...o.")
	c.voz(chip.hueso, 0.4, 0, ("F3:2 C4:2 F4:2 A4:2 C5:2 A4:2 F4:2 C4:2 | D3:2 A3:2 D4:2 F4:2 A4:2 F4:2 D4:2 A3:2 |"
		"A#3:2 D4:2 F4:2 A#4:2 D5:2 A#4:2 F4:2 D4:2 | C4:2 E4:2 G4:2 C5:2 E5:2 C5:2 G4:2 E4:2 |") * 4)
	c.voz(chip.flauta, 0.54, 2, "F5:8 D5:8 | C5:4 D5:4 G4:8", 0.4)
	c.voz(chip.flauta, 0.54, 4, """A4:6 C5:2 F5:8 | D5:4 F5:4 A5:8 | F5:6 G5:2 F5:4 D5:4 | C5:12 .:4 |
		A4:6 C5:2 F5:8 | A5:6 G5:2 F5:4 D5:4 | F5:4 G5:4 A5:4 F5:4 | G5:12 .:4 |
		A5:6 C6:2 A5:4 G5:4 | F5:6 G5:2 D5:8 | F5:4 D5:4 C5:4 D5:4 | G5:8 E5:4 G5:4""", 0.4)
	c.voz(chip.coro, 0.34, 8, "F3:15 .:1 | D3:15 .:1 | A#2:15 .:1 | C3:15 .:1 |" * 2)
	c.voz(chip.tronco, 0.34, 0, "F2:15 .:1 | D2:15 .:1 | A#2:15 .:1 | C2:15 .:1 |" * 4)
	return c


def final_triste() -> Cancion:
	"""Los finales malos: una flauta sola y un tambor lejano."""
	c = Cancion(60, 10)
	c.ritmo(0, 10, 0.8, bombo="x..o............")
	c.voz(chip.tronco, 0.45, 0, "D2:15 .:1 | D2:15 .:1 | A#2:15 .:1 | A2:15 .:1 | D2:15 .:1 | C2:15 .:1 | A#2:15 .:1 | A2:15 .:1 | D2:15 .:1 | D2:15 .:1")
	c.voz(chip.flauta, 0.6, 1, """.:4 A4:4 D5:8 | C5:2 D5:2 F5:4 D5:8 | C5:4 A4:12 | F5:6 E5:2 D5:8 | E5:4 C5:4 G4:8 |
		F4:4 G4:4 A#4:4 A4:4 | A4:4 E4:12 | F4:4 E4:4 D4:8""", 0.45)
	c.voz(chip.grunido, 0.4, 4, "D3:15 .:1 | C3:15 .:1 | A#2:15 .:1 | A2:15 .:1")
	return c


CANCIONES = [titulo, prado, aldea, volcan, combate, victoria, final_feliz, final_triste]

if __name__ == "__main__":
	for cancion in CANCIONES:
		if len(sys.argv) < 2 or cancion.__name__ in sys.argv[1:]:
			cancion().guardar(cancion.__name__, 0.23 if cancion in (combate, victoria) else 0.19)
