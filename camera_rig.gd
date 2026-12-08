class_name CameraRig
extends Node3D
## Câmera em primeira pessoa: olhar com o mouse, altura dos olhos suave
## (agachar/deslize), head bob, impacto no pouso, inclinação ao andar de
## lado e FOV dinâmico na corrida, no deslize e no dash.

const DEATH_ROLL := 1.3

@export_group("Olhar")
@export var mouse_sens := 0.0025
@export_range(10.0, 89.9) var pitch_limit_deg := 89.0
## Suaviza o movimento do mouse (maior = mais direto; 0 = sem suavização).
@export var look_smooth := 45.0

@export_group("Campo de visão")
@export var base_fov := 80.0
## Velocidade com que o FOV abre (dash) e volta ao normal.
@export var fov_rise := 14.0
@export var fov_fall := 4.0

@export_group("Olhos")
@export var eye_smooth := 12.0

@export_group("Head bob")
@export var head_bob := true
@export var bob_amplitude := 0.03
## Radianos de oscilação por metro andado.
@export var bob_rad_per_meter := 1.2

@export_group("Pouso")
@export var landing_impulse := 0.14
@export var dip_stiffness := 150.0
@export var dip_damping := 13.0

@export_group("Inclinação")
@export var strafe_tilt := 0.04
@export var tilt_smooth := 8.0

var pitch := 0.0
var yaw_goal := 0.0
var pitch_goal := 0.0
var eye := 1.62
var bob := Vector2.ZERO
var bob_phase := 0.0
var bob_blend := 0.0
var roll := 0.0
var dip := 0.0
var dip_vel := 0.0
var fall_speed := 0.0
var was_on_floor := true
var death_blend := 0.0
var prev_pos := Vector3.ZERO
var curr_pos := Vector3.ZERO

@onready var target: Jogador = get_parent()
@onready var pitch_node: Node3D = $Pitch
@onready var camera: Camera3D = $Pitch/Camera3D


func _ready() -> void:
	top_level = true
	# A suavização entre ticks de física é feita aqui, no _process.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rotation.y = target.global_rotation.y
	yaw_goal = rotation.y
	prev_pos = target.global_position
	curr_pos = prev_pos
	eye = target.eye_target()
	camera.fov = base_fov
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif target.is_dead:
		return
	elif event is InputEventMouseMotion:
		_look((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(_delta: float) -> void:
	# Guarda as duas últimas posições do corpo para interpolar no _process.
	# Evita tremida quando a taxa de quadros difere da taxa de física.
	prev_pos = curr_pos
	curr_pos = target.global_position


func _process(delta: float) -> void:
	var d := minf(delta, 0.05)
	_update_look(d)
	_update_eye(d)
	_update_landing(d)
	_update_bob(d)
	_update_tilt(d)
	_update_fov(d)
	var feet := prev_pos.lerp(curr_pos, Engine.get_physics_interpolation_fraction())
	var drop := -(eye - 0.15) * death_blend
	global_position = feet + Vector3(0.0, eye + dip + drop, 0.0)
	pitch_node.rotation.x = pitch
	camera.position = Vector3(bob.x, bob.y, 0.0)
	camera.rotation.z = roll + death_blend * DEATH_ROLL


## Ângulo horizontal (yaw) usado pelo jogador para mover.
func yaw() -> float:
	return rotation.y


## Direção horizontal para onde a câmera aponta.
func forward_flat() -> Vector3:
	return Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))


## Direção completa do olhar, incluindo a inclinação vertical.
func look_dir() -> Vector3:
	return -camera.global_transform.basis.z


## A câmera desaba para o lado e cai até perto do chão.
func morrer() -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "death_blend", 1.0, 0.6)


func _look(motion: Vector2) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	yaw_goal -= motion.x * mouse_sens
	var limit := deg_to_rad(pitch_limit_deg)
	pitch_goal = clampf(pitch_goal - motion.y * mouse_sens, -limit, limit)


func _update_look(d: float) -> void:
	# O mouse move o alvo; a câmera acompanha com suavização.
	var k := 1.0
	if look_smooth > 0.0:
		k = 1.0 - exp(-look_smooth * d)
	rotation.y = wrapf(lerp_angle(rotation.y, yaw_goal, k), -PI, PI)
	yaw_goal = wrapf(yaw_goal, rotation.y - PI, rotation.y + PI)
	pitch = lerpf(pitch, pitch_goal, k)


func _update_eye(d: float) -> void:
	eye = lerpf(eye, target.eye_target(), 1.0 - exp(-eye_smooth * d))


func _update_landing(d: float) -> void:
	var on_floor := target.is_on_floor()
	if not on_floor:
		fall_speed = maxf(fall_speed, -target.velocity.y)
	elif not was_on_floor:
		if fall_speed > 3.0:
			dip_vel -= minf(fall_speed, 22.0) * landing_impulse
	if on_floor:
		fall_speed = 0.0
	was_on_floor = on_floor
	# Mola amortecida: a câmera afunda no pouso e volta ao lugar.
	dip_vel += -dip * dip_stiffness * d
	dip_vel -= dip_vel * dip_damping * d
	dip = clampf(dip + dip_vel * d, -0.35, 0.15)


func _update_bob(d: float) -> void:
	var flat_speed := Vector2(target.velocity.x, target.velocity.z).length()
	var walking := (
		head_bob
		and not target.is_dead
		and not target.is_sliding
		and not target.is_dashing()
		and target.is_on_floor()
		and flat_speed > 0.5
	)
	var goal := 0.0
	if walking:
		goal = clampf(flat_speed / target.run_speed, 0.0, 1.0)
		bob_phase += flat_speed * bob_rad_per_meter * d
	bob_blend = lerpf(bob_blend, goal, 1.0 - exp(-10.0 * d))
	bob = Vector2(
		cos(bob_phase) * bob_amplitude * 0.6,
		sin(bob_phase * 2.0) * bob_amplitude
	) * bob_blend


func _update_tilt(d: float) -> void:
	# Velocidade lateral em relação à câmera: inclina para o lado em que anda.
	var local_vel := global_transform.basis.inverse() * target.velocity
	var goal := -clampf(local_vel.x / target.run_speed, -1.5, 1.5) * strafe_tilt
	roll = lerpf(roll, goal, 1.0 - exp(-tilt_smooth * d))


func _update_fov(d: float) -> void:
	var goal := base_fov + target.fov_boost()
	var rate := fov_rise if goal > camera.fov else fov_fall
	camera.fov = lerpf(camera.fov, goal, 1.0 - exp(-rate * d))
