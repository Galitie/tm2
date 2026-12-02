extends State
class_name BeingThrown

var monster: CharacterBody2D



func Enter():
	monster.velocity = Vector2.ZERO
	get_tree().create_tween().tween_property( monster, "rotation_degrees", 180, .25)
	monster.global_position = monster.tyler_position.throw_position.global_position
	monster.animation_player.play("idle")
	
func Update(delta:float):
	monster.global_position = monster.tyler_position.throw_position.global_position
	#if monster.sent_flying:
		#monster.global_position += Vector2(monster.knockback, -1.0) * 2000.0 * delta


func animation_finished(anim_name: String) -> void:
	pass
