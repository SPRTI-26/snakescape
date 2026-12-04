extends Node3D

@onready var mira = $Mira

func _process(_delta):
	if Input.is_action_just_pressed("atirar"):
		disparar()
func disparar():
	print("Disparo!")
	
	mira.force_raycast_update()
	
	if mira.is_colliding():
		var alvo = mira.get_collider()
		
		if alvo.has_method("receber_dano"):
			alvo.receber_dano(25)
		
