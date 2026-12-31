class_name Corporal
extends Control
## La cámara corporal: gran angular en el pecho, sin punto central, con el arma suelta. El dedo mueve primero el arma y, en el borde, el
## cuerpo; quieto, el cuerpo la alcanza despacio sin mover la puntería. La respiración y el retroceso son del arma, no de la vista.
## `Jugador.guinada` y `cabeceo` siguen diciendo a dónde apuntas; de aquí sale cuánto le falta al cuerpo para llegar.

const MARGEN := Vector2(8.5, 6.0)          ## grados que el arma se adelanta al cuerpo, a los lados y en alto
const MARGEN_CARA := Vector2(1.5, 1.0)     ## con el arma en la cara
const CON_BIPODE := 0.25                   ## lo que queda del margen con el bípode apoyado
const ALCANZA := 4.2                       ## qué tan rápido la alcanza el cuerpo: más bajo, más pesado
const VUELVE := 7.5                        ## y lo que tarda en irse el retroceso
const CAMPO := 94.0                        ## grados de alto que se dibujan; con la curva, el centro queda como con unos 72
const CURVA := 0.48                        ## cuánto se curva la imagen: las esquinas quedan en su sitio y el centro se acerca
const CURVA_CARA := 0.16
const BAJA := 0.09                         ## metros que la cámara queda por debajo de los ojos
const LADEO := 3.0                         ## grados de inclinación, a lo más

var juego: Principal
var suelto := Vector2.ZERO                 ## radianes que el arma va por delante del cuerpo (guiñada, cabeceo)
var ladeo := 0.0                           ## radianes que se inclina la imagen
var curva := 0.0                           ## la de ahora: 0 = imagen plana
var retroceso := Vector2.ZERO
var respira := Vector2.ZERO
var _fase := 0.0
var _giro := 0.0                           ## radianes que giró en este paso
var _cuanto := 0.0                         ## 0 a 1: cuánto se nota el efecto
var _imagen := ColorRect.new()
var _copia := BackBufferCopy.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_copia.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_copia)
	_imagen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_imagen.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_imagen)
	visible = false


## Va debajo de la mira, los visores y los botones: solo se curva el mundo, nunca lo que se toca.
func colocar(pantalla: CanvasLayer) -> void:
	pantalla.add_child(self)
	pantalla.move_child(self, pantalla.get_node("Copia").get_index())


## Puesta en CONFIGURACIÓN y en primera persona. Con la mira de aumento, el telémetro o al volante se ve como siempre.
func activa() -> bool:
	return bool(Ajustes.en(&"corporal")) and juego.jugador.en_primera() and not juego.jugador.con_lente() and juego.jugador.a_bordo == null and not juego.en_escena() and not juego.por_el_dron()


## Hasta dónde puede adelantarse el arma ahora mismo, en radianes.
func margen() -> Vector2:
	var j := juego.jugador
	var m := MARGEN.lerp(MARGEN_CARA, j.cuanto_apunta())
	if apoyado():
		m *= CON_BIPODE
	return Vector2(deg_to_rad(m.x), deg_to_rad(m.y))


func apoyado() -> bool:
	return juego.cobijo.apoyado or (juego.de_mira() and juego.jugador.postura == Jugador.Postura.ACOSTADO and juego.inventario.puesto.bipode != &"")


## El dedo o el giroscopio movieron la puntería: el arma va por delante hasta el borde y lo que sobra gira el cuerpo.
func arrastrar(giro: Vector2) -> void:
	_giro += giro.x
	var m := margen()
	suelto = Vector2(clampf(suelto.x + giro.x, -m.x, m.x), clampf(suelto.y + giro.y, -m.y, m.y))


func patear(cuanto: float) -> void:
	retroceso += Vector2(randf_range(-0.35, 0.35), 1.0) * cuanto
	retroceso = retroceso.clamp(Vector2(-0.05, -0.05), Vector2(0.05, 0.14))


## Lo que el arma se aparta del cuerpo, sumando todo: margen, retroceso y respiración.
func del_arma() -> Vector2:
	return suelto + retroceso + respira


func avanzar(delta: float) -> void:
	if not activa():
		suelto = Vector2.ZERO
		retroceso = Vector2.ZERO
		respira = Vector2.ZERO
		ladeo = 0.0
		_giro = 0.0
		return
	var j := juego.jugador
	var m := margen()
	suelto *= exp(-ALCANZA * delta)
	# Al encarar o apoyar el bípode el margen se achica: el cuerpo se pone detrás del arma sin que cambie a dónde apunta
	suelto = suelto.clamp(-m, m)
	retroceso *= exp(-VUELVE * delta)
	var encara := j.cuanto_apunta()
	_fase = fposmod(_fase + delta * lerpf(2.0, 1.4, encara), TAU * 100.0)
	var amplio := 0.06 if apoyado() else lerpf(0.55, 0.22, encara) * ([1.0, 0.8, 0.55][j.postura] as float)
	if juego.vida.aguantando:
		amplio *= 0.25
	respira = Vector2(sin(_fase * 0.55), sin(_fase) * 1.2) * deg_to_rad(amplio)
	# Se inclina hacia donde se camina de lado y al girar rápido
	var de_lado := clampf((Basis(Vector3.UP, -j.rumbo_del_cuerpo()) * j.velocity).x / Jugador.PASO, -1.0, 1.0)
	var meta := clampf(-de_lado * 2.2 + rad_to_deg(_giro) * 0.55, -LADEO, LADEO) * (1.0 - 0.6 * encara)
	_giro = 0.0
	ladeo = lerpf(ladeo, deg_to_rad(meta), 1.0 - exp(-8.0 * delta))


func campo() -> float:
	return maxf(CAMPO, Jugador.campo_primera())


# --- La imagen -------------------------------------------------------------------

func _process(delta: float) -> void:
	var va := activa()
	_cuanto = move_toward(_cuanto, 1.0, delta * 6.0) if va else 0.0
	visible = va
	curva = 0.0
	if not va:
		return
	var nivel := Ajustes.nivel()
	# En BAJA no se copia la pantalla: solo se oscurecen las esquinas
	var completa := nivel > 0
	curva = lerpf(CURVA, CURVA_CARA, juego.jugador.cuanto_apunta()) if completa else 0.0
	_copia.visible = completa
	var m := _imagen.material as ShaderMaterial
	var cual: Shader = preload("res://juego/corporal.gdshader") if completa else preload("res://juego/corporal_simple.gdshader")
	if m == null or m.shader != cual:
		m = ShaderMaterial.new()
		m.shader = cual
		_imagen.material = m
	m.set_shader_parameter("aspecto", size.x / maxf(size.y, 1.0))
	m.set_shader_parameter("cuanto", _cuanto)
	if completa:
		m.set_shader_parameter("curva", curva)
		m.set_shader_parameter("fina", 1.0 if nivel > 1 else 0.0)
		# De noche, o con las gafas, no hay cielo que quemar
		m.set_shader_parameter("sol", 0.0 if juego.nocturna else clampf(juego.clima.luz(), 0.0, 1.0))
		m.set_shader_parameter("instante", fposmod(juego.clima.tiempo, 60.0))


## De dónde se lee cada punto: (0, 0) es el centro y 1 la esquina. La curva deja fijas las esquinas.
static func _estira(r: float, k: float) -> float:
	return (1.0 + k * r * r) / (1.0 + k)


## Dónde queda en la pantalla curvada un punto de la imagen plana. Lo que marca el Hud pasa por aquí.
func curvar(p: Vector2) -> Vector2:
	if curva <= 0.0 or p == Vector2.INF:
		return p
	var medio := size * 0.5
	var d := (p - medio) / medio.length()
	var fuente := d.length()
	if fuente < 0.0001:
		return p
	# r * (1 + k r²) / (1 + k) = fuente, por Newton
	var r := minf(fuente * (1.0 + curva), 2.0)
	for i in 6:
		r -= (r * _estira(r, curva) - fuente) * (1.0 + curva) / (1.0 + 3.0 * curva * r * r)
	return medio + d / fuente * r * medio.length()


## Dónde se ve en la pantalla lo que apunta el arma: solo para el punto de una mira de punto, que va montada en ella.
func a_donde_apunta(camara: Camera3D, rumbo: Vector3) -> Vector2:
	return curvar(camara.unproject_position(camara.global_position + rumbo * 1000.0))
