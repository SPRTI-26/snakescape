
extends Node3D

@export var interface_computador: CanvasLayer

@onready var viewport = $SubViewport
@onready var tela = $Tela
@onready var area = $Area3D
@onready var posicao_camera = $PosicaoCamera
@onready var painel_computador = interface_computador.get_node("PainelComputador")

var jogador_perto = false
var usando_computador = false
var jogador
var camera_jogador
var camera_original: Transform3D


func _ready():
	painel_computador.visible = false

	var material = StandardMaterial3D.new()
	material.albedo_texture = viewport.get_texture()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tela.material_override = material
	painel_computador.desconectar_solicitado.connect(fechar_computador)
	area.body_entered.connect(_ao_entrar)
	area.body_exited.connect(_ao_sair)


func _process(_delta):
	if jogador_perto and not usando_computador:
		if Input.is_action_just_pressed("interagir"):
			abrir_computador()

	elif usando_computador:
		if Input.is_action_just_pressed("interagir"):
			fechar_computador()


func _ao_entrar(body):
	if body is CharacterBody3D:
		jogador = body
		camera_jogador = jogador.get_node_or_null("Head/Camera3D")
		jogador_perto = true
		print("Pressione E para utilizar")


func _ao_sair(body):
	if body == jogador and not usando_computador:
		jogador_perto = false
		jogador = null
		camera_jogador = null
		print("Você saiu do computador")


func abrir_computador():
	if camera_jogador == null:
		print("Camera3D não encontrada no jogador!")
		return

	usando_computador = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera_original = camera_jogador.global_transform

	jogador.set_physics_process(false)

	var tween = create_tween()
	tween.tween_property(
		camera_jogador,
		"global_transform",
		posicao_camera.global_transform,
		1.0
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await tween.finished

	painel_computador.visible = true


func fechar_computador():
	painel_computador.visible = false

	var tween = create_tween()
	tween.tween_property(
		camera_jogador,
		"global_transform",
		camera_original,
		1.0
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await tween.finished
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	jogador.set_physics_process(true)
	usando_computador = false
