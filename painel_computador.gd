
extends Control
signal desconectar_solicitado
@onready var texto_terminal = get_node_or_null("Fundo/VBoxContainer/TextoTerminal")
@onready var botao_acessar = get_node_or_null("Fundo/VBoxContainer/BotaoAcessar")
@onready var botao_programas = get_node_or_null("Fundo/VBoxContainer/BotaoProgramas")
@onready var botao_sair = get_node_or_null("Fundo/VBoxContainer/BotaoSair")


func _ready():
	print("Texto: ", texto_terminal)
	print("Acessar: ", botao_acessar)
	print("Programas: ", botao_programas)
	print("Sair: ", botao_sair)

	if botao_acessar == null or botao_programas == null or botao_sair == null:
		push_error("Um ou mais botões não foram encontrados. Confira a árvore de nós.")
		return

	botao_acessar.pressed.connect(_acessar_sistema)
	botao_programas.pressed.connect(_executar_programa)
	botao_sair.pressed.connect(_desconectar)


func _acessar_sistema():
	texto_terminal.text = "SISTEMA OPERACIONAL\n\nStatus: ONLINE\nAcesso autorizado."


func _executar_programa():
	texto_terminal.text = "GERENCIADOR DE PROGRAMAS\n\nNenhum programa selecionado."


func _desconectar():
	desconectar_solicitado.emit()
