extends Node3D

var velocidade = 45.0
var distancia_restante = 50.0

func _physics_process(delta):
	var passo = min(velocidade * delta, distancia_restante)
	
	position -= transform.basis.z.normalized() * passo
	
	distancia_restante -= passo
	
	if distancia_restante <= 0:
		queue_free() 
