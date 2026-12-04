# Juego Dino-dots

Juego de rol por turnos en pixel art: eres un neandertal que recorre un mundo de volcanes, forma su equipo de dinos y lucha para que nadie se adueñe de él.

| Pantalla de inicio | Derrota en la historia original | La cima, al ganar el postgame con el rival |
|---|---|---|
| ![Pantalla de inicio](docs/capturas/titulo.png) | ![El mundo cayó](docs/capturas/derrota.png) | ![SaberBeast, Arctodus y Mamuthus en la cima del volcán](docs/capturas/cima.png) |

## El juego

- **15 dinos** de fuego, agua, planta y tierra. Sus estadísticas cambian en cada partida.
- **Combates por turnos** con equipos de hasta 5 dinos.
- **6 escenarios**, del prado a la cima del volcán.
- **Dos finales**, y un postgame distinto para cada uno.

| Elige tu primer dino | La tribu Guanaco | Combate |
|---|---|---|
| ![Trice, T-Rey y Mozza](docs/capturas/inicial.png) | ![La tribu Guanaco](docs/capturas/aldea.png) | ![T-Rey contra Brontopress](docs/capturas/combate.png) |
| **La tienda de Arthur** | **El mundo en llamas** | **Final del postgame** |
| ![La tienda](docs/capturas/tienda.png) | ![Los dinos huyen del fuego](docs/capturas/caos.png) | ![El equipo junto al lago](docs/capturas/final.png) |

| Tipo | Dinos |
|---|---|
| Fuego | T-Rey, Veloraz, Carnivex, Dracobeast |
| Agua | Mozza, Ictiorey, Dunkletipus, Spirokraken |
| Planta | Trice, Parasiphon, Brontopress, Estegostrius |
| Tierra | SaberBeast, Mamuthus, Arctodus |

## Controles

| Acción | Teclas |
|---|---|
| Moverse | Flechas o WASD |
| Aceptar, hablar | Z, Espacio o Enter |
| Volver | X o Retroceso |
| Menú | Esc o Tab |

## Documentación

| Documento | Qué contiene |
|---|---|
| [Historia](docs/HISTORIA.md) ([Word](Historia%20del%20Juego%202D.docx)) | Las escenas y los diálogos. **Cuenta los finales.** |
| [Diseños](docs/DISENOS.md) ([Word](Dise%C3%B1os%20Juego%20Dino.docx)) | Personajes, dinos, ataques y tipos. |
| [GDD](docs/GDD.md) | El diseño completo del juego, con las decisiones tomadas (sección 15) y el registro de cambios (16). |
| [Contexto del proyecto](docs/PROJECT_CONTEXT.md) | Cómo está organizado el código, las pruebas y las herramientas. |

## Abrir el proyecto

1. Instala [Godot 4.7.2](https://godotengine.org/download/archive/).
2. Importa `project.godot` y pulsa F5.

Para publicar la versión web, `docker-compose.yml` sirve la carpeta `despliegue`. Con la variable de entorno `DATABASE_URL` (PostgreSQL), las partidas se guardan también en el servidor.
