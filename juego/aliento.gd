class_name Aliento
extends Node3D
## El vaho de la respiración cuando hace frío: el tuyo y el de los que tienes cerca. Unas pocas nubecitas que se turnan.

const TURNOS := 6
const CERCA := 45.0
const PEGADO := 3.5                       ## tan cerca, la nubecita taparía media pantalla

var juego: Principal
var _nubes: Array[CPUParticles3D] = []
var _cual := 1
var _tuyo := 1.5
var _otros := 0.0


func _ready() -> void:
	var tinte := Gradient.new()
	tinte.set_color(0, Color(0.95, 0.97, 1.0, 0.0))
	tinte.set_color(1, Color(0.95, 0.97, 1.0, 0.0))
	tinte.add_point(0.22, Color(0.95, 0.97, 1.0, 0.22))
	var crece := Curve.new()
	crece.add_point(Vector2(0, 0.25))
	crece.add_point(Vector2(1, 1.0))
	for i in TURNOS:
		var p := CPUParticles3D.new()
		p.amount = 7
		p.lifetime = 1.5
		p.one_shot = true
		p.explosiveness = 0.75
		p.emitting = false
		p.local_coords = false
		p.spread = 13.0
		p.gravity = Vector3(0, 0.12, 0)
		p.damping_min = 0.5
		p.damping_max = 0.8
		p.initial_velocity_min = 0.45
		p.initial_velocity_max = 0.85
		# La primera es la tuya: chica, porque sale pegada a los ojos
		p.scale_amount_min = 0.16 if i > 0 else 0.035
		p.scale_amount_max = 0.34 if i > 0 else 0.10
		p.scale_amount_curve = crece
		p.color_ramp = tinte
		if i == 0:
			p.amount = 3
			p.color = Color(1, 1, 1, 0.34)
		p.mesh = Helicoptero.bruma()
		add_child(p)
		_nubes.append(p)


func _soplar(boca: Vector3, hacia: Vector3, tuya := false) -> void:
	var p := _nubes[0 if tuya else _cual]
	if not tuya:
		_cual = _cual % (TURNOS - 1) + 1
	p.global_position = boca
	p.direction = (hacia + Vector3(0, -0.12, 0)).normalized()
	p.gravity = juego.clima.viento() * 0.10 + Vector3(0, 0.12, 0)
	p.restart()


func avanzar(delta: float) -> void:
	_tuyo -= delta
	_otros -= delta
	var j := juego.jugador
	if _tuyo <= 0.0 and not juego.vida.aguantando:
		_tuyo = clampf(200.0 / maxf(juego.vida.pulso, 40.0), 1.3, 3.4)       # cansado, respiras más seguido
		if not j.con_lente():
			var frente := -j.camara_activa().global_basis.z
			_soplar(j.ojos() + Vector3(0, -0.20, 0) + frente * 0.42, frente, Ajustes.primera)
	if _otros > 0.0:
		return
	_otros = 0.55
	# Uno de los que están cerca, al azar
	var gente: Array[Node3D] = []
	for g in juego.patrullas.guardias:
		if g.en_pie and g.visible and g.global_position.distance_to(j.global_position) < CERCA * (6.0 if j.con_lente() else 1.0) and g.global_position.distance_to(j.global_position) > PEGADO:
			gente.append(g)
	if is_instance_valid(juego.escuadra):
		for c in juego.escuadra.gente:
			if c.global_position.distance_to(j.global_position) > PEGADO:
				gente.append(c)
	if gente.is_empty():
		return
	var quien: Node3D = gente.pick_random()
	var frente := -quien.global_basis.z
	_soplar((quien as Guardia).ojos() + frente * 0.16 if quien is Guardia else (quien as Companero).ojos() + frente * 0.16, frente)
