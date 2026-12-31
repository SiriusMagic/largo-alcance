class_name Nado
extends RefCounted
## El agua honda: en tierra, semisumergido (asoman la cabeza y el arma) o sumergido.
## Semisumergido se te ve y se te oye menos, y se puede apuntar y disparar. Sumergido no te ven ni te oyen, pero solo se nada y el aire se acaba.
## Si disparas con silenciador y te sumerges antes de VENTANA, los guardias se quedan con la orilla como último sitio y sospechan, sin dar la alarma.

enum { TIERRA, SEMI, SUMERGIDO }

const NADA_DESDE := 1.25                  ## metros de agua donde ya no haces pie
const CUBRE_DESDE := 0.95                 ## con esto, agachado ya estás semisumergido
const ASOMA := 0.17                       ## los ojos sobre el agua
const HONDO_OJOS := 0.55                  ## y debajo de ella
const QUIETO := 1.1                       ## m/s: hasta aquí no chapoteas
const RAPIDO := 2.6
const BUCEA := 1.9
const RUIDO_LENTO := Vector2(3.0, 5.0)    ## metros a los que se te oye
const RUIDO_CHAPOTEO := Vector2(14.0, 20.0)
const BONO := Vector2(0.45, 0.60)         ## camuflaje: a la luz y a oscuras
const TE_VEN_ABAJO := 3.0                 ## metros
const DURA_EL_AIRE := 30.0
const RECUPERA := 10.0
const VENTANA := 1.5
const DURAN_ENGANADOS := 14.0
## Lo que no se puede hacer con la cabeza bajo el agua
const NO_ABAJO: Array[StringName] = [&"fuego", &"fuego_izq", &"mira", &"mira_caja", &"telemetro", &"telemetro_caja", &"recargar", &"recargar_valle", &"municion", &"granada", &"bengala",
	&"rapido", &"rapido_mas", &"botiquin", &"jeringa", &"placas", &"motivo_0", &"motivo_1", &"radio", &"mochila", &"minimapa", &"llenar", &"registrar", &"disparar", &"cambiar", &"arma_1", &"arma_2", &"pistola",
	&"ordenes", &"senas", &"trato", &"curar", &"gafas", &"laser", &"selector", &"carrera", &"armamento", &"filo", &"arrastrar", &"puerta", &"vehiculo", &"dron"]

var juego: Principal
var estado := TIERRA
var aire := 1.0                           ## lo que queda, de 0 a 1
var hondo := 0.0                          ## metros de agua donde estás
var nivel := -INF                         ## a qué altura está el agua ahí
var rapidez_oida := 0.0                   ## metros a los que se te oye por el agua
var ventana := 0.0                        ## segundos para sumergirte después de un tiro con silenciador
var enganados := 0.0                      ## segundos que les queda creer que tiraste desde la orilla
var creen := Vector3.INF
var _quiere_abajo := false
var _aviso_aire := false
var _reloj_brazada := 0.0
var _anillo := 0.0
var _velo := ColorRect.new()
var _filtro := -1
var _moja := 0.0                          ## el agua que te corre por los ojos al salir


func _init(j: Principal) -> void:
	juego = j


func colocar(pantalla: CanvasLayer, debajo_de: Node) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/bajo_el_agua.gdshader")
	_velo.material = m
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false
	pantalla.add_child(_velo)
	pantalla.move_child(_velo, debajo_de.get_index())


func en_agua() -> bool:
	return estado != TIERRA


func bajo_el_agua() -> bool:
	return estado == SUMERGIDO


## Sin pie: no hay suelo que valga.
func flota() -> bool:
	return estado != TIERRA


## A qué altura van los pies.
func alto_de_los_pies() -> float:
	var piso := nivel - hondo
	var hunde := 1.75 if estado == SUMERGIDO else 1.35 + 0.02 * sin(juego.clima.tiempo * 1.7)
	return maxf(piso, nivel - hunde)


## A qué altura van los ojos.
func alto_de_los_ojos() -> float:
	return nivel - HONDO_OJOS if estado == SUMERGIDO else nivel + ASOMA + 0.02 * sin(juego.clima.tiempo * 1.7)


## Cuánto se nada con esa palanca.
func tope(fuerza: float, apunta: bool) -> float:
	if estado == SUMERGIDO:
		return BUCEA * fuerza
	var v := QUIETO * fuerza / 0.62 if fuerza < 0.62 else lerpf(QUIETO, RAPIDO, (fuerza - 0.62) / 0.38)
	return minf(v, 0.6) if apunta else v


## Qué parte de la distancia a la que te verían te quita el agua. Más a oscuras.
func bono() -> float:
	return 0.0 if estado == TIERRA else lerpf(BONO.y, BONO.x, smoothstep(0.10, 0.75, juego.exposicion.luz))


func puede(id: StringName) -> bool:
	if estado != SUMERGIDO or not (id in NO_ABAJO or String(id).begins_with("arma_")):
		return true
	juego.hud.avisar("Bajo el agua solo puedes nadar", Hud.AMBAR, 1.6)
	return false


func se_puede_sumergir() -> bool:
	return estado != TIERRA and hondo >= CUBRE_DESDE


## El botón: baja o sale a respirar.
func alternar() -> void:
	if estado == SUMERGIDO:
		_quiere_abajo = false
	elif se_puede_sumergir():
		if aire < 0.12:
			juego.hud.avisar("Toma aire primero", Hud.AMBAR, 1.6)
			return
		_quiere_abajo = true


func avanzar(delta: float) -> void:
	var j := juego.jugador
	var p := j.global_position
	nivel = juego.mundo.nivel_del_agua(p.x, p.z)
	hondo = maxf(0.0, nivel - juego.mundo.altura(p.x, p.z)) if nivel != -INF else 0.0
	var antes := estado
	estado = _cual(p)
	if estado == TIERRA:
		_quiere_abajo = false
	if antes != estado:
		_cambio(antes)
	elif estado != TIERRA and j.postura != Jugador.Postura.AGACHADO and (hondo >= NADA_DESDE or estado == SUMERGIDO):
		j.postura = Jugador.Postura.AGACHADO
	_respirar(delta)
	_oirse(delta)
	_enganar(delta)
	_moja = maxf(0.0, _moja - delta / 1.1)
	_ver(delta)


func _cual(p: Vector3) -> int:
	if hondo < CUBRE_DESDE or juego.jugador.a_bordo != null or p.y > nivel - (0.25 if estado == TIERRA else -0.10):
		return TIERRA
	if _quiere_abajo:
		return SUMERGIDO
	if hondo >= NADA_DESDE or juego.jugador.postura != Jugador.Postura.DE_PIE:
		return SEMI
	return TIERRA


func _cambio(antes: int) -> void:
	var j := juego.jugador
	if estado != TIERRA:
		j.postura = Jugador.Postura.AGACHADO
		j.saltando = false
		juego.hud.carrera = false
	match estado:
		SUMERGIDO:
			if j.con_lente():
				juego._cambiar_vista(Jugador.Vista.VALLE)
			juego.apuntar(false)
			juego.cancelar_recarga()
			if juego.linterna_puesta:
				juego.alternar_linterna()
			juego.sonar(&"zambullida", -13.0, 0.95)
			_onda(1.0)
			_aviso_aire = false
			if ventana > 0.0:
				_se_la_creen()
		SEMI:
			juego.sonar(&"brazada", -14.0 if antes == SUMERGIDO else -10.0, 1.05)
			_onda(0.7)
			if antes == SUMERGIDO:
				_moja = 1.0
		TIERRA:
			if hondo < NADA_DESDE:
				juego.sonar(&"brazada", -12.0, 0.85)
	if (antes == SUMERGIDO) != (estado == SUMERGIDO):
		_aire_de_afuera()


func _respirar(delta: float) -> void:
	if estado == SUMERGIDO:
		var v := Vector2(juego.jugador.velocity.x, juego.jugador.velocity.z).length()
		aire = maxf(0.0, aire - delta / DURA_EL_AIRE * (0.85 + 0.25 * v / BUCEA))
		if aire < 0.22 and not _aviso_aire:
			_aviso_aire = true
			juego.hud.avisar("Te falta aire: sal a respirar", Hud.LED, 3.0)
		if aire <= 0.0:
			_quiere_abajo = false
			juego.hud.avisar("Sin aire: saliste de golpe", Hud.LED, 3.0)
			juego.sonar(&"zambullida", -5.0, 1.15)
			rapidez_oida = 16.0
		return
	aire = minf(1.0, aire + delta / RECUPERA)


## Lo que se te oye por el agua: sube enseguida y baja en un segundo.
func _oirse(delta: float) -> void:
	var vida := juego.vida
	if estado == TIERRA:
		vida.por_el_agua = -1.0
		rapidez_oida = 0.0
		return
	var v := Vector2(juego.jugador.velocity.x, juego.jugador.velocity.z).length()
	var suena := 0.0
	if estado == SEMI:
		suena = lerpf(RUIDO_LENTO.x, RUIDO_LENTO.y, clampf(v / QUIETO, 0.0, 1.0)) if v <= QUIETO * 1.08 else lerpf(RUIDO_CHAPOTEO.x, RUIDO_CHAPOTEO.y, clampf((v - QUIETO) / (RAPIDO - QUIETO), 0.0, 1.0))
	rapidez_oida = suena if suena > rapidez_oida or estado == SUMERGIDO else move_toward(rapidez_oida, suena, delta * 14.0)
	vida.por_el_agua = rapidez_oida
	vida.humedad = minf(1.0, vida.humedad + delta / 12.0)
	_reloj_brazada -= delta * (0.4 + v)
	_anillo -= delta
	if estado == SEMI and v > 0.25 and _reloj_brazada <= 0.0:
		_reloj_brazada = 1.9
		juego.sonar(&"brazada", -27.0 if v <= QUIETO * 1.08 else -12.0, randf_range(0.9, 1.12))
		_onda(0.35 if v <= QUIETO * 1.08 else 0.8)


# --- Disparar y desaparecer ---------------------------------------------------------------------

## Acabas de disparar. Con silenciador y desde el agua, tienes VENTANA para sumergirte.
func disparaste(con_supresor: bool) -> void:
	if estado != SEMI or not con_supresor:
		return
	ventana = VENTANA
	creen = orilla_cerca(juego.jugador.global_position)
	juego.jugador.en_duda = true


func _enganar(delta: float) -> void:
	if ventana > 0.0:
		ventana -= delta
		if ventana <= 0.0 and enganados <= 0.0:
			# No te sumergiste a tiempo: los que ya te tenían, te ven
			juego.jugador.en_duda = false
			creen = Vector3.INF
	if enganados > 0.0:
		enganados -= delta
		if enganados <= 0.0:
			creen = Vector3.INF


func _se_la_creen() -> void:
	ventana = 0.0
	enganados = DURAN_ENGANADOS
	juego.jugador.en_duda = false
	var alguno := false
	for g in juego.patrullas.guardias:
		if g is Vecino or not g.en_pie or g.a_bordo != null or g.estado in [Guardia.Estado.ALERTA, Guardia.Estado.HUYE]:
			continue
		if g.sospecha > 35.0 or g.estado != Guardia.Estado.PATRULLA:
			g.sospechar_de(lo_que_creen(g.global_position), 60.0)
			alguno = true
	if alguno:
		juego.hud.avisar("Te perdieron: buscan en la orilla", Colores.VERDE, 3.0)


## Dónde cree que está el tirador quien anda por `p`: el que tiene cerca el vidrio roto mira el vidrio; los demás, la orilla.
func lo_que_creen(p: Vector3) -> Vector3:
	var roto := juego.encargo.donde_se_rompio() if juego.encargo != null else Vector3.INF
	if roto != Vector3.INF and roto.distance_to(p) < 34.0:
		return roto
	return creen


## Mientras dura el engaño nadie sabe de verdad dónde estás.
func engana() -> bool:
	return creen != Vector3.INF and (ventana > 0.0 or enganados > 0.0)


## El borde del agua más cercano.
func orilla_cerca(p: Vector3) -> Vector3:
	var m := juego.mundo
	for lejos in range(2, 60, 2):
		for k in 16:
			var q := Vector2(p.x, p.z) + Vector2.from_angle(TAU * k / 16.0) * lejos
			var y := m.altura(q.x, q.y)
			if y > nivel - 0.10:
				return Vector3(q.x, y, q.y)
	return p


# --- Cómo se ve y se oye --------------------------------------------------------------------------

## La luz de afuera o la del fondo. Se llama también cada vez que cambia la hora, porque la hora pisa la niebla.
func _aire_de_afuera() -> void:
	juego.poner_hora(juego.campana.hora())
	var bus := 0
	if _filtro < 0:
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = 520.0
		f.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(bus, f, 0)
		_filtro = 0
	AudioServer.set_bus_effect_enabled(bus, _filtro, estado == SUMERGIDO)


## Turbia y verde: se ve a unos pocos metros.
func enturbiar(e: Environment) -> void:
	if estado != SUMERGIDO:
		return
	var luz := clampf(e.ambient_light_energy, 0.0, 1.0)
	e.fog_light_color = Color("0b1512").lerp(Color("4d5a34"), smoothstep(0.35, 0.9, luz))
	e.fog_density = 0.17
	e.fog_sky_affect = 1.0


func soltar() -> void:
	if _filtro >= 0 and AudioServer.get_bus_effect_count(0) > 0:
		AudioServer.remove_bus_effect(0, _filtro)
	_filtro = -1


func _ver(_delta: float) -> void:
	_velo.visible = (estado == SUMERGIDO or _moja > 0.0) and not juego.en_escena() and not juego.por_el_dron()
	if not _velo.visible:
		return
	var m := _velo.material as ShaderMaterial
	m.set_shader_parameter("abajo", 1.0 if estado == SUMERGIDO else 0.0)
	m.set_shader_parameter("moja", _moja)
	m.set_shader_parameter("ahogo", smoothstep(0.30, 0.0, aire))
	m.set_shader_parameter("aspecto", _velo.size.x / maxf(_velo.size.y, 1.0))
	m.set_shader_parameter("instante", fposmod(juego.clima.tiempo, 120.0))


static var _malla_onda: ArrayMesh

## Un anillo que se abre sobre el agua.
func _onda(fuerza: float) -> void:
	if _anillo > 0.0 or nivel == -INF:
		return
	_anillo = 0.12
	var p := juego.jugador.global_position
	onda_en(juego, Vector3(p.x, nivel + 0.03, p.z), 0.6 + 1.5 * fuerza, 0.30 * fuerza)


static func onda_en(juego: Principal, donde: Vector3, ancho: float, claro: float) -> void:
	if _malla_onda == null:
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 22:
			var a := Vector2.from_angle(TAU * k / 22.0)
			var b := Vector2.from_angle(TAU * (k + 1) / 22.0)
			for v: Array in [[a * 0.86, 0.0], [a, 1.0], [b, 1.0], [a * 0.86, 0.0], [b, 1.0], [b * 0.86, 0.0]]:
				t.set_color(Color(1, 1, 1, v[1]))
				t.add_vertex(Vector3((v[0] as Vector2).x, 0, (v[0] as Vector2).y))
		_malla_onda = t.commit()
	var nodo := MeshInstance3D.new()
	nodo.mesh = _malla_onda
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.72, 0.80, 0.82, claro * (0.45 if juego.campana.es_noche() else 1.0))
	nodo.material_override = m
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.scale = Vector3.ONE * 0.25
	juego.add_child(nodo)
	nodo.global_position = donde
	var t := nodo.create_tween().set_parallel()
	t.tween_property(nodo, "scale", Vector3.ONE * ancho, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(m, "albedo_color:a", 0.0, 1.3)
	t.chain().tween_callback(nodo.queue_free)


## Una bala que cae al agua: una columna de gotas y su onda. Devuelve por dónde entró.
static func salpicar(juego: Principal, desde: Vector3, punto: Vector3, alto: float) -> Vector3:
	var t := inverse_lerp(desde.y, punto.y, alto)
	var p := desde.lerp(punto, clampf(t, 0.0, 1.0)) if desde.y > alto else Vector3(punto.x, alto, punto.z)
	for i in 4:
		juego._bola(p + Vector3(randf_range(-0.12, 0.12), 0.15 + i * 0.22, randf_range(-0.12, 0.12)), 0.20 + 0.05 * i, Color(0.80, 0.86, 0.88, 0.60), 0.6, 0.8)
	onda_en(juego, p + Vector3(0, 0.03, 0), 2.2, 0.5)
	return p


## Lo que dice la franja de camuflaje.
func texto() -> String:
	match estado:
		SEMI:
			return "SEMISUMERGIDO"
		SUMERGIDO:
			return "SUMERGIDO"
	return ""
