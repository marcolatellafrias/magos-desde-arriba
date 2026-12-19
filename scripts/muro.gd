class_name Muro
extends Puesto
## Hielo: una pared que corta el paso y frena lo que vuela. Al que se le arrima, lo enfría hasta
## congelarlo.

var numero := 0  # con cuál la conocen todos
var ancho := 3.0
var _latido := 0.0
var rumbo := Vector3.FORWARD
var aguante := 6.0
var _cuerpo := AnimatableBody3D.new()


func armar() -> void:
	add_to_group("muro")
	rotation.y = atan2(-rumbo.x, -rumbo.z)
	var grueso := 0.7
	var forma := BoxShape3D.new()
	forma.size = Vector3(ancho, 3.0, grueso)
	var col := CollisionShape3D.new()
	col.shape = forma
	col.position.y = 1.5
	_cuerpo.sync_to_physics = false
	_cuerpo.add_child(col)
	add_child(_cuerpo)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.84, 1.0, 0.82)
	mat.albedo_texture = Texturas.dar("piedra")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.45, 0.7)
	mat.emission_energy_multiplier = 0.5
	mat.roughness = 0.15
	var cuantos := maxi(3, int(ancho / 0.6))
	for i in cuantos:
		var h := MeshInstance3D.new()
		h.mesh = Efectos.piedra(i % 7)
		h.material_override = mat
		var alto := 1.5 + 0.9 * absf(sin(i * 2.3))
		h.position = Vector3(lerpf(-ancho / 2.0 + 0.25, ancho / 2.0 - 0.25, float(i) / (cuantos - 1)), alto * 0.45, sin(i * 4.1) * 0.12)
		h.rotation = Vector3(sin(i * 1.7) * 0.12, i * 1.3, sin(i * 2.9) * 0.18)
		h.scale = Vector3(1.0, 0.05, grueso * 1.2)
		add_child(h)
		h.create_tween().tween_property(h, "scale:y", alto * 1.25, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Juego.actual.efectos.brote(Poderes.HIELO, global_position + Vector3.UP * 0.4, 14, 4.0, 0.5, 0.5)
	Juego.actual.sonidos.tocar("hielo", 0.8, -5.0)


func focos() -> Array[Vector3]:
	var lado := global_basis.x
	var res: Array[Vector3] = []
	var n := maxi(1, int(ancho / 2.5))
	for i in n:
		res.append(global_position + lado * ((i + 0.5) / n - 0.5) * ancho)
	return res


## Las explosiones la van rompiendo. Pasa igual en todas las máquinas.
func golpear(donde: Vector3, radio: float, potencia: float) -> void:
	var local := to_local(donde)
	if absf(local.x) < ancho / 2.0 + radio and absf(local.z) < radio + 0.4:
		gastar(potencia)


func gastar(cuanto: float) -> void:
	aguante -= cuanto
	Juego.actual.efectos.brote(Poderes.HIELO, global_position + Vector3.UP, 8, 5.0, 0.5, 0.4)
	if aguante <= 0.0:
		vida = 0.0


func terminar() -> void:
	for f in focos():
		Juego.actual.efectos.brote(Poderes.HIELO, f + Vector3.UP, 18, 6.0, 0.6, 0.6)
	Juego.actual.sonidos.tocar("hielo", 1.3, -4.0)
	queue_free()


## Al que quedó adentro cuando apareció, lo corre.
func _correr(n: Cuerpo) -> bool:
	var local := to_local(n.global_position)
	if absf(local.x) > ancho / 2.0 or absf(local.z) > 0.45:
		return false
	n.empuje = rumbo * 3.0 * (1.0 if local.z < 0.0 else -1.0)
	return true


func _physics_process(delta: float) -> void:
	if Red.manda():
		_latido -= delta
		var toca := _latido <= 0.0
		if toca:
			_latido = 0.5
		for d in Juego.actual.dummies:
			if d.muerto:
				continue
			_correr(d)
			var local := to_local(d.global_position)
			if toca and d.bando == 0 and absf(local.x) < ancho / 2.0 + 0.8 and absf(local.z) < 0.8 + 0.7 * d.talla:
				d.enfriar(0.3 / d.peso)
	var mio := Juego.actual.mago
	if not mio.muerto and _correr(mio):
		mio.destino = mio.global_position
	super(delta)
