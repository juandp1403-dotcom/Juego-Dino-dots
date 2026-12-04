"""Crea los gritos de los dinos, los efectos y los ruidos de ambiente en 8 bits (GDD 15.1).

Uso (desde la raíz del proyecto):  python tests/herramientas/generar_sonidos.py [ataque…]   (sin nada, todos)
Salida: assets/audio/gritos/<id de la especie>.wav, assets/audio/efectos/*.wav y
assets/audio/ambiente/*.wav (en bucle).
"""
import sys
import numpy as np
import chip
from chip import SRX, agudo, azar, banda, bajar, comprimir, curva, escalones, fase, grave, guardar, pulso, ruido, tambor, tiempo, triangulo


# ------------------------------------------------------------------ gritos

def voz(seg, tono, fuerza, garganta, aspereza=0.0, vibra=25.0, aire=0.1, ancho=0.35, temblor=0.01, fondo=0.4):
	"""Una garganta. `tono` (Hz) y `fuerza` (0 a 1) son curvas a lo largo del grito; `garganta`, sus
	resonancias [(Hz, volumen)]; `aspereza`, cuánto se corta la voz `vibra` veces por segundo."""
	t = tiempo(seg)
	n = len(t)
	f = curva(tono, n)
	baile = np.interp(t, np.arange(0, seg + 0.02, 0.012), azar.normal(0, temblor, int((seg + 0.02) / 0.012) + 2)[:len(np.arange(0, seg + 0.02, 0.012))])
	p = fase(f * (1 + baile), n)
	x = 0.75 * pulso(p, ancho) + 0.35 * pulso(p / 2, 0.5) * aspereza
	soplo = ruido(n, 11000)
	y = fondo * grave(x, 900)
	for centro, volumen in garganta:
		y = y + volumen * banda(x + soplo * aire * 2, centro * 0.75, centro * 1.33)
	y = y + soplo * aire * 0.25
	corte = 1 - aspereza * (0.5 + 0.5 * pulso(fase(vibra * (1 + baile * 8), n), 0.45))
	return y * escalones(curva(fuerza, n), 15) * grave(corte, 300, 1)


def juntar(*partes):
	"""[(segundo en que empieza, sonido, volumen)…]"""
	x = np.zeros(max(int(d * SRX) + len(s) for d, s, _ in partes))
	for d, s, v in partes:
		x[int(d * SRX):int(d * SRX) + len(s)] += s * v
	return x


def chasquidos(seg, por_segundo, f, largo=0.006):
	"""Chasquidos que se aceleran o frenan."""
	t = tiempo(seg)
	p = fase(curva(por_segundo, len(t)), len(t)) % 1 / curva(por_segundo, len(t))
	return banda(pulso(fase(f, len(t)), 0.5), f * 0.6, f * 1.5) * np.exp(-p / largo * 3)


def t_rey():
	# Caimán (bramido grave y con la boca casi cerrada) que acaba en rugido.
	return juntar((0, voz(0.55, [58, 66, 78], [0, 0.6, 0.8], [(210, 1.2), (480, 0.6)], 0.55, 21, 0.08), 1),
		(0.45, voz(1.15, [(0, 92), (0.2, 138), (0.6, 112), (1, 58)], [(0, 0.3), (0.12, 1), (0.6, 0.85), (1, 0)], [(330, 1.3), (760, 1.2), (1500, 0.5)], 0.6, 27, 0.35), 1.1))


def veloraz():
	# Halcón: tres chillidos ásperos que caen.
	grito = lambda a, b, s: voz(s, [(0, a * 0.8), (0.15, a), (1, b)], [(0, 0), (0.08, 1), (0.7, 0.8), (1, 0)], [(1900, 1.2), (3200, 0.9)], 0.45, 62, 0.25, 0.25, 0.015, 0.25)
	return juntar((0, grito(1250, 980, 0.16), 0.8), (0.2, grito(1350, 1000, 0.16), 0.9), (0.4, grito(1600, 820, 0.45), 1))


def carnivex():
	# Cocodrilo: bufido y ladrido grave.
	bufido = banda(ruido(int(0.4 * SRX), 12000), 900, 3800) * escalones(curva([0, 0.9, 0.5, 0.7], int(0.4 * SRX)))
	return juntar((0, bufido, 0.45), (0.34, voz(0.22, [130, 190, 120], [0.2, 1, 0], [(420, 1.2), (950, 0.9)], 0.35, 34, 0.25), 1),
		(0.6, voz(0.62, [(0, 130), (0.2, 205), (1, 74)], [(0, 0.2), (0.12, 1), (0.6, 0.7), (1, 0)], [(420, 1.3), (950, 0.9)], 0.5, 34, 0.3), 1.1))


def dracobeast():
	# Ciervo en celo: un bramido que sube, se rompe y termina en resoplido de fuego.
	fuego = grave(ruido(int(0.5 * SRX), 6000), 1800) * escalones(curva([(0, 0), (0.2, 1), (1, 0)], int(0.5 * SRX)))
	return juntar((0, voz(1.05, [(0, 150), (0.3, 330), (0.65, 380), (0.7, 250), (1, 170)], [(0, 0.2), (0.25, 0.9), (0.6, 1), (1, 0.2)], [(620, 1.2), (1300, 0.9)], 0.35, 38, 0.15), 1), (0.95, fuego, 0.8))


def mozza():
	# Orca y varano: lamento bajo el agua con burbujas.
	t = tiempo(1.15)
	onda = 1 + 0.07 * np.sin(2 * np.pi * 7 * t)
	lamento = voz(1.15, [(0, 190), (0.35, 420), (0.7, 300), (1, 150)], [(0, 0), (0.2, 1), (0.7, 0.8), (1, 0)], [(520, 1.3), (1050, 0.7)], 0.2, 16, 0.05, 0.5) * onda
	return juntar((0, grave(lamento, 2200), 1), (0.75, burbujas(0.55, 9, 260, 620), 0.45))


def ictiorey():
	# Delfín: chasquidos que se aceleran y dos silbidos.
	silbido = lambda a, b, c, s: triangulo(fase(curva([a, b, c], int(s * SRX)), int(s * SRX))) * escalones(curva([0, 1, 0.9, 0], int(s * SRX)))
	return juntar((0, chasquidos(0.36, [16, 85], 2400), 1.2), (0.36, silbido(950, 2300, 1700, 0.3), 0.8), (0.7, silbido(1500, 2700, 900, 0.42), 0.9))


def dunkletipus():
	# Pez sapo: dos zumbidos; y las placas de la mandíbula, que se cierran.
	zumbido = lambda s: voz(s, [104, 118, 110], [0, 1, 0.9, 0], [(260, 1.3), (640, 0.8)], 0.5, 44, 0.04, 0.2, 0.004)
	return juntar((0, zumbido(0.28), 0.9), (0.36, zumbido(0.5), 1), (0.92, tambor(700, 160, 0.16, 1.0), 1.4), (0.94, chip.palos(), 1.2))


def burbujas(seg, cuantas, desde, hasta):
	partes = []
	for d in np.linspace(0, seg - 0.09, cuantas) + azar.uniform(0, 0.02, cuantas):
		n = int(azar.uniform(0.05, 0.1) * SRX)
		f = azar.uniform(desde, hasta)
		partes.append((d, triangulo(fase(curva([f, f * 1.9], n), n) + 0.25) * escalones(curva([(0, 0), (0.15, 1), (1, 0)], n)), azar.uniform(0.6, 1)))
	return juntar(*partes)


def spirokraken():
	# Nautilo: chorros de agua y burbujas.
	chorro = lambda s, a, b: banda(ruido(int(s * SRX), 9000), a, b) * escalones(curva([(0, 0), (0.2, 1), (1, 0)], int(s * SRX)))
	return juntar((0, voz(0.4, [320, 130, 240], [0, 1, 0.6, 0], [(450, 1.2), (900, 0.6)], 0.5, 48, 0.2, 0.5), 1), (0.06, chorro(0.3, 500, 1800), 0.6),
		(0.42, voz(0.6, [260, 110, 90], [0, 1, 0.7, 0], [(380, 1.2), (800, 0.6)], 0.6, 40, 0.2, 0.5), 1.1), (0.45, chorro(0.5, 400, 1500), 0.6), (0.6, burbujas(0.6, 8, 300, 800), 0.6))


def trice():
	# Rinoceronte y toro: resoplido y mugido.
	n = int(0.2 * SRX)
	resoplido = banda(ruido(n, 9000), 350, 1500) * escalones(curva([(0, 0), (0.2, 1), (1, 0)], n))
	return juntar((0, resoplido, 1.1), (0.26, voz(1.0, [(0, 118), (0.3, 196), (0.7, 182), (1, 104)], [(0, 0), (0.15, 0.9), (0.7, 1), (1, 0)], [(420, 1.3), (830, 0.8)], 0.25, 30, 0.1), 1))


def parasiphon():
	# Su cresta era un tubo de casi 3 m: suena como un trombón.
	nota = lambda s, curva_f: voz(s, curva_f, [(0, 0), (0.1, 0.9), (0.75, 1), (1, 0)], [(330, 1.0), (560, 0.9), (900, 0.4)], 0.0, 20, 0.02, 0.4, 0.003, 0.7)
	return juntar((0, nota(0.42, [130, 147, 147]), 0.9), (0.44, nota(0.95, [(0, 160), (0.2, 196), (0.7, 196), (1, 140)]), 1))


def brontopress():
	# Elefante: el retumbo grave que se oye a kilómetros, con un canto de ballena encima.
	return juntar((0, voz(1.7, [(0, 70), (0.4, 98), (1, 62)], [(0, 0), (0.25, 1), (0.7, 0.9), (1, 0)], [(240, 1.4), (460, 1.0)], 0.35, 14, 0.04, fondo=0.08), 1),
		(0.25, voz(1.3, [(0, 170), (0.5, 262), (1, 180)], [(0, 0), (0.4, 0.8), (1, 0)], [(300, 1.0), (520, 0.6)], 0.0, 20, 0.02, 0.5, 0.004), 0.8))


def estegostrius():
	# Avestruz macho: dos golpes de buche y uno largo.
	buche = lambda s: voz(s, [(0, 118), (0.4, 165), (1, 128)], [(0, 0), (0.3, 1), (1, 0)], [(340, 1.5), (600, 0.6)], 0.0, 20, 0.02, 0.5, 0.004, 0.2)
	return juntar((0, buche(0.24), 0.85), (0.3, buche(0.24), 0.95), (0.62, buche(0.85), 1.1))


def saberbeast():
	# Tigre: rugido desgarrado.
	return juntar((0, voz(0.3, [90, 120], [0.1, 0.6], [(400, 1.0)], 0.7, 24, 0.2), 0.8),
		(0.26, voz(1.1, [(0, 190), (0.18, 310), (0.5, 235), (1, 105)], [(0, 0.4), (0.12, 1), (0.6, 0.8), (1, 0)], [(700, 1.3), (1400, 1.1), (2500, 0.5)], 0.5, 33, 0.45, 0.3, 0.02), 1.1))


def mamuthus():
	# Elefante: barrito de trompa.
	return juntar((0, voz(1.15, [(0, 330), (0.15, 620), (0.5, 700), (0.75, 610), (1, 420)], [(0, 0.2), (0.1, 1), (0.8, 0.9), (1, 0)], [(1000, 1.2), (1900, 1.0), (3000, 0.5)], 0.22, 46, 0.2, 0.22, 0.02, 0.5), 1),
		(0.95, voz(0.5, [84, 70], [0, 0.9, 0], [(240, 1.3)], 0.5, 22, 0.05), 0.9))


def arctodus():
	# Oso: gruñido que crece hasta el rugido más largo de todos.
	return juntar((0, voz(0.6, [64, 84], [0, 0.7], [(260, 1.3), (600, 0.6)], 0.65, 18, 0.15), 0.9),
		(0.5, voz(1.5, [(0, 104), (0.2, 176), (0.55, 150), (1, 62)], [(0, 0.4), (0.15, 1), (0.7, 0.9), (1, 0)], [(430, 1.4), (920, 1.1), (1800, 0.5)], 0.6, 23, 0.4, 0.35, 0.02), 1.15))


def a_8_bits(x):
	"""Sonido de consola: 11 025 Hz y pocos escalones."""
	x = np.repeat(x[::2], 2)
	return np.round(np.clip(x, -1, 1) * 24) / 24


GRITOS = [t_rey, veloraz, carnivex, dracobeast, mozza, ictiorey, dunkletipus, spirokraken, trice, parasiphon,
	brontopress, estegostrius, saberbeast, mamuthus, arctodus]


# ------------------------------------------------------------------ efectos

def notas(instrumento, partitura, paso=0.075):
	"""Melodía corta: "C5:1 E5:1 G5:3"."""
	partes, i = [], 0
	for pieza in partitura.split():
		nota, largo = pieza.split(":")
		if nota != ".":
			partes.append((i * paso, instrumento(chip.hz(nota), int(largo) * paso * 0.95), 1))
		i += int(largo)
	return juntar(*partes)


def soplo(seg, bajo, alto, fuerza, f=14000):
	n = int(seg * SRX)
	return banda(ruido(n, f), bajo, alto) * escalones(curva(fuerza, n))


def barrido(seg, tono, fuerza, onda=pulso):
	n = int(seg * SRX)
	return onda(fase(curva(tono, n), n)) * escalones(curva(fuerza, n))


EFECTOS = {
	# Menús
	"cursor": lambda: chip.palos(),
	"aceptar": lambda: notas(chip.hueso, "A4:1 D5:1", 0.05),
	"cancelar": lambda: notas(chip.hueso, "D5:1 G4:1", 0.05),
	"texto": lambda: notas(chip.hueso, "D5:1"),
	"menu": lambda: notas(chip.hueso, "D4:1 A4:1 D5:1", 0.045),
	"guardar": lambda: notas(chip.flauta, "D5:1 F5:1 A5:1 D6:3", 0.09),
	"monedas": lambda: juntar((0, notas(chip.hueso, "A5:1 E6:1", 0.06), 1), (0, chip.palos(), 0.6), (0.06, chip.palos(), 0.6)),
	"objeto": lambda: notas(chip.flauta, "G4:1 C5:1 E5:1 G5:3"),
	"curar": lambda: notas(chip.flauta, "C5:1 E5:1 G5:1 A5:1 C6:4", 0.1),
	"se_une": lambda: juntar((0, notas(chip.cuerno, "C5:1 C5:1 C5:1 E5:2 D5:1 E5:1 G5:5", 0.1), 1), (0, tambor(190, 82, 0.3), 0.9), (0.3, tambor(190, 82, 0.3), 0.9), (0.7, tambor(150, 52, 0.5), 1.1)),
	"derrota": lambda: juntar((0, notas(chip.flauta, "A4:3 G4:3 F4:3 D4:8", 0.13), 1), (0, tambor(150, 52, 0.5), 0.9), (1.17, tambor(150, 52, 0.6), 0.9)),
	"paso": lambda: soplo(0.16, 300, 1600, [(0, 0), (0.3, 1), (1, 0)], 7000),
	# Combate
	"golpe": lambda: juntar((0, tambor(330, 90, 0.2, 1.1), 1), (0, soplo(0.12, 500, 3000, [1, 0.4, 0]), 0.9)),
	"golpe_fuerte": lambda: juntar((0, tambor(380, 48, 0.42, 1.4), 1.2), (0, soplo(0.3, 300, 3500, [1, 0.6, 0.2, 0]), 1.2), (0.07, tambor(260, 60, 0.3, 1), 0.8)),
	"entrar": lambda: juntar((0, barrido(0.18, [220, 640], [0.3, 1, 0], triangulo), 0.7), (0.12, soplo(0.2, 600, 4000, [1, 0.3, 0]), 0.6)),
	"quemado": lambda: soplo(0.55, 900, 5000, [(0, 0), (0.1, 1), (0.4, 0.5), (0.6, 0.8), (1, 0)], 8000),
}


# Se oyen a cada rato: más bajos.
SUAVES = {"cursor": 0.07, "texto": 0.05, "paso": 0.1, "aceptar": 0.1, "cancelar": 0.1, "menu": 0.12}


# ------------------------------------------------------------------ ambiente (al 75 %: canal "Ambiente")

def crepitar(seg, por_segundo):
	x = np.zeros(int(seg * SRX))
	for _ in range(int(seg * por_segundo)):
		n = int(azar.uniform(0.002, 0.012) * SRX)
		i = azar.integers(0, len(x) - n)
		x[i:i + n] += azar.choice([-1, 1]) * ruido(n, azar.uniform(3000, 14000)) * np.exp(-np.arange(n) / n * 4) * azar.uniform(0.2, 1) ** 2
	return x


def en_bucle(x, cruce=0.6):
	"""Funde el final con el principio."""
	n = int(cruce * SRX)
	sube = np.sqrt(np.linspace(0, 1, n))
	x = x.copy()
	x[:n] = x[:n] * sube + x[-n:] * sube[::-1]
	return x[:-n][:(len(x) - n) // chip.X * chip.X]


def vaiven(seg, minimo, por_segundo):
	"""Sube y baja al azar entre `minimo` y 1."""
	puntos = azar.uniform(minimo, 1, max(2, int(seg * por_segundo)))
	return np.interp(np.linspace(0, len(puntos) - 1, int(seg * SRX)), np.arange(len(puntos)), puntos)


def fondo(seg, f, corte):
	return grave(ruido(int(seg * SRX), f), corte)


def lava():
	s = 8.6
	return fondo(s, 900, 160) * 1.5 * vaiven(s, 0.5, 2) + banda(ruido(int(s * SRX), 5000), 250, 900) * 0.12 * vaiven(s, 0.2, 3) \
		+ np.resize(burbujas(s - 0.2, 26, 55, 130), int(s * SRX)) * 0.9


def fuego():
	s = 6.6
	return fondo(s, 2500, 420) * 0.5 * vaiven(s, 0.5, 5) + crepitar(s, 26) * 1.1


def pajaros():
	s = 12.6
	x = banda(ruido(int(s * SRX), 12000), 300, 1100) * 0.07 * vaiven(s, 0.3, 1)
	for d in (0.9, 1.3, 4.2, 6.6, 6.9, 7.2, 10.4):
		f = azar.uniform(1500, 2500)
		trino = juntar(*[(i * 0.09, barrido(0.07, [f, f * 1.35, f * 1.1], [0, 1, 0], triangulo), 1) for i in range(azar.integers(2, 5))])
		x[int(d * SRX):int(d * SRX) + len(trino)] += trino * azar.uniform(0.15, 0.4)
	return x


def grillos():
	s = 8.6
	t = tiempo(s)
	canto = pulso(fase(3900, len(t)), 0.5) * (np.sin(2 * np.pi * 27 * t) > 0.1) * ((t % 1.1) < 0.45)
	return grave(canto, 5500) * 0.3 + banda(ruido(len(t), 12000), 250, 900) * 0.08 * vaiven(s, 0.3, 1)


def viento():
	s = 10.6
	fuerza = vaiven(s, 0.15, 0.9)
	return banda(ruido(int(s * SRX), 12000), 250, 700) * fuerza + banda(ruido(int(s * SRX), 12000), 750, 1100, 2) * 0.6 * fuerza ** 2


def temblor():
	s = 3.4
	return fondo(s, 700, 190) * 2 * vaiven(s, 0.4, 9) + crepitar(s, 14) * 0.25 + banda(ruido(int(s * SRX), 900), 150, 420) * 0.5 * vaiven(s, 0.3, 6)


BUCLES = {"lava": lava, "fuego": fuego, "pajaros": pajaros, "grillos": grillos, "viento": viento, "temblor": temblor}
# Sueltos, para las cinemáticas.
SUELTOS = {
	"salpicar": lambda: juntar((0, soplo(1.0, 250, 1500, [(0, 0), (0.1, 1), (0.4, 0.5), (1, 0)], 7000), 1), (0, tambor(170, 45, 0.5, 0.8), 1.1), (0.25, burbujas(0.9, 12, 120, 380), 0.6)),
	"destello": lambda: juntar((0, barrido(0.5, [200, 2400], [0.2, 1], triangulo), 0.5), (0.45, grave(ruido(int(1.6 * SRX), 5000), 1400) * escalones(curva([(0, 1), (0.2, 0.7), (1, 0)], int(1.6 * SRX))), 1.5), (0.45, tambor(220, 34, 1.2, 1.2), 1.4)),
	"apagar": lambda: soplo(1.3, 1200, 6000, [(0, 0), (0.08, 1), (0.3, 0.6), (1, 0)], 16000),
	"piedra": lambda: juntar(*[(i * 0.11, soplo(0.07, 600, 2000, [0, 1, 0]), 0.5) for i in range(10)], (1.1, chip.palos(), 1.3), (1.2, chip.palos(), 0.7)),
}


# ------------------------------------------------------------------ ataques (a tiempo con AnimacionAtaque)

def rasgon(seg=0.13, tono=1500):
	"""Garra que corta el aire y la piel."""
	return soplo(seg, tono, tono * 3.2, [(0, 0.2), (0.35, 1), (1, 0)], 19000) + 0.35 * barrido(seg, [tono, tono * 0.35], [0.8, 0])


def choque(fuerza=1.0):
	return juntar((0, tambor(300, 62, 0.3, 1.3), fuerza), (0, soplo(0.14, 350, 2400, [1, 0.4, 0]), fuerza))


def pisoton():
	return tambor(150, 42, 0.36, 1.0)


def dentellada():
	"""Dos filas de dientes que se cierran."""
	return juntar((0, tambor(900, 240, 0.08, 1.2), 1.1), (0.012, chip.palos(), 1.6), (0.02, soplo(0.1, 900, 3800, [1, 0.3, 0]), 0.8))


def crujido(seg, cuantos, tono=900):
	partes = [(0, np.zeros(int(seg * SRX)), 1)]
	for d in np.sort(azar.uniform(0, seg - 0.04, cuantos)):
		n = int(azar.uniform(0.008, 0.03) * SRX)
		partes.append((d, banda(ruido(n, azar.uniform(3000, 9000)), tono * 0.6, tono * 2.6) * np.exp(-np.arange(n) / n * 3) + 0.5 * pulso(fase(azar.uniform(0.7, 1.5) * tono, n)) * np.exp(-np.arange(n) / n * 5), azar.uniform(0.6, 1.3)))
	return juntar(*partes)


def silbar(seg, tono, fuerza=None):
	"""Algo que atraviesa el aire: `tono`, de grave a agudo o al revés."""
	n = int(seg * SRX)
	aire = ruido(n, 15000)
	return banda(aire, min(tono) * 0.8, max(tono) * 1.4) * escalones(curva(fuerza or [(0, 0), (0.7, 1), (1, 0)], n)) + 0.2 * barrido(seg, tono, [0, 0.8, 0], triangulo)


def latigo(tono=700):
	return juntar((0, silbar(0.15, [tono * 0.5, tono * 1.6], [0.1, 1]), 0.8), (0.14, agudo(ruido(int(0.06 * SRX), 20000), 2000) * np.exp(-tiempo(0.06) * 60), 1.6), (0.14, tambor(420, 110, 0.16, 0.8), 0.8))


def llamarada(seg, fuerza=None):
	n = int(seg * SRX)
	return grave(ruido(n, 5500), 1700) * escalones(curva(fuerza or [(0, 0), (0.15, 1), (0.8, 0.8), (1, 0)], n)) * vaiven(seg, 0.6, 14)[:n] + crepitar(seg, 40) * 0.5


def explosion(seg=0.8):
	n = int(seg * SRX)
	return juntar((0, grave(ruido(n, 4200), 1300) * escalones(np.exp(-np.arange(n) / n * 4.5)), 1.5), (0, tambor(240, 36, 0.6, 1.4), 1.4))


def chorro(seg, fuerza=None):
	return soplo(seg, 500, 3000, fuerza or [(0, 0), (0.15, 1), (0.8, 0.8), (1, 0)], 13000) + 0.5 * soplo(seg, 200, 700, [(0, 0), (0.2, 1), (1, 0)], 5000)


def salpicon(seg=0.45):
	return juntar((0, soplo(seg, 350, 2600, [(0, 1), (0.25, 0.6), (1, 0)], 10000), 1.1), (0, tambor(190, 60, 0.2, 0.6), 0.8), (0.05, burbujas(seg, 8, 350, 950), 0.55))


def hojarasca(seg, cada=0.045, tono=2600):
	return juntar(*[(d, soplo(0.07, tono * azar.uniform(0.8, 1.2), 7500, [(0, 0), (0.3, 1), (1, 0)], 20000), azar.uniform(0.6, 1)) for d in np.arange(0, seg - 0.07, cada)])


def estirar(seg, a, b):
	"""Algo que aprieta y cruje: piel, tentáculos."""
	return voz(seg, [a, b], [0.3, 1, 0], [(a * 4, 1), (a * 7, 0.6)], 0.7, 38, 0.15, 0.2)


def chispas(partitura, paso=0.06):
	return notas(lambda f, s: triangulo(fase(f, int(0.28 * SRX)) + 0.25) * escalones(np.exp(-tiempo(0.28)[:int(0.28 * SRX)] * 13)), partitura, paso)


def vida_robada():
	return chispas("A5:1 G5:1 E5:1 C5:1 E5:1 A4:2")


def lamento(seg, tono):
	t = tiempo(seg)
	return (triangulo(fase(curva(tono, len(t)) * (1 + 0.03 * np.sin(2 * np.pi * 7 * t)), len(t))) + 0.4 * banda(ruido(len(t), 12000), 500, 1500)) * escalones(curva([0, 1, 0.8, 0], len(t)))


def yunque():
	t = tiempo(0.3)
	return sum(pulso(fase(f, len(t))) * a for f, a in ((1180, 0.5), (1790, 0.4), (2730, 0.3))) * escalones(np.exp(-t * 17))


def vibrantes():
	"""Hojas que zumban como alas de insecto."""
	x = hojarasca(1.0, 0.03)
	t = np.arange(len(x)) / SRX
	zumbido = pulso(fase(150 + 25 * np.sin(2 * np.pi * 5 * t), len(t)), 0.3) * escalones(curva([0, 0.8, 0.8, 0], len(t)))
	return x * (0.6 + 0.4 * np.sin(2 * np.pi * 32 * t)) + 0.35 * banda(zumbido, 300, 2500)


def mordida(en=0.22):
	return (0.05, silbar(0.17, [500, 900]), 0.4), (en, dentellada(), 1.3)


ATAQUES = {
	"aranazo": lambda: juntar(*[(0.06 + i * 0.065, rasgon(0.13, 1500 + i * 200), 1) for i in range(3)]),
	"garrazo": lambda: juntar(*[(0.08 + i * 0.05, rasgon(0.17, 900 + i * 90), 1) for i in range(4)], (0.1, tambor(260, 80, 0.2, 0.8), 0.8)),
	"corte_volcanico": lambda: juntar((0, rasgon(0.12, 1100), 1), (0.04, llamarada(0.26, [1, 0.5, 0]), 0.8)),
	"sables_de_historia": lambda: juntar((0, silbar(0.26, [500, 1500]), 0.7), (0.25, rasgon(0.2, 1900), 1.1), (0.3, rasgon(0.24, 1400), 1.1), (0.27, tambor(330, 80, 0.25, 0.9), 0.9), (0.6, vida_robada(), 0.5)),
	"guillotina": lambda: juntar((0, crujido(0.36, 15, 500), 0.7), (0, barrido(0.36, [160, 330], [0.2, 0.6]), 0.3), (0.43, silbar(0.11, [2600, 900], [0.3, 1]), 0.9), (0.53, yunque(), 0.5), (0.53, choque(1.3), 1.2), (0.56, salpicon(0.4), 0.8)),
	"mordisco": lambda: juntar(*mordida()),
	"mordisco_pirico": lambda: juntar((0, llamarada(0.85, [(0, 0.2), (0.3, 1), (1, 0)]), 0.7), *mordida()),
	"mordida_certera": lambda: juntar((0.18, chip.palos(), 0.8), (0.33, chip.palos(), 1), (0.45, chispas("A5:1"), 0.4), (0.59, chispas("A5:1"), 0.5), *mordida(0.85), (0.86, crujido(0.2, 6), 0.8), (0.86, pisoton(), 1), (1.15, vida_robada(), 0.5)),
	"rompehuesos": lambda: juntar((0, voz(0.3, [80, 120], [0.3, 1, 0.4], [(430, 1.4), (920, 1)], 0.6, 23, 0.3), 0.7), *[(0.39 + i * 0.28, dentellada(), 1.4) for i in range(3)], *[(0.4 + i * 0.28, crujido(0.14, 5 + i * 2, 700), 1.1) for i in range(3)],
		(1.1, chip.palos(), 2.2), (1.1, choque(1.3), 1.2), (1.11, crujido(0.35, 18, 1100), 1.6), (1.55, vida_robada(), 0.5)),
	"coletazo": lambda: juntar((0.12, latigo(), 1)),
	"coletazo_marino": lambda: juntar((0.12, latigo(500), 1), (0.34, salpicon(0.6), 1.1)),
	"cuello_hoja": lambda: juntar((0, estirar(0.2, 90, 130), 0.5), (0.24, rasgon(0.2, 1500), 1), (0.32, rasgon(0.22, 1900), 1), (0.4, hojarasca(0.4), 0.8)),
	"trompada": lambda: juntar((0, silbar(0.2, [300, 700]), 0.7), (0.2, choque(1.2), 1.2), (0.2, voz(0.22, [420, 560, 380], [1, 0.7, 0], [(1000, 1.2), (1900, 0.8)], 0.2, 46, 0.2), 0.5)),
	"embestida": lambda: juntar((0.06, pisoton(), 0.5), (0.15, pisoton(), 0.6), (0.22, pisoton(), 0.7), (0.3, choque(1.2), 1.2)),
	"embestida_de_calor": lambda: juntar((0, llamarada(0.72, [0.1, 0.9, 1]), 0.8), (0.52, pisoton(), 0.6), (0.64, explosion(0.6), 1)),
	"carga_pesada": lambda: juntar(*[(0.1 + i * 0.2, pisoton(), 0.9) for i in range(2)], *[(0.02 + i * 0.2, soplo(0.12, 300, 1500, [0, 1, 0], 6000), 0.7) for i in range(3)], *[(0.5 + i * 0.065, pisoton(), 0.8) for i in range(4)],
		(0.72, rasgon(0.14, 900), 0.9), (0.73, explosion(0.8), 1.2), (0.73, choque(1.4), 1.2), (0.76, voz(0.35, [420, 640, 480], [1, 0.8, 0], [(1000, 1.2), (1900, 0.8)], 0.2, 46, 0.2), 0.5), (1.1, pisoton(), 1.2)),
	"tintazo": lambda: juntar((0, burbujas(0.2, 5, 150, 380), 0.9), (0.2, chorro(0.75), 1.2), (0.2, voz(0.5, [150, 90], [1, 0.7, 0], [(380, 1.2), (800, 0.5)], 0.5, 44, 0.3), 0.6), (0.42, salpicon(0.6), 1.3), (0.9, burbujas(0.5, 7, 120, 320), 0.8)),
	"plancha_terrestre": lambda: juntar((0, silbar(0.28, [250, 700]), 0.6), (0.28, silbar(0.1, [900, 300], [0.4, 1]), 0.7), (0.37, explosion(0.7), 1.2), (0.42, crujido(0.35, 14, 400), 0.8)),
	"forcejeo": lambda: juntar(*[(0.05 + i * 0.14, tambor(240, 110, 0.13, 0.9), 0.7) for i in range(3)], (0.42, choque(), 1)),
	"abrazo_de_oso": lambda: juntar((0.2, silbar(0.2, [300, 600]), 0.6), (0.38, tambor(200, 70, 0.25, 0.7), 1), *[(0.42 + i * 0.13, estirar(0.14, 75 + i * 12, 60), 0.9) for i in range(3)], (0.5, crujido(0.35, 7, 600), 0.6)),
	"atadura": lambda: juntar(*[(i * 0.13, silbar(0.13, [400 + i * 120, 900 + i * 120]), 0.7) for i in range(3)], *[(0.39 + i * 0.2, estirar(0.18, 130, 190), 0.9) for i in range(2)]),
	"octocontrol": lambda: juntar(*[(i * 0.045, voz(0.16, [150 + i * 22, 300 + i * 34], [0, 1, 0], [(500, 1.2), (900, 0.6)], 0.4, 50, 0.2, 0.5), 0.8) for i in range(8)], (0.4, burbujas(0.5, 8, 250, 600), 0.5)),
	"meneo": lambda: juntar(*[(i * 0.1, barrido(0.1, [330, 520] if i % 2 == 0 else [520, 330], [0.2, 1, 0.2], triangulo), 0.8) for i in range(4)], *[(i * 0.1, chip.sonajero(), 0.9) for i in range(4)]),
	"salto_agil": lambda: juntar(*[(i * 0.24, barrido(0.16, [260 + i * 70, 760 + i * 90], [0.8, 0.6, 0], triangulo), 0.9) for i in range(2)], *[(0.24 + i * 0.24, tambor(230, 100, 0.12, 0.6), 0.6) for i in range(2)]),
	"chapoteo": lambda: juntar((0.17, salpicon(), 1), (0.55, salpicon(), 1.1)),
	"grito_dragon": lambda: juntar(*[(i * 0.13, grave(ruido(int(0.2 * SRX), 1500), 500) * escalones(curva([0.2, 1, 0], int(0.2 * SRX))), 0.7) for i in range(4)], (0.85, llamarada(0.55), 0.9)),
	"rugido_del_oso": lambda: juntar(*[(i * 0.13, pisoton(), 0.6) for i in range(5)], (0, crujido(0.9, 14, 260), 0.7)),
	"bola_de_fuego": lambda: juntar((0, llamarada(0.5, [0.1, 0.6, 0.9]), 0.7), (0.22, silbar(0.28, [350, 900]), 0.7), (0.5, explosion(0.7), 1.2)),
	"lanzallamas": lambda: juntar((0, llamarada(1.15), 1), (0.05, silbar(0.9, [500, 800], [0, 1, 0.8, 0]), 0.4)),
	"explosion_de_almas": lambda: juntar(*[(i * 0.13, lamento(0.75 - i * 0.07, [380 + i * 90, 640 + i * 120, 300 + i * 50]), 0.4) for i in range(4)], (0.85, explosion(1.1), 1.5), (0.9, lamento(0.7, [900, 260]), 0.5)),
	"fragua_viva": lambda: juntar((0, yunque(), 0.8), (0.17, yunque(), 0.9), (0.34, yunque(), 1), (0, llamarada(1.1, [0.2, 0.6, 1, 0.9]), 0.8), (1.02, explosion(1.0), 1.5), (1.05, burbujas(0.5, 8, 60, 150), 0.8)),
	"geiser": lambda: juntar((0, crujido(0.22, 6, 260), 0.8), (0, burbujas(0.24, 6, 120, 320), 0.9), (0.2, chorro(0.75), 1.2), (0.2, tambor(160, 60, 0.3, 0.7), 0.9)),
	"agua_control": lambda: juntar((0, burbujas(0.8, 18, 300, 1000), 0.8), (0, lamento(0.8, [320, 560, 420, 760]), 0.35), (0.9, salpicon(0.5), 1.2)),
	"pulsochorro": lambda: juntar(*[(i * 0.27, chorro(0.24, [(0, 0.3), (0.2, 1), (1, 0)]), 1) for i in range(3)], *[(0.2 + i * 0.27, tambor(230, 70, 0.2, 0.9), 1) for i in range(3)]),
	"tsunami": lambda: juntar((0, grave(ruido(int(0.75 * SRX), 3500), 900) * escalones(curva([0.1, 0.5, 1], int(0.75 * SRX))), 1.1), (0.58, salpicon(1.0), 1.6), (0.6, pisoton(), 1.2)),
	"hojas_vibrantes": lambda: vibrantes(),
	"golpe_otonal": lambda: juntar((0, silbar(0.8, [300, 700, 500, 900], [0, 0.8, 1, 0.4]), 0.7), (0, hojarasca(0.8, 0.06, 1700), 0.7), (0.84, choque(1.1), 1.1), (0.88, hojarasca(0.35, 0.04, 1700), 0.7)),
	"llamado_aurora": lambda: juntar(*[(i * 0.1, lamento(1.1, [f, f * 1.01]), 0.22) for i, f in enumerate((262, 392, 523, 659))], (0.45, chispas("C6:1 E6:1 G5:1 A5:1 D6:1 C6:1 E6:1 A6:3", 0.065), 0.8)),
	"fotosintesis": lambda: juntar((0, notas(chip.flauta, "C5:2 E5:2 G5:2 A5:2 C6:5", 0.1), 0.8), (0.3, chispas("G5:1 C6:1 E6:1 G6:1 C6:1 E6:1 G6:2", 0.09), 0.4)),
	"placas_vitales": lambda: juntar(*[(i * 0.07, silbar(0.2, [600, 1100]), 0.5) for i in range(7)], *[(0.26 + i * 0.07, chip.palos(), 1.2) for i in range(7)], *[(0.26 + i * 0.07, tambor(420, 160, 0.1, 0.8), 0.6) for i in range(7)], (0.85, vida_robada(), 0.6)),
	"fallo": lambda: silbar(0.26, [900, 350]),
}


if __name__ == "__main__":
	if len(sys.argv) > 1:
		for nombre in sys.argv[1:]:
			guardar(comprimir(bajar(ATAQUES[nombre]()), 0.2), "efectos/ataque_%s.wav" % nombre)
		sys.exit()
	for grito in GRITOS:
		x = bajar(grito())
		guardar(a_8_bits(comprimir(x, 0.24)), "gritos/%s.wav" % grito.__name__)
	for nombre, efecto in EFECTOS.items():
		guardar(comprimir(bajar(efecto()), SUAVES.get(nombre, 0.2)), "efectos/%s.wav" % nombre)
	for nombre, ruidos in BUCLES.items():
		guardar(comprimir(bajar(en_bucle(ruidos()), True), 0.14 if nombre != "temblor" else 0.22), "ambiente/%s.wav" % nombre, True)
	for nombre, ruidos in SUELTOS.items():
		guardar(comprimir(bajar(ruidos()), 0.2), "ambiente/%s.wav" % nombre)
	for nombre, ataque in ATAQUES.items():
		guardar(comprimir(bajar(ataque()), 0.2), "efectos/ataque_%s.wav" % nombre)
