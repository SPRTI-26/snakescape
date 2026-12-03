extends StaticBody3D

@onready var mesh = $MeshInstance3D
@onready var colisao = $CollisionShape3D

func _ready():
	atualizar_colisao()

func atualizar_colisao():
	var tamanho = mesh.mesh.size
	colisao.shape.size = tamanho
