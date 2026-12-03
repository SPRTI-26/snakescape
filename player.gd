extends CharacterBody3D

const VELOCIDADE = 5.0
const VELOCIDADE_CORRIDA = 12.0
const FORCA_PULO = 5.5
const GRAVIDADE = 9.8
const SENSIBILIDADE = 0.002

@onready var head = $Head

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
func _input(event):
	if event.is_action_pressed("reiniciar"):
		get_tree().reload_current_scene()

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			rotate_y(-event.relative.x * SENSIBILIDADE)

			head.rotate_x(-event.relative.y * SENSIBILIDADE)
			head.rotation.x = clamp(head.rotation.x, -1.5, 1.5)

	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta):
	# Gravidade
	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta
		
		# Pulo
	if Input.is_action_just_pressed("pular") and is_on_floor():
		velocity.y = FORCA_PULO

	# Movimento
	var input_dir = Input.get_vector(
		"esquerda",
		"direita",
		"frente",
        "tras"
	)

	var direcao = transform.basis * Vector3(input_dir.x, 0, input_dir.y)
	direcao = direcao.normalized()
	
	var velocidade_atual = VELOCIDADE

	if Input.is_action_pressed("correr"):
		velocidade_atual = VELOCIDADE_CORRIDA

	velocity.x = direcao.x * velocidade_atual
	velocity.z = direcao.z * velocidade_atual

	move_and_slide()
