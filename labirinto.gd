extends Node3D

func _ready():
	sincronizar_paredes(self)


func sincronizar_paredes(no):
	if no is StaticBody3D:
		var mesh = no.get_node_or_null("MeshInstance3D")
		var colisao = no.get_node_or_null("CollisionShape3D")

		if mesh and colisao:
			if mesh.mesh is BoxMesh and colisao.shape is BoxShape3D:
				colisao.shape = colisao.shape.duplicate()
				colisao.shape.size = mesh.mesh.size

	for filho in no.get_children():
		sincronizar_paredes(filho)
