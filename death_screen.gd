extends Control

func _ready():
	$AnimationPlayer.play("death_animation")
	await get_tree().create_timer(0.5).timeout
	$DeathSound.play()
	
