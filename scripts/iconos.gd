class_name Iconos
extends Node
## Le saca una foto a cada ítem para la cuadrícula, y hace girar en su lugar al que tenés bajo el mouse.

const PUNTO := 96  # píxeles por casillero
const AIRE := 1.5  # cuánto más grande es la imagen del que gira, para que no se corte al ponerse de costado

var _fotos := {}
var _vitrina: SubViewport
var _en_vitrina := ""
var _gira: Node3D
var _quien := Vector2.INF


func foto(tipo: String) -> Texture2D:
	if not _fotos.has(tipo):
		var sv := _cuarto(tipo, 1.0)
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		_fotos[tipo] = sv.get_texture()
		var t := sv.create_tween()
		for espera: float in [0.5, 1.5]:  # recién abierto el juego puede salir vacía: la saca de nuevo
			t.tween_interval(espera)
			t.tween_callback(sv.set_update_mode.bind(SubViewport.UPDATE_ONCE))
	return _fotos[tipo]


## Lo dibuja centrado en `r`, sin deformar. El que gira sale del mismo tamaño que la foto y arranca
## en la misma pose, así no salta. Gira uno solo a la vez.
func dibujar(lienzo: CanvasItem, tipo: String, r: Rect2, gira := false, alfa := 1.0) -> void:
	var tam := Vector2(Items.tamano(tipo))
	tam *= minf(r.size.x / tam.x, r.size.y / tam.y)
	var cual := foto(tipo)
	if gira:
		cual = _girando(tipo, r.position)
		tam *= AIRE
	lienzo.draw_texture_rect(cual, Rect2(r.get_center() - tam / 2.0, tam), false, Color(1, 1, 1, alfa))


func _girando(tipo: String, quien: Vector2) -> Texture2D:
	if tipo != _en_vitrina:
		if _vitrina != null:
			_vitrina.queue_free()
		_en_vitrina = tipo
		_vitrina = _cuarto(tipo, AIRE)
		_vitrina.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_gira = _vitrina.get_meta("cosa")
	if quien != _quien:
		_quien = quien
		_gira.rotation.y = 0.0
	return _vitrina.get_texture()


## Nadie bajo el mouse: la próxima vez arranca de nuevo.
func quieto() -> void:
	_quien = Vector2.INF


func _process(delta: float) -> void:
	if is_instance_valid(_gira):
		_gira.rotation.y += delta * 1.6


func _cuarto(tipo: String, aire: float) -> SubViewport:
	var sv := SubViewport.new()
	var tam := Vector2i(Vector2(Items.tamano(tipo) * PUNTO) * aire)
	sv.size = tam
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	add_child(sv)
	var cosa := Node3D.new()
	var m := Items.modelo(tipo)
	cosa.add_child(m)
	sv.add_child(cosa)
	var caja := Iconos.medir(cosa)
	m.position -= caja.get_center()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 1.0)
	e.ambient_light_energy = 0.7
	var w := WorldEnvironment.new()
	w.environment = e
	sv.add_child(w)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, -35, 0)
	sol.light_energy = 1.3
	sv.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(caja.size.y + caja.size.z * 0.35, caja.size.x * tam.y / tam.x) * 1.18 * aire
	sv.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.2, 4.0), Vector3.ZERO)
	sv.set_meta("cosa", cosa)
	return sv


static func medir(n: Node3D) -> AABB:
	var res := AABB()
	var primera := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = m
		while p != n:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var c := t * m.get_aabb()
		res = c if primera else res.merge(c)
		primera = false
	return res
