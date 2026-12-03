"""Sintetizador de 8 bits para el juego: ondas, tambores e instrumentos "de piedra y hueso".
Lo usan generar_musica.py y generar_sonidos.py. Solo necesita numpy y scipy."""
import struct
from pathlib import Path
import numpy as np
from scipy.signal import butter, resample_poly, sosfilt

RAIZ = Path(__file__).resolve().parents[2]
SR = 22050          # del archivo final
X = 4               # se calcula a 4 veces esa frecuencia para que los agudos no chirríen
SRX = SR * X
NOTAS = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
azar = np.random.default_rng(8)


def hz(nota: str) -> float:
	return 440.0 * 2 ** ((NOTAS[nota[:-1]] - 9 + 12 * (int(nota[-1]) - 4)) / 12)


def tiempo(seg: float) -> np.ndarray:
	return np.arange(int(seg * SRX)) / SRX


def curva(puntos, n: int) -> np.ndarray:
	"""Valores repartidos a lo largo de n muestras: [a, b, c] o [(t, a), (t, b)…] con t de 0 a 1."""
	if not isinstance(puntos[0], tuple):
		puntos = [(i / max(1, len(puntos) - 1), p) for i, p in enumerate(puntos)]
	return np.interp(np.linspace(0, 1, n), [p[0] for p in puntos], [p[1] for p in puntos])


def fase(f, n: int) -> np.ndarray:
	return np.cumsum(np.broadcast_to(f, n)) / SRX


def pulso(p: np.ndarray, ancho: float = 0.5) -> np.ndarray:
	return np.where(p % 1 < ancho, 1.0, -1.0) - (2 * ancho - 1)


def triangulo(p: np.ndarray) -> np.ndarray:
	"""De 16 escalones, como la de las consolas."""
	return np.round((4 * np.abs(p % 1 - 0.5) - 1) * 7.5) / 7.5


def ruido(n: int, f: float) -> np.ndarray:
	"""Ruido que cambia f veces por segundo: cuanto menor, más grave."""
	return azar.choice([-1.0, 1.0], int(n * f / SRX) + 2)[(np.arange(n) * f / SRX).astype(int)]


def escalones(env: np.ndarray, niveles: int = 15) -> np.ndarray:
	return np.round(np.clip(env, 0, 1) * niveles) / niveles


def banda(x: np.ndarray, bajo: float, alto: float, orden: int = 1) -> np.ndarray:
	return sosfilt(butter(orden, [bajo, alto], "band", fs=SRX, output="sos"), x)


def grave(x: np.ndarray, corte: float, orden: int = 2) -> np.ndarray:
	return sosfilt(butter(orden, corte, "low", fs=SRX, output="sos"), x)


def agudo(x: np.ndarray, corte: float, orden: int = 2) -> np.ndarray:
	return sosfilt(butter(orden, corte, "high", fs=SRX, output="sos"), x)


# ------------------------------------------------------------------ instrumentos (frecuencia, segundos)

def flauta(f: float, seg: float) -> np.ndarray:
	"""Flauta de hueso: suave, con soplo y un vibrato que llega tarde."""
	t = tiempo(seg + 0.08)
	vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.22) * 4, 0, 1)
	env = np.clip(t / 0.035, 0, 1) * np.clip((seg + 0.08 - t) / 0.1, 0, 1) * (0.8 + 0.2 * np.exp(-t * 5))
	p = fase(f * vib * (1 - 0.02 * np.exp(-t * 60)), len(t))
	soplo = banda(ruido(len(t), 16000), f * 1.5, min(f * 4, 9000)) * 0.16 * (0.4 + np.exp(-t * 18))
	return (triangulo(p) + 0.16 * pulso(p, 0.5) + soplo) * escalones(env)


def hueso(f: float, seg: float) -> np.ndarray:
	"""Xilófono de huesos."""
	t = tiempo(0.42)
	p = fase(f, len(t)) + 0.25
	return triangulo(p) * escalones(np.exp(-t * 11)) + 0.45 * pulso(p * 4, 0.5) * np.exp(-t * 55) + 0.2 * ruido(len(t), 9000) * np.exp(-t * 220)


def cuerno(f: float, seg: float) -> np.ndarray:
	"""Cuerno de mamut: brillante, para las batallas."""
	t = tiempo(seg + 0.03)
	vib = 1 + 0.007 * np.sin(2 * np.pi * 6 * t) * np.clip((t - 0.15) * 5, 0, 1)
	env = np.clip(t / 0.012, 0, 1) * np.clip((seg + 0.03 - t) / 0.04, 0, 1) * (0.68 + 0.32 * np.exp(-t * 9))
	p = fase(f * vib * (1 - 0.03 * np.exp(-t * 45)), len(t))
	return grave(0.6 * pulso(p, 0.25) + 0.4 * pulso(p * 1.004, 0.5), 4200) * escalones(env)


def coro(f: float, seg: float, formantes=(680, 1150)) -> np.ndarray:
	"""La tribu cantando: varias gargantas desafinadas."""
	t = tiempo(seg + 0.05)
	env = np.clip(t / 0.02, 0, 1) * np.clip((seg + 0.05 - t) / 0.07, 0, 1) * (0.7 + 0.3 * np.exp(-t * 8))
	x = sum(pulso(fase(f * d * (1 + 0.05 * np.exp(-t * 25)), len(t)) + o, 0.3) for d, o in ((0.993, 0), (1.0, 0.3), (1.009, 0.6)))
	x = banda(x, formantes[0] * 0.75, formantes[0] * 1.3) * 1.3 + banda(x, formantes[1] * 0.85, formantes[1] * 1.2) + 0.28 * grave(x, 350)
	return x * escalones(env) * 0.75


def grunido(f: float, seg: float) -> np.ndarray:
	return coro(f, seg, (380, 820))


def tronco(f: float, seg: float) -> np.ndarray:
	"""Bajo de tronco hueco soplado, que ondula."""
	t = tiempo(seg + 0.05)
	env = np.clip(t / 0.02, 0, 1) * np.clip((seg + 0.05 - t) / 0.06, 0, 1)
	p = fase(f, len(t))
	brillo = 0.5 + 0.5 * np.sin(2 * np.pi * 3.1 * t - 1.5)
	return (0.75 * triangulo(p) + 0.8 * banda(pulso(p, 0.25), 180, 800) * brillo) * escalones(env)


def cuerda(f: float, seg: float) -> np.ndarray:
	"""Tendón tensado: bajo corto y con pegada."""
	t = tiempo(min(seg + 0.04, 0.5))
	p = fase(f, len(t)) + 0.25
	return (0.85 * triangulo(p) + 0.4 * pulso(p, 0.25) * np.exp(-t * 9)) * escalones(np.exp(-t * 4.5) * np.clip((t[-1] - t) / 0.03, 0, 1))


# ------------------------------------------------------------------ tambores

def tambor(f0: float, f1: float, seg: float, golpe: float = 0.35) -> np.ndarray:
	t = tiempo(seg)
	p = fase(f1 + (f0 - f1) * np.exp(-t * 26), len(t)) + 0.25   # empieza en cero: sin chasquido
	piel = triangulo(p) + 0.25 * np.sin(2 * np.pi * p * 1.59) * np.exp(-t * 20)
	return piel * escalones(np.exp(-t * 5.5 / seg)) + golpe * grave(ruido(len(t), 7000), 2600) * np.exp(-t * 90)


def sonajero(seg: float = 0.07, f: float = 18000) -> np.ndarray:
	t = tiempo(seg)
	return agudo(ruido(len(t), f), 4500) * escalones(np.sin(np.pi * np.clip(t / seg, 0, 1)) ** 0.7)


def palos() -> np.ndarray:
	t = tiempo(0.06)
	return pulso(fase(1250, len(t)), 0.5) * escalones(np.exp(-t * 70)) * 0.7 + banda(ruido(len(t), 15000), 1500, 4000) * np.exp(-t * 120)


def palmas() -> np.ndarray:
	t = tiempo(0.16)
	env = sum(np.where(t >= d, np.exp(-(t - d) * (130 if d < 0.02 else 34)), 0) for d in (0, 0.011, 0.022))
	return banda(ruido(len(t), 16000), 900, 2800) * escalones(env / 2) * 2


def grito_tribu() -> np.ndarray:
	"""¡Uh!"""
	t = tiempo(0.2)
	x = sum(pulso(fase(f * (1 - 0.35 * t / 0.2), len(t)), 0.3) for f in (150, 158, 199, 121))
	return (banda(x, 320, 620) + 0.6 * banda(x, 800, 1100) + banda(ruido(len(t), 9000), 600, 1500) * 0.5) * escalones(np.clip(t / 0.012, 0, 1) * np.exp(-t * 13)) * 0.7


TAMBORES = {
	"bombo": lambda: tambor(150, 52, 0.42),
	"grave": lambda: tambor(190, 82, 0.32),
	"medio": lambda: tambor(270, 128, 0.24),
	"agudo": lambda: tambor(390, 196, 0.17),
	"palos": palos, "palmas": palmas, "sonajero": sonajero, "uh": grito_tribu,
}


# ------------------------------------------------------------------ salida

def bajar(x: np.ndarray, bucle: bool = False) -> np.ndarray:
	"""A la frecuencia final. Los bucles se filtran en círculo: el final empalma con el principio."""
	if not bucle:
		return resample_poly(x, 1, X)
	margen = 400 * X
	return resample_poly(np.concatenate([x[-margen:], x, x[:margen]]), 1, X)[400:-400]


def comprimir(x: np.ndarray, rms: float) -> np.ndarray:
	"""Iguala el volumen de todos los sonidos. Solo redondea los picos más altos."""
	x = x - x.mean()
	x = x * rms / np.sqrt(np.mean(x ** 2))
	tope = 0.6
	alto = np.abs(x) > tope
	x[alto] = np.sign(x[alto]) * (tope + (0.96 - tope) * np.tanh((np.abs(x[alto]) - tope) / (0.96 - tope)))
	return x


def guardar(x: np.ndarray, ruta: str, bucle: bool = False) -> None:
	"""WAV mono de 8 bits. Los bucles llevan su marca (chunk smpl), que Godot respeta."""
	datos = np.clip(np.round(x * 127) + 128, 0, 255).astype(np.uint8).tobytes()
	n = len(datos)
	trozos = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, SR, SR, 1, 8)
	trozos += b"data" + struct.pack("<I", n) + datos + b"\0" * (n % 2)
	if bucle:
		trozos += b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 10 ** 9 // SR, 60, 0, 0, 0, 1, 0, 0, 0, 0, n - 1, 0, 0)
	destino = RAIZ / "assets/audio" / ruta
	destino.parent.mkdir(parents=True, exist_ok=True)
	destino.write_bytes(b"RIFF" + struct.pack("<I", 4 + len(trozos)) + b"WAVE" + trozos)
	print("%-34s %5.1f s  rms %.2f  pico %.2f" % (ruta, n / SR, np.sqrt(np.mean(x ** 2)), np.abs(x).max()))
