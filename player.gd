class_name Jogador
extends CharacterBody3D
## SNAKESCAPE: jogador em primeira pessoa com movimento estilo "Evade".
##
## Controles padrão:
##   WASD = mover | Shift = correr | Espaço = pular (segure = bunny hop)
##   Ctrl/C = agachar (em velocidade vira deslize) | Q = dash | R = reiniciar
##
## Truques:
##   - Air strafe: no ar, vire o mouse para o lado em que está apertando
##     A/D e você GANHA velocidade (estilo bhop).
##   - Segurar o pulo faz bhop automático: sem fricção ao pousar.
##   - Deslize + pulo carrega o embalo (com um pequeno bônus).
##   - Dash em 2 cargas (recarrega mais rápido no chão). No ar, sem direção
##     apertada, o dash vai para onde você está olhando.
##   - Pulo na parede (aperte pular encostado) e deslize lento na parede.
##
## Este script é independente: cuida do mouse, da câmera ("Head/Camera3D")
## e das teclas. Se faltar "Head", "Camera3D" ou "CollisionShape3D", ele cria.

const RADIUS := 0.35
const DEATH_ROLL := 1.3
const EXTRA_ACTIONS := {
	"agachar": [KEY_CTRL, KEY_C],
	"dash": [KEY_Q],
}

@export_group("Movimento")
@export var walk_speed := 11.0
@export var run_speed := 15.0
@export var crouch_speed := 4.5
## Aceleração no chão (maior = arranca mais rápido).
@export var ground_accel := 14.0
## Fricção no chão (maior = para mais rápido).
@export var ground_friction := 10.0
## Abaixo dessa velocidade a fricção usa este valor (evita arrastar).
@export var stop_speed := 4.0
## Velocidade horizontal máxima absoluta (limita o ganho do bhop).
@export var max_speed := 36.0

@export_group("Ar")
## Aceleração no ar. Maior = air strafe mais forte.
@export var air_accel := 30.0
## Quanto de velocidade o air strafe consegue somar por direção (m/s).
@export var air_strafe_cap := 3.5

@export_group("Pulo")
@export var jump_velocity := 7.8
@export var gravity_scale := 1.6
@export var fall_multiplier := 1.2
## Gravidade extra ao soltar o pulo na subida (pulo curto).
@export var jump_cut_multiplier := 2.0
## No topo do pulo a gravidade cai para esta fração.
@export var apex_gravity := 0.6
@export var apex_threshold := 1.5
@export var max_fall_speed := 35.0
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.12
## Segurar o pulo repete o pulo ao pousar, sem perder velocidade.
@export var auto_bhop := true

@export_group("Parede")
@export var wall_jump_enabled := true
## Impulso para longe da parede.
@export var wall_jump_push := 8.0
@export var wall_jump_up := 8.0
@export var wall_jump_cooldown := 0.25
## Tempo após encostar na parede em que ainda dá para pular dela.
@export var wall_coyote_time := 0.12
## Velocidade de queda ao deslizar na parede (segurando contra ela).
@export var wall_slide_speed := 4.0

@export_group("Dash")
@export var dash_speed := 38.0
## Velocidade ao final do dash (desacelera suavemente até aqui).
@export var dash_exit_speed := 16.0
@export var dash_time := 0.18
@export var dash_charges_max := 2
## Segundos para recuperar uma carga no ar.
@export var dash_recharge := 1.0
## No chão a recarga é mais rápida por este fator.
@export var dash_ground_recharge_mult := 2.0
@export var dash_gap := 0.2
@export var dash_buffer_time := 0.15
## No ar, sem direção apertada, o dash segue o olhar (incluindo vertical).
@export var dash_air_look := true

@export_group("Agachar")
@export var stand_height := 1.8
@export var crouch_height := 1.0
@export var eye_stand := 1.62
@export var eye_crouch := 0.95
@export var eye_slide := 0.6
## Se ligado, a tecla alterna agachar/levantar em vez de ser segurada.
@export var crouch_toggle := false

@export_group("Deslize")
@export var slide_min_speed := 9.0
@export var slide_start_speed := 17.0
@export var slide_friction := 5.0
@export var slide_steer := 2.5
@export var slide_cooldown := 0.35
## Bônus de velocidade ao pular de dentro de um deslize.
@export var slide_jump_boost := 1.12

@export_group("Camera")
@export var mouse_sens := 0.0025
@export_range(10.0, 89.9) var pitch_limit_deg := 89.0
@export var base_fov := 85.0
## FOV extra ao chegar na velocidade máxima.
@export var speed_fov_boost := 22.0
@export var dash_fov_boost := 14.0
@export var slide_fov_boost := 6.0
@export var fov_rise := 12.0
@export var fov_fall := 5.0
@export var eye_smooth := 14.0
@export var head_bob := true
@export var bob_amplitude := 0.035
@export var bob_rad_per_meter := 1.2
@export var strafe_tilt := 0.05
@export var tilt_smooth := 8.0
@export var landing_impulse := 0.14
@export var dip_stiffness := 150.0
@export var dip_damping := 13.0

@export_group("Interface")
## Mostra velocidade e cargas de dash no canto da tela.
@export var show_hud := true

@export_group("Vida")
@export var vida_maxima := 3

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var capsule: CapsuleShape3D
var collision: CollisionShape3D
var head: Node3D
var camera: Camera3D

var vida := 0
var is_dead := false
var is_crouching := false
var is_sliding := false
var wants_crouch := false
var crouch_latched := false

var dash_dir := Vector3.ZERO
var dash_timer := 0.0
var dash_gap_timer := 0.0
var dash_buffer := 0.0
## Cargas de dash disponíveis.
var dash_charges := 0
var dash_recharge_timer := 0.0

var slide_dir := Vector3.ZERO
var slide_speed := 0.0
var slide_cd := 0.0

var coyote := 0.0
var jump_buffer := 0.0
var jumped_this_tick := false
var wall_normal := Vector3.ZERO
var wall_coyote := 0.0
var wall_cd := 0.0

var was_on_floor := true
var just_landed := false
var fall_speed := 0.0

# Câmera
var yaw := 0.0
var pitch := 0.0
var eye := 1.62
var bob := Vector2.ZERO
var bob_phase := 0.0
var bob_blend := 0.0
var roll := 0.0
var dip := 0.0
var dip_vel := 0.0
var death_blend := 0.0
var prev_pos := Vector3.ZERO
var curr_pos := Vector3.ZERO

var hud_label: Label


func _ready() -> void:
	_setup_inputs()
	_setup_body()
	_setup_camera()
	_setup_hud()
	vida = vida_maxima
	dash_charges = dash_charges_max
	eye = eye_stand
	prev_pos = global_position
	curr_pos = prev_pos
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# A tela de morte é adicionada pelo inimigo; o jogador percebe e morre.
	_find_death_layer.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reiniciar"):
		get_tree().reload_current_scene()
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if is_dead:
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_look((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if is_dead:
		_process_dead(delta)
		_record_position()
		return
	_update_timers(delta)
	_update_dash_recharge(delta)
	_update_crouch()
	_update_slide()
	_handle_jump()
	_handle_dash()
	if is_dashing():
		_process_dash()
	elif is_sliding:
		_apply_gravity(delta)
		_process_slide(delta)
	else:
		_apply_gravity(delta)
		_move_horizontal(delta)
	move_and_slide()
	_after_move()
	_record_position()


func _process(delta: float) -> void:
	var d := minf(delta, 0.05)
	_update_eye(d)
	_update_landing(d)
	_update_bob(d)
	_update_tilt(d)
	_update_fov(d)
	# Interpola entre os dois últimos ticks de física: câmera sem tremida
	# em qualquer taxa de quadros.
	var feet := prev_pos.lerp(curr_pos, Engine.get_physics_interpolation_fraction())
	var drop := -(eye - 0.15) * death_blend
	head.global_position = feet + Vector3(0.0, eye + dip + drop, 0.0)
	head.rotation = Vector3(pitch, yaw, 0.0)
	camera.position = Vector3(bob.x, bob.y, 0.0)
	camera.rotation.z = roll + death_blend * DEATH_ROLL
	_update_hud()


# --- API pública (usada por inimigos, HUD e scripts antigos) -------------

func tomar_dano(dano: int) -> void:
	if is_dead:
		return
	vida -= dano
	if vida <= 0:
		_morrer()


func is_dashing() -> bool:
	return dash_timer > 0.0


## Direção horizontal para onde o jogador está olhando.
func facing_dir() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## Direção completa do olhar (com a inclinação vertical).
func look_dir() -> Vector3:
	return Vector3(
		-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)
	)


func eye_target() -> float:
	if is_sliding:
		return eye_slide
	if is_crouching:
		return eye_crouch
	return eye_stand


## Abertura extra do FOV conforme velocidade e estado.
func fov_boost() -> float:
	if is_dead:
		return 0.0
	var flat := Vector2(velocity.x, velocity.z).length()
	var k := clampf((flat - walk_speed) / (max_speed * 0.7 - walk_speed), 0.0, 1.0)
	var boost := speed_fov_boost * k
	if is_dashing():
		boost += dash_fov_boost
	elif is_sliding:
		boost += slide_fov_boost
	return boost


# --- Configuração ---------------------------------------------------------

func _setup_body() -> void:
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true
	collision = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null:
		collision = CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		add_child(collision)
	capsule = CapsuleShape3D.new()
	capsule.radius = RADIUS
	collision.shape = capsule
	_set_capsule_height(stand_height)


func _setup_camera() -> void:
	# Remove o sistema antigo (CameraRig), se a cena ainda o tiver.
	var legacy := get_node_or_null("CameraRig")
	if legacy:
		remove_child(legacy)
		legacy.queue_free()
	head = get_node_or_null("Head") as Node3D
	if head == null:
		head = Node3D.new()
		head.name = "Head"
		add_child(head)
	camera = head.get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		head.add_child(camera)
	# A cabeça é posicionada na mão (interpolada), sem herdar do corpo.
	head.top_level = true
	head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.transform = Transform3D.IDENTITY
	camera.near = 0.05
	camera.fov = base_fov
	camera.current = true
	yaw = global_rotation.y
	head.global_position = global_position + Vector3(0.0, eye_stand, 0.0)


func _setup_hud() -> void:
	if not show_hud:
		return
	var layer := CanvasLayer.new()
	layer.name = "HudJogador"
	add_child(layer)
	hud_label = Label.new()
	hud_label.position = Vector2(24.0, 20.0)
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	hud_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hud_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(hud_label)


func _setup_inputs() -> void:
	for action in EXTRA_ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in EXTRA_ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


func _find_death_layer() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var layer := scene.get_node_or_null("CanvasLayer")
	if layer and not layer.child_entered_tree.is_connected(_on_ui_child_added):
		layer.child_entered_tree.connect(_on_ui_child_added)


func _on_ui_child_added(node: Node) -> void:
	if node.name.begins_with("DeathScreen") or node.name.begins_with("TelaMorte"):
		_morrer()


func _record_position() -> void:
	prev_pos = curr_pos
	curr_pos = global_position


# --- Câmera -------------------------------------------------------------

func _look(motion: Vector2) -> void:
	var limit := deg_to_rad(pitch_limit_deg)
	yaw = wrapf(yaw - motion.x * mouse_sens, -PI, PI)
	pitch = clampf(pitch - motion.y * mouse_sens, -limit, limit)


func _update_eye(d: float) -> void:
	eye = lerpf(eye, eye_target(), 1.0 - exp(-eye_smooth * d))


func _update_landing(d: float) -> void:
	# Mola amortecida: a câmera afunda no pouso e volta ao lugar.
	dip_vel += -dip * dip_stiffness * d
	dip_vel -= dip_vel * dip_damping * d
	dip = clampf(dip + dip_vel * d, -0.35, 0.15)


func _update_bob(d: float) -> void:
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	var walking := (
		head_bob
		and not is_dead
		and not is_sliding
		and not is_dashing()
		and is_on_floor()
		and flat_speed > 0.5
	)
	var goal := 0.0
	if walking:
		goal = clampf(flat_speed / run_speed, 0.0, 1.0)
		bob_phase += flat_speed * bob_rad_per_meter * d
	bob_blend = lerpf(bob_blend, goal, 1.0 - exp(-10.0 * d))
	bob = Vector2(
		cos(bob_phase) * bob_amplitude * 0.6,
		sin(bob_phase * 2.0) * bob_amplitude
	) * bob_blend


func _update_tilt(d: float) -> void:
	# Inclina a câmera para o lado em que o jogador anda.
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var lateral := velocity.dot(right)
	var goal := -clampf(lateral / run_speed, -1.5, 1.5) * strafe_tilt
	roll = lerpf(roll, goal, 1.0 - exp(-tilt_smooth * d))


func _update_fov(d: float) -> void:
	var goal := base_fov + fov_boost()
	var rate := fov_rise if goal > camera.fov else fov_fall
	camera.fov = lerpf(camera.fov, goal, 1.0 - exp(-rate * d))


func _update_hud() -> void:
	if hud_label == null:
		return
	hud_label.visible = not is_dead
	var spd := Vector2(velocity.x, velocity.z).length()
	hud_label.text = "VEL  %d\nDASH  %d/%d" % [
		roundi(spd), dash_charges, dash_charges_max
	]


# --- Morte ----------------------------------------------------------------

func _morrer() -> void:
	if is_dead:
		return
	is_dead = true
	is_sliding = false
	dash_timer = 0.0
	velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "death_blend", 1.0, 0.6)


func _process_dead(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	velocity.z = move_toward(velocity.z, 0.0, ground_friction * delta)
	if not is_on_floor():
		velocity.y -= gravity * gravity_scale * delta
	move_and_slide()


# --- Timers ---------------------------------------------------------------

func _update_timers(delta: float) -> void:
	dash_timer = maxf(dash_timer - delta, 0.0)
	dash_gap_timer = maxf(dash_gap_timer - delta, 0.0)
	dash_buffer = maxf(dash_buffer - delta, 0.0)
	slide_cd = maxf(slide_cd - delta, 0.0)
	jump_buffer = maxf(jump_buffer - delta, 0.0)
	wall_cd = maxf(wall_cd - delta, 0.0)
	wall_coyote = maxf(wall_coyote - delta, 0.0)
	if is_on_floor():
		coyote = coyote_time
	else:
		coyote = maxf(coyote - delta, 0.0)


func _update_dash_recharge(delta: float) -> void:
	if dash_charges >= dash_charges_max:
		dash_recharge_timer = 0.0
		return
	var mult := dash_ground_recharge_mult if is_on_floor() else 1.0
	dash_recharge_timer += delta * mult
	if dash_recharge_timer >= dash_recharge:
		dash_recharge_timer = 0.0
		dash_charges += 1


# --- Agachar e deslize ------------------------------------------------------

func _crouch_wanted() -> bool:
	if not crouch_toggle:
		return Input.is_action_pressed("agachar")
	if Input.is_action_just_pressed("agachar"):
		crouch_latched = not crouch_latched
	return crouch_latched


func _update_crouch() -> void:
	wants_crouch = _crouch_wanted()
	if wants_crouch:
		is_crouching = true
	elif is_crouching and _can_stand():
		is_crouching = false
	var target := crouch_height if is_crouching else stand_height
	if not is_equal_approx(capsule.height, target):
		_set_capsule_height(target)


func _set_capsule_height(h: float) -> void:
	capsule.height = h
	collision.position.y = h / 2.0


func _can_stand() -> bool:
	var rise := stand_height - capsule.height
	if rise <= 0.001:
		return true
	return not test_move(global_transform, Vector3.UP * rise)


func _update_slide() -> void:
	if is_sliding:
		if (
			not wants_crouch
			or slide_speed <= crouch_speed + 0.5
			or not is_on_floor()
		):
			is_sliding = false
		return
	if not wants_crouch or slide_cd > 0.0 or not is_on_floor():
		return
	if not (Input.is_action_just_pressed("agachar") or just_landed):
		return
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() < slide_min_speed:
		return
	is_sliding = true
	dash_timer = 0.0
	slide_dir = flat.normalized()
	slide_speed = minf(maxf(flat.length(), slide_start_speed), max_speed)
	slide_cd = slide_cooldown


func _process_slide(delta: float) -> void:
	slide_speed = maxf(slide_speed - slide_friction * delta, 0.0)
	var dir := _get_move_dir()
	if dir != Vector3.ZERO:
		var steered := slide_dir.lerp(dir, clampf(slide_steer * delta, 0.0, 1.0))
		if steered.length() > 0.01:
			slide_dir = steered.normalized()
	velocity.x = slide_dir.x * slide_speed
	velocity.z = slide_dir.z * slide_speed


# --- Pulo -------------------------------------------------------------------

func _handle_jump() -> void:
	jumped_this_tick = false
	var pressed := Input.is_action_just_pressed("pular")
	if auto_bhop and is_on_floor() and Input.is_action_pressed("pular"):
		pressed = true
	if pressed:
		jump_buffer = jump_buffer_time
	if jump_buffer <= 0.0:
		return
	if coyote > 0.0:
		_do_jump()
	elif (
		wall_jump_enabled
		and wall_coyote > 0.0
		and wall_cd <= 0.0
		and not is_on_floor()
	):
		_do_wall_jump()


func _do_jump() -> void:
	velocity.y = jump_velocity
	jump_buffer = 0.0
	coyote = 0.0
	jumped_this_tick = true
	if is_sliding or is_dashing():
		# Pular de um dash/deslize carrega o embalo.
		var flat := Vector2(velocity.x, velocity.z)
		if is_sliding:
			flat *= slide_jump_boost
		flat = flat.limit_length(max_speed)
		velocity.x = flat.x
		velocity.z = flat.y
		is_sliding = false
		dash_timer = 0.0


func _do_wall_jump() -> void:
	# Tira a parte da velocidade que ia contra a parede e empurra para fora.
	var flat := Vector3(velocity.x, 0.0, velocity.z).slide(wall_normal)
	flat += wall_normal * wall_jump_push
	flat = flat.limit_length(max_speed)
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y = wall_jump_up
	jump_buffer = 0.0
	wall_coyote = 0.0
	wall_cd = wall_jump_cooldown
	jumped_this_tick = true
	is_sliding = false
	dash_timer = 0.0


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y <= 0.0:
		return
	var g := gravity * gravity_scale
	if velocity.y < 0.0:
		g *= fall_multiplier
	elif not Input.is_action_pressed("pular"):
		g *= jump_cut_multiplier
	if absf(velocity.y) < apex_threshold:
		g *= apex_gravity
	velocity.y = maxf(velocity.y - g * delta, -max_fall_speed)
	# Deslizar devagar na parede quando se segura contra ela.
	if wall_jump_enabled and is_on_wall_only() and velocity.y < -wall_slide_speed:
		if _get_move_dir().dot(-get_wall_normal()) > 0.3:
			velocity.y = -wall_slide_speed


# --- Dash -------------------------------------------------------------------

func _handle_dash() -> void:
	if Input.is_action_just_pressed("dash"):
		dash_buffer = dash_buffer_time
	if dash_buffer <= 0.0:
		return
	if dash_charges <= 0 or dash_gap_timer > 0.0 or is_dashing():
		return
	dash_buffer = 0.0
	var dir := _get_move_dir()
	if dir == Vector3.ZERO:
		dir = facing_dir()
		if dash_air_look and not is_on_floor():
			dir = look_dir()
			dir.y = clampf(dir.y, -0.5, 0.6)
			dir = dir.normalized()
	dash_dir = dir
	dash_timer = dash_time
	dash_gap_timer = dash_gap
	dash_charges -= 1
	is_sliding = false
	velocity.y = 0.0


func _process_dash() -> void:
	# Começa na velocidade máxima e desacelera até a velocidade de saída.
	var t := clampf(dash_timer / dash_time, 0.0, 1.0)
	var speed := lerpf(dash_exit_speed, dash_speed, sqrt(t))
	velocity = dash_dir * speed


# --- Movimento horizontal -------------------------------------------------

func _move_horizontal(delta: float) -> void:
	var wish := _get_move_dir()
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if is_on_floor() and not jumped_this_tick:
		flat = _ground_move(flat, wish, delta)
	else:
		flat = _air_move(flat, wish, delta)
	flat = flat.limit_length(max_speed)
	velocity.x = flat.x
	velocity.z = flat.z


## Chão: fricção forte + aceleração alta = resposta instantânea.
## Mantém a fricção desligada no tick do pulo, para o bhop não perder embalo.
func _ground_move(flat: Vector3, wish: Vector3, delta: float) -> Vector3:
	var speed := flat.length()
	if speed > 0.001:
		var control := maxf(speed, stop_speed)
		var drop := control * ground_friction * delta
		flat *= maxf(speed - drop, 0.0) / speed
	if wish != Vector3.ZERO:
		var wish_speed := _target_speed()
		var add := wish_speed - flat.dot(wish)
		if add > 0.0:
			flat += wish * minf(ground_accel * wish_speed * delta, add)
	return flat


## Ar: só soma velocidade na direção apertada até um limite por direção.
## Em baixa velocidade o limite sobe (controle total); em alta velocidade
## cai para air_strafe_cap, e é aí que o air strafe rende ganho de velocidade.
func _air_move(flat: Vector3, wish: Vector3, delta: float) -> Vector3:
	if wish == Vector3.ZERO:
		return flat
	var target := _target_speed()
	var speed := flat.length()
	var cap := air_strafe_cap
	if speed < target:
		cap = lerpf(target, air_strafe_cap, speed / target)
	var add := cap - flat.dot(wish)
	if add > 0.0:
		flat += wish * minf(air_accel * cap * delta, add)
	return flat


func _target_speed() -> float:
	if is_crouching:
		return crouch_speed
	if Input.is_action_pressed("correr"):
		return run_speed
	return walk_speed


func _get_move_dir() -> Vector3:
	var input := Input.get_vector("esquerda", "direita", "frente", "tras")
	var dir := Vector3(input.x, 0.0, input.y)
	return (Basis(Vector3.UP, yaw) * dir).normalized()


func _after_move() -> void:
	# Dash/deslize terminam ao bater de frente numa parede.
	if is_dashing() and is_on_wall() and get_wall_normal().dot(dash_dir) < -0.6:
		dash_timer = 0.0
	if is_sliding and is_on_wall() and get_wall_normal().dot(slide_dir) < -0.6:
		slide_speed = 0.0
	var on_floor := is_on_floor()
	just_landed = on_floor and not was_on_floor
	if not on_floor:
		fall_speed = maxf(fall_speed, -velocity.y)
		if is_on_wall_only():
			wall_normal = get_wall_normal()
			wall_coyote = wall_coyote_time
	else:
		if just_landed and fall_speed > 3.0:
			dip_vel -= minf(fall_speed, 22.0) * landing_impulse
		fall_speed = 0.0
	was_on_floor = on_floor
