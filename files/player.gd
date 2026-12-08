extends CharacterBody3D
## SNAKESCAPE: primeira pessoa com pulo, corrida, agachar e dash.

const EXTRA_ACTIONS := {
	"agachar": [KEY_CTRL, KEY_C],
	"dash": [KEY_Q],
}

@export_group("Movimento")
@export var walk_speed := 5.0
@export var run_speed := 8.5
@export var crouch_speed := 2.5
@export var acceleration := 45.0
@export var friction := 35.0
@export var air_control := 0.5

@export_group("Pulo")
@export var jump_velocity := 7.5
@export var gravity_scale := 2.0
@export var fall_multiplier := 1.6
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.12

@export_group("Dash")
@export var dash_speed := 20.0
@export var dash_time := 0.2
@export var dash_cooldown := 0.8

@export_group("Agachar")
@export var stand_height := 1.8
@export var crouch_height := 1.0
@export var crouch_smooth := 12.0

@export_group("Camera")
@export var mouse_sens := 0.0025
@export var base_fov := 75.0
@export var run_fov_boost := 5.0
@export var dash_fov_boost := 15.0

@export_group("Vida")
@export var vida_maxima := 3

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var capsule: CapsuleShape3D
var vida := 0
var is_dead := false
var is_crouching := false
var dash_dir := Vector3.ZERO
var dash_timer := 0.0
var dash_cd := 0.0
var coyote := 0.0
var jump_buffer := 0.0

@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var tela_morte: ColorRect = get_node_or_null(
	"../CanvasLayer/TelaMorte"
)


func _ready() -> void:
	_setup_inputs()
	capsule = collision.shape.duplicate()
	capsule.height = stand_height
	collision.shape = capsule
	vida = vida_maxima
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reiniciar"):
		get_tree().reload_current_scene()
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif is_dead:
		return
	elif event is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return
		rotate_y(-event.relative.x * mouse_sens)
		var pitch := head.rotation.x - event.relative.y * mouse_sens
		head.rotation.x = clampf(pitch, -1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_update_timers(delta)
	_update_crouch(delta)
	_handle_jump()
	_handle_dash()
	if is_dashing():
		_process_dash()
	else:
		_apply_gravity(delta)
		_move_horizontal(delta)
	move_and_slide()


func _process(delta: float) -> void:
	var fov := base_fov
	if is_dashing():
		fov += dash_fov_boost
	elif _is_running():
		fov += run_fov_boost
	camera.fov = lerpf(camera.fov, fov, 10.0 * delta)


func tomar_dano(dano: int) -> void:
	if is_dead:
		return
	vida -= dano
	if vida <= 0:
		_morrer()


func is_dashing() -> bool:
	return dash_timer > 0.0


func _morrer() -> void:
	is_dead = true
	velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if tela_morte:
		tela_morte.visible = true


func _update_timers(delta: float) -> void:
	dash_timer = maxf(dash_timer - delta, 0.0)
	dash_cd = maxf(dash_cd - delta, 0.0)
	jump_buffer = maxf(jump_buffer - delta, 0.0)
	if is_on_floor():
		coyote = coyote_time
	else:
		coyote = maxf(coyote - delta, 0.0)


func _update_crouch(delta: float) -> void:
	if Input.is_action_pressed("agachar"):
		is_crouching = true
	elif is_crouching and _can_stand():
		is_crouching = false
	var target := crouch_height if is_crouching else stand_height
	capsule.height = lerpf(capsule.height, target, crouch_smooth * delta)
	collision.position.y = capsule.height / 2.0
	head.position.y = capsule.height - 0.2


func _can_stand() -> bool:
	var rise := stand_height - capsule.height
	return not test_move(global_transform, Vector3.UP * rise)


func _handle_jump() -> void:
	if Input.is_action_just_pressed("pular"):
		jump_buffer = jump_buffer_time
	if jump_buffer > 0.0 and coyote > 0.0:
		velocity.y = jump_velocity
		jump_buffer = 0.0
		coyote = 0.0


func _handle_dash() -> void:
	if not Input.is_action_just_pressed("dash"):
		return
	if dash_cd > 0.0 or is_dashing():
		return
	dash_dir = _get_move_dir()
	if dash_dir == Vector3.ZERO:
		dash_dir = -global_transform.basis.z
	dash_timer = dash_time
	dash_cd = dash_cooldown
	velocity.y = 0.0


func _process_dash() -> void:
	var t := clampf(dash_timer / dash_time, 0.0, 1.0)
	var speed := lerpf(walk_speed, dash_speed, t * t)
	velocity.x = dash_dir.x * speed
	velocity.z = dash_dir.z * speed


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g := gravity * gravity_scale
	if velocity.y < 0.0 or not Input.is_action_pressed("pular"):
		g *= fall_multiplier
	velocity.y -= g * delta


func _move_horizontal(delta: float) -> void:
	var dir := _get_move_dir()
	var rate := acceleration if dir != Vector3.ZERO else friction
	if not is_on_floor():
		rate *= air_control
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(dir * _target_speed(), rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _target_speed() -> float:
	if is_crouching:
		return crouch_speed
	if Input.is_action_pressed("correr"):
		return run_speed
	return walk_speed


func _is_running() -> bool:
	var flat := Vector2(velocity.x, velocity.z)
	return not is_crouching and flat.length() > walk_speed + 0.5


func _get_move_dir() -> Vector3:
	var input := Input.get_vector("esquerda", "direita", "frente", "tras")
	var dir := Vector3(input.x, 0.0, input.y)
	return (global_transform.basis * dir).normalized()


func _setup_inputs() -> void:
	for action in EXTRA_ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in EXTRA_ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
