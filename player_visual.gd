class_name JogadorVisual
extends Node3D
## Animação procedural do corpo: passada, inclinação, agachar e
## squash/stretch no pulo e no pouso.

# Ângulos (rad): perna E, perna D, braço E, braço D.
const POSE_AIR := Vector4(0.7, -0.5, 1.4, 1.4)
const POSE_DASH := Vector4(-0.3, -0.9, -1.5, -1.5)

@export var turn_speed := 14.0
@export var stride := 1.6
@export var leg_swing := 0.9
@export var arm_swing := 0.7
@export var pose_smooth := 20.0
@export var max_lean := 0.25
@export var dash_lean := 0.6
@export var landing_impulse := 0.4
@export var squash_stiffness := 180.0
@export var squash_damping := 14.0

var phase := 0.0
var lean := 0.0
var squash := 0.0
var squash_vel := 0.0
var fall_speed := 0.0
var was_on_floor := true
var dead := false

@onready var body: Jogador = get_parent()
@onready var leg_l: Node3D = $LegL
@onready var leg_r: Node3D = $LegR
@onready var arm_l: Node3D = $ArmL
@onready var arm_r: Node3D = $ArmR


func _process(delta: float) -> void:
	if dead:
		return
	var flat := Vector2(body.velocity.x, body.velocity.z)
	_face(flat, delta)
	_animate_limbs(flat.length(), delta)
	_animate_lean(flat.length(), delta)
	_animate_squash(delta)


func facing_dir() -> Vector3:
	return Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))


func morrer() -> void:
	dead = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "rotation:x", PI / 2.0, 0.5)


func _face(flat: Vector2, delta: float) -> void:
	if flat.length() < 0.5:
		return
	var angle := atan2(-flat.x, -flat.y)
	rotation.y = lerp_angle(rotation.y, angle, turn_speed * delta)


func _animate_limbs(speed: float, delta: float) -> void:
	var pose := _current_pose(speed, delta)
	var t := clampf(pose_smooth * delta, 0.0, 1.0)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, pose.x, t)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, pose.y, t)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, pose.z, t)
	arm_r.rotation.x = lerpf(arm_r.rotation.x, pose.w, t)


func _current_pose(speed: float, delta: float) -> Vector4:
	if body.is_dashing():
		return POSE_DASH
	if not body.is_on_floor():
		return POSE_AIR
	phase += speed * stride * delta
	var wave := sin(phase) * clampf(speed / body.run_speed, 0.0, 1.0)
	return Vector4(
		wave * leg_swing, -wave * leg_swing,
		-wave * arm_swing, wave * arm_swing
	)


func _animate_lean(speed: float, delta: float) -> void:
	var target := -clampf(speed / body.run_speed, 0.0, 1.0) * max_lean
	if body.is_dashing():
		target = -dash_lean
	lean = lerpf(lean, target, 10.0 * delta)
	rotation.x = lean


func _animate_squash(delta: float) -> void:
	var on_floor := body.is_on_floor()
	if not on_floor:
		fall_speed = -body.velocity.y
	elif not was_on_floor:
		squash_vel += clampf(fall_speed, 0.0, 20.0) * landing_impulse
	was_on_floor = on_floor
	var target := 0.0
	if not on_floor:
		target = -clampf(absf(body.velocity.y) * 0.02, 0.0, 0.2)
	squash_vel += (target - squash) * squash_stiffness * delta
	squash_vel -= squash_vel * squash_damping * delta
	squash = clampf(squash + squash_vel * delta, -0.3, 0.35)
	_apply_scale()


func _apply_scale() -> void:
	var crouch := body.capsule.height / body.stand_height
	var wide := 1.0 + squash * 0.5
	scale = Vector3(wide, crouch * (1.0 - squash), wide)
