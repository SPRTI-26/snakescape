extends Node3D

@onready var mira = $Mira
@onready var flash = $Flash/MeshInstance3D
@onready var luz = $Flash/OmniLight3D
@onready var som_disparo = $AudioStreamPlayer3D

func _ready():
	flash.visible = false
	luz.visible = false

func _process(_delta):
	if Input.is_action_just_pressed("atirar"):
		disparar()

func disparar():
	print("Disparo!")

	mostrar_flash()

	mira.force_raycast_update()
	som_disparo.play()

	if mira.is_colliding():
		var alvo = mira.get_collider()

		if alvo.has_method("receber_dano"):
			alvo.receber_dano(25)

func mostrar_flash():
	flash.visible = true
	luz.visible = true

	await get_tree().create_timer(0.1).timeout

	flash.visible = false
	luz.visible = false
