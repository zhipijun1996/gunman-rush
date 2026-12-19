extends Node2D
## Keep the stock accepted-hit receipt and particles with either body renderer.
var feedback_sample: EnemyFeedback01
func _ready() -> void:
	var enemy := get_parent().get_node("Actor") as EnemyActor
	feedback_sample = EnemyFeedback01.new(enemy.health,enemy.definition)
	var chips := EnemyFeedback01Particles.new()
	add_child(chips)
	chips.bind(feedback_sample,enemy.damageable)
func _process(delta: float) -> void:
	feedback_sample.advance(delta)
func _exit_tree() -> void:
	feedback_sample.dispose()
