
extends Control

@onready var instrucao = $VBoxContainer/Instrucao
@onready var senha = $VBoxContainer/Senha
@onready var campo_senha = $VBoxContainer/CampoSenha
@onready var botao_confirmar = $VBoxContainer/BotaoConfirmar

var senha_correta = "4821"


func _ready():
	botao_confirmar.pressed.connect(_verificar_senha)
	campo_senha.text_submitted.connect(_verificar_senha_texto)


func _verificar_senha():
	if campo_senha.text == senha_correta:
		instrucao.text = "ACESSO AUTORIZADO!"
		senha.text = "SISTEMA DESBLOQUEADO"
		campo_senha.editable = false
		botao_confirmar.disabled = true
		print("MINIGAME CONCLUIDO!")
	else:
		instrucao.text = "SENHA INCORRETA! TENTE NOVAMENTE."
		campo_senha.clear()


func _verificar_senha_texto(_texto):
	_verificar_senha()
