# GDD — Dino-dots

> **Documento de diseño del juego (Game Design Document).** Es un documento vivo.
> Ubicación: `Juego Dino-dots/docs/GDD.md` (en Godot: `res://docs/GDD.md`).
> Fuentes: `docs/referencias/Diseños_Juego_Dino.docx` y `docs/referencias/Historia_del_Juego_2D.docx`.
> Método: guía juegos.artnati.org (GDD + corte vertical + micro-hitos).
> Referencia de funcionamiento: **Pokémon Rojo Fuego (GBA)**. Se toma como referencia de mecánicas y estilo, pero **no se usan nombres, sprites, música ni recursos de Pokémon**.

**Leyenda**
- ✅ **Definido:** viene de los documentos del autor.
- 🟡 **Propuesta:** decisión técnica para que el juego funcione. El autor puede cambiarla.
- 🔴 **[PENDIENTE]:** falta definirlo.

---

## 0. Instrucciones para la IA que trabaje en este proyecto

1. Lee este GDD completo antes de escribir código. Si hay conflicto, **este GDD manda** sobre cualquier suposición basada en Pokémon.
2. Trabaja **un micro-hito por conversación** (sección 14) y no avances al siguiente hasta que el criterio de aceptación se cumpla.
3. No agregues nada de la sección 13 (fuera de alcance).
4. Los nombres de nodos, escenas, scripts y variables van **en español y en snake_case** (`jugador.gd`, `estado_juego.gd`). Las clases van en PascalCase (`DinoEspecie`).
5. Los datos (dinos y movimientos) **no se escriben dentro del código**: van en recursos `.tres` dentro de `res://data/`.
6. Primero se construye con **cajas grises (greybox)** y el arte se agrega después.
7. Si algo marcado 🔴 bloquea el trabajo, usa la propuesta 🟡 más cercana y anótalo en la sección 15.

---

## 1. Ficha rápida

| Campo | Valor |
|---|---|
| Título | **Dino-dots** ✅ |
| Género | RPG por turnos con criaturas (estilo Pokémon Rojo Fuego) ✅ |
| Motor | Godot 4.x estable, renderizador **GL Compatibility** 🟡 |
| Lenguaje | GDScript 🟡 |
| Vista | 2D, desde arriba, con movimiento por cuadrícula ✅ |
| Plataforma | PC con Windows 🟡 |
| Jugadores | 1, sin conexión |
| Contenido de esta versión | La historia completa ✅: cinemática + **Nivel 0** (Prado inicial) + **Nivel 1** (Tribu Guanaco) + **Nivel 2** (Tribu de los Tesos) + **Nivel 3** (Ladera del volcán) + **Nivel 4** (Cueva del volcán) + **Nivel 5** (Cima del volcán) + **dos finales** |
| Equipo | Hasta **5 dinos** ✅. Se cambia de dino en combate como en Rojo Fuego ✅ |

**Pitch:** En una prehistoria alternativa, los neandertales aprendieron a usar a los dinosaurios y a la megafauna, que dominan los elementos. Un joven neandertal encuentra a su primer compañero junto a un viajero caído, reta a los líderes de las tribus y sube hasta la cima de un volcán para impedir que el Profesor Sekita se adueñe de una de las dos bestias legendarias.

---

## 2. Historia ✅

**Premisa:** por azares de la vida, los homínidos evolucionaron millones de años antes de tiempo y llegaron a convivir con los dinosaurios y la megafauna del Cenozoico. Descubrieron que los dinosaurios usaban los elementos naturales y aprendieron a aprovecharlos. Ahora cada quien tiene su propio monstruo para luchar y defenderse en un mundo cambiante.

### 2.1 Cinemática inicial
Se compone de imágenes con subtítulos. El jugador puede saltarla con `aceptar` mantenido o con `menu`.

| # | Tipo | Imagen / animación | Subtítulo (texto del autor) |
|---|---|---|---|
| 1 | Imagen | Mundo de dinosaurios | "Érase una vez, en una época muy antigua, cuando por azares de la vida los homínidos evolucionaron millones de años antes…" |
| 2 | Imagen | Neandertales en un paisaje cenozoico | (continúa la misma frase) |
| 3 | Imagen | Un neandertal observa a dos dinosaurios pelear | "Estos seres razonantes encontraron que los dinosaurios se valían de los elementos naturales…" |
| 4 | Imagen | Neandertales capturando dinosaurios | "…y los usaron a su conveniencia." |
| 5 | **Animación 2D corta** | Mundo con volcanes y paisaje cenozoico | "Ahora todos tienen su propio monstruo para luchar y defenderse en este mundo cambiante." |

🟡 La escena 5 se hace en Godot con capas en paralaje, un `AnimationPlayer` y humo o lava con partículas 2D, **no con un archivo de video**. Duración aproximada: 8–12 s.

### 2.2 Resumen de la aventura ✅
| Escena de la historia | Nivel | Qué pasa |
|---|---|---|
| Primera | **0 · Prado inicial** | El jugador encuentra un esqueleto con una bolsa, elige a Trice, T-Rey o Mozza y gana el combate tutorial. |
| Segunda | **1 · Tribu Guanaco** | Arthur (tienda), Josefina (curación) y el líder Steller (tipo Planta). |
| Tercera | **2 · Tribu de los Tesos** | La contraparte (Genaro o Rasputia) le regala un dino. Cinco guardias tapan el paso. El jugador vence a un subordinado y luego al Jefe Rosendo (tipo Agua). |
| Cuarta | **3 · Ladera del volcán** | Kelvin "La Pared" Zuleta quema los árboles con su Dracobeast. La contraparte regala otro dino. Lucía o Alfi (a cara o cruz) y después Kelvin. |
| Quinta | **4 · Cueva del volcán** | Cueva con lava. Albeiro espera en la salida hacia la cima. |
| Sexta | **5 · Cima del volcán** | El Profesor Sekita y las dos bestias legendarias (SaberBeast y Mamuthus). Combate final. |
| Séptima | **Final** | Final bueno (atardecer en el prado) o final malo (el mundo cae). Vuelta al título. |

**Secreto de la historia ✅:** el esqueleto del Nivel 0 era el **mejor amigo de Sekita**, y fue Sekita quien dejó olvidados a los tres iniciales en su bolsa (lo revela él mismo cuando el jugador le gana el combate final).

---

## 3. Flujo del juego

```
Pantalla de título ─┬─ Nueva partida → Cinemática → Elegir personaje (Hombre/Mujer) → Nivel 0
                    └─ Continuar → carga user://save.json → escena guardada

Nivel 0 (Prado) → evento de la bolsa → elegir dino inicial → combate tutorial
               → subtítulo "hacia arriba…" → salida norte
Nivel 1 (Tribu Guanaco) → tienda (Arthur), curación (Josefina), líder (Steller)
               → al ganar, Steller se aparta → salida norte
Nivel 2 (Tribu de los Tesos) → regalo de la contraparte (2.º dino) → subordinado → Jefe Rosendo
               → al ganar, el jefe y los guardias se van → salida norte
Nivel 3 (Ladera del volcán) → regalo de la contraparte (3.er dino) → Lucía o Alfi → Kelvin
               → al ganar, se apagan las llamas → camino al interior del volcán (norte)
Nivel 4 (Cueva del volcán) → Albeiro en la salida → salida norte
Nivel 5 (Cima) → Sekita → elegir bestia (4.º dino) → combate final
               ├─ gana  → Final bueno (atardecer en el prado) → título
               └─ pierde → Final malo (el mundo cae)          → título
```

- ✅ **Todas las salidas que hacen avanzar la historia están en la parte de arriba de la pantalla (norte).** 🟡 Cada nivel tiene también una salida al sur que vuelve al nivel anterior, salvo la Cima (Nivel 5).
- 🟡 **Elegir personaje:** se muestran los dos sprites, Hombre y Mujer. **[PENDIENTE]** ¿El jugador escribe su nombre? Propuesta: sí, máximo 8 caracteres, con un nombre por defecto.
- 🟡 **Cambio de escena:** al pisar una casilla de salida hay un fundido a negro (0.3 s) y se carga el siguiente nivel.

---

## 4. Personajes ✅

> 🟡 **Nota de arte:** el autor da como referencia a los personajes de *Los Picapiedra*. Se usará **solo como inspiración de estilo** (caricatura prehistórica y ropa de piel) con **diseños propios**. No se copiarán esos personajes, para poder publicar el juego sin problemas.

### 4.1 Jugador (se elige al inicio)
| Opción | Descripción |
|---|---|
| **Hombre** | Neandertal joven, sin barba, con ropa de piel corta de un solo hombro. |
| **Mujer** | Neandertal joven, con cabello castaño y vestido corto de piel. |

### 4.2 NPC
| Nombre | Oficio | Ubicación | Aspecto |
|---|---|---|---|
| **Arthur** | Alquimista (tienda) | Nivel 1 | Neandertal anciano, calvo, con barba blanca y larga. Lleva un bastón con un pequeño cráneo de tricerátops en la punta y ropa de pieles. |
| **Josefina** | Curandera | Niveles 1, 2 y 3, siempre junto a su tienda | Mujer de mediana edad, rubia y de piel clara. Usa un vestido blanco con manchas marrones, como el patrón de una jirafa. |
| **Steller** | Líder de la tribu Guanaco (tipo Planta) | Nivel 1, parte superior del mapa | Neandertal adulto. Usa como casco el cráneo de un dinosaurio carnívoro y viste pieles de animal. |
| **Genaro / Rasputia** | La contraparte del jugador | Niveles 2 y 3 | Si el jugador eligió al Hombre, aparece **Rasputia** (mujer); si eligió a la Mujer, aparece **Genaro** (hombre). 🟡 Usa el sprite del personaje que el jugador no eligió. |
| **Subordinados** (5) | Guardias del Jefe Rosendo | Nivel 2, tapando la salida norte | Neandertales adultos con un **caparazón de tortuga como casco** y un **collar de dientes de dino**. Ropa de pieles con manchas. |
| **Albeiro** | Viajero que conoce la leyenda de las bestias | Nivel 2 (derecha) y Nivel 4 (salida hacia la cima) | Parecido al Hombre que puede elegir el jugador, con una **cresta de plumas** en la cabeza y ropa de piel de leopardo de un hombro. |
| **Jefe Rosendo** | Líder de la **tribu de los Tesos** (tipo Agua) ✅ | Nivel 2, arriba, delante de sus guardias | Neandertal adulto, algo gordo, calvo y con barba. Lleva como casco el **cráneo de un tricerátops**, **hombreras de hueso de dino** y ropa de tonos oscuros. |
| **Kelvin "La Pared" Zuleta** | Pirómano de la tribu de los Garrapatos, líder del Nivel 3 | Nivel 3, frente a los árboles en llamas | Hombre de unos 40 años, con ropa gastada, pelo muy desordenado y barba. Lleva el **cráneo de un velociraptor** sobre la cabeza, como una gorra. |
| **Lucía "La Tatacoa" Márquez** | Amiga de Kelvin (tribu de los Garrapatos) | Nivel 3, junto a Kelvin | Mujer de unos 25 años con vestido corto de piel **gastado y con marcas de quemaduras**. Pelo medio arreglado, rubio opaco, casi castaño. |
| **Alfi "El Rojo" González** | Amigo de Kelvin (tribu de los Garrapatos) | Nivel 3, junto a Kelvin | Parecido a Kelvin pero más joven (unos 30 años), con poca barba y el pelo corto. Más musculoso, con un chaleco rojizo y **mejillas rojas** como alguien apenado. |
| **El Profesor Sekita** | Investigador de dinos, el villano | Nivel 5, delante de las bestias | Neandertal de unos 30 años, **bajito, con lentes**, pelo negro bien peinado y una **bata rústica** sobre ropa parecida a la del Hombre. |

> ✅ **Arte de referencia:** el autor dibujó con Gemini a los NPC nuevos en una sola imagen (Subordinado, Albeiro, Jefe Rosendo, Kelvin, Lucía, Alfi y el Profesor Sekita). Lucía es la mujer de la fila de abajo, que no tiene etiqueta. Se usa como guía igual que las imágenes anteriores (sección 15.1, Hito 7).
> ✅ El Jefe Rosendo llama al jugador **"Stunky"** (apodo burlón, texto de la historia).

---

## 5. Controles (acciones de entrada en Godot)

| Acción | Teclado | Mando | Uso |
|---|---|---|---|
| `mover_arriba` / `mover_abajo` / `mover_izquierda` / `mover_derecha` | Flechas / WASD | Cruceta | Moverse y navegar menús |
| `aceptar` (A) | Z / Espacio / Enter | A | Hablar, revisar, confirmar, avanzar texto |
| `cancelar` (B) | X / Retroceso | B | Volver en menús, acelerar texto |
| `menu` (Start) | Esc / Tab | Start | Abrir el menú de pausa |

---

## 6. Vista, cámara y estilo visual

| Aspecto | Decisión |
|---|---|
| Resolución base | **240×160** (como GBA) ✅ |
| Ventana | 960×640 (×4). `stretch mode = viewport`, `scale mode = integer`, filtro de texturas **Nearest** 🟡 |
| Cuadrícula | Casillas de **16×16 px** 🟡 |
| Personajes en el mapa | Sprites de 16×32 px, 4 direcciones y 3 cuadros por dirección 🟡 |
| Dinos en combate | Sprites de 64×64 px: **frente** (rival) y **espalda** (jugador) 🟡 |
| Cámara | **Pantalla fija**: cada mapa mide 15×10 casillas (una pantalla) y la cámara no se mueve (decisión del Hito 7) |
| Paleta | **Ocre y tierra**, para dar sensación de época antigua ✅ |

**Paleta base 🟡** (los dinos pueden salirse de ella con sus colores propios para destacar):

| Uso | Color |
|---|---|
| Arena / camino | `#D9B26F` |
| Tierra oscura | `#8A5A2B` |
| Pasto | `#8C8A3E` |
| Vegetación en sombra | `#4A5226` |
| Hueso / roca clara | `#E8D9B5` |
| Cielo | `#E6C88A` |
| Agua turbia | `#5E7F78` |
| Contorno / texto | `#2B1D12` |

### 6.1 Pantalla de combate (como Rojo Fuego)
```
┌──────────────────────────────────────┐
│ [Nombre rival  Nv5]                  │
│ [PS ████████░░]        (dino rival)  │
│                                      │
│ (tu dino, espalda)  [Tu dino   Nv5]  │
│                     [PS ████░ 34/62] │
├──────────────────────────────────────┤
│ ¿Qué hará T-REY?    │ ▶LUCHAR DINOS  │
│                     │  MOCHILA       │
└──────────────────────────────────────┘
```
- ✅ Las acciones son **LUCHAR**, **DINOS** y **MOCHILA**. **Ya no existe HUIR** (por indicación del autor).
- La barra de PS cambia de color: verde > 50 %, amarillo > 20 %, rojo ≤ 20 %.
- El texto aparece letra por letra. Con `aceptar` se avanza.
- En el submenú **LUCHAR** se ven los 4 movimientos con su **PA actual / PA máx.** y su tipo.
- 🟡 **Puntos del equipo:** junto a cada nombre se ven unos puntos (●) con los dinos de cada lado: llenos los que pueden luchar y vacíos los debilitados. Así se sabe cuántos dinos le quedan al rival.

### 6.2 Pantalla del equipo (DINOS) 🟡
Como la pantalla de equipo de Rojo Fuego, porque 5 cartas no caben en 240×160: una lista de hasta 5 filas con el nombre de cada dino, su tipo, su nivel, su barra de PS y sus PS (`34/62`). El dino que está luchando va primero y marcado. Los debilitados se ven en gris. Al elegir uno se abre un submenú:
- **En combate:** CAMBIAR · DATOS · VOLVER.
- **En el menú de pausa:** DATOS (la carta del dino con sus stats y ataques, como hasta ahora) · MOVER (cambia el orden; el primero de la lista sale primero al combate) · VOLVER.
- **Al usar un objeto** (en combate o fuera): la lista sirve para elegir a qué dino curar.

---

## 7. Niveles

### 7.1 Nivel 0 — Prado inicial ✅
**Bioma:** prado abierto con algunos árboles, huesos y huevos rotos.

1. **Zona segura:** el jugador aparece en el sur del prado.
2. **Evento:** a pocos pasos hay un **esqueleto humano con una bolsa**. Al revisarla con `aceptar` aparece el texto, y salen **Trice, T-Rey y Mozza**.
3. **Elección del inicial:** se muestran los 3 dinos con su tipo. El jugador elige uno y confirma ("¿Eliges a T-REY?"). **No se puede cambiar la elección.**
4. **Combate tutorial:** el rival es el inicial **débil contra el que se eligió**:

| Si eliges… | Te enfrentas a… |
|---|---|
| T-Rey (Fuego) | Trice (Planta) |
| Mozza (Agua) | T-Rey (Fuego) |
| Trice (Planta) | Mozza (Agua) |

   Durante el combate, los cuadros de texto explican:
   - Los tipos y sus fortalezas y debilidades (tabla de la sección 9).
   - Las 3 acciones ✅: **Luchar** (aparecen los 4 ataques del dino), **Dinos** (aparece el equipo del jugador; cambiar de dino gasta el turno) y **Mochila** (pociones; empiezas con 5).
5. **Final:** subtítulo: *"Hacia arriba encontrarás un mundo lleno de aventuras y nuevas peleas."* Se abre la salida del norte.

- ✅ Ya no existe **Huir** en ningún combate (sección 10.1).
- 🟡 Si el jugador pierde el tutorial, su dino se cura y el combate se repite.
- 🟡 El rival del tutorial usa una IA "suave" (sección 10.7).

### 7.2 Nivel 1 — Tribu Guanaco ✅
**Bioma:** prado con árboles y esqueletos de dinosaurio. Funciona como una aldea pequeña.

| Elemento | Posición | Comportamiento |
|---|---|---|
| Entrada | Sur | Viene del Nivel 0 |
| **Arthur** (Alquimista) | Centro-izquierda 🟡 | Saluda y ofrece: **Comprar** → Poción (cura 20 PS) por **50 monedas** / **Salir** |
| **Josefina** (Curandera) | Centro-derecha 🟡 | Saluda y ofrece: **Curar** (restaura PS, PA y estados de todo el equipo) / **Salir**. 🟡 Es gratis. |
| **Steller** (Líder) | **Parte superior**, tapando la salida norte | Inicia el combate de líder |
| Salida norte | Detrás de Steller | Lleva al **Nivel 2** |

**Diálogo de Steller antes del combate ✅**
> Soy Steller, líder de la tribu Guanaco. Me especializo en el tipo Planta.
> ¿Qué dices, estás listo para probar tu fuerza? ¡¡Pues adelante!!

**Equipo de Steller ✅:** **2 dinos de tipo Planta al azar** (sin repetir) entre Trice, Parasiphon, Brontopress y Estegostrius, a **nivel 5**, cada uno con sus 4 ataques. Se sortean al comenzar la partida y se guardan, así que cada jugador tiene una configuración distinta.

**Si el jugador gana ✅**, todavía en la pantalla de combate:
> ¡Wow, sí que eres fuerte! De seguro eres un líder nato.
> ¡Jajajaja! He perdido, por eso te entrego esto: **Superpoción**.
> Suerte en tu viaje, guerrero.

- Recompensa: **+100 monedas** y **1 Superpoción** (cura 40 PS; solo la da este NPC).
- Al cerrar el combate, Steller **camina una casilla a la izquierda** y libera la salida norte. Esto queda guardado.
- 🟡 Las 100 monedas **reemplazan** las 25 de un combate normal (no se suman).
- 🟡 Si el jugador habla con Steller después de vencerlo, dice: "Suerte en tu viaje, guerrero."

**Si el jugador pierde:** se aplica la regla de derrota (sección 11.3) y puede curarse con Josefina y volver a intentarlo.

> Los textos de los niveles 2 a 5 y de los finales se copian **tal cual** de la historia (con su ortografía), un cuadro de texto por línea. Aquí se resumen; ante cualquier diferencia manda el `.docx`.

### 7.3 Regalos de la contraparte (Niveles 2 y 3) ✅
La contraparte (Genaro o Rasputia, sección 4.2) le regala al jugador un dino con una pantalla **igual a la elección del inicial**: 3 cartas, **una de cada tipo** (Fuego, Agua y Planta; **nunca Tierra**), cada una sorteada al azar.

| Regalo | Especies que **no** pueden salir |
|---|---|
| **Nivel 2** | La especie inicial del jugador, **Brontopress**, **Spirokraken** y **Dracobeast** |
| **Nivel 3** | La especie inicial del jugador. Ahora sí pueden salir Brontopress, Spirokraken y Dracobeast. 🟡 Tampoco sale la especie regalada en el Nivel 2 (para no repetir dinos en el equipo). |

- 🟡 Se confirma con "¿Eliges a X?" (SÍ/NO), como con el inicial, y no se puede rechazar el regalo. El dino llega a **nivel 5 con los PS llenos** y se pone al final del equipo ("¡X se une a tu equipo!").
- 🟡 Las 3 cartas se sortean al abrir la pantalla.

### 7.4 Nivel 2 — Tribu de los Tesos ✅
**Bioma:** prado **más árido** que el anterior. Es el territorio de la **tribu de los Tesos** ✅, la del Jefe Rosendo. Arriba hay un **reborde de árboles** con un hueco para **5 personajes**, y en ese hueco están los **5 subordinados** tapando la salida norte.

| Elemento | Posición | Comportamiento |
|---|---|---|
| Entrada | Sur | Viene del Nivel 1 |
| **Contraparte** | Entrada | Aparece **en cuanto el jugador entra** (solo la primera vez), le habla y le regala un dino (7.3). Después se va caminando hasta salir de la pantalla (🟡 por un costado). |
| **Josefina** | Al lado de su tienda 🟡 (izquierda) | Cura al equipo, como en el Nivel 1 |
| **Albeiro** | Derecha | Habla de las dos bestias |
| **Jefe Rosendo** | Arriba, delante de sus 5 hombres | Líder del nivel |
| **5 subordinados** | El hueco del reborde de árboles (salida norte) | Si les hablas: "Si quieres pasar habla con el Jefe" / "Aunque no es de muchas palabras" / "Jajajajaja" |
| Salida norte | Detrás de los subordinados | Lleva al **Nivel 3** cuando se van |

**Contraparte:** "Oye!" / "Escuche que venciste a Steller, que orgullo!!!" / "Por esta hazaña te recompensare con lo siguiente:" → **regalo** → "Bien, cuídalo este es un dino valioso." / "Pues bueno, me piro vampiro!!" → se va.

**Albeiro:** "Sabias que existen dos bestias mas poderosas que el resto, pero no son dinosaurios" / "Que loco no?"

**Secuencia del jefe:**
1. Al hablar con Rosendo: "Hola Stunky, a donde tan feo hoy?" / "Que? Quieres pasar? Jajajajaja" / "Para ello tendrás que vencerme, crees poder hacerlo?" / "Meh, ni para que me desgasto, guardias el que quiera venga y patee fuera del mapa a este perdedor."
2. Uno de los subordinados (🟡 el del centro) camina hasta el jugador: "Jajajaja con que quieres retar al jefe?" / "Bueno primero prueba a luchar conmigo." → **combate**.
   - Equipo: **1 dino** al azar de Fuego, Agua o Planta ("puede sacar un T-rey, un mozza, un ictiotitan, etc."). 🟡 Se sortea en cada combate.
   - Si pierdes: "Espabila tonto, así no podrás con ninguno de nosotros jajajaja". Si ganas: "Pero que?" / "Oh no! El jefe me castigara por esto." 🟡 Después vuelve a su sitio.
3. ✅ Al ganarle, el jugador elige entre **retar al jefe de una vez** o **tomar una pausa para curar a sus dinos**. 🟡 Pregunta "¿Quieres retar ahora al Jefe Rosendo?" (SÍ/NO). Con NO puede moverse libremente; al volver a hablar con Rosendo **solo lucha contra el jefe** (el subordinado ya vencido no repite).
4. Rosendo: "A ver, a ver, a ver, ¿enserio derrotaste a mi subordinado?" / "Pareces ser mejor de lo que pensaba…" / "Pues prepárate porque esto hasta ahora empieza" → **combate**.
   - Equipo: **2 dinos de tipo Agua** al azar, sin repetir (🟡 se sortean al empezar la partida y se guardan, como los de Steller).
   - Al debilitar a su primer dino, el jefe aparece en la pantalla de combate: "Con que ya venciste a uno eh?" / "A ver si esto es de tu talla" → sale el segundo.
   - Si pierdes: "Jajajaja aun te falta" / "Ve a entrenar y no me molestes". Si ganas: "Imposible" / "Yo nunca pierdoooo!!!!"
5. Premio: **+100 monedas** ✅. Al ganar, **el jefe y sus subordinados se van de la pantalla** (🟡 caminando por la salida norte) y el camino al norte queda libre. Esto queda guardado.

### 7.5 Nivel 3 — Ladera del volcán ✅
**Bioma:** la ladera de la base de un volcán, donde nace la montaña, con un paisaje **todavía más árido**. Hay varios árboles en la ladera y están **ardiendo** por culpa de Kelvin y su Dracobeast. 🟡 Los árboles en llamas tapan el camino del norte, que lleva al interior del volcán. Kelvin es de la **tribu de los Garrapatos**, donde todos se apoyan sin dudar, así que Lucía y Alfi lo acompañan. Los observan Josefina y la contraparte.

| Elemento | Posición 🟡 | Comportamiento |
|---|---|---|
| Entrada | Sur | Viene del Nivel 2 |
| **Josefina** | Junto a su tienda | Cura al equipo |
| **Contraparte** | En el camino, cerca de la entrada (🟡 no deja pasar hasta hablarle) | Segundo regalo (7.3) |
| **Lucía y Alfi** | En el camino, delante de Kelvin | Lo defienden |
| **Kelvin** y su **Dracobeast** | Arriba, frente a los árboles en llamas | Líder del nivel. 🟡 Su Dracobeast se ve en el mapa echando fuego. |
| Camino al volcán | Norte, detrás de las llamas | Lleva al **Nivel 4** cuando se apagan |

**Contraparte:** "Que bendito loco, me da un poco de lastima…" / "Ey! ¿A que hora llegaste?" / "¡¡¿Le ganaste al jefe Rosendo?!! WOW!!!" / "Eso merece un premio, sabes que escoge:" → **regalo** → "Bien, ahora si puedes seguir tranquilo" / "Oye si puedes calma a ese loco" / "Ahora ya sabes si hablas con josefina ella te curara los dinos." 🟡 Después se queda junto a Josefina; si le hablas de nuevo dice "Oye si puedes calma a ese loco".

**Lucía y Alfi** (al acercarse a Kelvin, 🟡 al pisar la casilla que está delante de ellos): "¡DETENTE!" / "¿No estarás pensando en interrumpir a nuestro amigo?" / "Parece que si, jmmm….." / "Bien decidamos esto como adultos responsables" / Alfi: "Arrojemos esta piedra si cae cara voy yo si cae cruz vas tu".
- ✅ **Cara o cruz al 50 %**. 🟡 Se ve la piedra girando en el aire y el resultado ("¡Cara!" / "¡Cruz!"). 🟡 Las primeras 4 líneas se reparten entre los dos, porque la historia dice que gritan juntos.
- **Cara → Alfi:** "Jejejeje nos toca luchar? Pues bueno" → combate con **2 dinos: uno de Planta y uno de Fuego** al azar, **sin Dracobeast**. Si pierdes: "¿Y así quieres enfrentar a ese loco?" / "Pierdete jajajaja". Si ganas: "Que? Ganaste?" / "Bueno es hora de que te midas de verdad."
- **Cruz → Lucía:** "Uy jajajaja" / "Parece que tu y yo vamos a bailar" / "¡¡¡¡Bien empecemos!!!!" → combate con **2 dinos: uno de Agua y uno de Planta** al azar, **sin Spirokraken ni Brontopress**. Si pierdes: "Jajajaja ay no bailas super mal" / "Mejor ve y practica un rato". Si ganas: "Wow me sorpendiste" / "Que buenos movimientos, mejor pruébate con alguien de tu calaña."
- ✅ Basta con vencer a **uno** de los dos. 🟡 Después, ambos se apartan del camino. Si el jugador pierde, al volver la escena se repite con una **tirada nueva**.

**Kelvin:** "¡¡¡¡Jajajajaja esooo ARDEEEEEE!!!!" / "¡¡¡Esto es tan lindo, sigue DracoBeast!!!" / "Jajajajaja…." / "Eh…" / "Que…" / "¿Que pare? ¿Acaso estas imbécil?" / "¿No ves como esto nos divierte?" / "Pues tendré que divertirme contigo entonces…" → **combate**.
- Equipo, **en este orden** ✅: 1) un dino de **Planta** al azar, 2) uno de **Fuego** al azar (**no** Dracobeast), 3) **Dracobeast**. 🟡 Los dos primeros se sortean al empezar la partida y se guardan.
- Antes de sacar al tercero, Kelvin aparece en la pantalla de combate: "¿Que pasa? Este inútil me va ganar? ¡¡¡¡No puede ser!!!!" / "¡¡¡Vamos con todo Dracooooo!!!"
- Si pierdes: "Jajajaja déjame en paz inútil" / "Tengo que divertirme un buen rato" / "JAJAJAJAJAJAJA". Si ganas: "¿Pero qué? Que raro esto nunca pasa" / "Pues parece que esto es perder…" / "¿Y qué hago ahora?" / "Me voy, aun quedan platos por quemar"
- Premio: **+100 monedas** ✅.
- ✅ Al ganar, Kelvin se va, **se apagan las llamas** y se abre el camino al interior del volcán. 🟡 Lucía y Alfi se van con él. Quedan los árboles quemados. Esto queda guardado.

### 7.6 Nivel 4 — Cueva del volcán ✅
**Bioma:** el interior del volcán, tipo **cueva**, con **lava en algunos de los bordes** (no en todos), para que se vea vistoso y con personalidad. La imagen de referencia del autor (en la carpeta de imágenes) sirve solo de guía de composición: el mapa se dibuja con arte propio.

- 🟡 Camino serpenteante de sur a norte, para que se sienta que se atraviesa la cueva. No hay combates.
- **Albeiro** está parado en la **entrada de la cima** (salida norte). Cuando el jugador llega frente a él, dice: "Bien ya estamos aquí, más adelante estarán las leyendas que rigen este mundo" / "¡¡¡¡Vamos, hazte con uno de ellos!!!!". 🟡 Después se aparta.
- ✅ (propuesta aprobada por el autor) Como la Cima no tiene vuelta atrás, al pisar la salida norte se pregunta: "Más adelante no habrá vuelta atrás. ¿Quieres seguir?" (SÍ/NO). Con NO, el jugador puede volver a curar a sus dinos con Josefina (Nivel 3).

### 7.7 Nivel 5 — Cima del volcán ✅
**Bioma:** la cima, con la **boca del volcán** delante (arriba). Allí, **sobre dos rocas**, están **SaberBeast** y **Mamuthus**, y delante de ellos, mirándolos, el **Profesor Sekita**: un gran investigador de dinos que, corrompido por la codicia y el poder, quiere adueñarse de una de las bestias para dominar la tierra.

1. Al llegar, Sekita empieza a hablar solo: "Vaya, vaya, vaya…" / "Que lejos llegaste y sin sen científico, como yo…" / "Parece que los dinos nos dan muchas salidas" / "¿No lo crees?" / "…" / "Sabes estos de aquí no son dinos…" / "Se les llama mamíferos, son dos bestias legendarias, destinadas a reinar después de los dinos" / "¿Curioso no?" / "…" / "Te propongo algo, elige a uno y yo elegiré al otro" / "Si me ganas en un combate yo dejare libre al mamífero que escoja, pero…" / "¡Si yo gano, tomare tu mamífero y gobernare toda la era Cenozoica!"
2. El jugador camina solo hasta quedar frente a la boca del volcán, sin entrar en ella.
3. Sale la **pantalla de elegir dino**, como la del inicio, con las **dos bestias de tierra**. La elegida se une al equipo; **Sekita se lleva la otra**.
4. **Combate final.** Equipo de Sekita, **en este orden** ✅:
   1. Uno de los **iniciales** (Trice, T-Rey o Mozza), cualquiera.
   2. Un dino que **no sea inicial** y que sea **de otro tipo** que el primero.
   3. Otro dino al azar, de cualquier tipo.
   4. **La bestia de tierra que no eligió el jugador.**
   - 🟡 Los tres primeros no son de tipo Tierra ni repiten especie, y se sortean al empezar la partida.
5. **Si ganas:** "Wow!! Haz avanzado bastante…" / "Quien diría que dejar olvidados esos dinos en el cadáver de mi mejor amigo resultaría así…" / "Pues bien, me has derrotado" / "Cumpliré con mi promesa y dejare este mundo en paz…" / "Adiós al trabajo de toda una vida." → **Final bueno**.
6. **Si pierdes:** "Jajajajajaja enserio perdiste?" / "¿Sabes lo que hiciste? Condenaste a este mundo jajajajaja" / "Y no, no hay segundas oportunidades esto acaba aquí y ahora…" → **Final malo**. ✅ Aquí **no** se aplica la regla de derrota normal.

### 7.8 Los finales ✅
**Final bueno:** Sekita libera a su bestia y el jugador libera a la suya (sale del equipo). Las dos vuelven a sus rocas en la boca del volcán. El personaje vuelve al **escenario del Nivel 0**, donde estaba el esqueleto, y **se sienta junto a él**. Pantalla final en **pixel art**: un **atardecer** en esa escena, con **los dinos del equipo a su lado** mirando el atardecer, y el mensaje en grande:
> GRACIAS POR JUGAR ESTA AVENTURA
> Ahora ve y vive la tuya

**Final malo:** Sekita le **roba la bestia** al jugador y todo cae en oscuridad. El personaje aparece en una **versión destrozada del primer escenario**, recostado sobre el pasto al lado del esqueleto. Todo se oscurece y, con la pantalla ya negra, sale en pixel art:
> El MUNDO CAYO
> Sekita se adueño de todo y lo destrozo…
> Suerte en el próximo intento.

✅ En los dos finales el juego termina y **vuelve a la pantalla de título**.
✅ **La partida queda en el desenlace del combate final:** al terminar el combate contra Sekita se guarda el resultado, y desde entonces **"Continuar" muestra otra vez la cinemática de ese final** (la de la derrota si perdió, la del prado al atardecer si ganó) y vuelve al título.

### 7.9 Equipos de los rivales (resumen)
Todos los dinos rivales están a **nivel 5** y usan las estadísticas de la partida (sección 8.1).

| Rival | Nivel | Dinos | Regla |
|---|---|---|---|
| Rival del tutorial | 0 | 1 | El inicial débil contra el del jugador ✅ |
| Steller | 1 | 2 | Planta al azar, sin repetir ✅ |
| Subordinado | 2 | 1 | Fuego, Agua o Planta al azar ✅ |
| Jefe Rosendo | 2 | 2 | Agua al azar, sin repetir ✅ |
| Alfi | 3 | 2 | 1 Planta + 1 Fuego, sin Dracobeast ✅ |
| Lucía | 3 | 2 | 1 Agua + 1 Planta, sin Spirokraken ni Brontopress ✅ |
| Kelvin | 3 | 3 | Planta → Fuego (no Dracobeast) → Dracobeast ✅ |
| Profesor Sekita | 5 | 4 | Inicial → no inicial de otro tipo → al azar → la otra bestia ✅ |

🟡 El rival saca a sus dinos en el orden de la tabla (al azar en el caso de Steller, Rosendo, Alfi y Lucía).

---

## 8. Dinosaurios ✅

### 8.1 Estadísticas
Cada dino tiene 6 estadísticas: **PS** (vida), **Ataque (Atq)**, **Defensa (Def)**, **Ataque Especial (AtqE)**, **Defensa Especial (DefE)** y **Velocidad (Vel)**.

✅ Cada especie tiene un **total** fijo y un **perfil** (cuáles estadísticas son altas, normales o bajas). Los valores exactos son **aleatorios en cada partida**, respetando el perfil, y deben evitar que un dino caiga de un solo golpe.

🟡 **Algoritmo de generación** (se ejecuta una vez por especie al iniciar una partida nueva y se guarda):
1. Peso base por categoría: **Alta = 1.25**, **Normal = 1.00**, **Baja = 0.75**.
2. Cada peso se multiplica por un azar entre **0.90 y 1.10**.
3. `stat = round(total × peso / suma_de_pesos)`.
4. Se ajusta el redondeo para que la suma dé **exactamente el total**. Ninguna estadística puede quedar por debajo de 20.
5. Condición: una estadística "Alta" siempre debe ser mayor que cualquier "Normal" del mismo dino, y una "Normal" mayor que cualquier "Baja". Si no se cumple, se vuelve a sortear.

🟡 **PS máximos en combate** = `PS (estadística) + 30`. Así un dino promedio queda con unos 80 PS, y una Poción (20) o una Superpoción (40) se sienten como en Rojo Fuego.

🟡 **Nivel:** en esta versión todos los dinos están en **nivel 5** y no hay experiencia ni subida de nivel. El nivel se muestra en pantalla para dejar lista la base del sistema futuro 🔴.

### 8.2 Tabla de especies

| Dino | Tipo | Total | Altas | Normales | Bajas | Inicial |
|---|---|---|---|---|---|---|
| **T-Rey** | Fuego | 300 | AtqE, Vel, Atq | PS, Def | DefE | ✅ |
| **Veloraz** | Fuego | 280 | AtqE, Vel | PS, Atq | DefE, Def | |
| **Carnivex** | Fuego | 320 | AtqE, Atq | PS, Vel | DefE, Def | |
| **Dracobeast** | Fuego | 360 | AtqE, PS, Atq | Def, Vel | DefE | |
| **Mozza** | Agua | 300 | Atq, Def, Vel | PS, DefE | AtqE | ✅ |
| **Ictiorey** | Agua | 320 | Atq, Def, DefE | PS, Vel | AtqE | |
| **Dunkletipus** | Agua | 300 | Atq, Def, Vel | PS, DefE | AtqE | |
| **Spirokraken** | Agua | 360 | Atq, Def, Vel | PS, DefE | AtqE | |
| **Trice** | Planta | 300 | PS, Def, Vel | Atq, DefE | AtqE | ✅ |
| **Parasiphon** | Planta | 320 | Atq, Def, Vel | PS | AtqE, DefE | |
| **Brontopress** | Planta | 330 | Atq, Def, PS | AtqE, DefE | Vel | |
| **Estegostrius** | Planta | 360 | Atq, Def, DefE | PS, Vel | AtqE | |
| **Saberbeast** | Tierra | 360 | Atq, AtqE, Vel | PS, DefE | Def | |
| **Mamuthus** | Tierra | 360 | Atq, Def, PS | AtqE, DefE | Vel | |

> Identidad de cada tipo ✅: **Fuego** = carnívoros, "el hambre de las llamas". **Agua** = los más veloces, con buen ataque y buena defensa especial. **Planta** = tranquilos y versátiles entre aguantar y atacar. **Tierra** = rama aparte, representada por **mamíferos de la megafauna**.
> 🔴 El tipo Tierra tiene solo 2 especies. La idea de "4 de cada tipo" está completa para Fuego, Agua y Planta.

### 8.3 Movimientos de cada dino

| Dino | Movimiento 1 | Movimiento 2 | Movimiento 3 | Movimiento 4 |
|---|---|---|---|---|
| T-Rey | Arañazo | Meneo | Bola de fuego | Explosión de almas |
| Veloraz | Coletazo | Salto ágil | Mordisco pírico | Corte volcánico |
| Carnivex | Garrazo | Meneo | Mordisco pírico | Embestida de calor |
| Dracobeast | Garrazo | Grito dragón | Lanzallamas | Fragua viva |
| Mozza | Mordisco | Chapoteo | Géiser | Agua control |
| Ictiorey | Coletazo marino* | Chapoteo | Pulsochorro | Tsunami |
| Dunkletipus | Mordisco | Meneo | Pulsochorro | Guillotina |
| Spirokraken | Atadura | Octocontrol | Agua control | Géiser |
| Trice | Embestida | Meneo | Fotosíntesis | Golpe otoñal |
| Parasiphon | Coletazo | Salto ágil | Hojas vibrantes | Llamado aurora |
| Brontopress | Meneo | Coletazo | Cuello hoja | Hojas vibrantes |
| Estegostrius | Coletazo | Meneo | Placas vitales | Golpe otoñal |
| Saberbeast | Garrazo | Salto ágil | Sables de historia | Mordida certera |
| Mamuthus | Trompada | Meneo | Plancha terrestre | Carga pesada |

\* En el documento, el "Coletazo" de Ictiorey tiene valores distintos al Coletazo normal (7 PA, potencia 60, 85 %). 🟡 Se separa como **Coletazo marino** para que cada movimiento tenga un solo conjunto de datos. 🔴 Confirmar el nombre.

### 8.4 Diseño visual de cada dino ✅ (para el artista o la IA de arte)

| Dino | Inspiración | Colores | Detalle clave |
|---|---|---|---|
| T-Rey | Tiranosaurio | Rojo, café, amarillo ocre | Bestia de fuego con **una llama en la punta de la cola** |
| Veloraz | Velociraptor | Azul, amarillo, verde neón | Parece **fuego azul de soplete o estufa** |
| Carnivex | Carnotauro (cuernos y brazos cortos) | Predomina el azul, con rojo y naranja | Feroz, con **llamas verde neón en las puntas de los cuernos** |
| Dracobeast | Dragón | Negro dominante, **alas de fuego rojo**, ojos azules | Intimidante |
| Mozza | Mosasaurio | Azul celeste principal, con azul rey y negro | — |
| Ictiorey | Ictiotitán | Verde marino, azul y blanco | Como una ballena con cara de reptil |
| Dunkletipus | Dunkleosteus | Colores del pez real (grises y plateados con tonos oscuros) | Placas óseas en la cabeza |
| Spirokraken | Pulpo gigante | Morado principal con anillos negros | — |
| Trice | Tricerátops | Verde, café, amarillo ocre | Pacífico pero peligroso |
| Parasiphon | Parasaurolophus | Verde, azul, morado | — |
| Brontopress | Brontosaurio | Verde oscuro dominante, azul oscuro, negro, café | Enorme como una montaña, fuerte e inamovible |
| Estegostrius | Estegosaurio | Verde esmeralda brillante, con adornos naranja y amarillo | Gentil pero peligroso |
| Saberbeast | Dientes de sable | Amarillo ocre, naranja, café | Felino amenazante y brutal |
| Mamuthus | Mamut lanudo | Pelaje café rojizo, colmillos marfil | — |

> 🟡 Los diseños deben ser **originales**. Las series de referencia (como la que se menciona para los colores de Parasiphon) se usan solo como inspiración de paleta.

### 8.5 El equipo del jugador ✅
- El equipo puede tener **hasta 5 dinos**.
- No hay captura: los dinos solo se consiguen con la historia.

| # | Dino | Cómo se consigue |
|---|---|---|
| 1 | Inicial (Trice, T-Rey o Mozza) | La bolsa del esqueleto (Nivel 0) |
| 2 | Regalo de la contraparte | Nivel 2 (sección 7.3) |
| 3 | Regalo de la contraparte | Nivel 3 (sección 7.3) |
| 4 | SaberBeast o Mamuthus | La cima del volcán (Nivel 5). Se libera (final bueno) o la roba Sekita (final malo) |

🟡 Con la historia actual el equipo llega a 4 dinos; el límite de 5 queda en el código (`Balance.MAX_EQUIPO = 5`) para contenido futuro. Si el equipo estuviera lleno, el regalo no se podría recibir (no pasa en la historia actual).
🟡 El primer dino del equipo es el que sale primero al combate. El orden se cambia en DINOS del menú de pausa (sección 6.2).

---

## 9. Tipos ✅

### 9.1 Tabla de efectividad (tipo del movimiento → tipo del dino que lo recibe)

| Atacante ↓ / Defensor → | Fuego | Agua | Planta | Tierra |
|---|---|---|---|---|
| **Fuego** | ×1 | **×0.75** | **×1.5** | ×1 |
| **Agua** | **×1.5** | ×1 | **×0.75** | ×1 |
| **Planta** | **×0.75** | **×1.5** | ×1 | ×1 |
| **Tierra** | ×1 | ×1 | ×1 | **×1.25** |
| **Normal** 🟡 | ×1 | ×1 | ×1 | ×1 |

Mensajes en combate 🟡: con ×1.5 o ×1.25 sale "¡Es muy eficaz!", y con ×0.75 sale "No es muy eficaz…".

### 9.2 Con qué estadística pega cada tipo de movimiento ✅
| Tipo del movimiento | Ataque efectivo (A) | Defensa usada (D) 🟡 |
|---|---|---|
| **Normal** 🟡 | Atq | Def |
| **Fuego** (especiales) | AtqE | DefE |
| **Agua** | Atq + 0.25 × Vel | Def |
| **Planta** | Atq + 0.5 × PS | Def |
| **Tierra** | (Atq + AtqE) / 2 | (Def + DefE) / 2 |

> 🟡 **Ajuste de balance recomendado:** con la regla literal, Planta y Agua pegan más fuerte que Fuego solo por sumar estadísticas. Para compensarlo se divide entre la suma de los factores: Agua → `(Atq + 0.25·Vel) / 1.25`, Planta → `(Atq + 0.5·PS) / 1.5`. Queda activado por defecto en una constante (`NORMALIZAR_ATAQUES = true`) para poder comparar en las pruebas. 🔴 El autor decide.

---

## 10. Combate

### 10.1 Acciones del turno ✅
| Acción | Efecto |
|---|---|
| **Luchar** | Se elige uno de los 4 movimientos |
| **Dinos** | Se abre la pantalla del equipo (sección 6.2). Cambiar de dino **gasta la acción del turno**, como en Rojo Fuego ✅ |
| **Mochila** | Se usa una Poción o Superpoción sobre un dino del equipo (🟡 se elige cuál, aunque no esté luchando). **Gasta el turno** 🟡 |

✅ **Ya no existe Huir** en ningún combate: en su lugar está **Dinos**.

#### 10.1.1 Cambio de dino ✅/🟡
- **Cambio voluntario ✅:** con DINOS → CAMBIAR se elige un dino del equipo que no esté debilitado ni luchando. Sale "¡Vuelve, X!" y "¡Adelante, Y!". Gasta el turno: el rival ataca al dino que acaba de entrar.
- **Cambio obligado 🟡:** si el dino del jugador se debilita y le quedan otros, se abre la pantalla del equipo y el jugador **debe** elegir el siguiente (no se puede cancelar). Este cambio **no** gasta turno: ocurre al final del turno.
- 🟡 Si se cancela la pantalla del equipo en un cambio voluntario, se vuelve al menú de acciones sin gastar el turno.
- 🟡 Al salir del combate, el dino que vuelve pierde sus **etapas** (10.4), la **recarga** pendiente y el bloqueo de **no consecutivo**. La **quemadura** se queda con él, con los turnos que le falten, y solo avanza mientras está luchando.
- 🟡 Un dino que tiene que **descansar** (recarga) no puede cambiarse ese turno: pierde el turno igual.
- 🟡 Los rivales **nunca** cambian de dino por su cuenta: solo envían al siguiente cuando el suyo se debilita.

### 10.2 Orden del turno 🟡
1. Ambos eligen su acción (la IA elige en secreto).
2. Los cambios de dino y el uso de objetos van primero.
3. Después atacan en orden de **Velocidad** (con las etapas aplicadas). Si hay empate, se decide al azar.
4. Al final del turno se aplica el daño por quemadura.
5. Si un dino llega a 0 PS, queda **debilitado**. Si al rival le queda otro, lo envía ("¡Steller envía a BRONTOPRESS!"). Algunos rivales hablan antes de sacar a su siguiente dino (Rosendo y Kelvin, sección 7). Si al jugador le quedan dinos, elige el siguiente (cambio obligado).
6. El combate termina cuando **todos** los dinos de un lado están debilitados.

### 10.3 Fórmula de daño 🟡
```
base  = Potencia × (A / D) × 0.4
daño  = base × efectividad_tipo × azar(0.85 – 1.00)
daño  = max(1, round(daño))
```
- **Precisión:** si `randf() * 100 >= precisión` el ataque falla ("¡El ataque de X falló!"). Si no se indica, la precisión es **100 %**.
- **Regla "no morir de un golpe"** 🟡 (por la indicación del autor): si un dino **con los PS al máximo** recibiría daño letal de un solo golpe, se queda con **1 PS**. Se controla con la constante `PROTECCION_GOLPE_UNICO = true`.
- La constante `0.4` es la perilla principal de balance. El objetivo es que un combate 1 contra 1 parejo dure entre 4 y 7 turnos.
- **Golpe crítico ✅:** cada golpe que hace daño tiene un **7.8 %** de ser crítico (✅ ×1.5, confirmado por el autor; detalles en 15.1, Hito 8). Sale "¡Un golpe crítico!".

### 10.4 Etapas de estadística ("sube/baja 1 punto") 🟡
"Sube 1 punto" significa **+1 etapa** (como en Rojo Fuego), no +1 al número de la estadística.

| Etapa | −3 | −2 | −1 | 0 | +1 | +2 | +3 |
|---|---|---|---|---|---|---|---|
| Multiplicador | ×0.40 | ×0.50 | ×0.67 | ×1 | ×1.5 | ×2 | ×2.5 |

Rango de −6 a +6 (fórmula: `(2+n)/2` si sube y `2/(2−n)` si baja). Las etapas se reinician al terminar el combate o al cambiar de dino.

### 10.5 Estados y efectos ✅/🟡
| Efecto | Regla |
|---|---|
| **Quemadura** ✅ | Dura **3 turnos** y quita **3 PS** al final de cada turno. 🟡 Un dino no puede tener dos quemaduras al mismo tiempo, y los de tipo Fuego son inmunes. |
| **Retroceso** 🟡 | El rival pierde su acción ese turno **solo si el atacante actuó primero**. |
| **Recarga** ✅ | (Fragua viva) El usuario pierde su siguiente turno ("X necesita descansar"). |
| **No consecutivo** ✅ | (Grito dragón, Octocontrol) No se puede elegir en el turno siguiente; en el menú aparece en gris. |
| **Robo de vida** ✅ | Cura al usuario un % del daño causado. |
| **Multigolpe** ✅ | De 3 a 6 golpes al azar; cada golpe calcula su propio daño. Al final sale "¡Golpeó N veces!". |
| **Retroceso por fallo** ✅ | (Cuello hoja) Si falla, el usuario recibe el daño de un golpe de potencia 30 de tipo Normal contra sí mismo. |
| **Sin PA** 🟡 | Si todos los movimientos tienen 0 PA, el dino usa **Forcejeo** (Normal, potencia 20; el usuario recibe 1/4 del daño causado). |

### 10.6 Catálogo de movimientos ✅
Categoría: **Daño**, **Estado** (sin daño) o **Curación**. Prob. = probabilidad del efecto secundario.

| Movimiento | Tipo | Categoría | Potencia | PA | Precisión | Efecto |
|---|---|---|---|---|---|---|
| Arañazo | Normal | Daño | 20 | 15 | 100 | — |
| Meneo | Normal | Estado | — | 10 | 100 | Def del rival −1 |
| Bola de fuego | Fuego | Daño | 35 | 15 | 100 | 15 % quemar |
| Explosión de almas | Fuego | Daño | 80 | 5 | 80 | — |
| Coletazo | Normal | Daño | 15 | 15 | 100 | — |
| Coletazo marino* | Normal | Daño | 60 | 7 | 85 | — |
| Salto ágil | Normal | Estado | — | 10 | 100 | Vel del usuario +1 |
| Mordisco pírico | Fuego | Daño | 30 | 12 | 100 | 10 % retroceso |
| Corte volcánico | Fuego | Daño | 15 por golpe | 10 | 100 | De 3 a 6 golpes |
| Garrazo | Normal | Daño | 30 | 10 | 80 | — |
| Embestida de calor | Fuego | Daño | 65 | 7 | 100 | AtqE del usuario +1 |
| Grito dragón | Normal 🟡 | Estado | — | 10 | 100 | Atq y AtqE del usuario +1; no consecutivo |
| Lanzallamas | Fuego | Daño | 40 | 10 | 100 | 20 % quemar |
| Fragua viva | Fuego | Daño | 90 | 3 | 75 | Recarga 1 turno |
| Mordisco | Normal | Daño | 20 | 10 | 100 | — |
| Chapoteo | Normal | Estado | — | 10 | 100 | Atq del rival −1 |
| Géiser | Agua | Daño | 45 | 7 | 100 | 15 % quemar (agua hirviendo) ✅ |
| Agua control | Agua | Daño | 35 | 15 | 100 | — |
| Pulsochorro | Agua | Daño | 70 | 7 | 75 | — |
| Tsunami | Agua 🟡 | Daño | 30 | 10 | 100 | — |
| Guillotina | Agua | Daño | 80 | 5 | 60 | Si acierta: 🟡 30 % retroceso |
| Atadura | Normal | Daño | 15 | 10 | 100 | 60 % Vel del rival −1 |
| Octocontrol | Normal | Estado | — | 🟡 10 | 100 | Vel y Def del usuario +1; no consecutivo |
| Embestida | Normal | Daño | 25 | 15 | 100 | — |
| Fotosíntesis | Planta | Curación | 🟡 cura 40 PS | 10 | 85 | Cura al usuario (sin pasar del máximo) |
| Golpe otoñal | Planta | Daño | 40 | 15 | 100 | — |
| Hojas vibrantes | Planta | Daño | 40 | 15 | 100 | — |
| Llamado aurora | Planta | Daño | 45 | 10 | 100 | 20 % Atq del usuario +1 |
| Cuello hoja | Planta | Daño | 60 | 10 | 80 | Si falla, recibe 30 de potencia |
| Placas vitales | Planta | Daño | 30 | 10 | 100 | Roba 40 % del daño |
| Sables de historia | Tierra | Daño | 30 | 20 | 100 | Roba 20 % del daño |
| Mordida certera | Tierra | Daño | 90 | 5 | 75 | Si acierta: roba 30 % y Atq del usuario +1 |
| Trompada | Normal | Daño | 35 | 10 | 100 | — |
| Plancha terrestre | Tierra | Daño | 45 | 10 | 100 | Vel del rival −1 |
| Carga pesada | Tierra | Daño | 100 | 3 | 75 | Si acierta: Def del usuario +2 |
| Forcejeo 🟡 | Normal | Daño | 20 | ∞ | 100 | Retroceso de 1/4 del daño (solo sin PA) |

🟡 Interpretaciones (🔴 a confirmar): el tipo de **Tsunami** no estaba indicado, así que se asumió Agua. **Fotosíntesis** se interpretó como una curación de 40 PS. **Octocontrol** no tenía PA, así que se le puso 10. Para **Guillotina**, "puede hacerlo retroceder" se fijó en 30 %. Grito dragón se tomó como movimiento Normal de estado.

### 10.7 IA del rival 🟡
- **Rival del tutorial ("suave"):** 60 % de las veces elige su movimiento más débil y 40 % uno al azar. Nunca usa objetos.
- **Líder** (Steller, Rosendo, Kelvin y Sekita): 70 % elige el movimiento con **mayor daño esperado** (potencia × efectividad × precisión) y 30 % uno al azar entre los que tienen PA. No repite un movimiento de estado si ya tiene +2 en esa estadística. Sin objetos.
- **Entrenador** (subordinado, Alfi y Lucía): igual que el líder, pero 50 % y 50 %.
- Ningún rival cambia de dino ni usa objetos.

### 10.8 Fin del combate
- **Victoria:** cuando todos los dinos del rival están debilitados. "¡Ganaste!" y se entregan las monedas (sección 11).
- **Derrota:** cuando todos los dinos del jugador están debilitados. Sección 11.3.
- 🟡 Al salir del combate **se mantienen los PS y los PA** de todo el equipo, y la **quemadura se cura** (para simplificar). Los dinos debilitados siguen debilitados hasta que los cure Josefina.

---

## 11. Economía y objetos ✅

### 11.1 Monedas
| Evento | Monedas |
|---|---|
| Inicio de partida | **150** |
| Ganar un combate | **+25** (subordinado, Alfi y Lucía) |
| Perder un combate | **−15** (🟡 nunca baja de 0) |
| Vencer a un líder: Steller, Rosendo o Kelvin | **+100** ✅ (🟡 en lugar de las 25) |
| Vencer a Sekita | 🟡 Nada: el juego termina |

### 11.2 Objetos
| Objeto | Efecto | Cómo se consigue |
|---|---|---|
| **Poción** | Cura 20 PS | Empiezas con **5**. Arthur las vende a **50 monedas** |
| **Superpoción** | Cura 40 PS (el doble de la Poción) | Solo como premio de Steller (1 unidad) |

🟡 Los objetos no se pueden usar con un dino debilitado (para eso está Josefina). Se elige a qué dino del equipo se le da (sección 6.2).

### 11.3 Derrota 🟡
Como en Rojo Fuego: pantalla en negro, se pierden 15 monedas y el equipo se cura.
- En los **Niveles 1, 2 y 3**, el jugador reaparece **junto a Josefina** de ese nivel.
- En el **Nivel 0** (tutorial), el combate se repite (sección 7.1).
- En el **Nivel 5** (Sekita) no hay derrota normal: empieza el **final malo** (sección 7.8).

---

## 12. Sistemas técnicos (Godot) 🟡

### 12.1 Autoloads (singletons)
| Autoload | Responsabilidad |
|---|---|
| `EstadoJuego` | Personaje elegido, nombre, monedas, mochila, **equipo** (hasta 5 dinos con PS/PA actuales y en orden), estadísticas generadas de cada especie, equipos sorteados de los rivales (Steller, Rosendo, Kelvin y Sekita), banderas de progreso (`bolsa_abierta`, `tutorial_hecho`, `steller_vencido`, `regalo_nivel_2`, `subordinado_vencido`, `rosendo_vencido`, `regalo_nivel_3`, `aliado_kelvin_vencido`, `kelvin_vencido`, `albeiro_cima`…) y escena actual. Guardar y cargar en `user://save.json`. 🟡 El guardado pasa a la versión 2; las partidas de la versión 1 se siguen pudiendo cargar. |
| `Catalogo` | Carga todos los `.tres` de `res://data/` y ofrece `obtener_especie(id)` y `obtener_movimiento(id)`. |
| `Transicion` | Fundido a negro y cambio de escena. |
| `Dialogo` | Caja de texto letra por letra y menús de opciones (Comprar/Salir, etc.). |

### 12.2 Recursos de datos
```gdscript
# res://scripts/datos/movimiento.gd
class_name Movimiento extends Resource
@export var id: StringName
@export var nombre: String
@export_enum("Normal","Fuego","Agua","Planta","Tierra") var tipo: String
@export_enum("Dano","Estado","Curacion") var categoria: String
@export var potencia: int = 0
@export var pa_max: int = 10
@export var precision: int = 100
@export var efectos: Array[Dictionary] = []
# ej.: {"efecto":"quemar","prob":15}, {"efecto":"etapa","objetivo":"rival","stat":"def","cambio":-1}
#      {"efecto":"robo_vida","porcentaje":40}, {"efecto":"multigolpe","min":3,"max":6}
#      {"efecto":"recarga"}, {"efecto":"no_consecutivo"}, {"efecto":"retroceso_al_fallar","potencia":30}

# res://scripts/datos/dino_especie.gd
class_name DinoEspecie extends Resource
@export var id: StringName
@export var nombre: String
@export_enum("Fuego","Agua","Planta","Tierra") var tipo: String
@export var total_stats: int
@export var perfil: Dictionary  # {"ps":"alta","atq":"normal",...}
@export var movimientos: Array[Movimiento]
@export var sprite_frente: Texture2D
@export var sprite_espalda: Texture2D
```

### 12.3 Combate como máquina de estados
`INTRO → ELEGIR_ACCION → ELEGIR_MOVIMIENTO / ELEGIR_DINO / MOCHILA → RESOLVER_TURNO → FIN_DE_TURNO → (ELEGIR_ACCION | CAMBIO_RIVAL | CAMBIO_OBLIGADO | VICTORIA | DERROTA)`

La lógica (`motor_combate.gd`, sin nodos visuales) va **separada** de la interfaz (`pantalla_combate.tscn`). El motor emite señales (`mensaje`, `ps_cambiado`, `combate_terminado`) y la interfaz las muestra en orden. Así se puede probar la lógica sin la interfaz.

### 12.4 Movimiento en el mapa
- Movimiento por casillas con `Tween`, unos 0.2 s por casilla. No se puede cambiar de dirección a mitad de una casilla.
- Para detectar colisiones, se revisa la casilla destino con un `RayCast2D` (o consultando el `TileMapLayer`) antes de moverse.
- Interactuar: `aceptar` revisa la casilla que está al frente del jugador.

### 12.5 Capas de colisión
| # | Capa |
|---|---|
| 1 | Muros |
| 2 | Jugador |
| 3 | NPC |
| 4 | Interactuables |
| 5 | Salidas |

### 12.6 Estructura de carpetas
```
Juego Dino-dots/                 ← raíz del proyecto (project.godot)
├── docs/
│   ├── GDD.md                   ← este archivo
│   ├── PROJECT_CONTEXT.md       ← resumen corto para la IA (hito 0)
│   └── referencias/
│       ├── Diseños_Juego_Dino.docx
│       └── Historia_del_Juego_2D.docx
├── scenes/
│   ├── entidades/   jugador.tscn, npc.tscn
│   ├── niveles/     nivel_0_prado.tscn, nivel_1_guanaco.tscn, nivel_2_tesos.tscn, nivel_3_ladera.tscn,
│   │                nivel_4_cueva.tscn, nivel_5_cima.tscn, final_bueno.tscn, final_malo.tscn
│   ├── combate/     pantalla_combate.tscn
│   ├── ui/          titulo.tscn, elegir_personaje.tscn, elegir_inicial.tscn, menu_pausa.tscn, caja_dialogo.tscn, tienda.tscn,
│   │                pantalla_equipo.tscn
│   └── cinematicas/ intro.tscn
├── scripts/
│   ├── autoload/    estado_juego.gd, catalogo.gd, transicion.gd, dialogo.gd
│   ├── datos/       movimiento.gd, dino_especie.gd, generador_stats.gd
│   ├── combate/     motor_combate.gd, ia_rival.gd, tabla_tipos.gd
│   └── (un .gd por escena)
├── data/
│   ├── especies/    t_rey.tres, mozza.tres, trice.tres, … (14)
│   └── movimientos/ aranazo.tres, meneo.tres, … (36)
├── assets/
│   ├── sprites/  personajes/  dinos/  tiles/  ui/  cinematica/
│   ├── audio/    musica/  efectos/
│   └── fuentes/
└── tests/           pruebas de tipos, daño y generación de stats
```

### 12.7 Menú de pausa (`menu`)
**Dinos** (el equipo: ver los datos de cada dino y cambiar el orden, sección 6.2) · **Mochila** (elegir a qué dino curar) · **Guardar** · **Salir al título**.

---

## 13. Fuera de alcance en esta versión
- Captura de dinos: los dinos solo se consiguen con la historia (sección 8.5) 🔴.
- Experiencia, subida de nivel y evolución 🔴.
- Combates salvajes en hierba alta 🔴. **Nota:** sin ellos, las monedas solo se ganan con los combates de la historia.
- Huir de un combate (el autor la quitó del juego) ✅.
- Multijugador, mundo abierto, mapas aleatorios, diálogos con ramas.

---

## 14. Micro-hitos (un commit de Git por hito)

| Hito | Qué se construye | Criterio de aceptación |
|---|---|---|
| **0 · Proyecto** | `project.godot` en la carpeta raíz, GL Compatibility, 240×160 ×4, filtro Nearest, acciones de la sección 5, capas de la 12.5, carpetas, `.gitignore`, `git init`, `PROJECT_CONTEXT.md` | Abre con F5 una escena vacía a la resolución correcta |
| **1 · Datos** | `movimiento.gd`, `dino_especie.gd`, los 36 movimientos y las 14 especies en `.tres`, y el autoload `Catalogo` | Una prueba imprime las 14 especies con sus 4 movimientos |
| **2 · Generador de stats** | `generador_stats.gd` (sección 8.1) | 1000 generaciones: la suma siempre es exacta y el perfil siempre se respeta |
| **3 · Estado global y guardado** | `EstadoJuego` y `save.json` | Guardar, cerrar y cargar mantiene monedas, stats y banderas |
| **4 · Motor de combate (sin interfaz)** | `tabla_tipos.gd`, `motor_combate.gd`, efectos y etapas | Prueba por consola: 100 combates simulados terminan sin errores y ningún dino con PS completos cae de un golpe |
| **5 · Pantalla de combate** | Interfaz estilo GBA, menús Luchar/Mochila/Huir, barras de PS y texto | Se juega un combate completo con teclado |
| **6 · Jugador y mapa greybox** | Movimiento por casillas, cámara y Nivel 0 con cajas grises | Camina y choca sin quedar entre dos casillas |
| **7 · Nivel 0 completo** | Bolsa, elección del inicial, combate tutorial y salida norte | Se juega de inicio a fin con los 3 iniciales |
| **8 · Nivel 1 completo** | Arthur (tienda), Josefina (curar), Steller (líder, recompensa, se aparta) | Se puede comprar, curar, perder y volver a intentar, ganar y ver abierta la salida |
| **9 · Equipo y cambio de dino** | Equipo de hasta 5 dinos; acciones LUCHAR/DINOS/MOCHILA sin HUIR; pantalla del equipo (6.2) en combate, en la mochila y en el menú de pausa (con MOVER); cambio voluntario (gasta el turno) y obligado; rivales con varios dinos y textos entre dinos; puntos del equipo; textos del tutorial; guardado versión 2 | Pruebas: combates de 2 contra 2 y de 3 contra 3; cambiar gasta el turno; el combate solo se pierde con todo el equipo debilitado; el orden del equipo se guarda. Los niveles 0 y 1 siguen funcionando |
| **10 · Título, cinemática y elegir personaje** | Pantalla de título, intro de 5 partes y Hombre/Mujer | Una partida nueva recorre todo el flujo de la sección 3 hasta el Nivel 1 |
| **11 · Nivel 2 — Tribu de los Tesos** | Mapa, contraparte y su regalo (7.3), guardias, Josefina, Albeiro, subordinado, elección de seguir o curar, Jefe Rosendo con su texto entre dinos, salida norte. Arte de los NPC nuevos | Se juega de la entrada a la salida norte, perdiendo y ganando cada combate |
| **12 · Nivel 3 — Ladera del volcán** | Árboles en llamas, segundo regalo, cara o cruz, Alfi o Lucía, Kelvin con 3 dinos y su texto antes de Dracobeast, llamas apagadas | Se juega con las dos caras de la piedra; al ganar a Kelvin se abre el camino |
| **13 · Niveles 4 y 5 — Cueva y cima** | Cueva con lava y Albeiro, aviso antes de la cima, Sekita, elección de bestia y combate final | Se llega a la cima y se juega el combate final con las dos bestias |
| **14 · Finales** | Final bueno (atardecer) y final malo (el mundo cae), vuelta al título | Los dos finales se ven completos y vuelven al título |
| **15 · Arte y sonido** | Pulir el arte de mapas y combate, música y efectos | Todo el juego se ve con el estilo definido |
| **16 · Exportar** | Build para Windows | El `.exe` corre en otra carpeta sin abrir Godot |

🟡 La pausa para acordar el arte y el sonido con el autor se hace **antes del Hito 15**. Los NPC nuevos se dibujan en su propio hito (como en el Hito 8) siguiendo las imágenes del autor.

---

## 15. Decisiones pendientes 🔴

- [x] ¿El jugador escribe su nombre? **Sí**, hasta 8 caracteres (confirmado por el autor el 2026-12-03).
- [ ] Normalizar o no el ataque de Agua y Planta (sección 9.2).
- [ ] Confirmar las interpretaciones de la sección 10.6 (Tsunami, Fotosíntesis, Octocontrol, Guillotina, Coletazo marino).
- [ ] ¿La curación de Josefina es gratis?
- [ ] ¿Las 100 monedas de Steller se suman a las 25 o las reemplazan?
- [x] ~~¿Huir en el tutorial?~~ El autor quitó Huir del juego; en su lugar está Dinos (10.1).
- [x] ~~Equipo de varios dinos~~ Hasta 5 dinos y cambio en combate (8.5 y 10.1.1).
- [x] ~~Niveles 2 y 3: bioma, líder y tipo~~ Definidos en la historia (sección 7).
- [ ] Más especies de tipo Tierra (hoy hay 2).
- [ ] Captura, experiencia y niveles.
- [ ] ¿Hay combates salvajes? Sin ellos casi no hay forma de ganar monedas.
- [x] ~~Música y efectos de sonido (estilo)~~ 8 bits con tambores neandertales (15.1).
- [ ] Papel de la lanza del neandertal.
- [x] ~~¿El golpe crítico multiplica por 1.5?~~ Sí (el autor).
- [x] ~~¿Rosendo y Kelvin dan 100 monedas como Steller?~~ Sí (el autor).
- [ ] ¿El subordinado puede sacar Brontopress, Spirokraken o Dracobeast? (propuesta: sí, la historia dice "de los 3 tipos" sin excluir ninguno)
- [x] ~~¿Qué pasa con la partida guardada después de un final?~~ Queda en el desenlace: "Continuar" repite la cinemática de ese final (7.8).
- [x] ~~Nombre de la tribu del Jefe Rosendo~~ Los **Tesos**.
- [x] ~~Aviso antes de la cima para poder curarse con Josefina~~ Aprobado (7.6).
- [x] ~~Reparto de las primeras líneas de Lucía y Alfi~~ "¡DETENTE!" lo gritan los dos y las demás se alternan (15.1, Hito 12).

### 15.1 Decisiones tomadas durante la implementación
| Hito | Decisión |
|---|---|
| 0 | Se usa Godot 4.7.2 estable (la versión instalada). |
| 0 | Los `.docx` se quedan en la raíz del proyecto (no se mueven a `docs/referencias/`), por indicación del autor. |
| 0 | Los textos de diálogo se copian tal cual del `.docx` de historia, aunque el GDD los tenga con otra puntuación. |
| 0 | La escena principal provisional es `scenes/arranque.tscn` hasta el Hito 9 (pantalla de título). |
| 0 | Fuente pixel **original** `DinoPixel` (5×7, con acentos, ñ, ¿¡, ▶▼) generada por `tests/herramientas/generar_fuente_pixel.py` en formato BMFont, para que el texto se lea a 240×160. Tema global: `res://assets/tema_dino.tres`. |
| 0 | Con la ventana maximizada, la escala entera deja franjas negras a los lados: es el comportamiento esperado de `scale mode = integer`. |
| 1 | Nombres de efectos en `Movimiento.efectos`: `quemar`, `etapa`, `retroceso` (el rival pierde su acción), `robo_vida`, `multigolpe`, `recarga`, `no_consecutivo`, `retroceso_al_fallar`, `curar` (Fotosíntesis: `cantidad` 40) y `autodano` (Forcejeo: `fraccion` 0.25). Las etapas con probabilidad llevan `prob` (Atadura 60, Llamado aurora 20). |
| 1 | Forcejeo tiene `pa_max = 0`, que significa PA infinitos. No está en ningún moveset: el motor lo usa cuando no quedan PA. |
| 1 | `DinoEspecie` suma dos campos: `es_inicial` y `color_principal` (color de las cajas del arte provisional). |
| 1 | Los `.tres` se crearon una sola vez con `tests/herramientas/generar_datos.gd`. Desde entonces, los `.tres` son la fuente de verdad. |
| 2 | El redondeo del paso 4 de 8.1 usa el método del **mayor resto**: se toma la parte entera de cada stat y se reparte +1 a las de mayor parte decimal hasta llegar al total. |
| 2 | Todas las constantes de balance (pesos, ×0.4, `PROTECCION_GOLPE_UNICO`, `NORMALIZAR_ATAQUES`, quemadura, economía…) están en `scripts/datos/balance.gd` (`Balance`). |
| 3 | Nombres por defecto del jugador (si se deja vacío): **Kum** (Hombre) y **Ara** (Mujer). Máximo 8 caracteres. |
| 3 | `save.json` lleva un campo `version` (1). Si el archivo está dañado o es de otra versión, no se carga y el estado no cambia. |
| 3 | El equipo de Steller se guarda como 2 ids de especie. Sus dinos se crean al empezar el combate con las stats de la partida y los PS al máximo. |
| 4 | **Recarga:** Fragua viva obliga a descansar el turno siguiente siempre que se usa, aunque falle (el texto del autor dice "después de usarlo"). |
| 4 | **Quemadura:** el primer daño se aplica al final del mismo turno en que se produce (3 turnos × 3 PS). La quemadura puede debilitar. |
| 4 | **Golpe único:** la protección se aplica a cada golpe de un movimiento, incluido el golpe propio de Cuello hoja. No se aplica a la quemadura ni al retroceso de Forcejeo. Cuando se activa sale "¡X aguantó el golpe!". |
| 4 | El robo de vida y el retroceso de Forcejeo son de al menos 1 PS. En el multigolpe, el robo se calcula sobre el daño total. |
| 4 | **IA suave:** el "movimiento más débil" es el movimiento de daño con menor daño esperado. **IA de líder:** el daño esperado multiplica por los golpes promedio en el multigolpe (4.5). Ninguna IA elige movimientos de estado con todas sus etapas en ±2, ni curación con los PS llenos. |
| 4 | En los mensajes, el dino rival se nombra "TRICE rival". Los objetos no se pueden usar con los PS al máximo. El motor no toca la mochila: emite `objeto_usado` y la pantalla descuenta el objeto. |
| 4 | Balance comprobado con `FACTOR_DANO = 0.4`: en 100 combates simulados, un 1 contra 1 dura de media 5.5 turnos (mediana 5), dentro del objetivo de 4 a 7. |
| 5 | La pantalla de combate es una capa (`CanvasLayer`, capa 10) que se abre encima del nivel. Así el nivel conserva su estado (por ejemplo, la posición de Steller). |
| 5 | Los premios y castigos los aplica la pantalla de combate según sus opciones: victoria +25 por defecto; Steller con sus textos, la Superpoción y +100 en lugar de 25; derrota −10 (nunca baja de 0). |
| 5 | En el combate tutorial, perder **no quita monedas** (`monedas_derrota = 0`): el dino se cura y el combate se repite (GDD 7.1). |
| 5 | Mensajes de la interfaz: "¡No puedes usar X dos turnos seguidos!", "¡No quedan PA para este movimiento!", "No tendrá ningún efecto." (objeto con los PS llenos) y "Perdiste N monedas…". |
| 5 | Interfaz provisional: cada dino es una caja de su `color_principal` con su nombre. El rival muestra un "ojo"; el del jugador está de espaldas. Las barras de PS son verde, amarilla o roja. La etiqueta "QUE" en rojo indica quemadura. |
| 6 | **Arte provisional del mapa:** a pedido del autor, el mapa no usa cajas grises sino pixel art original y sencillo con la paleta ocre (casillas de 16×16 y jugador de 16×32 con 4 direcciones y 3 cuadros, Hombre y Mujer). Lo genera `tests/herramientas/generar_sprites_mapa.py`. Se reemplazará o pulirá en el Hito 10. Los dinos en combate siguen siendo cajas de color. |
| 6 | El mapa del Nivel 0 se escribe como texto en `tests/herramientas/generar_nivel_0.gd`, que crea el TileSet (`assets/sprites/tiles/prado.tres`) y la escena `nivel_0_prado.tscn`. Volver a ejecutarlo sobrescribe la escena. |
| 6 | Movimiento: 0.2 s por casilla. Una pulsación corta (menos de 0.09 s) hacia otro lado solo gira al jugador. Al chocar, anda en el sitio un momento. La casilla destino se revisa con una consulta de física (capas Muros, NPC e Interactuables). |
| 6 | Las salidas se activan al terminar un paso sobre su casilla. Una salida sin destino muestra "Próximamente…". Al entrar a un nivel, el jugador aparece en el marcador indicado por la salida, o en su posición guardada si continúa una partida. |
| 6 | El menú de pausa se cierra con `cancelar` o con `menu`. Opciones: DINOS (datos, stats y ataques con PA), MOCHILA (las pociones se pueden usar fuera de combate, como en Rojo Fuego), GUARDAR (con confirmación), SALIR (vuelve al inicio con confirmación) y CERRAR. |
| 6 | Hasta el Hito 7, revisar el esqueleto muestra un texto provisional ("Es un esqueleto humano. A su lado hay una bolsa de piel."), que no forma parte de la historia. |
| 6 | La pantalla de arranque (provisional hasta el Hito 9) ofrece Nueva partida (Hombre, va al Nivel 0), Continuar (si hay partida guardada), Probar combate y Salir, con una guía de teclas que se ilumina al pulsarlas. |
| 7 | **Arte de referencia del autor:** las imágenes que hizo el autor con Gemini (14 dinos, Hombre, Mujer, Arthur, Josefina y Steller) se reducen a 64×64 con `tests/herramientas/importar_arte_gemini.py`, que quita el fondo de cuadros y los textos. Los originales no se copian al repositorio. Esto reemplaza en combate las cajas de color del Hito 5. |
| 7 | En combate no hay sprites de espalda: el dino del jugador es su imagen de frente reflejada, mirando al rival. Todas las imágenes miran a la izquierda (la de Trice se refleja al importarla). |
| 7 | **Pantalla fija:** a pedido del autor, cada mapa mide 15×10 casillas, una pantalla (240×160), y la cámara no se mueve. |
| 7 | Los personajes del mapa se redibujaron con proporciones de RPG de GBA: cabeza grande, cuerpo corto, unos 22 px de alto en una celda de 16×32. Siguen la guía del autor: pelo revuelto y túnica moteada de un hombro para el Hombre, pelo largo castaño y vestido claro con cinturón para la Mujer. El Hombre va **sin barba**, como dice la sección 4.1, aunque la imagen de referencia tiene barba. |
| 7 | El camino y el agua tienen 16 variantes con bordes, que se eligen según las casillas vecinas. El esqueleto del mapa se dibujó a mano siguiendo la imagen del autor, porque la imagen reducida quedaba borrosa. |
| 7 | **Cartas:** fuera del combate, los dinos se ven como cartas (`CartaDino`, 72×100): franja y marco del color de su tipo, nombre, imagen y tipo. Se usan al elegir el inicial y en DINOS del menú de pausa. |
| 7 | Elección del inicial: las 3 cartas salen de la bolsa en el orden de la historia (Trice, T-Rey, Mozza). Se mueve con izquierda/derecha, abajo se muestra el tipo con sus fortalezas y debilidades, y se confirma con "¿Eliges a X?" (SÍ/NO). Con NO se vuelve a las cartas. Tras confirmar no hay vuelta atrás. |
| 7 | La historia describe el evento de la bolsa y el tutorial, pero no escribe sus textos. Se redactaron para el juego: los de la bolsa, "¡X se une a ti!", "¡X no está de acuerdo y quiere pelear!", las 6 explicaciones del tutorial (tipos, LUCHAR con PA, MOCHILA con 5 pociones, HUIR bloqueado) y el reintento "¡X se recuperó! Vuelve a intentarlo.". |
| 7 | El subtítulo final usa las palabras de la historia, "…un mundo lleno de aventuras y **peleas nuevas**", en vez de "nuevas peleas". Se muestra centrado sobre la pantalla oscurecida y se cierra con `aceptar`. |
| 7 | Antes de ganar el tutorial, la salida norte muestra "Antes de seguir, deberías revisar lo que hay junto al camino." y el jugador retrocede una casilla. Después de ganarlo, el esqueleto dice "Es un esqueleto humano. La bolsa ya está vacía.". Tras el tutorial, el dino **no** se cura. |
| 8 | **Cambios de balance del autor** (en `Diseños Juego Dino.docx`, que manda sobre las tablas 10.6 y 11.1 de este GDD): Arañazo potencia **20** (era 10), Bola de fuego **35** (era 20), Coletazo **15** (era 10; Coletazo marino no cambia), Corte volcánico **15** por golpe (era 10; se pasó por alto en el Hito 8 y se corrigió al revisar el GDD después del hito), Golpe otoñal **40** (era 35) y perder un combate **−15 monedas** (era −10; también en 11.3). Se cambiaron los `.tres`, `Balance.MONEDAS_DERROTA` y `generar_datos.gd`. |
| 8 | **Golpe crítico** (nuevo en el diseño: "7.8 de probabilidad"): se interpreta como **7.8 %** por cada golpe que hace daño (en el multigolpe, cada golpe se sortea aparte). El diseño no dice cuánto multiplica: se usa **×1.5**. No aplica a curas, quemadura, retroceso ni al golpe propio de Cuello hoja. Mensaje "¡Un golpe crítico!" justo después del golpe (antes de "aguantó el golpe" y de la efectividad). La regla del golpe único también protege del crítico. Constantes `Balance.PROB_CRITICO` y `MULTIPLICADOR_CRITICO`. |
| 8 | Con el nuevo balance, en 100 combates simulados un 1 contra 1 dura de media **5.0 turnos** (antes 5.6), dentro del objetivo de 4 a 7. |
| 8 | **Mapa del Nivel 1** (15×10, pantalla fija): camino de sur a norte con un cruce; Arthur en (4,4) y Josefina en (10,4), cada uno **junto a su tienda de pieles** (a pedido del autor; Steller no tiene). Steller en (7,1) tapa la salida norte. Al vencerlo camina a (6,1), un hueco cerrado por un cráneo y un arbusto para que el jugador no pueda ocuparlo antes. También hay una fogata, huesos y un cartel ("TRIBU GUANACO" / "Al norte: tierras sin explorar."). La salida sur vuelve al Nivel 0. |
| 8 | Los saludos de Arthur ("¡Hola, joven! Soy Arthur, el alquimista de la tribu Guanaco." / "¿Qué quieres?" / "¡Vuelve cuando quieras!") y de Josefina ("¡Hola! Soy Josefina, la curandera de la tribu." / "¿Quieres que cure a tus dinos?" / "Déjame ver a tus dinos…" / "¡Listo! Tus dinos están como nuevos." / "¡Cuídate mucho!") se redactaron para el juego: la historia dice que saludan, pero no escribe el saludo. Los textos de Steller se copian tal cual de la historia, incluido "Super pocion". |
| 8 | **Tienda** como en los RPG de GBA: lista con precios, monedas, "Tienes: N", cantidad (arriba/abajo ±1 dando la vuelta, izquierda/derecha ±10, hasta lo que alcancen las monedas, máximo 99) y confirmación "Poción ×N por M monedas. ¿Te parece bien?". Sin monedas: "No tienes suficientes monedas.". |
| 8 | Contra Steller no se puede huir ("¡No puedes huir de un combate contra un líder!"; después el autor quitó Huir de todo el juego, sección 10.1). Premios en este orden: los dos textos de victoria, la Superpoción, +100 monedas y "Suerte en tu viaje guerrero.". Al perder: pantalla en negro, −15 monedas, equipo curado y el jugador aparece junto a Josefina, que dice "Tus dinos estaban agotados. Ya los curé, ¡ten más cuidado!". |
| 8 | Los NPC del mapa usan hojas de 3×4 cuadros como el jugador y se giran hacia él al hablarles. Se dibujaron siguiendo los retratos del autor y la sección 4.2: Arthur calvo con barba blanca y bastón con cráneo, Josefina rubia con moño y vestido blanco con manchas, Steller con casco de cráneo y pieles. |
| 8 | Un solo generador, `tests/herramientas/generar_niveles.gd`, crea el TileSet y las escenas de los Niveles 0 y 1 (reemplaza a `generar_nivel_0.gd`). El esqueleto del Nivel 0 se redibujó siguiendo la imagen del autor (32×24). |
| 8 | **Corrección:** si la pantalla va más rápido que la física (por ejemplo, un monitor de 144 Hz), la tecla que cerraba el último texto también llegaba al jugador y volvía a abrir la conversación. Ahora el jugador ignora `aceptar` y `menu` en el primer cuadro de física después de un texto, un menú o una transición. |
| 9 | **Equipo en combate:** el motor recibe el equipo completo (`EstadoJuego.equipo`) y empieza con el primer dino que pueda luchar. Las acciones quedan en dos columnas: LUCHAR / DINOS arriba y MOCHILA abajo. El menú recuerda la última acción elegida, como en Rojo Fuego. |
| 9 | **DINOS en combate:** pantalla del equipo (nombre, nivel, tipo, barra y PS; LUCHANDO para el activo y DEBILITADO atenuado) con el submenú CAMBIAR / DATOS / VOLVER. Avisos: "¡X ya está luchando!" y "¡X no tiene fuerzas para luchar!", que **no** gastan el turno; cancelar tampoco lo gasta. DATOS abre la misma hoja del dino que el menú de pausa. |
| 9 | **Cambio de dino:** "¡Vuelve, X!" y "¡Adelante, Y!". El cambio y los objetos van antes que cualquier ataque, sin importar la velocidad, y el ataque del rival lo recibe el dino que entra. Al salir del combate activo, un dino pierde las etapas de stats, la recarga y el bloqueo de "dos turnos seguidos". La **quemadura se queda** con el dino y no avanza mientras está en el banco. Si un dino tiene que recargar, ese turno no puede cambiar (como en Rojo Fuego). |
| 9 | **Cambio obligado:** si cae el dino del jugador y quedan otros, la pantalla del equipo aparece con "¿Qué dino enviarás a luchar?" y no se puede cancelar; enviar al nuevo no gasta turno. Si caen los dos dinos a la vez, primero el rival envía al siguiente y después el jugador elige. Si al jugador no le quedan dinos: "¡No te quedan dinos que puedan luchar!" (solo con equipo de más de 1) y "¡Perdiste el combate!"; esta derrota se revisa antes que la victoria. |
| 9 | La IA de los rivales **nunca cambia de dino**: envía el siguiente solo cuando cae el suyo. Se agregó el modo **entrenador** (Albeiro, Kelvin, Lucía) con un 50 % de elegir el mejor ataque (`Balance.IA_ENTRENADOR_PROB_MEJOR`), entre el aleatorio y el líder (70 %). |
| 9 | **El entrenador habla entre dinos** (GDD 7.4 y 7.5): el combate acepta `textos_entre_dinos` (los textos que dice después de que cae su dino N) y `retrato_entrenador`. El retrato entra desde la derecha al lugar del dino rival, dice sus textos y sale. El mismo retrato aparece al ganar, antes de los textos de victoria. Steller ya usa su retrato. |
| 9 | **Puntos del equipo** sobre los recuadros de PS de los dos lados (lleno = puede luchar, vacío = debilitado), como las pokéballs de Rojo Fuego. Se ven siempre, aunque el equipo sea de un solo dino. |
| 9 | **Menú de pausa:** DINOS usa la misma pantalla del equipo con DATOS / MOVER / VOLVER. MOVER intercambia el dino con el que se elija después, y el primero de la lista es el que sale a luchar. En MOCHILA, la poción se usa eligiendo el dino en esa pantalla, **sin la pregunta SÍ/NO** de antes. Con los PS llenos o un dino debilitado sale "No tendrá ningún efecto." y la poción no se gasta. En combate, los objetos también piden elegir al dino y pueden curar a uno del banco. |
| 9 | Textos redactados para el juego: la explicación del tutorial "DINOS: aparece tu equipo. Puedes cambiar de dino, pero cambiar gasta tu turno." (reemplaza la de HUIR), "¿En qué dino usarás X?", "Elige un dino." y "¡X recuperó N PS!". |
| 9 | `EstadoJuego` suma `agregar_dino` (máximo `Balance.MAX_EQUIPO` = 5), `equipo_lleno`, `intercambiar_dinos` y `equipo_puede_luchar`. La **versión del guardado no cambia** (sigue en 1, aunque la sección 14 decía "versión 2") porque el equipo ya se guardaba como lista y las partidas anteriores se cargan igual. Al cargar, un equipo de más de 5 dinos se recorta. |
| 9 | Con equipos de 1, 2 y 3 dinos y cambios voluntarios al azar, los 100 combates simulados terminan todos. Los 1 contra 1 duran de media **4.9 turnos** (mediana 5), dentro del objetivo de 4 a 7. |
| Arte | **Mejora visual antes del Hito 10** (a pedido del autor, con 4 imágenes de referencia: título, prado con Hombre, prado con Mujer y aldea). Se adelanta parte del Hito 15. Se mantienen 240×160, las casillas de 16 px y la pantalla fija. La paleta del mapa pasa del ocre de la sección 6 a los **verdes vivos** de las referencias; la interfaz sigue en hueso, madera y piedra. |
| Arte | **Mapas pintados:** `pintar_mapas.py` pinta la pantalla completa de cada nivel desde su mapa en texto, y las casillas quedan ocultas: solo ponen las colisiones. Los objetos (árboles, rocas, cráneo, tiendas, fogata, cartel, esqueleto) se recortan de las referencias con `importar_arte_mapas.py`; los originales no se copian al repositorio. |
| Arte | Siguiendo las referencias, hay **obstáculos nuevos**: robles y un montón de rocas en el Nivel 0, dos robles en el Nivel 1 y una roca en vez del arbusto de (6,2). Si una partida guardada quedó sobre uno de ellos, el jugador aparece en el inicio del nivel. |
| Arte | **Personajes:** mismas proporciones, con sombreado común (luz arriba a la izquierda) y sombra en el suelo. La capa de Steller pasa a gris. |
| Arte | **Interfaz:** marco de piedra en las cajas, marco de madera con esquinas reforzadas en los menús de título y de pausa, teclas con relieve, logo con contorno y fondo de combate con prado y montes. |
| 10 | **Título:** la pantalla pasa de `scenes/arranque.tscn` a `scenes/ui/titulo.tscn`. "Nueva partida" lleva a la cinemática. Mantiene "Probar combate" mientras se desarrolla el juego. |
| 10 | **Cinemática:** los subtítulos usan la redacción de la sección 2.1. La primera frase se reparte entre las imágenes 1 y 2. `aceptar` completa el subtítulo y luego pasa a la siguiente; `menu`, o `aceptar` mantenido 0.7 s, la salta entera. Si no se pulsa nada, avanza sola (7 s por imagen y 11 s la animación final). |
| 10 | La animación final usa 4 capas en paralaje movidas **por código** (no con un `AnimationPlayer`), con humo y lava en partículas 2D. |
| 10 | Las imágenes las pinta `tests/herramientas/pintar_cinematica.py` con los dinos y objetos que ya existen. Los neandertales de las escenas reutilizan los sprites de los personajes. |
| 10 | **Elegir personaje:** Hombre o Mujer con sus retratos; después el nombre, con un teclado en pantalla (A–Z y Ñ, máximo 8 letras). Viene escrito Kum o Ara y basta con aceptar LISTO. `cancelar` borra y, sin letras, vuelve a la elección; desde ahí vuelve al título. |
| 10 | El retrato del Hombre se regeneró **sin barba** (4.1) y los dos retratos sin restos del fondo gris. |
| 10 | Textos redactados para el juego: "¿Quién eres?", "¿Cómo te llamas?" y las ayudas de teclas. |
| Arte | **Píxeles originales de las referencias** (2026-12-03): las imágenes del autor son pixel art ampliado, así que `referencias.py` encuentra su cuadrícula exacta y toma un color por cuadro. Dinos, retratos, personajes del mapa, objetos y fondos de los Niveles 0 y 1 usan ahora esos píxeles, sin redibujar ni desenfocar. |
| Arte | Los dinos de combate pasan de 64×64 a su tamaño nativo (de 52 a 92 px). Por eso se movieron las plataformas, la caja de PS del jugador y los puntos del equipo. El dino del jugador sigue siendo el frente reflejado: no hay arte de espaldas. |
| Arte | El **Hombre lleva barba**, por decisión del autor. Reemplaza el "sin barba" de la sección 4.1 y del Hito 10. |
| Arte | Los obstáculos del Nivel 1 se ajustaron a la imagen de referencia (arbusto, rocas y costillas en otras casillas). |
| 11 | **Mapa del Nivel 2** (15×10): hilera de árboles arriba con un hueco de 5 casillas, Josefina en (4,4) junto a su tienda, Albeiro en (11,4), Rosendo en (7,2) y sus hombres en (5..9,1). No hay imagen de referencia de este nivel: se armó con los píxeles de las del prado y la aldea, con los verdes llevados al ocre. Tiene una charca, por el tipo Agua de la tribu. |
| 11 | **Contraparte:** llama desde la izquierda, el jugador avanza hasta el cruce y después ella se va por el camino del oeste. Ese camino no lleva a ningún nivel: avisa "Este camino se aleja de tu aventura. Hay que seguir hacia arriba." y devuelve al jugador. En las cartas del regalo tampoco salen especies que el jugador ya tenga. |
| 11 | El **subordinado** que pelea no es siempre el del centro (Rosendo le tapa el paso): sale el que queda más cerca del jugador y se pone a su lado. Vencerlo da las 25 monedas normales, y el dino de Rosendo puede ser Spirokraken ("2 dinos de tipo Agua al azar"). |
| 11 | Lo que dice un entrenador cuando el jugador pierde se ve en la pantalla de combate, con su retrato, antes de perder las monedas. |
| 11 | Las partidas guardadas antes de este hito sortean el equipo de Rosendo al retarlo. |
| 11 | La historia corrige una frase de Sekita: es "Que lejos llegaste y sin **ser** científico, como yo…" (la sección 7.7 dice "sen"). Se usará la corregida en el Hito 13. |
| 12 | **Mapa del Nivel 3** (15×10): una ladera en tres escalones con muros de roca. La contraparte cierra el primer paso, (7,5), y Lucía y Alfi el segundo, (6..7, 3). Arriba, Kelvin y su Dracobeast miran el fuego, que tapa la boca de la cueva. Se armó con los píxeles de las referencias (rocas, árboles, tienda, llamas de la fogata); el Dracobeast es el del autor a la mitad de tamaño. |
| 12 | **Lucía y Alfi** detienen al jugador al llegar frente a ellos. "¡DETENTE!" lo gritan los dos; después se alternan (Lucía, Alfi, Lucía, Alfi) con un saltito de quien habla. La piedra es una roca con una cara en un lado y una cruz en el otro. Al vencer a uno, Alfi se aparta; si se les vuelve a hablar, repiten su última frase de derrota. |
| 12 | Vencer a Lucía o a Alfi da las 25 monedas normales. Sus dinos se sortean en cada combate; los de Kelvin, al empezar la partida (o al retarlo, en partidas anteriores a este hito). |
| 12 | Kelvin, su Dracobeast, Lucía y Alfi se van con un **fundido a negro** (el jugador les tapa el paso). Después se apagan las llamas y quedan los árboles quemados. |
| 12 | En el segundo regalo no sale ninguna especie que el jugador ya tenga (la inicial y la del Nivel 2). |
| Texto | **Quién habla** (a pedido del autor): la caja de texto empieza con el nombre en color ("Alfi: …"), en el mapa y en combate. La primera vez que un personaje habla, se presenta. Los nombres completos salen de la historia (Lucía "La Tatacoa" Márquez, Alfi "El Rojo" González y Kelvin "La Pared" Zuleta); los demás no tienen apellido y se presentan con su nombre y oficio. El subordinado no tiene nombre. Las presentaciones se redactaron para el juego; el resto de los textos no cambia. |
| Arte | **Colores más fáciles de distinguir** (a pedido del autor, con su imagen del Nivel 3 como guía). Nivel 2: arena clara con manchas verdes, camino rojizo y árboles verdes. Nivel 3: muros de roca fríos y oscuros, suelo cálido, camino claro y, con los píxeles de la guía, charca azul, pasto, arbusto quemado, hoguera y tronco ardiendo. |
| Arte | **Un fondo de combate por escenario:** aldea Guanaco de día, sabana de los Tesos al atardecer, ladera en llamas y cima con lava. Los combates sin fondo propio usan el del prado. |
| 13 | **Nivel 4 (Cueva)**, 15×10: camino en zigzag de sur a norte con tres pozos de lava animada, suelo azulado y muros oscuros. Albeiro habla al llegar frente a él, en (7,1), y se aparta a un lado. La imagen del volcán de la carpeta no se usó como recurso. |
| 13 | **Nivel 5 (Cima)**, 15×10: la boca del volcán arriba, SaberBeast y Mamuthus sobre dos rocas y Sekita en medio. Todo ocurre solo: el jugador sube, escucha, camina hasta la boca, elige y lucha. Sekita se presenta después de "Vaya, vaya, vaya…". Se agregan los textos "Soy el Profesor Sekita, investigador de dinos." y "El Profesor Sekita se queda con X.". |
| 13 | El combate final usa la IA de líder, no da ni quita monedas y no cura al equipo antes de empezar: la pregunta de la cueva permite volver con Josefina. |
| 13 | **Final provisional** hasta el Hito 14: tras el combate sale "El final de esta historia llegará muy pronto." y se vuelve al título **sin guardar**, para poder repetir el combate con Continuar. En el Hito 14, el resultado quedará guardado (7.8). |
| 13 | Las partidas guardadas antes de este hito sortean el equipo de Sekita al retarlo. |
| Autor | **Los dinos ya no tienen nivel** (a pedido del autor): son "bestias de combate". Se quitó "Nvl 5" de todas las pantallas; las estadísticas no cambian. |
| Autor | **Hoja de datos nueva:** carta a la derecha; a la izquierda, nombre, tipo, PS, los 4 ataques con sus PA y las estadísticas. `aceptar` sobre un ataque muestra PA, potencia, precisión y efectos. |
| Autor | **Tipos mejor explicados:** después de elegir el inicial sale una tabla (tipo, fuerte ante, débil ante) que se explica tipo por tipo. Se puede volver a ver en el menú de pausa, en TIPOS. |
| Autor | **Steller tiene 1 solo dino** de tipo Planta. Cambia las secciones 7.2 y 7.9. |
| Autor | **Hierba Med.** (75 monedas, la vende Arthur): restaura todos los PA de un ataque de un dino. También se usa en combate y gasta el turno. El autor escribió "Hierva"; en el juego sale con la ortografía correcta. |
| Autor | **Menos repeticiones:** los regalos de la contraparte no vuelven a ofrecer los iniciales ni las cartas ya ofrecidas, ni las del mismo regalo en la partida anterior (mientras queden otras). Al empezar una partida nueva, los equipos de Steller, Rosendo, Kelvin y Sekita cambian respecto a la partida guardada. |
| Arte | **Niveles 4 y 5 con los colores de las dos imágenes del autor**, que son capturas del juego retocadas: se usan sus píxeles exactos y la lava se anima encima. |
| 14 | **Final bueno:** Sekita y el jugador liberan a sus bestias, que vuelven a sus rocas. El personaje baja por el prado del Nivel 0, se sienta junto al esqueleto y cae la tarde. La pantalla final es ese prado al atardecer, con el equipo mirando al sol y el mensaje de la historia. |
| 14 | **Final malo:** la bestia del jugador se va con Sekita y todo queda a oscuras. Aparece el Nivel 0 arrasado (bosque carbonizado, charca de lava y grietas) con el personaje tendido junto al esqueleto; se oscurece y sale el letrero, escrito igual que en la historia. |
| 14 | Se agregan los textos "El Profesor Sekita dejó libre a X.", "Tú dejaste libre a X." y "¡El Profesor Sekita te robó a X!". |
| 14 | El desenlace **se guarda solo** al terminar el combate contra Sekita y reemplaza la partida guardada (7.8): "Continuar" repite ese final. Para volver a jugar hay que empezar una partida nueva. |
| Postgame | **Arctodus** (legendario de Tierra, total 360): sprite del autor; ataque, ataque especial y PS altos, defensa baja. **Abrazo de oso** no hace daño: actúa primero y el rival pierde su turno. **RompeHuesos** aturde con un 15 %: el rival pierde su siguiente acción. Rugido del oso y RompeHuesos tienen precisión del 100 % (el diseño no la indica). |
| Postgame | **"Continuar" después de un final empieza el postgame** (escenas 8 a 10 de la historia). Cambia la sección 7.8, donde repetía el final. Los diálogos son los de la historia, escritos igual. |
| Postgame | **Ruta buena:** nota de Arctodus en el prado → ladera con árboles verdes → cueva → cima. La contraparte no deja pasar hasta elegir a Dracobeast, Brontopress o Spirokraken; si ya se tiene uno, en su lugar sale el más fuerte de su tipo que falte. Al perder no se pierden monedas: se vuelve con Josefina a la ladera y basta con hablarle a Sekita para repetir el combate. |
| Postgame | **Ruta mala:** se juega con la contraparte y con el equipo del jugador. Desde la cueva no se puede volver atrás. El dino que trae Arctodus es uno de los tres más fuertes que no se tenga, con el 75 % de sus PS. El desenlace se guarda solo; si se pierde, "Continuar" empieza directamente la revancha con el equipo curado. |
| Postgame | Sekita lucha con sus 3 dinos de la batalla final y las dos bestias al final, en orden al azar (5 contra 5). |
| Postgame | En la ruta buena Arctodus se queda en el equipo y sale en el atardecer naranja. En la mala vuelve a su roca (o huye), así que no sale en la pantalla final. |
| Postgame | Con el postgame ganado, "Continuar" muestra el prado del Nivel 0 con la frase de la historia y repite la cinemática final. |
| Postgame | El prado destrozado cambia: charca seca y agrietada (antes, lava) y más huesos, como dice la escena 8. |
| Postgame | Textos redactados para el juego: revisar la mochila, gracias de la contraparte, Josefina y Arthur, "X tomó el equipo de dinos de Y.", "¡¡¡GROOOAAAR!!!", "¡ARCTODUS huyó!" y el aviso de que no se puede salir de la cueva. |
| Autor | **Segundo ajuste de balance** (del documento de diseño): Explosión de almas potencia **90** (era 80), Mordisco **30** (20), Embestida de calor **75** (65), Guillotina precisión **70** (60) y **siempre** hace retroceder si acierta (30 %), y los golpes poco eficaces hacen **×0.70** (×0.75). Cambia las tablas 9.1 y 10.6. |
| Autor | **Aturdir y hacer retroceder son lo mismo:** el rival pierde su turno y sale "¡X retrocedió y perdió su turno!". Si ya había actuado, pierde el siguiente. Cambia la sección 10.5, donde no tenía efecto si el rival ya había actuado. |
| Autor | **Sonido creado desde cero en 8 bits:** música con tambores y sonidos neandertales, una canción más vibrante para las batallas y ambiente al **75 %** del volumen. Los dinos hacen su ruido en su hoja de datos, al entrar en combate (uno por uno) y al caer derrotados (más lento, de dolor). |
| 15 | **Música:** 8 canciones en bucle con tambores, huesos, flauta de hueso, cuerno, tronco soplado y cantos: título y cinemática, prado, tribus, volcán, combate, victoria, final feliz y final triste. |
| 15 | **Gritos según animales de hoy:** T-Rey (caimán), Veloraz (halcón), Carnivex (cocodrilo), Dracobeast (ciervo), Mozza (orca y varano), Ictiorey (delfín), Dunkletipus (pez sapo), Spirokraken (nautilo), Trice (rinoceronte y toro), Parasiphon (su cresta, como un trombón), Brontopress (elefante y ballena), Estegostrius (avestruz), Saberbeast (tigre), Mamuthus (barrito de elefante) y Arctodus (oso). La música baja mientras ruge un dino. |
| 15 | **Ambiente:** lava (Niveles 4 y 5), fuego (Nivel 3, hasta vencer a Kelvin), pájaros, viento y grillos; en las cinemáticas, temblores, lava que salpica, el destello de las leyendas y los rugidos. |
| 15 | **Arte:** cada ataque suelta chispas, llamas, gotas, hojas o rocas según su tipo (más si el golpe quita un 35 % de los PS o más), y la lista del equipo muestra el dibujo de cada dino. |
| 15 | **Autor: cada ataque se ve y suena como dice su nombre.** Los 39 ataques tienen su propia animación (Trompada golpea con la trompa, Tsunami cruza la pantalla, Guillotina deja caer la hoja…) y su propio sonido, acompasado con ella. Corte Volcánico, que pega varias veces, se anima en cada golpe. Si el ataque falla, solo se oye pasar de largo. Reemplaza el sonido por tipo. |
| 16 | **Exportar:** un solo archivo, `build/Dino-dots.exe` (Windows de 64 bits), con el juego dentro y la cabeza de T-Rey como icono. Las pruebas no se incluyen, así que **Probar combate** solo sale al jugar desde Godot. |
| Autor | **Tercer ajuste de balance** (del documento de diseño): Carga pesada sube la defensa **1** punto (eran 2), Embestida potencia **35** (era 25), Fotosíntesis cura **50** (40), Llamado aurora **55** (45) y Placas vitales **50** (30). Cambia la tabla 9.1. |
| Autor | **Cambios de estadística:** las subidas y bajadas duran **todo el combate**, también si el dino sale y vuelve a entrar. Al acabar el combate vuelve a sus estadísticas originales. Reemplaza lo que dicen las secciones 10.1.1 y 10.4. |
| Autor | **Arctodus:** Abrazo de oso ahora hace daño (potencia **50**) además de dejar quieto al rival, Rugido del oso potencia **45** (era 35) y RompeHuesos **100** (90). |
| Autor | **Aleatoriedad que se nota:** las estadísticas varían ±40 % dentro de su perfil (era ±10 %) y los equipos rivales se comparan con la última partida jugada, aunque no se guardara. El total y el orden de altas, normales y bajas se respetan. Cambia el paso 2 de la sección 8.1. |
| Producción | **Versión web** para desplegar con Docker Compose (Coolify): `despliegue/web`, servida por nginx. Sin la opción Salir y con el volumen general más bajo, porque el navegador no aplica el limitador. |
| Producción | **Base de datos** PostgreSQL (`despliegue/base_de_datos.sql`): jugador, equipo, mochila y el catálogo de dinos con los ids del autor (T-Rey 1, Trice 2, Mozza 3, Saberbeast 13, Mamuthus 14, Arctodus 15). El juego trabaja en RAM; la conexión se hace después. |
| Autor | **Retroceso, descanso y "no seguidos":** el retroceso solo cuenta en el turno del ataque (si el rival ya actuó, no pierde nada). El descanso de Fragua viva y el bloqueo de los ataques que no se pueden usar dos turnos seguidos solo se aplican **si el ataque acierta**; si falla, se puede repetir. Reemplaza las decisiones anteriores sobre estos efectos. |
| Autor | **Textos:** los diálogos siguen la historia corregida por el autor (3 de diciembre) y, además, se corrigieron en el juego las tildes, los signos de apertura y las palabras mal escritas, sin cambiar lo que dice cada personaje. Albeiro tendido: se añade "Llegué tarde…". |
| Producción | **Partidas en la base de datos:** cada partida nueva recibe un id propio al azar (columna `codigo`), así que dos jugadores con el mismo nombre nunca se mezclan. Al guardar, el juego envía la partida a `despliegue/servidor.mjs` (Node, que también entrega el juego en lugar de nginx), y este la escribe en PostgreSQL con la variable de entorno `DATABASE_URL`. Si el servidor no responde, la partida queda en el navegador; si el navegador pierde su archivo, la recupera de la base de datos. |
| Autor | **Inicio del combate:** una cinemática corta muestra al rival con el texto "Lucharás contra …". Después sale el dino del jugador y luego el del rival, cada uno con su presentación. |
| Autor | **Balance (docx de diseño, 3 de diciembre):** Embestida de calor 5 PA; Agua control potencia 40; Atadura 20; Cuello hoja 80; Tsunami nunca falla; Embestida suma a su potencia el 15 % de la Vida del dino; Spirokraken cambia Agua control por **Tintazo** (Agua, potencia 75, 10 PA, 10 % de bajar 0,5 puntos la Precisión del rival). |
| Producción | **Precisión:** es una etapa más, como las otras estadísticas. Bajar 0,5 puntos multiplica la precisión por 0,8 y solo afecta a lo que apunta al rival. |
| Autor | **Ataques:** Rompehuesos es un mordisco que aprieta hasta partir el hueso; Tintazo, un chorro de tinta; en Carga pesada el mamut embiste y levanta al rival con los colmillos. |
| Autor | **Música de combate** más rápida, sin flauta y con los graves al galope; el tema del cuerno es el mismo. El ambiente del mapa (pájaros, viento) se calla durante el combate. |
| Autor | **Josefina:** al curar, cada dino salta entre brillos mientras se llena su barra de PS. |
| Autor | **De un escenario a otro**, la pantalla se cierra en un círculo sobre el jugador y se abre igual en el siguiente. |
| Autor | **Continuar** muestra una lista con la última partida guardada (nombre, nivel y dinos). Al elegirla se ve el escenario donde quedó, con el texto "En la última visita, … derrotó a … con ayuda de su …" (un dino del equipo al azar). |
| Autor | **Pantalla de carga de la web:** volcanes, montañas y un río abajo, en pixel art animado, con el letrero CARGANDO y su barra en el centro. Al terminar se funde con el título. |
| Autor | **Pantalla de carga:** un porcentaje sobre la barra y, en el río, Mozza (poses de la imagen del autor): nada, salta, vuelve al agua y se asoma a saludar. |
| Autor | **Lista de Continuar:** los dinos salen pequeños y con todo su detalle (referencia del autor). Mientras está abierta, la ventana dibuja a su resolución real; el resto del juego sigue a 240×160. |
| Autor | **Nuevo diseño del Estegostrius**, en combate, menús, cartas y cinemática. |
| Autor | **Los dinos pequeños conservan todo su detalle** también en el menú del equipo, la curación de Josefina y las cartas, que ya no cortan a los dinos anchos. |
| Autor | **Cinemática inicial animada:** las 6 escenas están vivas (los dinos respiran, caminan y reaccionan). En la captura, el Carnivex se resiste: arrastra a la gente, lanza a uno por los aires y rompe las cuerdas antes de rendirse. |
| Autor | **Final de la cinemática:** SaberBeast y Mamuthus en la boca del volcán, entre rayos (Arctodus no sale). Para esta escena se reparte la última frase: "…en este mundo cambiante." Los mamuts y el dientes de sable ya no salen antes, para guardar la sorpresa. |
| Autor | **Final malo animado:** cae el último dino ante Sekita y las bestias, el prado del comienzo de la historia arde y todos huyen, la aldea queda arrasada, y el jugador intenta levantarse junto al esqueleto hasta que la oscuridad se cierra sobre él. Los textos no cambian. `aceptar` pasa de escena. |
| Autor | **Pantallas finales nuevas:** el equipo mira el sol junto a un lago que refleja el cielo. Cada dino tiene su propio sitio (nunca se tapan), los de agua nadan, y todo se mueve. Se ven con todo el detalle. |
| Autor | **Ataques Normales:** su ataque es (Atq + Vel) / 4 × (0,02 × PS máximos) y hacen ×0,8 a Tierra. Ninguno quita más del **40 % de los PS máximos** del rival, aun con crítico o estadísticas subidas. Reemplaza la regla de 9.1 y 9.2. |
| Producción | **Potencias niveladas** para cumplirlo (también en el docx de diseño): Arañazo 30 (era 20), Coletazo 30 (15), Mordisco 35 (30), Atadura 25 (20), Trompada 30 (35), Embestida 25 (35), Coletazo marino 45 (60) y Abrazo de oso 35 (50), el más fuerte por ser el característico del Arctodus. Garrazo sigue en 30. Quitan de media entre el 12 y el 16 % de la vida; el Abrazo, el 20 %. |
| Autor | **La vida total** (PS máximos) manda en lo que depende de la vida del dino: Fotosíntesis cura el 50 % y Embestida suma el 15 % a su potencia. Los ataques que roban vida siguen curando una parte del daño hecho. |

---

## 16. Registro de cambios
| Fecha | Cambio |
|---|---|
| 2026-12-02 | GDD v1 armado desde los documentos de diseño e historia del autor. |
| 2026-12-02 | Decisiones de los Hitos 0 a 7 anotadas en la sección 15.1, incluidas la pantalla fija, las cartas de dinos y el arte de referencia del autor. |
| 2026-12-02 | Hito 8: cambios de balance del autor (potencias, −15 monedas y golpe crítico) y decisiones del Nivel 1 anotados en la sección 15.1. |
| 2026-12-02 | **GDD v2**, ampliado por pedido del autor ("amplía el GDD para que incluya todo lo nuevo"), por eso esta vez se editaron también las secciones 1 a 14: historia completa (Niveles 2 a 5 y los dos finales), NPC nuevos con su arte de referencia, equipo de hasta 5 dinos, **Dinos en lugar de Huir** con cambio de dino que gasta el turno, salidas que avanzan siempre hacia arriba, equipos de los rivales, economía (−15, crítico, tabla 10.6 al día) y nuevos micro-hitos 9 a 16. Corrección de datos: Corte volcánico 15 por golpe. |
| 2026-12-02 | Hito 9: decisiones del equipo y del cambio de dino (pantalla del equipo, cambio obligado, puntos del equipo, textos del entrenador entre dinos, MOVER en el menú de pausa) anotadas en la sección 15.1. |
| 2026-12-03 | Mejora visual con las referencias del autor (mapas, personajes, interfaz, título y combate) anotada en la sección 15.1 ("Arte"). |
| 2026-12-03 | Hito 10: decisiones del título, la cinemática, la elección de personaje y el nombre anotadas en la sección 15.1. |
| 2026-12-03 | Segunda mejora visual (píxeles originales de las referencias), Hombre con barba y nombre del jugador confirmado por el autor: anotados en la sección 15. |
| 2026-12-03 | Hito 11: decisiones del Nivel 2 (Tribu de los Tesos) anotadas en la sección 15.1. |
| 2026-12-03 | Hito 12: decisiones del Nivel 3 (Ladera del volcán) anotadas en la sección 15.1. |
| 2026-12-03 | Nombres y presentaciones en los diálogos, colores de los Niveles 2 y 3 y fondos de combate por escenario, a pedido del autor: anotados en la sección 15.1. |
| 2026-12-03 | Hito 13: decisiones de los Niveles 4 (Cueva) y 5 (Cima) anotadas en la sección 15.1. |
| 2026-12-03 | Cambios del autor antes del Hito 14: sin niveles, hoja de datos, tabla de tipos, Steller con 1 dino, Hierba Med., menos repeticiones y colores de los Niveles 4 y 5. Anotados en la sección 15.1. |
| 2026-12-03 | Hito 14: decisiones de los dos finales anotadas en la sección 15.1. |
| 2026-12-03 | Arctodus y postgame completo (las dos rutas y sus tres finales), a pedido del autor: anotados en la sección 15.1. |
| 2026-12-03 | Segundo ajuste de balance del autor y regla de retroceder, anotados en la sección 15.1. |
| 2026-12-03 | Hito 15: decisiones de sonido y arte anotadas en la sección 15.1. |
| 2026-12-03 | Animación y sonido propios de cada ataque, a pedido del autor: anotado en la sección 15.1. |
| 2026-12-03 | Hito 16: decisiones de la exportación anotadas en la sección 15.1. |
| 2026-12-03 | Tercer ajuste de balance del autor, anotado en la sección 15.1. |
| 2026-12-03 | Cambios de estadística durante todo el combate y ajuste de Arctodus, a pedido del autor: anotados en la sección 15.1. |
| 2026-12-03 | Preparación para producción (aleatoriedad, versión web y base de datos), a pedido del autor: anotada en la sección 15.1. |
| 2026-12-03 | Reglas de retroceso, descanso y ataques no seguidos, a pedido del autor: anotadas en la sección 15.1. |
| 2026-12-03 | Textos corregidos, partidas en la base de datos con id propio y presentación del rival antes del combate, a pedido del autor: anotados en la sección 15.1. |
| 2026-12-03 | Balance, animaciones, música de combate, transición entre escenarios, curación y resumen al continuar, a pedido del autor: anotados en la sección 15.1. |
| 2026-12-04 | Pantalla de carga de la versión web, a pedido del autor: anotada en la sección 15.1. |
| 2026-12-04 | Mozza y porcentaje en la pantalla de carga, y dinos con detalle en Continuar, a pedido del autor: anotados en la sección 15.1. |
| 2026-12-04 | Nuevo diseño del Estegostrius y dinos con detalle en el menú del equipo, la curación y las cartas, a pedido del autor: anotados en la sección 15.1. |
| 2026-12-04 | Cinemática inicial animada, con la resistencia de los dinos y los dos legendarios al final, a pedido del autor: anotada en la sección 15.1. |
| 2026-12-04 | Final malo animado y pantallas finales nuevas, a pedido del autor: anotados en la sección 15.1. |
| 2026-12-04 | Ataques Normales nivelados y con tope del 40 %, y curación según la vida total, a pedido del autor: anotados en la sección 15.1. |
| 2026-12-04 | README con capturas y toda la documentación, a pedido del autor. `docs/HISTORIA.md` y `docs/DISENOS.md` son copias de los documentos de Word. |
