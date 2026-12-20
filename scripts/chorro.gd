class_name Chorro
extends Haz
## El rayo que se alimenta tocando. Vive de la cadena, como el anillo: mientras el conjuro tenga
## `rayo`, está. Cada nota es un empujón que lo recorre. Con la fuerza se hace más grueso y más
## largo, gira más lento y te empuja para atrás.

var mago: Mago
var fuerza := 1.0
var pulso := 0.0  # 1 recién tocada una nota; negativo, recién errada
var _reloj := 0.0
var _cadena: Array = []


func prender(m: Mago, cadena: Array, antes: Variant) -> void:
	mago = m
	quien = m.quien
	_cadena = cadena.duplicate()
	golpe = Golpe.con(_cadena, 1.0)
	dir = antes if antes != null else ((m.mira - m.global_position) * Vector3(1, 0, 1)).normalized()
	if dir == Vector3.ZERO:
		dir = -m.global_basis.z
	_largo = alcance(fuerza)
	armar()
	_punta.add_child(Efectos.estela(golpe.forma, 0.5, 20))
	var boca := Efectos.estela(golpe.forma, 0.2, 16)
	add_child(boca)


func es_de(cadena: Array) -> bool:
	return cadena == _cadena


func _physics_process(delta: float) -> void:
	# No se apaga solo: lo apaga el mago.
	vida = 1.0
	_dura = 2.0
	fuerza = lerpf(fuerza, mago.conjuro.rayo, minf(1.0, 8.0 * delta))
	golpe.potencia = fuerza
	golpe.fuerza = fuerza
	pulso = move_toward(pulso, 0.0, 2.6 * delta)
	_radio = (0.1 + 0.07 * fuerza) * (1.0 + 0.8 * pulso if pulso >= 0.0 else randf_range(0.2, 0.7))
	var tiembla := mago.conjuro.calor() if not mago.conjuro.con_frase() else 0.0
	_reloj += delta
	_radio *= randf_range(1.0 - 0.4 * tiembla, 1.0 + 0.4 * tiembla)
	dir = dir.rotated(Vector3.UP, (sin(_reloj * 7.0) + 0.6 * sin(_reloj * 17.0)) * 2.2 * tiembla * tiembla * delta)  # inestable, se desvía
	_alcance = alcance(fuerza) * (1.0 + 0.08 * maxf(0.0, pulso))
	_luz.light_energy = 1.5 + 0.5 * fuerza
	_punta.scale = Vector3.ONE * (0.5 + 0.12 * fuerza) * (1.0 + 0.5 * maxf(0.0, pulso))
	super(delta)
	if mago.es_mio and fuerza > 3.0 and mago.empuje.length() < 0.35 * fuerza:
		mago.empuje -= dir * (22.0 + 3.0 * fuerza) * delta
		if (mago.destino - mago.global_position).length() < 0.6:
			mago.destino = mago.global_position


## Empieza a media distancia y llega a casi toda la arena.
static func alcance(f: float) -> float:
	return 6.0 + 1.3 * (f - 1.0)


func punta() -> Vector3:
	return _punta.global_position


func _gira() -> float:
	return (4.5 + 1.2 * golpe.mod(Poderes.TELEQUINESIS) + 0.4 * golpe.mod(Poderes.VIENTO)) / (1.0 + 0.3 * fuerza)


func _por_latido() -> float:
	return (10.0 + 14.0 * maxf(0.0, pulso)) * pow(fuerza, 1.1) * mago.conjuro.aumento * (1.0 + 0.3 * golpe.mod(Poderes.PIEDRA)) * LATIDO


func _empujon() -> float:
	return 0.8 + 0.35 * fuerza


func _suena_a() -> String:
	return "fuego" if golpe.forma == Poderes.FUEGO else "luz"
