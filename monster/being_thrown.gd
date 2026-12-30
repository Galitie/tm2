extends State
class_name BeingThrown

var monster: CharacterBody2D
var throw = false
var hit_ground = false
var random_direction
var tween: Tween

func Enter():
	random_direction = Vector2(randf_range(-1.0, 1.0),randf_range(-1.0, 1.0)).normalized()
	monster.velocity = Vector2.ZERO
	monster.animation_player.play("idle")
	monster.rotation_degrees = 0

	get_tree().create_tween().tween_property(monster, "rotation_degrees", 180, .25)
	get_tree().create_tween().tween_property(monster, "global_position", monster.tyler_position.throw_position.global_position, .25)
	await get_tree().create_timer(.5).timeout
	if monster.state_machine.current_state != self:
		return
	throw = true
	await get_tree().create_timer(1).timeout
	if monster.state_machine.current_state != self:
		return
	throw = false
	hit_ground = true


func Update(delta: float):
	if throw:
		monster.global_position += random_direction * 500 * delta
		monster.global_rotation += 10.0 * delta

	if hit_ground:
		monster.global_rotation = 0
		Controller.Vibrate(monster.player.controller_port, 1, 1, .50)
		hit_ground = false
		monster.velocity = Vector2.ZERO
		Controller.Vibrate(monster.player.controller_port, 1, 1, .50)
		monster.take_damage(null, "", true, monster.attack_type.TYLER)


func Exit():
	throw = false
	hit_ground = false
	if tween and tween.is_running():
		tween.kill()
	monster.global_rotation = 0


func animation_finished(_anim_name: String) -> void:
	pass


func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group('Walls'):
		print("went through wall!")
