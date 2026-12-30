class_name VistaMira
extends Control
## Cómo se ve la mira al apuntar: el lente al centro, el tubo con sus torretas y, alrededor, el mundo a simple vista.
## Es solo el aspecto: no toca hacia dónde apunta el rifle ni hacia dónde sale la bala.

const NORMAL := 0.57            ## diámetro del lente, en partes del alto de la pantalla
const APOYADO := 0.62           ## acostado y con bípode
const CERCA := 0.72             ## aguantando el aire
const ALTURA := 0.565           ## dónde queda el centro, de arriba a abajo
const SOBRA := 1.25             ## la vista de afuera se dibuja más ancha, para correrla al girar sin rehacerla
const TARDA_LIMPIAR := 1.5
const SUCIO := 0.20             ## desde aquí sale el botón de limpiar

var juego: Principal
var ojo := Vector2.ZERO         ## cuánto se corre la sombra, de -1 a 1
var radio := NORMAL             ## diámetro de ahora
var gotas := 0.0
var vaho := 0.0
var polvo := 0.0
var limpiando := -1.0           ## segundos que lleva; -1 = no

var _afuera := SubViewport.new()
var _camara := Camera3D.new()
var _fondo := ColorRect.new()
var _tubo := TextureRect.new()
var _lente := ColorRect.new()
var _tomada := Vector2.ZERO     ## hacia dónde miraba cuando se tomó la imagen
var _cuadro := 0
var _hay := false
var _iba := Vector2.ZERO
var _puesta := &""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_afuera.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_afuera.msaa_3d = Viewport.MSAA_DISABLED
	_afuera.positional_shadow_atlas_size = 0
	add_child(_afuera)
	_camara.projection = Camera3D.PROJECTION_FRUSTUM
	_camara.far = 3500.0
	_afuera.add_child(_camara)
	_camara.make_current()
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/vista_mira.gdshader")
	m.set_shader_parameter("afuera", _afuera.get_texture())
	m.set_shader_parameter("sobra", SOBRA)
	_fondo.material = m
	_fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fondo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fondo)
	_tubo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tubo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_tubo)
	# El lente mojado va debajo de los visores nocturnos: es lo primero que atraviesa la luz
	var l := ShaderMaterial.new()
	l.shader = preload("res://juego/lente.gdshader")
	_lente.material = l
	_lente.mouse_filter = MOUSE_FILTER_IGNORE
	_lente.visible = false


## Pone los dos dibujos en su sitio entre las capas de la pantalla.
func colocar(pantalla: CanvasLayer) -> void:
	pantalla.add_child(self)
	pantalla.move_child(self, pantalla.get_node("Hud").get_index())
	pantalla.add_child(_lente)
	pantalla.move_child(_lente, pantalla.get_node("Copia").get_index())


func en_uso() -> bool:
	return juego.jugador.vista == Jugador.Vista.MIRA


func centro() -> Vector2:
	return Vector2(size.x * 0.5, size.y * ALTURA)


func sucio() -> float:
	return maxf(gotas, maxf(vaho, polvo))


func limpiar() -> void:
	if limpiando < 0.0:
		limpiando = 0.0


## La lluvia, el aliento y la arena sobre el lente. Con la mira tapada o bajo techo se ensucia menos.
func ensuciar(delta: float) -> void:
	var j := juego.jugador
	var mirando := en_uso()
	var abierto := juego.cobertura(j.global_position)
	var malla := 0.55 if not juego.inventario.malla.objetos.is_empty() else 1.0
	var agua := juego.clima.agua() * abierto
	if agua > 0.0:
		gotas = minf(1.0, gotas + delta * agua * malla / (38.0 if mirando else 110.0))
	else:
		gotas = maxf(0.0, gotas - delta / 150.0)
	# Con frío o humedad, el aliento empaña mientras tienes el ojo puesto. Aguantando el aire no sube
	var humedo := juego.mundo.selva != null or juego.clima.lluvia != Clima.Lluvia.NADA or juego.clima.grados < 10
	if mirando and humedo and not juego.vida.aguantando:
		vaho = minf(1.0, vaho + delta / 55.0)
	elif not mirando:
		vaho = maxf(0.0, vaho - delta / 14.0)
	polvo = minf(1.0, polvo + delta * juego.clima.arena() * abierto * malla / (45.0 if mirando else 120.0))
	if limpiando >= 0.0:
		limpiando += delta
		if limpiando >= TARDA_LIMPIAR or not mirando:
			if limpiando >= TARDA_LIMPIAR:
				gotas = 0.0
				vaho = 0.0
				polvo = 0.0
			limpiando = -1.0


## Cuánto se abre el lente: normal, apoyado en el bípode o con el aire aguantado.
func _meta() -> float:
	if juego.vida.aguantando:
		return CERCA
	return APOYADO if juego.jugador.postura == Jugador.Postura.ACOSTADO and juego.inventario.puesto.bipode != &"" else NORMAL


func _process(delta: float) -> void:
	var usar := en_uso()
	var j := juego.jugador
	var mira := Vector2(j.guinada, j.cabeceo + j.golpe_retroceso)
	if not usar:
		visible = false
		_lente.visible = false
		_hay = false
		_afuera.render_target_update_mode = SubViewport.UPDATE_DISABLED
		ojo = Vector2(0.0, 0.35)          # al encarar, el ojo todavía no está centrado
		radio = NORMAL
		_iba = mira
		return
	visible = true
	radio = lerpf(radio, _meta(), 1.0 - exp(-7.0 * delta))
	_mover_sombra(mira, delta)
	_ver_afuera(mira)
	var r := juego.hud.radio_vivo()
	var c := centro()
	var zoom := clampf((j.zoom() - 6.0) / 34.0, 0.0, 1.0)
	var m := _fondo.material as ShaderMaterial
	m.set_shader_parameter("pantalla", size)
	m.set_shader_parameter("centro", c)
	m.set_shader_parameter("radio", r)
	m.set_shader_parameter("hay_afuera", 1.0 if _hay else 0.0)
	m.set_shader_parameter("ojo", ojo * (0.05 + 0.10 * zoom))
	m.set_shader_parameter("libre", clampf(0.88 - 0.12 * zoom - 0.12 * ojo.length(), 0.5, 0.9))
	var arena := juego.clima.arena()
	m.set_shader_parameter("arena", arena * 0.34)
	m.set_shader_parameter("llueve", juego.clima.agua() * juego.cobertura(j.global_position))
	# Con las gafas del casco se ve en fósforo también por fuera del tubo; con el visor de mira, solo por dentro
	var casco := juego.nocturna and juego.inventario.clip.objetos.is_empty() and juego.fuente_nocturna() != null
	m.set_shader_parameter("ganancia", (juego.fuente_nocturna().dato("ganancia") as float) if casco else 0.0)
	if casco:
		var f: Color = juego.fuente_nocturna().dato("fosforo")
		m.set_shader_parameter("fosforo", Vector3(f.r, f.g, f.b))
	_dibujar_tubo(c, r, casco)
	_ver_lente(c, r)


## La sombra se queda atrás cuando giras, salta con el retroceso y vuelve sola al centro.
func _mover_sombra(mira: Vector2, delta: float) -> void:
	var va := Vector2(angle_difference(_iba.x, mira.x), mira.y - _iba.y)
	_iba = mira
	var campo := juego.jugador.campo()
	# De cuántos anchos de lente por segundo va el giro
	var rapidez := va / maxf(campo * radio, 0.0001) / maxf(delta, 0.001)
	var meta := Vector2(rapidez.x, rapidez.y) * 0.55
	meta.y += juego.jugador.golpe_retroceso / campo * 5.0
	var t := juego.clima.tiempo
	meta += Vector2(sin(t * 0.9), sin(t * 1.3 + 1.0)) * (0.02 if juego.vida.aguantando else 0.07) * (0.5 if juego.campana.personaje == &"francotirador" else 1.0)
	ojo = ojo.lerp(meta.limit_length(1.0), 1.0 - exp(-(11.0 if meta.length() > ojo.length() else 4.5) * delta))


## Baja y Media: una imagen al 25 % al encarar, y otra solo si giras mucho. Alta: al 35 %, cada tres cuadros.
func _ver_afuera(mira: Vector2) -> void:
	var fina := Ajustes.graficos >= 2
	var alto := deg_to_rad(Jugador.campo_primera())
	var ancho := 2.0 * atan(tan(alto * 0.5) * size.x / size.y)
	var girado := Vector2(angle_difference(_tomada.x, mira.x) / ancho, (mira.y - _tomada.y) / alto)
	_cuadro += 1
	# Lo que sobra a cada lado alcanza para un octavo de pantalla
	var quieta := Ajustes.periferia == 0
	if not _hay or (not quieta and fina and _cuadro % 3 == 0) or absf(girado.x) > 0.11 or absf(girado.y) > 0.11:
		var parte := 0.35 if fina else 0.25
		var medida := Vector2i((size * parte * SOBRA).round())
		if _afuera.size != medida:
			_afuera.size = medida
		var j := juego.jugador
		_camara.environment = (juego.get_node("Ambiente") as WorldEnvironment).environment
		var cerca := 0.25
		var h := 2.0 * cerca * tan(alto * 0.5)
		_camara.set_frustum(h * SOBRA, Vector2(0, j.desvio * h), cerca, 3500.0)
		_camara.global_transform = Transform3D(Basis.from_euler(Vector3(mira.y, mira.x, 0)), j.ojos())
		_afuera.render_target_update_mode = SubViewport.UPDATE_ONCE
		_tomada = mira
		_hay = true
		girado = Vector2.ZERO
	(_fondo.material as ShaderMaterial).set_shader_parameter("corre", Vector2(-girado.x, -girado.y))


func _dibujar_tubo(c: Vector2, r: float, casco: bool) -> void:
	var o := juego.inventario.puesto
	var cual := o.mira if o.mira != &"" else &"mira_525"
	if cual != _puesta:
		_puesta = cual
		_tubo.texture = load("res://pantallas/tubo_%s.png" % cual)
	_tubo.size = Vector2.ONE * r * 4.0
	_tubo.position = c - _tubo.size * 0.5
	# De noche el metal casi no se ve
	var luz := lerpf(0.16, 1.0, clampf(($"../../Sol" as DirectionalLight3D).light_energy / 0.7, 0.0, 1.0)) * lerpf(0.72, 1.0, juego.clima.luz())
	var color := Color(luz, luz, luz)
	if casco:
		var f: Color = juego.fuente_nocturna().dato("fosforo")
		color = f * 0.75
	color.a = 1.0
	_tubo.self_modulate = color


func _ver_lente(c: Vector2, r: float) -> void:
	_lente.visible = sucio() > 0.02 or limpiando >= 0.0
	if not _lente.visible:
		return
	_lente.size = Vector2.ONE * r * 2.0
	_lente.position = c - Vector2.ONE * r
	var m := _lente.material as ShaderMaterial
	m.set_shader_parameter("gotas", gotas)
	m.set_shader_parameter("vaho", vaho)
	m.set_shader_parameter("polvo", polvo)
	m.set_shader_parameter("pano", -1.0 if limpiando < 0.0 else limpiando / TARDA_LIMPIAR)
	var a := juego.jugador.ambiente_mira().fog_light_color
	m.set_shader_parameter("aire", Vector3(a.r, a.g, a.b))
