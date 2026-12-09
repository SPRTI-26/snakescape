extends AnimatableBody3D

var aberta = false
var animando = false

@export var alcance: float = 3.0

@onready var posicao_inicial = position
@onready var centro_porta = global_position

func _ready():
	add_to_group("portas")

func _input(event):
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_O:
				verificar_jogador()

func verificar_jogador():
	var jogador = get_tree().get_first_node_in_group("player") as Node3D

	if jogador == null:
		return

	var mais_proxima = null
	var menor_distancia = INF

	for porta in get_tree().get_nodes_in_group("portas"):
		var centro: Vector3 = porta.get("centro_porta")
		var diferenca = jogador.global_position - centro
		diferenca.y = 0.0
		var distancia = diferenca.length()

		if distancia < menor_distancia:
			menor_distancia = distancia
			mais_proxima = porta

	if mais_proxima == self and menor_distancia <= alcance:
		movimentar_porta()

func movimentar_porta():
	if animando:
		return

	animando = true
	aberta = not aberta

	var destino = posicao_inicial

	if aberta:
		destino.y += 3.0

	var animacao = create_tween()
	animacao.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	animacao.tween_property(self, "position", destino, 1.0)

	await animacao.finished
	animando = false
