
extends AnimatableBody3D

var aberta = false
var animando = false

@onready var posicao_inicial = position

func _input(event):
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_E:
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
