# Dulcería

Juego de burbujas para Android hecho en Godot 4.7. Disparas caramelos a una plataforma llena de dulces: tres iguales revientan, lo que queda suelto cae, y los caramelos glaseados solo se derriten cuando revientas algo a su lado. La plataforma baja cada cierto número de disparos, así que hay que darse prisa.

## Qué tiene

- **Niveles por capítulos** de 15, cada uno con nombre, presentación y un obstáculo nuevo:
  1. La pastelería (glaseados), 2. La heladería (bloques de chocolate), 3. La fábrica de chicles (bombas), 4. El bosque de regaliz (caramelos bicolor), 5. El castillo de chocolate (glaseado doble), 6. La nube de algodón (gomitas camaleón). Después siguen temporadas sin fin que mezclan todo.
  - **Cada nivel tiene una forma distinta** (18 formas: pirámide, embudo, corazón, anillo, puente, ventanas, cascada…) y un patrón de colores, sin repetir forma dentro de un capítulo.
  - **Objetivos variados**: limpiar el tablero, derretir todos los glaseados o rescatar ositos de goma (hay que cortar lo que los sostiene). Hay atajos: a menudo no hace falta reventar todo.
  - **Nivel difícil cada 5** (puntos x1,5) y niveles de respiro en la 6 y la 11 de cada capítulo.
  - La plataforma baja cada vez antes (de 11 a 7 disparos). Hasta 3 estrellas por nivel según los disparos usados.
- **Personajes** junto al lanzador: el operador gira la manivela hacia donde apuntas y el ayudante sostiene el siguiente caramelo (tócalo para cambiarlo). Reaccionan a la partida: contentos con los combos, preocupados cuando los dulces se acercan a la línea, tristes al perder y celebrando al ganar.
- **Puntos para desbloquear**: toda la puntuación que ganas se suma a tu monedero.
  - Modos: Marea sin fin (1.500), Cosecha (2.500), Racha estelar (4.000) y Contrarreloj (6.000).
  - Estilos de arte: Jardín (2.000), Noche (3.000), Arrecife (4.500) y Pixel (6.000). Cada estilo cambia caramelos, fondo, lanzador y personajes.
- **Anuncios y compras** (AdMob y Google Play Billing): "seguir jugando" y "puntos x2" con anuncio recompensado, un anuncio entre cada 2 partidas y la compra "Quitar anuncios". En la PC se simulan. Ver [MONETIZACION.md](MONETIZACION.md).
- Todo el arte se dibuja con código (sin imágenes) y los sonidos se sintetizan al arrancar.

## Estructura

| Archivo | Qué hace |
|---|---|
| `scripts/board.gd` | El tablero: rejilla hexagonal, rebotes, juntar 3, glaseados, plataforma que baja, modos y HUD. |
| `scripts/arts.gd` | Dibujo de los cinco estilos. |
| `scripts/chars.gd` | Los personajes y sus caras. |
| `scripts/level_gen.gd` | Generador de niveles: capítulos, formas, patrones de color, obstáculos, objetivos y dificultad. Para ajustar los niveles, empieza aquí. |
| `scripts/catalog.gd` | Estilos, modos y precios. |
| `scripts/home.gd`, `scripts/game.gd` | Pantalla de inicio (desbloqueos) y pantalla de juego (pausa y fin de partida). |
| `scripts/save_data.gd` | Guardado: puntos, nivel, estrellas, récords y desbloqueos. |
| `scripts/sfx.gd` | Sonidos sintetizados. |
| `scripts/monetization.gd`, `scripts/ads_config.gd` | Anuncios, compra "Quitar anuncios" y sus IDs. |
| `tests/autoplay.gd` | Revisa los primeros 105 niveles, un bot juega niveles de muestra y todos los modos, y comprueba los desbloqueos. |

## Probar

Abre la carpeta con Godot 4.7 y pulsa F5. En PC se apunta con el ratón y se dispara con clic.

Prueba automática:

```bash
godot --headless --path . --import
godot --headless --path . -- --autoplay
```

Debe mostrar `NIVELES OK (105 revisados)` y terminar con `DESBLOQUEO OK`, `REVIVIR OK`, `ANUNCIOS OK` y `AUTOPLAY OK`. Con la variable `SHOT_DIR=/carpeta` (y sin `--headless`) también guarda capturas de cada estilo y de varios niveles. Con `DEBUG_LEVEL=N` el bot juega solo el nivel N y muestra el tablero.

## Publicar en Google Play

La forma recomendada es el flujo de GitHub Actions: ver [PUBLICAR.md](PUBLICAR.md).

Desde tu computadora:

1. En Godot, *Editor → Ajustes del editor → Exportar → Android*: indica la ruta del Android SDK y de Java 17.
2. *Proyecto → Instalar plantilla de compilación de Android*.
3. Confirma en *Proyecto → Configuración del proyecto → Plugins* que AdMob y GodotGooglePlayBilling están activados.
4. *Proyecto → Exportar → Android*: cambia el nombre del paquete (`com.tuestudio.dulceria`), indica tu clave de subida en *Keystore → Release* y exporta como `.aab`.
