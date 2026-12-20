class_name Sonidos
extends Node
## Sonidos hechos por código al arrancar, sin archivos.

const FREC := 22050
## Cómo se oye cuándo tocar. Se cambia con la V y queda en Opciones.
enum { LATIDO, GUIA, ASPIRA, REDOBLE, NADA }
const SENIALES := [["Latido", "marca todos los pulsos"], ["Guía", "un golpe justo en cada nota; más agudo, soltar"],
	["Aspira", "crece hasta la nota y se corta justo ahí"], ["Redoble", "dos golpecitos de aviso, y el fuerte es la nota"],
	["Sin señal", "sólo lo que tocás"]]

var _sonidos := {}
var _voces: Array[AudioStreamPlayer] = []
var _turno := 0
var _fondo := AudioStreamPlayer.new()
var _aire := AudioStreamPlayer.new()
var _faltaba := INF


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # en pausa se oyen las muestras del menú
	_fondo.process_mode = Node.PROCESS_MODE_PAUSABLE
	if AudioServer.bus_count == 1:  # la arena se rearma cuando entra alguien, y esto queda
		_canales()
	Opciones.poner_sonido()
	for i in 24:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voces.append(v)
	# La nota de cada tecla: un gong grave. Los parciales no son armónicos, por eso no es melosa.
	_tono("nota", 1.3, func(t: float) -> float:
		var golpe := sin(TAU * (52.0 * t + 5.0 * (1.0 - exp(-t * 22.0)))) * exp(-t * 9.0)
		var cuerpo := (_s(98, t) + 0.8 * _s(98.9, t)) * exp(-t * 3.2) + 0.55 * _s(147.4, t) * exp(-t * 4.0)
		var metal := 0.32 * _s(270.6, t) * exp(-t * 5.0) + 0.2 * _s(399.0, t) * exp(-t * 7.0) + 0.12 * _s(641.0, t) * exp(-t * 11.0)
		return golpe * 0.55 + (cuerpo + metal) * 0.3)
	# La perfecta le suma una quinta abierta que florece.
	_tono("perfecto", 1.8, func(t: float) -> float:
		var abre := minf(1.0, t * 7.0) * exp(-t * 2.6)
		return (_s(196, t) + 0.8 * _s(197.3, t) + 0.8 * _s(294, t) + 0.6 * _s(295.6, t) + 0.3 * _s(589.0, t) * (0.6 + 0.4 * _s(6, t))) * abre * 0.24)
	# El pulso es un latido.
	_tono("latido", 0.22, func(t: float) -> float: return sin(TAU * (58.0 * t + 4.0 * (1.0 - exp(-t * 30.0)))) * exp(-t * 17.0) * 0.9 + _ruido() * exp(-t * 160.0) * 0.25)
	# Lo que se mantiene junta fuerza: sierras que suben de a poco.
	_tono("zumbido", 2.4, func(t: float) -> float:
		var f := 55.0 * t + 11.0 * t * t
		return (_sierra(f) + _sierra(f * 1.007) + 0.7 * _sierra(f * 1.498)) * minf(1.0, t * 1.6) * 0.2)
	_tono("puf", 0.9, func(t: float) -> float: return (sin(TAU * (150.0 * t - 60.0 * t * t)) * 0.5 + _ruido() * 0.25) * exp(-t * 4.5))
	_tono("tele", 0.8, func(t: float) -> float: return sin(TAU * 82.0 * t + 5.0 * sin(TAU * 7.0 * t) + 2.0 * _s(123, t)) * minf(1.0, t * 12.0) * exp(-t * 4.5) * 0.6)
	# El eco se repite y se va; el portal cae en un pozo; el hielo es vidrio que cruje.
	_tono("eco", 1.2, func(t: float) -> float:
		var res := 0.0
		for i in 4:
			var u := t - i * 0.16
			if u > 0.0:
				res += (_s(220, u) + 0.5 * _s(331, u)) * exp(-u * 14.0) * pow(0.55, i)
		return res * 0.45)
	_tono("portal", 1.1, func(t: float) -> float:
		return (sin(TAU * (190.0 * t - 75.0 * t * t) + 3.0 * _s(5.5, t)) + 0.6 * sin(TAU * (96.0 * t - 34.0 * t * t))) * minf(1.0, t * 14.0) * exp(-t * 3.2) * 0.4)
	_tono("hielo", 0.7, func(t: float) -> float:
		var cruje := _ruido() * exp(-t * 26.0) * 0.6 + _ruido() * exp(-absf(t - 0.09) * 70.0) * 0.35
		return cruje + (_s(1130, t) + 0.7 * _s(1687, t) + 0.5 * _s(2411, t)) * exp(-t * 13.0) * 0.16 + _s(70, t) * exp(-t * 14.0) * 0.4)
	# El tiempo es un reloj grande; la vida, dos latidos y un coro.
	_tono("tiempo", 0.9, func(t: float) -> float:
		var res := 0.0
		for i in 2:
			var u := t - i * 0.2
			if u > 0.0:
				res += (_ruido() * exp(-u * 220.0) + _s([520.0, 410.0][i], u) * exp(-u * 45.0) + 0.5 * _s(104, u) * exp(-u * 8.0)) * 0.6
		return res)
	_tono("vida", 1.4, func(t: float) -> float:
		var res := (_s(196, t) + 0.8 * _s(247, t) + 0.7 * _s(294.5, t) + 0.4 * _s(392.6, t)) * minf(1.0, t * 5.0) * exp(-t * 2.4) * 0.2
		for i in 2:
			var u := t - i * 0.17
			if u > 0.0:
				res += _s(55, u) * exp(-u * 16.0) * 0.7
		return res)
	# La luz es vidrio sostenido; la planta, madera que se retuerce; la necromancia, un lamento.
	_tono("luz", 0.9, func(t: float) -> float:
		return (_sierra(147.0 * t) * 0.35 + _s(588, t) * 0.5 + 0.5 * _s(591.5, t) + 0.4 * _s(882, t) + _ruido() * 0.12) * minf(1.0, t * 16.0) * minf(1.0, (0.9 - t) * 4.0) * 0.22)
	var cruje := [0.0, 0.0]
	_tono("planta", 0.9, func(t: float) -> float:
		if randf() < 0.02 * exp(-t * 2.0):
			cruje[0] = randf_range(0.5, 1.0)
		cruje[0] *= 0.985
		cruje[1] = lerpf(cruje[1], _ruido(), 0.25)
		return cruje[1] * cruje[0] * 1.5 + sin(TAU * (70.0 * t + 26.0 * t * t)) * exp(-t * 5.0) * 0.5)
	_tono("necro", 1.6, func(t: float) -> float:
		var f := 92.0 * t - 11.0 * t * t + 0.35 * _s(4.5, t)
		return (_sierra(f) + 0.8 * _sierra(f * 1.06) + 0.5 * _s(46, t)) * minf(1.0, t * 5.0) * exp(-t * 2.0) * 0.3)
	# El espíritu es un cuerno de guerra, de muy lejos.
	_tono("espiritu", 1.5, func(t: float) -> float:
		var f := 73.4 * t + 0.12 * _s(5, t)
		return (_sierra(f) * 0.5 + _s(73.4, t) + 0.6 * _s(110.1, t) + 0.35 * _s(146.8, t) + 0.1 * _ruido()) * minf(1.0, t * 6.0) * exp(-t * 2.2) * 0.35)
	_filtrado("chof", 0.22, 0.4, 16.0, 45.0)
	_filtrado("golpe", 0.35, 0.08, 12.0, 46.0)
	_filtrado("explosion", 2.2, 0.11, 2.3, 36.0)
	_filtrado("lanzar", 0.6, 0.2, 6.5, 62.0)
	_filtrado("fuego", 0.8, 0.14, 4.5, 0.0)
	# La electricidad no es soplido: son chasquidos.
	var chasquido := [0.0]
	_tono("rayo", 0.6, func(t: float) -> float:
		if randf() < 0.035 * exp(-t * 3.0):
			chasquido[0] = randf_range(0.6, 1.0) * signf(_ruido())
		chasquido[0] *= 0.86
		return chasquido[0] + _sierra(110.0 * t) * exp(-t * 10.0) * 0.3)
	# El viento crece y se va.
	var estado := [0.0]
	_tono("viento", 1.0, func(t: float) -> float:
		estado[0] = lerpf(estado[0], _ruido(), 0.06 + 0.12 * sin(t * PI))
		return estado[0] * sin(t * PI) * 2.6)
	# El fondo de la cadena: 2 s justos de vueltas enteras, para que cierre sin salto.
	_tono("carga", 2.0, func(t: float) -> float:
		return (_sierra(49.0 * t) + _sierra(49.5 * t) + 0.6 * _sierra(73.5 * t) + 0.5 * _s(98, t) * (0.5 + 0.5 * _s(3, t))) * 0.2, true)
	# El aire que se aspira: muchas ondas sueltas, todas de vueltas enteras.
	var ondas := []
	for i in 20:
		ondas.append([roundf(130.0 * pow(5.5, i / 19.0) + randf() * 25.0), randf(), 1.0 / (1.0 + i * 0.12)])
	_tono("aspira", 1.0, func(t: float) -> float:
		var res := 0.0
		for o: Array in ondas:
			res += sin(TAU * (o[0] * t + o[1])) * o[2]
		return res * 0.09, true)
	_aire.stream = _sonidos["aspira"]
	_aire.bus = "Magia"
	_aire.volume_db = -80.0
	_aire.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_aire)
	_aire.play()
	_fondo.stream = _sonidos["carga"]
	_fondo.bus = "Magia"
	_fondo.volume_db = -60.0
	add_child(_fondo)
	_fondo.play()


func _canales() -> void:
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	# Todo lo mágico suena en una caverna.
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "Magia")
	var eco := AudioEffectReverb.new()
	eco.room_size = 0.75
	eco.damping = 0.55
	eco.wet = 0.28
	eco.hipass = 0.12
	AudioServer.add_bus_effect(1, eco)


## Cuánto poder hay cargado (0 = nada): el fondo crece y sube con la cadena.
func cargar(cuanto: float, delta: float) -> void:
	var meta := -60.0 if cuanto <= 0.0 else -21.0 + minf(cuanto, 6.0) * 2.2 + Opciones.volumen("carga")
	_fondo.volume_db = move_toward(_fondo.volume_db, meta, delta * (160.0 if meta > _fondo.volume_db else 110.0))
	_fondo.pitch_scale = lerpf(_fondo.pitch_scale, 1.0 + minf(cuanto, 9.0) * 0.11, minf(1.0, delta * 6.0))


## Avisa la nota que viene. `va`: de 0 a 1, cuánto se acercó desde la anterior.
func avisar(viene: Array, va: float) -> void:
	var falta: float = viene[0]
	var justo := _faltaba > 0.0 and falta <= 0.0 and _faltaba < 0.5
	match Opciones.oido:
		GUIA:
			if justo:
				tocar("latido", 1.7 if viene[1] == Conjuro.SOLTAR else 1.0, 0.0)
		REDOBLE:
			for aviso: float in [0.5, 0.25]:
				if _faltaba > aviso and falta <= aviso and falta > 0.0:
					tocar("latido", 1.7, -11.0 if aviso > 0.3 else -7.0)
			if justo:
				tocar("latido", 0.9, 1.0)
	var sopla := Opciones.oido == ASPIRA and falta > 0.0 and falta < INF
	_aire.volume_db = -32.0 + 25.0 * va + Opciones.volumen("aspira") if sopla else -80.0
	_aire.pitch_scale = 0.6 + 0.9 * va * va
	_faltaba = falta


## Sierra con pocos armónicos: áspera pero sin chillar.
func _sierra(vueltas: float) -> float:
	var f := TAU * vueltas
	return sin(f) + 0.5 * sin(2.0 * f) + 0.33 * sin(3.0 * f) + 0.25 * sin(4.0 * f) + 0.2 * sin(5.0 * f)


func tocar(nombre: String, tono := 1.0, volumen := 0.0) -> AudioStreamPlayer:
	var v := _voces[_turno]
	_turno = (_turno + 1) % _voces.size()
	v.stream = _sonidos[nombre]
	v.pitch_scale = maxf(0.1, tono)
	v.volume_db = volumen + Opciones.volumen(nombre)
	v.bus = "Master" if nombre in ["latido", "chof", "golpe"] else "Magia"
	v.play()
	return v


func _s(f: float, t: float) -> float:
	return sin(TAU * f * t)


func _ruido() -> float:
	return randf() * 2.0 - 1.0


## Ruido sordo que se apaga, con un golpe grave que baja de tono.
func _filtrado(nombre: String, segundos: float, filtro: float, caida: float, grave: float) -> void:
	var estado := [0.0]
	_tono(nombre, segundos, func(t: float) -> float:
		estado[0] = lerpf(estado[0], _ruido(), filtro)
		var bajo := sin(TAU * grave * (t * 0.6 + (1.0 - exp(-t * 12.0)) / 12.0)) if grave > 0.0 else 0.0
		return (estado[0] * 1.8 + bajo * 0.7) * exp(-t * caida))


func _tono(nombre: String, segundos: float, onda: Callable, vuelve := false) -> void:
	var n := int(segundos * FREC)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	for i in n:
		var t := float(i) / FREC
		var borde := 1.0 if vuelve else minf(1.0, minf(t / 0.002, (segundos - t) / 0.02))
		datos.encode_s16(i * 2, int(clampf(onda.call(t) * borde, -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = FREC
	w.data = datos
	if vuelve:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	_sonidos[nombre] = w
