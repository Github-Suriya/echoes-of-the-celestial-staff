class_name DefaultHumanoidGameplayTest
extends Node2D

## DefaultHumanoidGameplayTest
## Playable test scene where the DEFAULT HUMANOID is driven by the production
## 2D PlayerController and gameplay systems (locomotion, combat, defense, health).

const DefaultHumanoidVisualScript = preload("res://tests/gameplay/default_humanoid_visual.gd")

@onready var player: PlayerController = $Player
@onready var dummy: Node2D = $World/CombatTestDummy if has_node("World/CombatTestDummy") else null

# UI References
@onready var ui_char_label: Label = $UI/Panel/VBox/CharLabel
@onready var ui_movement_label: Label = $UI/Panel/VBox/MovementLabel
@onready var ui_combat_label: Label = $UI/Panel/VBox/CombatLabel
@onready var ui_defense_label: Label = $UI/Panel/VBox/DefenseLabel
@onready var ui_health_label: Label = $UI/Panel/VBox/HealthLabel
@onready var ui_anim_label: Label = $UI/Panel/VBox/AnimLabel
@onready var ui_vel_label: Label = $UI/Panel/VBox/VelLabel

var humanoid_visual: Node2D = null

func _ready() -> void:
	print("--- DEFAULT HUMANOID PLAYABLE GAMEPLAY TEST INITIALIZING ---")
	_setup_humanoid_visual()
	_setup_ui_buttons()
	print("--- DEFAULT HUMANOID PLAYABLE GAMEPLAY TEST READY ---")

func _setup_humanoid_visual() -> void:
	if player == null:
		push_error("DefaultHumanoidGameplayTest: Player node not found!")
		return

	var visuals_root = player.get_node_or_null("Visuals")
	if visuals_root == null:
		push_error("DefaultHumanoidGameplayTest: Visuals node not found on Player!")
		return

	# Check if DefaultHumanoidVisual already attached
	humanoid_visual = visuals_root.get_node_or_null("DefaultHumanoidVisual")
	if humanoid_visual == null:
		humanoid_visual = DefaultHumanoidVisualScript.new()
		humanoid_visual.name = "DefaultHumanoidVisual"
		visuals_root.add_child(humanoid_visual)

func _setup_ui_buttons() -> void:
	var hurt_btn = get_node_or_null("UI/Panel/VBox/HBoxButtons/HurtBtn")
	if hurt_btn != null and not hurt_btn.pressed.is_connected(apply_test_damage.bind(25.0)):
		hurt_btn.pressed.connect(apply_test_damage.bind(25.0))
		
	var kill_btn = get_node_or_null("UI/Panel/VBox/HBoxButtons/KillBtn")
	if kill_btn != null and not kill_btn.pressed.is_connected(apply_test_damage.bind(100.0)):
		kill_btn.pressed.connect(apply_test_damage.bind(100.0))
		
	var heal_btn = get_node_or_null("UI/Panel/VBox/HBoxButtons/HealBtn")
	if heal_btn != null and not heal_btn.pressed.is_connected(heal_player.bind(50.0)):
		heal_btn.pressed.connect(heal_player.bind(50.0))
		
	var respawn_btn = get_node_or_null("UI/Panel/VBox/HBoxButtons/RespawnBtn")
	if respawn_btn != null and not respawn_btn.pressed.is_connected(respawn_player):
		respawn_btn.pressed.connect(respawn_player)

func _process(_delta: float) -> void:
	_update_debug_ui()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
		
	match event.keycode:
		KEY_H: # Hurt test
			apply_test_damage(25.0)
		KEY_X: # Lethal damage test
			apply_test_damage(100.0)
		KEY_R: # Respawn / Reset
			respawn_player()

func _update_debug_ui() -> void:
	if player == null:
		return

	# Movement State
	var mov_state_str = "IDLE"
	var sm = player.get_node_or_null("StateMachine")
	if sm != null and sm.get("current_state") != null:
		var st_node = sm.current_state
		if st_node is Node:
			mov_state_str = st_node.name.to_upper()
	if ui_movement_label:
		ui_movement_label.text = "Movement State: %s" % mov_state_str

	# Combat State
	var combat_str = "NONE"
	var combat = player.get_node_or_null("Components/CombatController")
	if combat != null and combat.has_method("is_attacking") and combat.is_attacking():
		var atk = combat.get_current_attack()
		if atk != null:
			combat_str = "%s (%s)" % [atk.attack_id.to_upper(), combat.get_attack_phase_name()]
		else:
			combat_str = "ATTACKING"
	if ui_combat_label:
		ui_combat_label.text = "Combat State: %s" % combat_str

	# Defense State
	var def_str = "NORMAL"
	var defense = player.get_node_or_null("Components/DefenseController")
	if defense != null:
		if defense.get("is_dodging"):
			def_str = "DODGING (i-frames: %s)" % str(defense.get("is_invulnerable_to_damage"))
		elif defense.get("is_parrying"):
			def_str = "PARRYING"
	if ui_defense_label:
		ui_defense_label.text = "Defense State: %s" % def_str

	# Health State
	var hp_str = "-- / --"
	var health = player.get_node_or_null("Components/HealthComponent")
	if health != null:
		hp_str = "%.0f / %.0f %s" % [health.current_health, health.max_health, "[DEAD]" if health.is_dead() else ""]
	if ui_health_label:
		ui_health_label.text = "Health: %s" % hp_str

	# Animation State
	var cur_anim = "none"
	if humanoid_visual != null and humanoid_visual.animation_player != null:
		cur_anim = humanoid_visual.current_animation_name
	if ui_anim_label:
		ui_anim_label.text = "Animation: %s" % cur_anim

	# Velocity
	if ui_vel_label:
		ui_vel_label.text = "Velocity: X=%.1f  Y=%.1f  |  Facing: %s" % [
			player.velocity.x, player.velocity.y, "RIGHT" if player.facing_direction > 0 else "LEFT"
		]

# ==============================================================================
# TEST ACTIONS
# ==============================================================================

func apply_test_damage(amount: float) -> void:
	if player == null:
		return
	var health = player.get_node_or_null("Components/HealthComponent")
	if health != null and health.has_method("take_damage"):
		health.take_damage(amount)

func heal_player(amount: float) -> void:
	if player == null:
		return
	var health = player.get_node_or_null("Components/HealthComponent")
	if health != null and health.has_method("heal"):
		health.heal(amount)

func respawn_player() -> void:
	if player == null:
		return
	var health = player.get_node_or_null("Components/HealthComponent")
	if health != null and health.has_method("reset"):
		health.reset()
	var respawn = player.get_node_or_null("Components/PlayerRespawn")
	if respawn != null and respawn.has_method("respawn"):
		respawn.respawn()
	else:
		player.global_position = Vector2(100, 200)
		player.velocity = Vector2.ZERO
	if humanoid_visual != null:
		humanoid_visual.is_locked_action = false
		humanoid_visual.play_visual_animation("idle")
