class_name Balance
extends RefCounted
## Todas las constantes de balance del juego en un solo lugar (GDD 8, 9, 10 y 11).

# --- Generación de estadísticas (GDD 8.1) ---
const PESO_POR_CATEGORIA: Dictionary[String, float] = {"alta": 1.25, "normal": 1.00, "baja": 0.75}
const AZAR_PESO_MIN: float = 0.60
const AZAR_PESO_MAX: float = 1.40
const STAT_MINIMA: int = 20
const MAX_INTENTOS_GENERACION: int = 1000
## PS máximos en combate = PS (estadística) + BONO_PS.
const BONO_PS: int = 30

# --- Daño (GDD 9.2 y 10.3) ---
const FACTOR_DANO: float = 0.4
const AZAR_DANO_MIN: float = 0.85
const AZAR_DANO_MAX: float = 1.00
const DANO_MINIMO: int = 1
## Golpe crítico (diseño, "Ataque crítico"): 7.8 % por golpe que hace daño.
const PROB_CRITICO: float = 0.078
const MULTIPLICADOR_CRITICO: float = 1.5
## Un dino con los PS al máximo no puede caer de un solo golpe: se queda con 1 PS.
const PROTECCION_GOLPE_UNICO: bool = true
## Agua: (Atq + 0.25·Vel) / 1.25 y Planta: (Atq + 0.5·PS) / 1.5 si es true.
const NORMALIZAR_ATAQUES: bool = true
const FACTOR_VEL_AGUA: float = 0.25
const FACTOR_PS_PLANTA: float = 0.5
## Normal: (Atq + Vel) / 4 × (0.02 × PS máximos).
const DIVISOR_NORMAL: float = 4.0
const FACTOR_PS_NORMAL: float = 0.02
## Lo más que quita un ataque Normal, aun con crítico o estadísticas subidas: parte de los PS máximos del rival.
const TOPE_NORMAL: float = 0.4

# --- Etapas (GDD 10.4) ---
const ETAPA_MIN: int = -6
const ETAPA_MAX: int = 6
## La IA del líder no repite un movimiento de estado si ya tiene esta etapa.
const ETAPA_TOPE_IA: int = 2

# --- Estados (GDD 10.5) ---
const QUEMADURA_TURNOS: int = 3
const QUEMADURA_DANO: int = 3
const FORCEJEO_FRACCION: float = 0.25

# --- IA (GDD 10.7) ---
const IA_SUAVE_PROB_MAS_DEBIL: float = 0.60
const IA_LIDER_PROB_MEJOR: float = 0.70
const IA_ENTRENADOR_PROB_MEJOR: float = 0.50

# --- Economía (GDD 11) ---
const MONEDAS_INICIALES: int = 150
const MONEDAS_VICTORIA: int = 25
const MONEDAS_DERROTA: int = 15
## Vencer a un líder (Steller, Rosendo o Kelvin) da 100 en lugar de 25.
const MONEDAS_LIDER: int = 100
const PRECIO_POCION: int = 50
const PRECIO_HIERBA: int = 75
const POCIONES_INICIALES: int = 5
const CURA_POCION: int = 20
const CURA_SUPERPOCION: int = 40

# --- Equipo (GDD 8.5) ---
const MAX_EQUIPO: int = 5
