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

- Uno toca Escape y «Abrir partida», y le pasa el código de cinco letras al otro.
- El otro escribe el código y toca «Unirse».
- También se puede desde la lista de amigos de Steam: «Unirse a la partida».
- Hay fuego amigo: los hechizos lastiman al otro mago, y con telequinesis lo podés agarrar y revolear. Arriba se cuenta cuántas veces mató cada uno. El que abre lo puede apagar en el menú de Escape.
- Todos tienen que tener la misma versión del juego.
- Cuando alguien entra, la arena arranca de nuevo.
- Steam los va a mostrar jugando «Spacewar»: es su app de prueba.

## Controles

```
Clic derecho      caminar
Enter             empezar o cortar las rondas de bichos
Q W E R           tus elementos, uno por tecla
Tab               cambiar tus elementos
I                 inventario: lo puesto y la mochila
1 a 7             pociones: un toque la toma; manteniendo apuntás, y al soltar vuela
Clic en un cofre, en algo del piso, en el caldero o en el yunque: ir y usarlo
Clic izquierdo    lanzar hacia el cursor
Esc               menú: jugar con amigos, volumen, temblor, pantalla completa, salir
H                 abrir o cerrar la ayuda
C                 cambia cómo se ve el ritmo en el piso; la última es sin nada
V                 cambia cómo se oye
B                 cambia los gestos con que lo marca el mago (con Shift, van para atrás)
X                 abrir y cerrar el panel para elegir la rama (el juego completo o un experimento)
F1 a F4           las opciones de la rama
T                 reiniciar el nivel, con la misma rama y las mismas opciones
N                 cambia qué pasa con cuatro y cinco cadenas
M                 cambia cómo se ve lo que vas cargando
L                 para probar: el maná se recarga de golpe (viene activado)
J                 para probar: los círculos de maná no se terminan (viene activado)
G                 para probar: no podés fallar, todo toque cuenta como bueno (viene activado)
K                 para probar: fallar no te hace nada (viene activado)
```

## Cómo se conjura

Cada poder tiene su ritmo, dibujado en su tarjeta: punto es tocar, barra es mantener y soltar.
Apretá cuando la línea entra en la franja de runas alrededor del mago.
Castear gasta maná: los círculos azules, arriba de los elementos. Cada eslabón gasta uno, y la mitad si
te sale perfecto; el rayo gasta mientras está prendido, más cuanto más fuerte. Si pifiás, lo gastado se
pierde. Vuelve solo cuando dejás de castear. El bastón y algunas prendas dan más.

Al completar el ritmo se cierra una cadena. Podés lanzar, o seguir encadenando otro poder:
cuanto más larga, más fuerte, pero si errás te explota en la cara.
Cuántas entran depende de tu equipo: 3 sin nada, y hasta 8 con lo mejor. Se ven como huecos arriba de los poderes.

Fuego y Vida tienen dos hechizos: uno empieza con un toque y el otro manteniendo el primero hasta que la línea entra.
El mantenido sigue prendido mientras sigas tocando el ritmo, y el clic lo termina.

Con los ataques, el primero de la cadena da la forma: cuantos más de ése, más grande y más fuerte.
Los demás lo modifican: cuantos más, más se nota.
Volver al primero empieza otro golpe dentro del mismo hechizo. Por ejemplo, con fuego (F) y viento (V):

```
F F F V V      una bola grande y rápida
F V F V F V    tres bolas chicas y rápidas, una atrás de la otra
```

## Cofres, pociones y herrería

Los cofres y los muertos se abren con un clic, al lado del inventario: dejan ingredientes, ropa, anillos y collares. En el caldero se hacen pociones y en el yunque, bastones, anillos y mejoras.
Los dos tienen el mismo minijuego: cada ingrediente tiene su ritmo, y cuanto mejor se toca, mejor sale.
Lo que juntás dura mientras el juego esté abierto: todavía no se guarda.

## Los elementos

Llevás hasta cuatro elementos, y son tuyos: no dependen del bastón. Si uno lo tiene otro jugador, no lo podés usar.
Un golpe fuerte te puede volar el bastón. Sin él seguís casteando, pero con los aros más rápidos y menos maná.
Lo juntás pasando por arriba, y la telequinesis se lo trae al que lo perdió.

**Ataques:** se mezclan entre ellos.

| | Si va primero | Si lo sumás |
|---|---|---|
| **Fuego** | bola que explota; también tres zonas y cinco rayos, que se eligen tocando su recuadro | quema y se contagia |
| **Viento** | ráfaga que empuja y devuelve los tiros | más veloz, y se lleva al que toca |
| **Telequinesis** | agarrar y revolear | dobla hacia el cursor |
| **Rayo** | cae donde apuntás y electrocuta | salta a uno más |
| **Piedra** | roca que cae | pesa, atraviesa y voltea, pero es más lenta |
| **Luz** | haz que barrés con el mouse; atraviesa a todos | encandila: no ve a quién pegarle |
| **Planta** | raíces que corren por abajo del piso, también de las paredes | deja clavado en el lugar |

**Ayudas:** no se mezclan.

| | Qué hace | Encadenar más |
|---|---|---|
| **Eco** | un doble que repite tus ataques | un doble más |
| **Portal** | dos puertas: lo que entra por una sale por la otra | duran más |
| **Hielo** | pared que corta el paso y enfría | más ancha y aguanta más |
| **Tiempo** | a un compañero le alarga el pulso; a los bichos los frena | dura más |
| **Vida** | toque: cura a un compañero, o revive al caído. Mantener: cura a todos los que estén cerca, y de a poco revive | más vida |
| **Necromancia** | levanta a los muertos cerca del cursor para que peleen por vos | uno más por cadena |

Tiempo y Vida: apuntale al compañero. Si no hay nadie cerca del cursor, son para vos.

## Las rondas

Con Enter vienen los bichos. Van por el más cercano, y más por el que está cargando un hechizo grande: cubrilo.
El que muere queda caído hasta que lo revivan con Vida o termine la ronda.
Si jugás solo, viene un aprendiz que carga fuego: te toca cuidarlo.

## Las muertes

Lo fuerte del golpe que mata decide cómo quedás, y el elemento, de qué manera.

| Golpe que mata | Qué queda | Cómo revivir |
|---|---|---|
| 1 a 3 | el cuerpo: quemado, tieso, congelado, aplastado… | Vida |
| 4 a 6 | en pedazos | Vida, pero cuesta el doble |
| 7 o más | nada | un compañero te lleva al altar, al fondo de la arena |

Necromancia levanta al que quedó entero; el que quedó en pedazos se arrastra; si no quedó nada, no hay qué levantar.

Las pifias siguen la misma cuenta: una chica te tira al piso con el elemento encima, una grande te mata.

Al electrocutado le quedan chispas: el próximo golpe que recibe salta al que está al lado.

## Las etapas

Con cada cadena el mago se transforma: a la tercera flota, a la cuarta se desata y a la quinta asciende.
Cuidado: un golpe fuerte te corta lo que estabas cargando.

## Créditos

La conexión con Steam usa [GodotSteam](https://godotsteam.com).
