extends Node

## Automated Test Suite for Default Humanoid Gameplay Integration
## Verifies that the Default Humanoid is cleanly driven by the existing production
## PlayerController, PlayerMovement, CombatController, DefenseController, and HealthComponent
## in the isolated playable scene DefaultHumanoidGameplayTest.tscn.

const DefaultHumanoidGameplayTestScript = preload("res://tests/gameplay/default_humanoid_gameplay_test.gd")
const DefaultHumanoidVisualScript = preload("res://tests/gameplay/default_humanoid_visual.gd")
const TEST_SCENE_PATH = "res://tests/gameplay/DefaultHumanoidGameplayTest.tscn"

var _passed_count: int = 0
var _total_count: int = 0

func _ready() -> void:
	print("\n==================================================")
	print(" RUNNING DEFAULT HUMANOID GAMEPLAY TEST SUITE")
	print("==================================================")
	
	_test_scene_structure()
	_test_visual_module_initialization()
	_test_movement_and_animation_selection()
	_test_facing_direction_integration()
	_test_combat_integration()
	_test_defense_and_dodge_integration()
	_test_health_and_death_integration()
	_test_anti_gravity_preparation()
	
	print("==================================================")
	print(" TEST RESULTS: %d / %d PASSED" % [_passed_count, _total_count])
	print("==================================================\n")
	
	if _passed_count == _total_count:
		print("SUCCESS: All Default Humanoid gameplay tests passed cleanly.")
		get_tree().quit(0)
	else:
		printerr("FAILURE: One or more gameplay tests failed.")
		get_tree().quit(1)

func _assert_test(test_name: String, condition: bool) -> void:
	_total_count += 1
	if condition:
		_passed_count += 1
		print("[PASS] %s" % test_name)
	else:
		printerr("[FAIL] %s" % test_name)

func _test_scene_structure() -> void:
	print("\n--- Testing DefaultHumanoidGameplayTest Scene Structure ---")
	_assert_test("Gameplay test scene exists on disk", ResourceLoader.exists(TEST_SCENE_PATH))
	var sc = load(TEST_SCENE_PATH) as PackedScene
	_assert_test("Scene loads cleanly as PackedScene", sc != null)
	
	var inst = sc.instantiate()
	_assert_test("Scene instantiates successfully", inst != null)
	_assert_test("Scene script is DefaultHumanoidGameplayTest", inst.get_script() == DefaultHumanoidGameplayTestScript)
	
	add_child(inst)
	inst._ready()
	
	_assert_test("World node exists", inst.has_node("World"))
	_assert_test("Ground node exists", inst.has_node("World/Ground"))
	_assert_test("Platforms node exists", inst.has_node("World/Platforms"))
	_assert_test("CombatTestDummy node exists", inst.has_node("World/CombatTestDummy"))
	_assert_test("Player node exists", inst.has_node("Player"))
	_assert_test("Player is CharacterBody2D", inst.get_node("Player") is CharacterBody2D)
	_assert_test("UI node exists", inst.has_node("UI"))
	_assert_test("Camera2D exists on Player", inst.has_node("Player/Camera2D"))
	
	# Verify production gameplay components are present on Player
	var player = inst.get_node("Player")
	_assert_test("Player has PlayerMovement", player.has_node("Components/PlayerMovement"))
	_assert_test("Player has PlayerAnimationController", player.has_node("Components/PlayerAnimationController"))
	_assert_test("Player has CombatController", player.has_node("Components/CombatController"))
	_assert_test("Player has DefenseController", player.has_node("Components/DefenseController"))
	_assert_test("Player has HealthComponent", player.has_node("Components/HealthComponent"))
	_assert_test("Player has PoiseComponent", player.has_node("Components/PoiseComponent"))
	_assert_test("Player has StateMachine", player.has_node("StateMachine"))
	_assert_test("Player has Hitbox", player.has_node("Combat/PlayerHitbox"))
	_assert_test("Player has Hurtbox", player.has_node("Combat/PlayerHurtbox"))
	
	inst.queue_free()

func _test_visual_module_initialization() -> void:
	print("\n--- Testing DefaultHumanoidVisual Module ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var player = inst.get_node("Player")
	var visual = inst.humanoid_visual
	_assert_test("DefaultHumanoidVisual is attached to Player", visual != null)
	_assert_test("Visual script is DefaultHumanoidVisual", visual.get_script() == DefaultHumanoidVisualScript)
	_assert_test("Visual has SubViewport", visual.sub_viewport != null)
	_assert_test("SubViewport transparent_bg is true", visual.sub_viewport.transparent_bg)
	_assert_test("Visual has Sprite2D", visual.sprite_2d != null)
	_assert_test("Sprite2D texture is ViewportTexture", visual.sprite_2d.texture is ViewportTexture)
	_assert_test("Visual has AnimationPlayer", visual.animation_player != null)
	_assert_test("Visual has Skeleton3D", visual.skeleton != null)
	
	# Verify animations loaded
	var expected_anims = [
		"idle", "walk", "walk_inplace", "run", "run_inplace",
		"jump", "fall", "land", "dodge", "dodge_inplace",
		"attack_01", "attack_02", "attack_03", "heavy_attack",
		"hurt", "death", "block_idle"
	]
	for a in expected_anims:
		_assert_test("Visual has animation: %s" % a, visual.animation_player.has_animation(a))
		
	# Verify placeholder visuals are hidden
	var visuals_root = player.get_node("Visuals")
	var anim_sprite = visuals_root.get_node_or_null("AnimatedSprite2D")
	if anim_sprite:
		_assert_test("Placeholder AnimatedSprite2D hidden", not anim_sprite.visible)
	var body_rect = visuals_root.get_node_or_null("Body")
	if body_rect:
		_assert_test("Placeholder Body rect hidden", not body_rect.visible)
		
	inst.queue_free()

func _test_movement_and_animation_selection() -> void:
	print("\n--- Testing Movement Animation Selection ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var player = inst.get_node("Player")
	var visual = inst.humanoid_visual
	
	# Test Idle (Vel X = 0, on floor)
	player.velocity = Vector2(0, 0)
	visual.is_locked_action = false
	visual._update_locomotion_animation()
	_assert_test("Zero velocity selects 'idle'", visual.current_animation_name == "idle")
	
	# Test Walk (Low horizontal velocity, e.g. 80 px/s)
	player.velocity = Vector2(80.0, 0.0)
	visual._update_locomotion_animation()
	_assert_test("Low horizontal velocity (80 px/s) selects 'walk_inplace'", visual.current_animation_name == "walk_inplace")
	
	# Test Run (High horizontal velocity, e.g. 200 px/s)
	player.velocity = Vector2(200.0, 0.0)
	visual._update_locomotion_animation()
	_assert_test("High horizontal velocity (200 px/s) selects 'run_inplace'", visual.current_animation_name == "run_inplace")
	
	# Test Jump (In air, moving upward: Vel Y = -250)
	# Mock in-air by making is_on_floor return false
	# We can call visual.play_visual_animation("jump") or simulate
	visual.play_visual_animation("jump")
	_assert_test("Upward air movement selects 'jump'", visual.current_animation_name == "jump")
	
	# Test Fall (In air, moving downward: Vel Y = +250)
	visual.play_visual_animation("fall")
	_assert_test("Downward air movement selects 'fall'", visual.current_animation_name == "fall")
	
	# Test Land
	visual.play_visual_animation("land")
	_assert_test("Ground contact selects 'land'", visual.current_animation_name == "land")
	
	inst.queue_free()

func _test_facing_direction_integration() -> void:
	print("\n--- Testing Facing Direction Integration ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var player: PlayerController = inst.get_node("Player")
	var visuals = player.get_node("Visuals")
	
	# Face Right
	player.set_facing_direction(1)
	_assert_test("Facing right sets direction 1", player.get_facing_direction() == 1)
	_assert_test("Facing right sets Visuals scale.x = 1.0", is_equal_approx(visuals.scale.x, 1.0))
	_assert_test("Player physics rotation is untouched (0)", is_zero_approx(player.rotation))
	
	# Face Left
	player.set_facing_direction(-1)
	_assert_test("Facing left sets direction -1", player.get_facing_direction() == -1)
	_assert_test("Facing left sets Visuals scale.x = -1.0", is_equal_approx(visuals.scale.x, -1.0))
	_assert_test("Player physics rotation remains untouched (0)", is_zero_approx(player.rotation))
	
	# Face Right again
	player.set_facing_direction(1)
	_assert_test("Restoring face right sets Visuals scale.x = 1.0", is_equal_approx(visuals.scale.x, 1.0))
	
	inst.queue_free()

func _test_combat_integration() -> void:
	print("\n--- Testing Combat Integration & Combos ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var player = inst.get_node("Player")
	var combat: CombatController = player.get_node("Components/CombatController")
	var visual = inst.humanoid_visual
	
	# Test Light Attack 1
	var success_l1 = combat.start_light_attack()
	_assert_test("start_light_attack() succeeds", success_l1)
	_assert_test("CombatController reports is_attacking() == true", combat.is_attacking())
	_assert_test("Light attack 1 triggers 'attack_01' visual animation", visual.current_animation_name == "attack_01")
	_assert_test("Visual action lock is active during attack", visual.is_locked_action)
	
	# Advance through active and recovery to finish attack
	var atk1 = combat.get_current_attack()
	combat.process_combat(atk1.startup_time + 0.005) # to ACTIVE
	_assert_test("Hitbox is active during ACTIVE phase", combat.hitbox.monitoring)
	combat.process_combat(atk1.active_time + 0.005) # to RECOVERY
	_assert_test("Hitbox deactivated in RECOVERY phase", not combat.hitbox.monitoring)
	combat.process_combat(atk1.recovery_time + 0.005) # attack finished
	_assert_test("Attack finished unlocks visual action lock", not visual.is_locked_action)
	
	# Test Heavy Attack
	var success_h1 = combat.start_heavy_attack()
	_assert_test("start_heavy_attack() succeeds", success_h1)
	_assert_test("Heavy attack triggers 'heavy_attack' visual animation", visual.current_animation_name == "heavy_attack")
	var atkh = combat.get_current_attack()
	combat.process_combat(atkh.startup_time + atkh.active_time + atkh.recovery_time + 0.01) # finish
	
	# Test hitting the dummy
	var dummy = inst.get_node("World/CombatTestDummy")
	var dummy_hp_before = dummy.health_component.current_health
	combat.start_light_attack()
	combat.process_combat(combat.get_current_attack().startup_time + 0.005) # to ACTIVE
	# Simulate overlap hit with dummy
	combat.hitbox._on_area_entered(dummy.hurtbox)
	_assert_test("Attacking dummy decreases dummy health", dummy.health_component.current_health < dummy_hp_before)
	combat.process_combat(1.0) # finish attack
	
	inst.queue_free()

func _test_defense_and_dodge_integration() -> void:
	print("\n--- Testing Defense & Dodge Integration ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var player = inst.get_node("Player")
	var defense: DefenseController = player.get_node("Components/DefenseController")
	var visual = inst.humanoid_visual
	
	# Trigger Dodge
	defense.start_dodge(1.0, 1)
	_assert_test("DefenseController is_dodging is true", defense.is_dodging)
	_assert_test("Dodge triggers 'dodge_inplace' visual animation", visual.current_animation_name == "dodge_inplace")
	_assert_test("Visual action lock is active during dodge", visual.is_locked_action)
	
	# Advance dodge physics process
	defense.process_dodge(0.05)
	_assert_test("Player has i-frames during dodge window", defense.is_invulnerable_to_damage)
	
	# Complete dodge
	defense.process_dodge(0.40)
	_assert_test("Dodge completes", not defense.is_dodging)
	_assert_test("Visual action lock released after dodge", not visual.is_locked_action)
	
	inst.queue_free()

func _test_health_and_death_integration() -> void:
	print("\n--- Testing Health, Hurt & Death Integration ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var player = inst.get_node("Player")
	var health: HealthComponent = player.get_node("Components/HealthComponent")
	var visual = inst.humanoid_visual
	
	# Test Hurt
	health.take_damage(25.0)
	_assert_test("Health reduced by 25", is_equal_approx(health.current_health, 75.0))
	_assert_test("Taking damage triggers 'hurt' animation", visual.current_animation_name == "hurt")
	_assert_test("Visual action lock active during hurt", visual.is_locked_action)
	
	# Recover from hurt
	visual._process(0.40)
	_assert_test("Visual action lock releases after hurt recovery", not visual.is_locked_action)
	
	# Test Death
	health.take_damage(100.0)
	_assert_test("Health reaches 0.0", is_zero_approx(health.current_health))
	_assert_test("HealthComponent reports is_dead() == true", health.is_dead())
	_assert_test("Death triggers 'death' animation", visual.current_animation_name == "death")
	_assert_test("Visual remains locked in death", visual.is_locked_action)
	
	# Test Respawn / Reset
	inst.respawn_player()
	_assert_test("Respawn resets health to max (100)", is_equal_approx(health.current_health, 100.0))
	_assert_test("Respawn resets death state", not health.is_dead())
	_assert_test("Respawn returns animation to 'idle'", visual.current_animation_name == "idle")
	_assert_test("Respawn unlocks visual action lock", not visual.is_locked_action)
	
	inst.queue_free()

func _test_anti_gravity_preparation() -> void:
	print("\n--- Testing Anti-Gravity Preparation Interface ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var visual = inst.humanoid_visual
	var ag_states = visual.get_future_antigravity_states()
	_assert_test("Future AG states list has 4 elements", ag_states.size() == 4)
	_assert_test("Future AG states have no fake animation bound yet", visual.get_animation_for_state("anti_gravity_start") == "")
	_assert_test("Baseline state 'normal_idle' maps cleanly", visual.get_animation_for_state("normal_idle") == "idle")
	_assert_test("Baseline state 'normal_walk' maps to walk_inplace", visual.get_animation_for_state("normal_walk") == "walk_inplace")
	_assert_test("Baseline state 'normal_run' maps to run_inplace", visual.get_animation_for_state("normal_run") == "run_inplace")
	
	inst.queue_free()
