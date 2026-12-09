
extends Control

signal voltar_solicitado
signal minigame_concluido

@onready var instrucao = $VBoxContainer/Instrucao
@onready var historico = $VBoxContainer/Historico
@onready var campo_palavra = $VBoxContainer/CampoPalavra
@onready var botao_confirmar = $VBoxContainer/BotaoConfirmar

var palavras = [
	"LINUX",
	"MOUSE",
	"SENHA",
	"PLACA",
	"DISCO",
	"CABOS",
	"CODAR",
	"PIXEL"
]

var palavra_secreta = ""
var tentativas_restantes = 6
var jogo_terminado = false


func _ready():
	botao_confirmar.pressed.connect(_verificar_palavra)
	campo_palavra.text_submitted.connect(_verificar_palavra_texto)
	$VBoxContainer/BotaoVoltar.pressed.connect(_voltar)

	campo_palavra.max_length = 5
	campo_palavra.placeholder_text = "DIGITE UMA PALAVRA"

	iniciar_minigame()


func iniciar_minigame():
	palavra_secreta = palavras.pick_random()

	tentativas_restantes = 6
	jogo_terminado = false

	historico.clear()
	instrucao.text = "DESCUBRA A PALAVRA DE 5 LETRAS."
	campo_palavra.clear()
	campo_palavra.editable = true
	botao_confirmar.disabled = false


func _verificar_palavra():
	if jogo_terminado:
		return

	var tentativa = campo_palavra.text.strip_edges().to_upper()

	if tentativa.length() != 5:
		instrucao.text = "DIGITE EXATAMENTE 5 LETRAS."
		return

	for i in range(5):
		var letra = tentativa.substr(i, 1)

		if letra < "A" or letra > "Z":
			instrucao.text = "USE SOMENTE LETRAS SEM ACENTOS."
			return

	tentativas_restantes -= 1

	var cores: Array[String] = []
	var letras_restantes: Dictionary = {}

	for i in range(5):
		cores.append("gray")

		var secreta = palavra_secreta.substr(i, 1)
		var digitada = tentativa.substr(i, 1)

		if secreta == digitada:
			cores[i] = "green"
		else:
			letras_restantes[secreta] = letras_restantes.get(secreta, 0) + 1

	for i in range(5):
		if cores[i] == "green":
			continue

		var letra = tentativa.substr(i, 1)

		if letras_restantes.get(letra, 0) > 0:
			cores[i] = "yellow"
			letras_restantes[letra] -= 1

	var linha = ""

	for i in range(5):
		var cor = "#3A3A3C"

		if cores[i] == "green":
			cor = "#538D4E"
		elif cores[i] == "yellow":
			cor = "#B59F3B"

		var letra = tentativa.substr(i, 1)

		linha += "[bgcolor=" + cor + "][color=#FFFFFF]  " + letra + "  [/color][/bgcolor] "

	historico.append_text(linha + "\n")

	campo_palavra.clear()

	if tentativa == palavra_secreta:
		jogo_terminado = true
		instrucao.text = "ACESSO AUTORIZADO! VOCÊ DESCOBRIU A PALAVRA."
		campo_palavra.editable = false
		botao_confirmar.disabled = true
		minigame_concluido.emit()
		return

	if tentativas_restantes <= 0:
		jogo_terminado = true
		instrucao.text = "ACESSO NEGADO! PALAVRA: " + palavra_secreta
		campo_palavra.editable = false
		botao_confirmar.disabled = true
		return

	instrucao.text = "TENTATIVAS RESTANTES: " + str(tentativas_restantes)


func _verificar_palavra_texto(_texto):
	_verificar_palavra()


func _voltar():
	voltar_solicitado.emit()
