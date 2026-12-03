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
| Contenido de esta versión | Cinemática + **Nivel 0** (Prado inicial) + **Nivel 1** (Tribu Guanaco) ✅ |
| Contenido futuro | Nivel 2 y Nivel 3, los diseñará el autor 🔴 |

**Pitch:** En una prehistoria alternativa, los neandertales aprendieron a usar a los dinosaurios y a la megafauna, que dominan los elementos. Un joven neandertal encuentra a su primer compañero junto a un viajero caído y comienza su camino retando a los líderes de las tribus.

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

---

## 3. Flujo del juego

```
Pantalla de título ─┬─ Nueva partida → Cinemática → Elegir personaje (Hombre/Mujer) → Nivel 0
                    └─ Continuar → carga user://save.json → escena guardada

Nivel 0 (Prado) → evento de la bolsa → elegir dino inicial → combate tutorial
               → subtítulo "hacia arriba…" → salida norte
Nivel 1 (Tribu Guanaco) → tienda (Arthur), curación (Josefina), líder (Steller)
               → al ganar, Steller se aparta → salida norte → "Próximamente" (Nivel 2) 🔴
```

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
| **Josefina** | Curandera | Nivel 1 | Mujer de mediana edad, rubia y de piel clara. Usa un vestido blanco con manchas marrones, como el patrón de una jirafa. |
| **Steller** | Líder de la tribu Guanaco (tipo Planta) | Nivel 1, parte superior del mapa | Neandertal adulto. Usa como casco el cráneo de un dinosaurio carnívoro y viste pieles de animal. |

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
| Cámara | `Camera2D` que sigue al jugador, con límites ajustados al mapa |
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
│ ¿Qué hará T-REY?    │ ▶LUCHAR        │
│                     │  MOCHILA  HUIR │
└──────────────────────────────────────┘
```
- La barra de PS cambia de color: verde > 50 %, amarillo > 20 %, rojo ≤ 20 %.
- El texto aparece letra por letra. Con `aceptar` se avanza.
- En el submenú **LUCHAR** se ven los 4 movimientos con su **PA actual / PA máx.** y su tipo.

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
   - Las 3 acciones: **Luchar** (ver los 4 ataques), **Mochila** (pociones; empiezas con 5) y **Huir**.
5. **Final:** subtítulo: *"Hacia arriba encontrarás un mundo lleno de aventuras y nuevas peleas."* Se abre la salida del norte.

- 🟡 En este combate **Huir está bloqueado** ("¡Ahora no puedes huir!"), para que el tutorial no se salte.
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
| Salida norte | Detrás de Steller | Lleva al Nivel 2 🔴 (por ahora, cartel de "Próximamente") |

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
| **Mochila** | Se usa una Poción o Superpoción sobre tu dino. **Gasta el turno** 🟡 |
| **Huir** | Termina el combate sin recompensa ni castigo. ✅ Solo se puede en los **niveles 0, 1 y 2**. 🟡 **Nunca contra líderes** ni en el tutorial. |

🟡 No existe la opción "Dinos" (cambiar de dino) porque en esta versión el jugador tiene **un solo dino** (sección 13).

### 10.2 Orden del turno 🟡
1. Ambos eligen su acción (la IA elige en secreto).
2. Usar objetos y huir van primero.
3. Después atacan en orden de **Velocidad** (con las etapas aplicadas). Si hay empate, se decide al azar.
4. Al final del turno se aplica el daño por quemadura.
5. Si un dino llega a 0 PS, queda **debilitado**. Si es del líder y le queda otro, lo envía ("¡Steller envía a BRONTOPRESS!").

### 10.3 Fórmula de daño 🟡
```
base  = Potencia × (A / D) × 0.4
daño  = base × efectividad_tipo × azar(0.85 – 1.00)
daño  = max(1, round(daño))
```
- **Precisión:** si `randf() * 100 >= precisión` el ataque falla ("¡El ataque de X falló!"). Si no se indica, la precisión es **100 %**.
- **Regla "no morir de un golpe"** 🟡 (por la indicación del autor): si un dino **con los PS al máximo** recibiría daño letal de un solo golpe, se queda con **1 PS**. Se controla con la constante `PROTECCION_GOLPE_UNICO = true`.
- La constante `0.4` es la perilla principal de balance. El objetivo es que un combate 1 contra 1 parejo dure entre 4 y 7 turnos.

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
| Arañazo | Normal | Daño | 10 | 15 | 100 | — |
| Meneo | Normal | Estado | — | 10 | 100 | Def del rival −1 |
| Bola de fuego | Fuego | Daño | 20 | 15 | 100 | 15 % quemar |
| Explosión de almas | Fuego | Daño | 80 | 5 | 80 | — |
| Coletazo | Normal | Daño | 10 | 15 | 100 | — |
| Coletazo marino* | Normal | Daño | 60 | 7 | 85 | — |
| Salto ágil | Normal | Estado | — | 10 | 100 | Vel del usuario +1 |
| Mordisco pírico | Fuego | Daño | 30 | 12 | 100 | 10 % retroceso |
| Corte volcánico | Fuego | Daño | 10 por golpe | 10 | 100 | De 3 a 6 golpes |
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
| Golpe otoñal | Planta | Daño | 35 | 15 | 100 | — |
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
- **Líder:** 70 % elige el movimiento con **mayor daño esperado** (potencia × efectividad × precisión) y 30 % uno al azar entre los que tienen PA. No repite un movimiento de estado si ya tiene +2 en esa estadística. Sin objetos.

### 10.8 Fin del combate
- **Victoria:** "¡Ganaste!" y se entregan las monedas (sección 11).
- **Derrota:** sección 11.3.
- 🟡 Al salir del combate **se mantienen los PS y los PA**, y la **quemadura se cura** (para simplificar).

---

## 11. Economía y objetos ✅

### 11.1 Monedas
| Evento | Monedas |
|---|---|
| Inicio de partida | **150** |
| Ganar un combate | **+25** |
| Perder un combate | **−10** (🟡 nunca baja de 0) |
| Vencer a Steller | **+100** (🟡 en lugar de las 25) |

### 11.2 Objetos
| Objeto | Efecto | Cómo se consigue |
|---|---|---|
| **Poción** | Cura 20 PS | Empiezas con **5**. Arthur las vende a **50 monedas** |
| **Superpoción** | Cura 40 PS (el doble de la Poción) | Solo como premio de Steller (1 unidad) |

🟡 Los objetos no se pueden usar con un dino debilitado (para eso está Josefina).

### 11.3 Derrota 🟡
Como en Rojo Fuego: pantalla en negro, se pierden 10 monedas y el equipo se cura.
- En el **Nivel 1**, el jugador reaparece **junto a Josefina**.
- En el **Nivel 0** (tutorial), el combate se repite (sección 7.1).

---

## 12. Sistemas técnicos (Godot) 🟡

### 12.1 Autoloads (singletons)
| Autoload | Responsabilidad |
|---|---|
| `EstadoJuego` | Personaje elegido, nombre, monedas, mochila, equipo (dino inicial con PS/PA actuales), estadísticas generadas de cada especie, equipo de Steller, banderas de progreso (`bolsa_abierta`, `tutorial_hecho`, `steller_vencido`) y escena actual. Guardar y cargar en `user://save.json`. |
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
`INTRO → ELEGIR_ACCION → ELEGIR_MOVIMIENTO / MOCHILA → RESOLVER_TURNO → FIN_DE_TURNO → (ELEGIR_ACCION | CAMBIO_RIVAL | VICTORIA | DERROTA | HUIDA)`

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
│   ├── niveles/     nivel_0_prado.tscn, nivel_1_guanaco.tscn
│   ├── combate/     pantalla_combate.tscn
│   ├── ui/          titulo.tscn, elegir_personaje.tscn, elegir_inicial.tscn, menu_pausa.tscn, caja_dialogo.tscn, tienda.tscn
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
**Dinos** (estadísticas y movimientos de tu dino) · **Mochila** · **Guardar** · **Salir al título**.

---

## 13. Fuera de alcance en esta versión
- Niveles 2 y 3 (los trae el autor 🔴).
- Captura de dinos, equipo de más de un dino y cambio de dino en combate 🔴.
- Experiencia, subida de nivel y evolución 🔴.
- Combates salvajes en hierba alta 🔴. **Nota:** sin ellos, en esta versión solo se ganan monedas con el tutorial y con Steller.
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
| **9 · Título, cinemática y elegir personaje** | Pantalla de título, intro de 5 partes y Hombre/Mujer | Una partida nueva recorre todo el flujo de la sección 3 |
| **10 · Arte y sonido** | Reemplazar las cajas grises por arte ocre, sprites de dinos, música y efectos | Todo el juego se ve con el estilo definido |
| **11 · Exportar** | Build para Windows | El `.exe` corre en otra carpeta sin abrir Godot |

---

## 15. Decisiones pendientes 🔴

- [ ] ¿El jugador escribe su nombre? (propuesta: sí, 8 caracteres)
- [ ] Normalizar o no el ataque de Agua y Planta (sección 9.2).
- [ ] Confirmar las interpretaciones de la sección 10.6 (Tsunami, Fotosíntesis, Octocontrol, Guillotina, Coletazo marino).
- [ ] ¿La curación de Josefina es gratis?
- [ ] ¿Las 100 monedas de Steller se suman a las 25 o las reemplazan?
- [ ] ¿Huir en el tutorial? (propuesta: bloqueado)
- [ ] Más especies de tipo Tierra (hoy hay 2).
- [ ] Captura, equipo, experiencia y niveles.
- [ ] ¿Hay combates salvajes? Sin ellos casi no hay forma de ganar monedas.
- [ ] Niveles 2 y 3: bioma, líder y tipo.
- [ ] Música y efectos de sonido (estilo).
- [ ] Papel de la lanza del neandertal.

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
| 8 | **Cambios de balance del autor** (en `Diseños Juego Dino.docx`, que manda sobre las tablas 10.6 y 11.1 de este GDD): Arañazo potencia **20** (era 10), Bola de fuego **35** (era 20), Coletazo **15** (era 10; Coletazo marino no cambia), Golpe otoñal **40** (era 35) y perder un combate **−15 monedas** (era −10; también en 11.3). Se cambiaron los `.tres`, `Balance.MONEDAS_DERROTA` y `generar_datos.gd`. |
| 8 | **Golpe crítico** (nuevo en el diseño: "7.8 de probabilidad"): se interpreta como **7.8 %** por cada golpe que hace daño (en el multigolpe, cada golpe se sortea aparte). El diseño no dice cuánto multiplica: se usa **×1.5**. No aplica a curas, quemadura, retroceso ni al golpe propio de Cuello hoja. Mensaje "¡Un golpe crítico!" justo después del golpe (antes de "aguantó el golpe" y de la efectividad). La regla del golpe único también protege del crítico. Constantes `Balance.PROB_CRITICO` y `MULTIPLICADOR_CRITICO`. |
| 8 | Con el nuevo balance, en 100 combates simulados un 1 contra 1 dura de media **5.0 turnos** (antes 5.6), dentro del objetivo de 4 a 7. |
| 8 | **Mapa del Nivel 1** (15×10, pantalla fija): camino de sur a norte con un cruce; Arthur en (4,4) y Josefina en (10,4), cada uno **junto a su tienda de pieles** (a pedido del autor; Steller no tiene). Steller en (7,1) tapa la salida norte. Al vencerlo camina a (6,1), un hueco cerrado por un cráneo y un arbusto para que el jugador no pueda ocuparlo antes. También hay una fogata, huesos y un cartel ("TRIBU GUANACO" / "Al norte: tierras sin explorar."). La salida sur vuelve al Nivel 0. |
| 8 | Los saludos de Arthur ("¡Hola, joven! Soy Arthur, el alquimista de la tribu Guanaco." / "¿Qué quieres?" / "¡Vuelve cuando quieras!") y de Josefina ("¡Hola! Soy Josefina, la curandera de la tribu." / "¿Quieres que cure a tus dinos?" / "Déjame ver a tus dinos…" / "¡Listo! Tus dinos están como nuevos." / "¡Cuídate mucho!") se redactaron para el juego: la historia dice que saludan, pero no escribe el saludo. Los textos de Steller se copian tal cual de la historia, incluido "Super pocion". |
| 8 | **Tienda** como en los RPG de GBA: lista con precios, monedas, "Tienes: N", cantidad (arriba/abajo ±1 dando la vuelta, izquierda/derecha ±10, hasta lo que alcancen las monedas, máximo 99) y confirmación "Poción ×N por M monedas. ¿Te parece bien?". Sin monedas: "No tienes suficientes monedas.". |
| 8 | Contra Steller no se puede huir ("¡No puedes huir de un combate contra un líder!"). Premios en este orden: los dos textos de victoria, la Superpoción, +100 monedas y "Suerte en tu viaje guerrero.". Al perder: pantalla en negro, −15 monedas, equipo curado y el jugador aparece junto a Josefina, que dice "Tus dinos estaban agotados. Ya los curé, ¡ten más cuidado!". |
| 8 | Los NPC del mapa usan hojas de 3×4 cuadros como el jugador y se giran hacia él al hablarles. Se dibujaron siguiendo los retratos del autor y la sección 4.2: Arthur calvo con barba blanca y bastón con cráneo, Josefina rubia con moño y vestido blanco con manchas, Steller con casco de cráneo y pieles. |
| 8 | Un solo generador, `tests/herramientas/generar_niveles.gd`, crea el TileSet y las escenas de los Niveles 0 y 1 (reemplaza a `generar_nivel_0.gd`). El esqueleto del Nivel 0 se redibujó siguiendo la imagen del autor (32×24). |
| 8 | **Corrección:** si la pantalla va más rápido que la física (por ejemplo, un monitor de 144 Hz), la tecla que cerraba el último texto también llegaba al jugador y volvía a abrir la conversación. Ahora el jugador ignora `aceptar` y `menu` en el primer cuadro de física después de un texto, un menú o una transición. |

---

## 16. Registro de cambios
| Fecha | Cambio |
|---|---|
| 2026-12-02 | GDD v1 armado desde los documentos de diseño e historia del autor. |
| 2026-12-02 | Decisiones de los Hitos 0 a 7 anotadas en la sección 15.1, incluidas la pantalla fija, las cartas de dinos y el arte de referencia del autor. |
| 2026-12-02 | Hito 8: cambios de balance del autor (potencias, −15 monedas y golpe crítico) y decisiones del Nivel 1 anotados en la sección 15.1. |
