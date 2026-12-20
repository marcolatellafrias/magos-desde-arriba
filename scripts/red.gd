extends Node
## La partida (siempre cargada, como «Red»): quién la abrió, quién está, y los mensajes.
##
## Por Steam: el que abre recibe un código de cinco letras y el otro lo escribe, o entra desde la
## lista de amigos. Sale de `mago/game/net/session.gd`. Usa GodotSteam con la app de prueba (480).
## Por IP (puerto PUERTO) si Steam no está, y en las pruebas: `-- --host-local` y `-- --join-local`.
##
## Quién manda: cada uno maneja a su mago y toca su propio ritmo, así la conexión nunca le corre
## el pulso. El que abrió la partida simula los dummies, las cosas y el daño. Sin partida, uno
## manda en todo. Cuando entra alguien, la arena arranca de nuevo para todos.

signal cambio()

const VERSION := "0.37"
const MENSAJES := "0.37"  # la versión en que cambiaron los mensajes por última vez: con ésa o más nueva se puede jugar
const PUERTO := 24611
const MAXIMO := 4
const LETRAS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # sin las que se confunden
const LARGO := 5
const JUEGO := "magos-desde-arriba"  # la app de prueba la comparten muchos juegos
const CADA := 2  # pasos de física entre estados: 30 por segundo

var fuego_amigo := true  # lo decide el que abre
var activa := false
var abierta := false  # la abrí yo
var estado := "Jugando solo"
var codigo := ""
var jugadores := {}  # id -> {"nombre", "aspecto", "gemas", "baston", "ropa"}
var rama := []  # la del que abrió: ver Experimentos.foto
var steam: Object = null
var nota_steam := "Steam no está en uso"
var _sala := 0
var _busca := ""
var _paso := 0
var _ultimo_id := 100


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # en pausa igual llegan las invitaciones
	multiplayer.peer_disconnected.connect(_al_irse)
	multiplayer.connected_to_server.connect(_al_conectar)
	multiplayer.connection_failed.connect(func() -> void: _cortar("No se pudo conectar"))
	multiplayer.server_disconnected.connect(func() -> void: _cortar("Se cerró la partida"))
	_solo()
	var prueba := get_tree().get_script() != null or DisplayServer.get_name() == "headless"
	for a in OS.get_cmdline_user_args():
		if a == "--host-local":
			prueba = true
			abrir.call_deferred(true)
		elif a.begins_with("--join-local"):
			prueba = true
			unirse.call_deferred("127.0.0.1")
	if not prueba:  # una prueba nunca prende Steam
		_prender_steam()


func _process(_delta: float) -> void:
	if steam != null:
		steam.call("run_callbacks")


## Mientras se está conectando sigue siendo el de antes: solo, y mandando.
func _adentro() -> bool:
	return activa and jugadores.has(multiplayer.get_unique_id())


func yo() -> int:
	return multiplayer.get_unique_id() if _adentro() else 1


## Si el mundo lo simulo yo.
func manda() -> bool:
	return abierta or not _adentro()


## Entre magos, sólo con amigos: el aprendiz no cuenta.
func se_lastiman() -> bool:
	return fuego_amigo and activa


# --- El equipo: no hay dos con el mismo elemento --------------------------------

## Quién tiene ese elemento (0 = nadie más que yo).
func duenio(poder: int) -> int:
	for id: int in jugadores:
		if id != yo() and poder in jugadores[id].gemas:
			return id
	return 0


func elegir(gemas: Array, baston: int, ropa := Mochila.ropa()) -> void:
	if manda():
		_quiere(yo(), gemas, baston, ropa)
	else:
		_pedir_equipo.rpc_id(1, gemas, baston, ropa)


@rpc("any_peer", "call_remote", "reliable")
func _pedir_equipo(gemas: Array, baston: int, ropa: Array) -> void:
	if abierta:
		_quiere(multiplayer.get_remote_sender_id(), gemas, baston, ropa)


func _quiere(id: int, gemas: Array, baston: int, ropa: Array) -> void:
	if not jugadores.has(id):
		return
	jugadores[id].ropa = ropa
	var libre := gemas.all(func(p: int) -> bool:
		return p == -1 or jugadores.keys().all(func(otro: int) -> bool: return otro == id or not p in jugadores[otro].gemas))
	if libre:
		jugadores[id].gemas = gemas
	jugadores[id].baston = clampi(baston, -1, Baston.LISTA.size() - 1)
	_repartir(false)
	if activa:
		_equipos.rpc(jugadores)
	else:
		_equipos(jugadores)


## El primero que llegó se queda con lo suyo. A los demás, lo repetido se les saca o se les cambia
## por algo libre (`cambiar`, al entrar a una partida).
func _repartir(cambiar: bool) -> void:
	var usadas := []
	var faltan := []
	for id: int in jugadores:
		var quedan := []
		for p: int in jugadores[id].gemas.slice(0, Mago.ELEMENTOS):
			if p < 0 or p >= Poderes.CANTIDAD:
				p = -1
			elif p in usadas:
				faltan.append([id, quedan.size()])
				p = -1
			else:
				usadas.append(p)
			quedan.append(p)
		while quedan.size() < Mago.ELEMENTOS:
			quedan.append(-1)
		jugadores[id].gemas = quedan
	if not cambiar:
		return
	for f: Array in faltan:
		for p: int in Poderes.REPUESTOS:
			if not p in usadas:
				jugadores[f[0]].gemas[f[1]] = p
				usadas.append(p)
				break


@rpc("authority", "call_local", "reliable")
func _equipos(quienes: Dictionary) -> void:
	jugadores = quienes
	_lo_mio()
	cambio.emit()


func _lo_mio() -> void:
	Experimentos.elegir_gemas(jugadores[yo()].gemas)
	Mago.baston = jugadores[yo()].baston


func nuevo_id() -> int:
	_ultimo_id += 1
	return _ultimo_id


func _solo() -> void:
	jugadores = {1: {"nombre": _mi_nombre(), "aspecto": 0, "gemas": Experimentos.gemas_mias(), "baston": Mago.baston, "ropa": Mochila.ropa()}}


func _mi_nombre() -> String:
	return str(steam.call("getPersonaName")) if steam != null else "Mago"


# --- Abrir, unirse, salir ----------------------------------------------------

func abrir(aca := false) -> void:
	salir()
	if steam != null and not aca:
		for i in LARGO:
			codigo += LETRAS[randi() % LETRAS.length()]
		_decir("Abriendo la partida…")
		steam.call("createLobby", _de_steam("LOBBY_TYPE_PUBLIC"), MAXIMO)
		return
	var par := ENetMultiplayerPeer.new()
	if aca:
		par.set_bind_ip("127.0.0.1")
	if par.create_server(PUERTO, MAXIMO - 1) != OK:
		_decir("No se pudo abrir: el puerto %d está en uso" % PUERTO)
		return
	_abierta_con(par)


func _abierta_con(par: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = par
	activa = true
	abierta = true
	_solo()
	_contar()


## Con un código va por Steam; con una dirección, directo.
func unirse(donde: String) -> void:
	salir()
	var limpio := donde.strip_edges()
	if steam != null and limpio.length() == LARGO and not "." in limpio:
		_busca = limpio.to_upper()
		_decir("Buscando la partida %s…" % _busca)
		var igual := _de_steam("LOBBY_COMPARISON_EQUAL")
		steam.call("addRequestLobbyListStringFilter", "code", _busca, igual)
		steam.call("addRequestLobbyListStringFilter", "game", JUEGO, igual)
		steam.call("addRequestLobbyListDistanceFilter", _de_steam("LOBBY_DISTANCE_FILTER_WORLDWIDE"))
		steam.call("requestLobbyList")
		return
	if not "." in limpio:
		_decir("El código tiene %d letras" % LARGO if steam != null else "Sin Steam hace falta una IP")
		return
	var par := ENetMultiplayerPeer.new()
	if par.create_client(limpio, PUERTO) != OK:
		_decir("No se pudo conectar a %s" % limpio)
		return
	_entrar_con(par)


func _entrar_con(par: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = par
	activa = true
	abierta = false
	_decir("Conectando…")


func salir() -> void:
	_busca = ""
	if steam != null and _sala != 0:
		steam.call("leaveLobby", _sala)
		steam.call("clearRichPresence")
	_sala = 0
	codigo = ""
	if not activa:
		return
	var habia := jugadores.size() > 1 or not abierta
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	activa = false
	abierta = false
	_solo()
	_decir("Jugando solo")
	if habia:
		_recargar()


func _cortar(motivo: String) -> void:
	salir()
	_decir(motivo)


func _decir(que: String) -> void:
	estado = que
	print("Partida: ", que)  # queda en user://logs, por si a alguien le falla
	cambio.emit()


func _contar() -> void:
	var n := jugadores.size()
	_decir("Esperando a tu amigo" if n == 1 else "%d magos en la partida" % n)


# --- Entradas y salidas ------------------------------------------------------

func _al_conectar() -> void:
	_hola.rpc_id(1, MENSAJES, _mi_nombre(), Experimentos.gemas_mias(), Mago.baston, Mochila.ropa())


@rpc("any_peer", "call_remote", "reliable")
func _hola(version: String, nombre := "", gemas := [], baston := 1, ropa := []) -> void:
	if not abierta:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != MENSAJES:
		_rechazo.rpc_id(id, "Tienen versiones distintas: el que abrió tiene la %s" % MENSAJES)
		return
	var usados := jugadores.values().map(func(d: Dictionary) -> int: return d.aspecto)
	var aspecto := 0
	while aspecto in usados:
		aspecto += 1
	jugadores[id] = {"nombre": nombre.left(24), "aspecto": aspecto, "gemas": gemas, "baston": clampi(baston, -1, Baston.LISTA.size() - 1), "ropa": ropa}
	_repartir(true)
	_arrancar.rpc(jugadores, Experimentos.foto())
	_contar()


@rpc("authority", "call_remote", "reliable")
func _rechazo(motivo: String) -> void:
	_cortar.call_deferred(motivo)


## Todos arrancan de la misma arena: no hace falta contarle al que llega lo que pasó antes.
@rpc("authority", "call_local", "reliable")
func _arrancar(quienes: Dictionary, cual: Array) -> void:
	jugadores = quienes
	rama = cual
	_lo_mio()
	_contar()
	_recargar()


## El nivel de cero, con la misma rama y las mismas opciones. En línea lo decide el que abrió, y es para todos.
func reiniciar() -> void:
	if activa and manda():
		_reiniciar.rpc()
	elif manda():
		_recargar()


@rpc("authority", "call_local", "reliable")
func _reiniciar() -> void:
	_recargar()


func _recargar() -> void:
	Engine.time_scale = 1.0
	_ultimo_id = 100
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")


func _al_irse(id: int) -> void:
	if not abierta or not jugadores.has(id):
		return
	_se_fue.rpc(id)


@rpc("authority", "call_local", "reliable")
func _se_fue(id: int) -> void:
	jugadores.erase(id)
	if _hay_juego():
		Juego.actual.quitar_mago(id)
	_contar()


# --- Mensajes ----------------------------------------------------------------

func _hay_juego() -> bool:
	return is_instance_valid(Juego.actual) and Juego.actual.is_inside_tree()


## Algo que hizo mi mago: lo ven los demás.
func contar(que: String, datos: Array) -> void:
	if activa and jugadores.size() > 1:
		if abierta:
			_suceso.rpc(yo(), que, datos)
		else:
			_suceso.rpc_id(1, yo(), que, datos)


## Algo que pasó en el mundo: lo dice el que manda, y lo ven todos, él incluido.
func mundo(que: String, datos: Array) -> void:
	if not manda():
		return
	if activa and jugadores.size() > 1:
		_mundo.rpc(que, datos)
	Juego.actual.pasar(que, datos)


@rpc("authority", "call_remote", "reliable")
func _mundo(que: String, datos: Array) -> void:
	if que == "rama":
		rama = datos
	if _hay_juego():
		Juego.actual.pasar(que, datos)


## El que manda les reenvía a los demás lo que cuenta cada uno.
func _vale(quien: int) -> bool:
	var de := multiplayer.get_remote_sender_id()
	return jugadores.has(quien) and quien != yo() and (de == quien or de == 1)


@rpc("any_peer", "call_remote", "reliable")
func _suceso(quien: int, que: String, datos: Array) -> void:
	if not _vale(quien):
		return
	if abierta:
		for id: int in jugadores:
			if id != quien and id != 1:
				_suceso.rpc_id(id, quien, que, datos)
	if _hay_juego() and Juego.actual.magos.has(quien):
		Juego.actual.magos[quien].suceso(que, datos)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _mago(quien: int, datos: Array) -> void:
	if not _vale(quien):
		return
	if abierta:
		for id: int in jugadores:
			if id != quien and id != 1:
				_mago.rpc_id(id, quien, datos)
	if _hay_juego() and Juego.actual.magos.has(quien):
		Juego.actual.magos[quien].recibir_estado(datos)


@rpc("authority", "call_remote", "unreliable_ordered")
func _cosas(dummies: PackedFloat32Array, ids: PackedInt32Array, lugares: PackedFloat32Array) -> void:
	if _hay_juego():
		Juego.actual.recibir_mundo(dummies, ids, lugares)


func _physics_process(_delta: float) -> void:
	_paso += 1
	if not activa or jugadores.size() < 2 or _paso % CADA != 0 or not _hay_juego():
		return
	var j := Juego.actual
	var mio := j.mago.estado()
	if not abierta:
		_mago.rpc_id(1, yo(), mio)
		return
	_mago.rpc(1, mio)
	var tandas := j.foto_mundo(_paso % 60 == 0)
	for t: Array in tandas:
		_cosas.rpc(t[0], t[1], t[2])


# --- Steam -------------------------------------------------------------------

## Sin nombrar sus clases: si el complemento no carga, el juego anda igual por IP.
func _prender_steam() -> void:
	if not Engine.has_singleton("Steam"):
		nota_steam = "No cargó el complemento de Steam"
		return
	var api := Engine.get_singleton("Steam")
	var r: Dictionary = api.call("steamInitEx")
	if int(r.get("status", 1)) != 0:
		nota_steam = "Abrí Steam y volvé a abrir el juego"
		return
	steam = api
	nota_steam = ""
	print("Steam listo")
	_solo()
	api.connect("lobby_created", _sala_creada)
	api.connect("lobby_joined", _sala_lista)
	api.connect("lobby_match_list", _salas_encontradas)
	api.connect("join_requested", func(donde: Variant, _amigo: int) -> void: _a_la_sala(donde if donde is int else _sala_en(str(donde))))
	# Si Steam abrió el juego para entrar a una sala, se entra de una.
	_a_la_sala(_sala_en(" ".join(OS.get_cmdline_args())))


func _de_steam(constante: String) -> int:
	return ClassDB.class_get_integer_constant("Steam", constante)


func _sala_creada(resultado: int, sala: int) -> void:
	if resultado != 1:
		codigo = ""
		_decir("Steam no pudo abrir la partida (%d)" % resultado)
		return
	_sala = sala
	steam.call("setLobbyData", sala, "host_steam_id", str(steam.call("getSteamID")))
	steam.call("setLobbyData", sala, "code", codigo)
	steam.call("setLobbyData", sala, "game", JUEGO)
	steam.call("setLobbyJoinable", sala, true)
	steam.call("setRichPresence", "connect", "+connect_lobby %d" % sala)
	var par: Object = ClassDB.instantiate("SteamMultiplayerPeer")
	par.call("create_host", 0)
	_abierta_con(par)


func _salas_encontradas(salas: Array) -> void:
	if _busca == "":
		return
	var cual := _busca
	_busca = ""
	if salas.is_empty():
		_decir("No hay ninguna partida con el código %s" % cual)
	else:
		_a_la_sala(int(salas[0]))


func _a_la_sala(sala: int) -> void:
	if steam == null or sala == 0:
		return
	salir()
	_decir("Entrando a la partida…")
	steam.call("joinLobby", sala)


func _sala_lista(sala: int, _permisos: int, _cerrada: bool, respuesta: int) -> void:
	if abierta or sala == _sala:  # el que abre también «entra» a su sala
		return
	if respuesta != 1:
		_decir("No se pudo entrar a la partida (%d)" % respuesta)
		return
	_sala = sala
	var duenio := int(str(steam.call("getLobbyData", sala, "host_steam_id")))
	if duenio == 0 or duenio == int(steam.call("getSteamID")):
		_decir("Esa sala no es de este juego")
		return
	var par: Object = ClassDB.instantiate("SteamMultiplayerPeer")
	par.call("create_client", duenio, 0)
	_entrar_con(par)


## El número de sala en un texto como «+connect_lobby 12345».
func _sala_en(texto: String) -> int:
	var p := texto.split(" ", false)
	for i in p.size() - 1:
		if p[i] == "+connect_lobby":
			return int(p[i + 1])
	return 0
