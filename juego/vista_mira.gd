class_name VistaMira
extends Control
## Cómo se ve al apuntar con un rifle de precisión: igual que con la carabina, el arma de verdad en la cara y el mundo nítido alrededor.
## La diferencia está en el ocular: por él pasa la vista aumentada, que es la que dibuja la pantalla. Encima van dos capas con un hueco
## en el vidrio: el mundo a simple vista y el arma. Es solo el aspecto: no toca hacia dónde apunta el rifle ni hacia dónde sale la bala.

const NORMAL := 0.44            ## diámetro del lente, en partes del alto de la pantalla
const APOYADO := 0.48           ## acostado y con bípode
const CERCA := 0.56             ## aguantando el aire
const ALTURA := 0.5             ## dónde queda el centro: donde la cruz de siempre
const SOBRA := 1.12             ## la vista de afuera se dibuja un poco más ancha, para correrla al girar sin rehacerla
const SOBRA_QUIETA := 1.25
const TARDA_LIMPIAR := 1.5
const SUCIO := 0.20             ## desde aquí sale el botón de limpiar
const CAPA_ARMA := 1 << 19      ## la del arma y las manos: el mundo de afuera se dibuja sin ellas
const CAPA_ARO := 1 << 18       ## la de la corona: solo la ve la cámara aumentada
## El ocular en el espacio del arma en las manos, su vidrio y desde qué tan estrecho se lo mira
const OCULAR := Vector3(0, 0.088, 0.377)
const VIDRIO := 0.0215
const CAMPO_ARMA := 24.0

var juego: Principal
var ojo := Vector2.ZERO         ## cuánto se corre la sombra, de -1 a 1
var radio := NORMAL             ## diámetro de ahora
var hueco := Vector3.ZERO       ## dónde está el vidrio en la pantalla ahora mismo: x, y, radio
var gotas := 0.0
var vaho := 0.0
var polvo := 0.0
var limpiando := -1.0           ## segundos que lleva; -1 = no

var _afuera := SubViewport.new()
var _camara := Camera3D.new()
var _del_arma := SubViewport.new()
var _camara_arma := Camera3D.new()
var _fondo := ColorRect.new()
var _lente := ColorRect.new()
var _aire := ColorRect.new()      ## el temblor del calor, solo dentro del vidrio
var _copia := BackBufferCopy.new() ## el lente sucio se dibuja sobre lo que ya tembló
var _aro := MeshInstance3D.new()  ## tapa lo aumentado que queda fuera del vidrio: así no se pinta dos veces
var _tomada := Vector2.ZERO     ## hacia dónde miraba cuando se tomó la imagen
var _sobra := SOBRA
var _cuadro := 0
var _hay := false
var _iba := Vector2.ZERO
var lejos := 0.0                ## metros de aire hasta lo que hay en la cruz; cambia con suavidad
var _hasta := 0.0
var _mide := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	for v: Array in [[_afuera, _camara], [_del_arma, _camara_arma]]:
		var vp: SubViewport = v[0]
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.positional_shadow_atlas_size = 0
		vp.msaa_3d = Viewport.MSAA_DISABLED
		add_child(vp)
		var c: Camera3D = v[1]
		c.keep_aspect = Camera3D.KEEP_HEIGHT
		vp.add_child(c)
		c.make_current()
	_camara.near = 0.25
	_camara.far = 3500.0
	_camara.cull_mask = 0xFFFFF & ~(CAPA_ARMA | CAPA_ARO)
	_del_arma.transparent_bg = true
	_del_arma.msaa_3d = Viewport.MSAA_4X
	_camara_arma.near = 0.05
	_camara_arma.far = 8.0
	_camara_arma.cull_mask = CAPA_ARMA
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/vista_mira.gdshader")
	m.set_shader_parameter("afuera", _afuera.get_texture())
	m.set_shader_parameter("arma", _del_arma.get_texture())
	_fondo.material = m
	_fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fondo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fondo)
	# El lente mojado va debajo de los visores nocturnos: es lo primero que atraviesa la luz
	var l := ShaderMaterial.new()
	l.shader = preload("res://juego/lente.gdshader")
	_lente.material = l
	_lente.mouse_filter = MOUSE_FILTER_IGNORE
	_lente.visible = false
	var t := ShaderMaterial.new()
	t.shader = preload("res://juego/vidrio.gdshader")
	_aire.material = t
	_aire.mouse_filter = MOUSE_FILTER_IGNORE
	_aire.visible = false
	_copia.copy_mode = BackBufferCopy.COPY_MODE_RECT
	_copia.visible = false
	_hacer_aro()


## Una corona negra, de 1 a 9 radios, que va pegada al plano cercano de la cámara aumentada.
func _hacer_aro() -> void:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := Vector2.from_angle(TAU * i / 48.0)
		var b := Vector2.from_angle(TAU * (i + 1) / 48.0)
		for p: Vector2 in [a, a * 9.0, b * 9.0, a, b * 9.0, b]:
			t.add_vertex(Vector3(p.x, p.y, 0))
	_aro.mesh = t.commit()
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.albedo_color = Color.BLACK
	negro.cull_mode = BaseMaterial3D.CULL_DISABLED
	negro.disable_fog = true
	_aro.material_override = negro
	_aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aro.extra_cull_margin = 100.0
	_aro.layers = CAPA_ARO


## Pone los dos dibujos en su sitio entre las capas de la pantalla.
func colocar(pantalla: CanvasLayer) -> void:
	pantalla.add_child(self)
	pantalla.move_child(self, pantalla.get_node("Hud").get_index())
	for capa: Node in [_aire, _copia, _lente]:
		pantalla.add_child(capa)
		pantalla.move_child(capa, pantalla.get_node("Copia").get_index())
	juego.jugador.camara_del_lente().add_child(_aro)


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
		vaho = minf(1.0, vaho + delta / (55.0 if not juego.encargo is EnPuesto else 150.0))      # en un puesto fijo se mira mucho rato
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
	return APOYADO if juego.cobijo.apoyado or juego.jugador.postura == Jugador.Postura.ACOSTADO and juego.inventario.puesto.bipode != &"" else NORMAL


## A cuántos metros del ojo va el ocular para que el vidrio mida `radio` en la pantalla.
func a_que_distancia() -> float:
	return VIDRIO / (radio * tan(deg_to_rad(CAMPO_ARMA) * 0.5))


## Ese punto del mundo, a simple vista, si no cae sobre el vidrio. INF si no se ve.
func a_simple_vista(punto: Vector3) -> Vector2:
	var c := juego.jugador.camara_de_afuera()
	if c.is_position_behind(punto):
		return Vector2.INF
	var p := c.unproject_position(punto)
	return Vector2.INF if p.distance_to(Vector2(hueco.x, hueco.y)) < hueco.z * 1.35 else p


## Dónde quedó el vidrio con el arma como está: al encarar sube con ella y con el tiro salta.
func _donde_va_el_vidrio(campo: float) -> void:
	var c := centro()
	var nodo := juego.jugador.en_mano.nodo_puesto()
	hueco = Vector3(c.x, c.y, size.y * radio * 0.5)
	if nodo == null:
		return
	var p := nodo.transform * OCULAR
	if p.z > -0.02:
		return
	var por_metro := size.y * 0.5 / (tan(deg_to_rad(campo) * 0.5) * -p.z)
	hueco = Vector3(c.x + p.x * por_metro, c.y - p.y * por_metro, VIDRIO * por_metro)


func _process(delta: float) -> void:
	var usar := en_uso()
	var j := juego.jugador
	var mira := Vector2(j.guinada, j.cabeceo + j.golpe_retroceso)
	_aro.visible = usar
	if not usar:
		visible = false
		_lente.visible = false
		_aire.visible = false
		_copia.visible = false
		_hay = false
		_afuera.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_del_arma.render_target_update_mode = SubViewport.UPDATE_DISABLED
		ojo = Vector2(0.0, 0.35)          # al encarar, el ojo todavía no está centrado
		radio = NORMAL
		_iba = mira
		return
	visible = true
	radio = lerpf(radio, _meta(), 1.0 - exp(-7.0 * delta))
	_mover_sombra(mira, delta)
	_ver_afuera(mira)
	_ver_arma()
	var c := Vector2(hueco.x, hueco.y)
	var r := hueco.z
	_poner_aro(c, r)
	var zoom := cuanto_aumento()
	var m := _fondo.material as ShaderMaterial
	m.set_shader_parameter("pantalla", size)
	m.set_shader_parameter("centro", c)
	m.set_shader_parameter("radio", r)
	m.set_shader_parameter("sobra", _sobra)
	m.set_shader_parameter("hay_afuera", 1.0 if _hay else 0.0)
	# Hasta que el arma llega a la cara, por el vidrio no se ve nada
	m.set_shader_parameter("abre", smoothstep(0.80, 0.97, j.cuanto_apunta()))
	# Con más aumento hay menos sitio para el ojo: la sombra entra antes y más adentro
	m.set_shader_parameter("ojo", ojo * (0.05 + 0.24 * zoom))
	m.set_shader_parameter("libre", clampf(0.93 - 0.12 * zoom - 0.10 * ojo.length(), 0.5, 0.94))
	m.set_shader_parameter("pasa", luz_del_vidrio())
	var arena := juego.clima.arena()
	m.set_shader_parameter("arena", arena * 0.34)
	m.set_shader_parameter("llueve", juego.clima.agua() * juego.cobertura(j.global_position))
	# Con las gafas del casco se ve en fósforo también por fuera del tubo; con el visor de mira, solo por dentro
	var casco := juego.nocturna and juego.inventario.clip.objetos.is_empty() and juego.fuente_nocturna() != null
	m.set_shader_parameter("ganancia", (juego.fuente_nocturna().dato("ganancia") as float) if casco else 0.0)
	if casco:
		var f: Color = juego.fuente_nocturna().dato("fosforo")
		m.set_shader_parameter("fosforo", Vector3(f.r, f.g, f.b))
	_medir_el_aire(delta)
	_ver_aire(c, r)
	_ver_lente(c, r)


## De 0 a 1: con 5 aumentos o menos la mira perdona todo, y con 36 no perdona nada.
func cuanto_aumento() -> float:
	return clampf((juego.jugador.zoom() - 5.0) / 31.0, 0.0, 1.0)


## La luz que llega al ojo: con más aumento, menos, y de noche se nota más. Lo que pasa por un visor electrónico no la pierde.
func luz_del_vidrio() -> float:
	if juego.nocturna:
		return 1.0
	var queda: float = Armeria.LUZ.get(juego.inventario.puesto.mira, 0.8) * (0.90 if juego.campana.es_noche() else 1.0)
	return lerpf(1.0, queda, pow(juego.jugador.parte_del_zoom(), 1.3))


## El aire que tiembla: de día y desde unos 4 aumentos, mucho con sol y apenas nublado. Hace falta aire de por medio: a 200 m no se nota.
## En la nieve, de noche, con lluvia o por un visor electrónico, no.
func calor() -> float:
	if juego.nocturna or juego.mundo.nevado or juego.campana.es_noche() or Ajustes.nivel() == 0:
		return 0.0
	var c := juego.clima
	var seco := (1.0 - minf(1.0, c.agua())) * (1.0 - c.arena())
	var sol := maxf(clampf((c.luz() - 0.55) / 0.45, 0.0, 1.0), 0.24 * smoothstep(0.30, 0.55, c.luz())) * seco
	var hora := fposmod(juego.campana.hora(), 24.0)
	sol *= smoothstep(7.0, 10.5, hora) * (1.0 - smoothstep(16.0, 18.5, hora))
	return sol * smoothstep(8.0, 32.0, float(c.grados) + 4.0) * smoothstep(4.0, 30.0, juego.jugador.zoom()) * smoothstep(150.0, 1200.0, lejos)


## Cuánto aire hay de más, de 0 a 1: nada hasta los 650 m y todo a los dos kilómetros.
func de_lejos() -> float:
	return smoothstep(650.0, 2000.0, lejos)


## Cinco veces por segundo, a cuánto está lo que apuntas.
func _medir_el_aire(delta: float) -> void:
	_mide -= delta
	if _mide <= 0.0:
		_mide = 0.2
		var desde := juego.jugador.ojos()
		var eco := juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + juego.jugador.direccion() * 2500.0, 1))
		_hasta = 2500.0 if eco.is_empty() else desde.distance_to(eco.position)
	lejos = lerpf(lejos, _hasta, 1.0 - exp(-5.0 * delta))


func _ver_aire(c: Vector2, r: float) -> void:
	var zoom := juego.jugador.zoom()
	var hay := calor()
	var aire := de_lejos()
	# El visor electrónico dibuja su propia imagen, y en BAJA no se copia la pantalla: ahí lo de lejos lo apaga solo la bruma
	_aire.visible = Ajustes.nivel() > 0 and not juego.nocturna and (hay > 0.02 or aire > 0.02 or zoom >= 8.0)
	if not _aire.visible:
		return
	_aire.size = Vector2.ONE * r * 2.0
	_aire.position = c - Vector2.ONE * r
	var m := _aire.material as ShaderMaterial
	var viento := juego.clima.viento()
	m.set_shader_parameter("calor", hay)
	# Solo el viento que cruza la vista corre las ondas de lado
	m.set_shader_parameter("corre", clampf(viento.dot(Basis(Vector3.UP, juego.jugador.guinada) * Vector3.RIGHT) * 0.12, -1.2, 1.2))
	m.set_shader_parameter("instante", fposmod(juego.clima.tiempo, 600.0))
	m.set_shader_parameter("alto", size.y)
	m.set_shader_parameter("radio", r)
	m.set_shader_parameter("velo", 0.20 * aire)
	m.set_shader_parameter("suave", 1.25 * aire * smoothstep(5.0, 20.0, zoom))
	m.set_shader_parameter("borde", smoothstep(4.0, 24.0, zoom))
	var tono := juego.jugador.ambiente_mira().fog_light_color
	m.set_shader_parameter("aire", Vector3(tono.r, tono.g, tono.b))


## El arma y las manos, en su propia capa y siempre al día, con el fondo transparente.
func _ver_arma() -> void:
	var j := juego.jugador
	var fina := Ajustes.nivel()
	var medida := Vector2i((size * ([0.6, 0.8, 1.0][clampi(fina, 0, 2)] as float) * get_viewport().scaling_3d_scale).round())
	if _del_arma.size != medida:
		_del_arma.size = medida
	var de_todos := (juego.get_node("Ambiente") as WorldEnvironment).environment
	var suyo := _camara_arma.environment
	if suyo == null:
		suyo = Environment.new()
		suyo.background_mode = Environment.BG_COLOR
		suyo.background_color = Color(0, 0, 0, 0)
		suyo.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_camara_arma.environment = suyo
	suyo.ambient_light_color = de_todos.ambient_light_color
	suyo.ambient_light_energy = de_todos.ambient_light_energy * 1.7      # a un palmo del ojo, el negro necesita luz para que se le vea la forma
	suyo.tonemap_mode = de_todos.tonemap_mode
	suyo.tonemap_exposure = de_todos.tonemap_exposure
	suyo.tonemap_white = de_todos.tonemap_white
	var campo := lerpf(Jugador.campo_primera(), CAMPO_ARMA, smoothstep(0.0, 1.0, j.cuanto_apunta()))
	_camara_arma.fov = campo
	_camara_arma.global_transform = j.camara_de_afuera().global_transform
	_del_arma.render_target_update_mode = SubViewport.UPDATE_ONCE
	_donde_va_el_vidrio(campo)


## Lo aumentado solo se pinta donde está el vidrio: el resto queda detrás de esta corona.
func _poner_aro(c: Vector2, r: float) -> void:
	var cam := juego.jugador.camara_del_lente()
	var lejos := cam.near * 1.02
	var alto := 2.0 * lejos * tan(juego.jugador.campo() * 0.5)
	var va := (c - size * 0.5) / size.y * alto
	_aro.position = Vector3(va.x, -va.y + cam.frustum_offset.y * 1.02, -lejos)
	_aro.scale = Vector3.ONE * maxf(0.0001, r * 1.08 / size.y * alto)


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
	# Al andar, la cabeza sube y baja y pierde el centro
	meta += juego.jugador.vaiven() * Vector2(0.45, 0.60)
	if juego.cobijo.apoyado:
		meta *= 0.35                      # sobre la repisa el rifle casi no se mueve
	ojo = ojo.lerp(meta.limit_length(1.0), 1.0 - exp(-(11.0 if meta.length() > ojo.length() else 4.5) * delta))


## El mundo a simple vista, nítido. En Alta, en cada cuadro; en las demás, cada dos o tres y corrida entre medio. ESTÁTICA: solo si giras mucho.
func _ver_afuera(mira: Vector2) -> void:
	var j := juego.jugador
	var nivel := clampi(Ajustes.nivel(), 0, 2)
	var ojos := j.camara_de_afuera()
	var alto := deg_to_rad(ojos.fov)
	var ancho := 2.0 * atan(tan(alto * 0.5) * size.x / size.y)
	var girado := Vector2(angle_difference(_tomada.x, mira.x) / ancho, (mira.y - _tomada.y) / alto)
	_cuadro += 1
	var quieta := Ajustes.periferia == 0
	_sobra = SOBRA_QUIETA if quieta else SOBRA
	var tope := (_sobra - 1.0) * 0.44
	# Con poco aumento la mira ya dibuja casi todo el valle: lo de afuera, un cuadro sí y otro no
	var cada: int = maxi([3, 2, 1][nivel], 2 if j.zoom() < 4.0 else 1)
	# Mientras el arma sube, el campo cambia: se rehace siempre
	if not _hay or j.cuanto_apunta() < 0.98 or (not quieta and _cuadro % cada == 0) or absf(girado.x) > tope or absf(girado.y) > tope:
		var medida := Vector2i((size * ([0.6, 0.8, 1.0][nivel] as float) * get_viewport().scaling_3d_scale * _sobra).round())
		if _afuera.size != medida:
			_afuera.size = medida
		_camara.environment = (juego.get_node("Ambiente") as WorldEnvironment).environment
		_camara.fov = rad_to_deg(2.0 * atan(tan(alto * 0.5) * _sobra))
		_camara.global_transform = ojos.global_transform
		_afuera.render_target_update_mode = SubViewport.UPDATE_ONCE
		_tomada = mira
		_hay = true
		girado = Vector2.ZERO
	(_fondo.material as ShaderMaterial).set_shader_parameter("corre", Vector2(-girado.x, -girado.y))


func _ver_lente(c: Vector2, r: float) -> void:
	_lente.visible = sucio() > 0.02 or limpiando >= 0.0
	_copia.visible = _lente.visible and _aire.visible
	if not _lente.visible:
		return
	_lente.size = Vector2.ONE * r * 2.0
	_lente.position = c - Vector2.ONE * r
	_copia.rect = Rect2(_lente.position, _lente.size).grow(24.0)
	var m := _lente.material as ShaderMaterial
	m.set_shader_parameter("gotas", gotas)
	m.set_shader_parameter("vaho", vaho)
	m.set_shader_parameter("polvo", polvo)
	m.set_shader_parameter("pano", -1.0 if limpiando < 0.0 else limpiando / TARDA_LIMPIAR)
	var a := juego.jugador.ambiente_mira().fog_light_color
	m.set_shader_parameter("aire", Vector3(a.r, a.g, a.b))
