extends CharacterBody3D

const VELOCIDADE = 1.0
const GRAVIDADE = 9.8

@onready var player = get_tree().get_first_node_in_group("player")

func _physics_process(delta):
	if player == null:
		return

	var direcao = player.global_position - global_position
	direcao.y = 0

	print("Inimigo: ", global_position)
	print("Player: ", player.global_position)
	print("Direção: ", direcao.normalized())

	velocity.x = direcao.x * VELOCIDADE
	velocity.z = direcao.z * VELOCIDADE

	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta
	else:
		velocity.y = 0

	move_and_slide()
	print("Distância: ", global_position.distance_to(player.global_position))
	print("Velocidade: ", velocity)
	print("Colisões: ", get_slide_collision_count())
	for i in get_slide_collision_count():
		var colisao = get_slide_collision(i)
		print("Colidindo com: ", colisao.get_collider().name)

func _on_area_3d_body_entered(body):
	print("Area detectou: ", body.name)

	if body.is_in_group("player"):
		print("Jogador detectado!")

		var tela = get_tree().current_scene.get_node("CanvasLayer/TelaMorte")
		tela.visible = true

var vida = 100
func receber_dano(dano):
	vida -= dano
	
	print ("Vida da cobra: ", vida)
	
	if vida <= 0:
		queue_free()
		
