# Magos desde arriba

Prototipo de magia con ritmo, visto desde arriba, para jugar solo o con amigos (hasta 4) por Steam. Windows. Hecho en Godot 4.5, con todo generado por código.

**Descargar:** [magos-desde-arriba-windows.zip](https://github.com/marcolatellafrias/magos-desde-arriba/releases/latest/download/magos-desde-arriba-windows.zip)

## Para jugar

1. Descomprimí todo en una carpeta (los archivos tienen que quedar juntos).
2. Abrí Steam y dejalo abierto.
3. Abrí MagosDesdeArriba.exe.
   Windows puede avisar «Windows protegió tu PC» porque el juego no está firmado:
   «Más información» y después «Ejecutar de todas formas».

## Para jugar juntos

- Uno toca «Abrir partida», arriba a la derecha, y le pasa el código de cinco letras al otro.
- El otro escribe el código y toca «Unirse».
- También se puede desde la lista de amigos de Steam: «Unirse a la partida».
- Hay fuego amigo: los hechizos lastiman al otro mago, y con telequinesis lo podés agarrar y revolear. Arriba se cuenta cuántas veces mató cada uno. El que abre lo puede apagar en el panel (F1).
- Todos tienen que tener la misma versión del juego.
- Cuando alguien entra, la arena arranca de nuevo.
- Steam los va a mostrar jugando «Spacewar»: es su app de prueba.

## Controles

```
Clic derecho      caminar
Q W E             los tres elementos de tu varita
Tab               cambiar los elementos de la varita
Clic izquierdo    lanzar hacia el cursor
F1                esconder el panel de la partida
H                 esconder la ayuda
T                 con o sin círculo en el piso
L                 hasta 3 cadenas, o sin límite
```

## Cómo se conjura

Cada poder tiene su ritmo, dibujado en su tarjeta: punto es tocar, barra es mantener y soltar.
Apretá cuando la línea entra en la franja de runas alrededor del mago.
Al completar el ritmo se cierra una cadena. Podés lanzar, o seguir encadenando otro poder:
cuanto más larga, más fuerte, pero si errás te explota en la cara.

El primero de la cadena da la forma: cuantos más de ése, más grande y más fuerte.
Los demás lo modifican: cuantos más, más se nota.
Volver al primero empieza otro golpe dentro del mismo hechizo. Por ejemplo, con fuego (F) y viento (V):

```
F F F V V      una bola grande y rápida
F V F V F V    tres bolas chicas y rápidas, una atrás de la otra
```

## Los elementos

Elegís tres para la varita.

| | Si va primero | Si lo sumás |
|---|---|---|
| **Fuego** | bola que explota | quema y se contagia |
| **Viento** | ráfaga que empuja | más veloz, y se lleva al que toca |
| **Telequinesis** | agarrar y revolear | dobla hacia el cursor |
| **Rayo** | cae donde apuntás | salta a uno más |
| **Piedra** | roca que cae | pesa, atraviesa y voltea, pero es más lenta |
| **Eco** | un doble que repite lo que lanzás | una copia más |
| **Portal** | dos puertas | lo próximo de la cadena sale de donde pegó |
| **Hielo** | pared que corta el paso | enfría hasta congelar |

Con cada cadena el mago se transforma: a la tercera flota, a la cuarta se desata y a la quinta asciende.
Cuidado: un golpe fuerte te corta lo que estabas cargando.

## Créditos

La conexión con Steam usa [GodotSteam](https://godotsteam.com).
