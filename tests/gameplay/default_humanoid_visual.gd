class_name DefaultHumanoidVisual
extends Node2D

## DefaultHumanoidVisual
## Live 3D-in-2D visual representation of the Default Humanoid character.
## Seamlessly binds the 3D default humanoid AnimationPlayer to the existing
## 2D PlayerController, PlayerMovement, CombatController, DefenseController,
## and HealthComponent.

const ANIM_DIR = "res://assets/characters/default_humanoid/animations/"

# Animation file source mapping
const ANIMATION_SOURCES: Dictionary = {
	"idle": "Idle.fbx",
	"walk": "Walking.fbx",
	"run": "Running.fbx",
	"jump": "Jumping.fbx",
	"fall": "Falling To Landing.fbx",
	"land": "Landing.fbx",
	"dodge": "Dodging Back.fbx",
	"roll": "Stand To Roll.fbx",
	"attack_01": "Attack 1.fbx",
	"attack_02": "Attack 2.fbx",
	"attack_03": "Attack 3.fbx",
	"heavy_attack": "Heavy Attack.fbx",
	"hurt": "Injured Hurting Idle.fbx",
	"death": "Death.fbx",
	"block_idle": "Standing Block Idle.fbx",
	"knockdown": "Sweep Fall.fbx"
}

const LOOPING_ANIMS: Array[String] = ["idle", "walk", "walk_inplace", "run", "run_inplace", "block_idle", "hurt"]

# Anti-Gravity preparation mapping
const STATE_MAP: Dictionary = {
	"normal_idle": "idle",
	"normal_walk": "walk_inplace",
	"normal_run": "run_inplace",
	"jump": "jump",
	"fall": "fall",
	"land": "land",
	"dodge": "dodge_inplace",
	"attack": "attack_01",
	"heavy_attack": "heavy_attack",
	"hurt": "hurt",
	"death": "death",
	"anti_gravity_start": "",
	"anti_gravity_idle": "",
	"anti_gravity_move": "",
	"anti_gravity_end": ""
}

var player: CharacterBody2D = null
var sub_viewport: SubViewport = null
var sprite_2d: Sprite2D = null
var animation_player: AnimationPlayer = null
var skeleton: Skeleton3D = null
var char_3d_root: Node3D = null

var current_animation_name: String = "idle"
var is_locked_action: bool = false
var hurt_timer: float = 0.0

func _ready() -> void:
	_discover_player()
	_setup_3d_viewport()
	_hide_placeholder_visuals()
	_connect_player_signals()
	play_visual_animation("idle")

func _discover_player() -> void:
	if owner is CharacterBody2D:
		player = owner as CharacterBody2D
	elif get_parent() is Node2D and get_parent().get_parent() is CharacterBody2D:
		player = get_parent().get_parent() as CharacterBody2D
	elif get_parent() is CharacterBody2D:
		player = get_parent() as CharacterBody2D

func _setup_3d_viewport() -> void:
	sub_viewport = SubViewport.new()
	sub_viewport.name = "HumanoidSubViewport"
	sub_viewport.size = Vector2i(256, 256)
	sub_viewport.transparent_bg = true
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub_viewport)

	var env_node = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.85, 0.90)
	env_node.environment = env
	sub_viewport.add_child(env_node)

	var sun = DirectionalLight3D.new()
	sun.position = Vector3(3.0, 6.0, 3.0)
	sun.rotation_degrees = Vector3(-35, 45, 0)
	sun.shadow_enabled = false
	sub_viewport.add_child(sun)

	var fill = DirectionalLight3D.new()
	fill.position = Vector3(-3.0, 4.0, -3.0)
	fill.rotation_degrees = Vector3(25, -135, 0)
	fill.light_color = Color(0.5, 0.55, 0.6)
	sub_viewport.add_child(fill)

	# Camera3D: Side view along X axis looking at character center
	var cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.1
	var eye = Vector3(3.5, 0.95, 0.0)
	var target = Vector3(0.0, 0.95, 0.0)
	cam.transform = Transform3D.IDENTITY.looking_at(target - eye, Vector3.UP)
	cam.position = eye
	sub_viewport.add_child(cam)

	# Character 3D model from Idle.fbx
	var base_sc = load(ANIM_DIR + "Idle.fbx") as PackedScene
	if base_sc:
		char_3d_root = base_sc.instantiate()
		sub_viewport.add_child(char_3d_root)
		animation_player = char_3d_root.find_child("AnimationPlayer", true, false)
		skeleton = char_3d_root.find_child("Skeleton3D", true, false)
		_build_animation_library()

	# Sprite2D displaying the live SubViewport texture in the 2D world
	sprite_2d = Sprite2D.new()
	sprite_2d.name = "HumanoidSprite2D"
	sprite_2d.texture = sub_viewport.get_texture()
	sprite_2d.centered = true
	# Position and scale so the 1.8m character aligns with the 46px 2D collision capsule
	sprite_2d.position = Vector2(0, -25)
	sprite_2d.scale = Vector2(0.24, 0.24)
	add_child(sprite_2d)

func _build_animation_library() -> void:
	if not animation_player:
		return
		
	var lib: AnimationLibrary
	if animation_player.has_animation_library(""):
		lib = animation_player.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		animation_player.add_animation_library("", lib)

	for anim_key in ANIMATION_SOURCES.keys():
		var fb_file = ANIM_DIR + ANIMATION_SOURCES[anim_key]
		if not ResourceLoader.exists(fb_file):
			continue
		var sc = load(fb_file) as PackedScene
		if not sc:
			continue
		var inst = sc.instantiate()
		var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
		if ap and ap.has_animation("mixamo_com"):
			var base_anim: Animation = ap.get_animation("mixamo_com").duplicate()
			base_anim.loop_mode = Animation.LOOP_LINEAR if anim_key in LOOPING_ANIMS else Animation.LOOP_NONE
			lib.add_animation(anim_key, base_anim)
			
			# Build in-place variant with anchored horizontal root motion
			var inplace_anim = _create_in_place_variant(base_anim)
			lib.add_animation(anim_key + "_inplace", inplace_anim)
		inst.free()

func _create_in_place_variant(source: Animation) -> Animation:
	var anim: Animation = source.duplicate()
	for t in range(anim.get_track_count()):
		var path_str = str(anim.track_get_path(t))
		if "Hips" in path_str and anim.track_get_type(t) == Animation.TYPE_POSITION_3D:
			var key_count = anim.track_get_key_count(t)
			if key_count > 0:
				var p0: Vector3 = anim.track_get_key_value(t, 0)
				for k in range(key_count):
					var val: Vector3 = anim.track_get_key_value(t, k)
					var inplace_val = Vector3(val.x - p0.x, val.y, 0.0)
					anim.track_set_key_value(t, k, inplace_val)
	return anim

func _hide_placeholder_visuals() -> void:
	var parent_node = get_parent()
	if parent_node != null:
		for child in parent_node.get_children():
			if child != self:
				if child is CanvasItem:
					child.visible = false

func _connect_player_signals() -> void:
	if player == null:
		return

	# CombatController connections
	var combat = player.get_node_or_null("Components/CombatController")
	if combat != null:
		combat.attack_started.connect(_on_attack_started)
		combat.attack_finished.connect(_on_attack_finished)

	# DefenseController connections
	var defense = player.get_node_or_null("Components/DefenseController")
	if defense != null:
		defense.dodge_started.connect(_on_dodge_started)
		defense.dodge_completed.connect(_on_dodge_completed)
		if defense.has_signal("parry_started"):
			defense.parry_started.connect(_on_parry_started)

	# HealthComponent connections
	var health = player.get_node_or_null("Components/HealthComponent")
	if health != null:
		health.damaged.connect(_on_damaged)
		health.died.connect(_on_died)

	# PlayerRespawn connection
	var respawn = player.get_node_or_null("Components/PlayerRespawn")
	if respawn != null and respawn.has_signal("respawned"):
		respawn.respawned.connect(_on_respawned)

func _process(delta: float) -> void:
	if player == null or animation_player == null:
		return

	# Handle hurt recovery timer
	if hurt_timer > 0.0:
		hurt_timer -= delta
		if hurt_timer <= 0.0:
			is_locked_action = false

	# If locked in attack, dodge, hurt, or death, do not override with locomotion
	if is_locked_action:
		return

	_update_locomotion_animation()

func _update_locomotion_animation() -> void:
	# Death check
	var health = player.get_node_or_null("Components/HealthComponent")
	if health != null and health.has_method("is_dead") and health.is_dead():
		play_visual_animation("death")
		is_locked_action = true
		return

	var vel: Vector2 = player.velocity
	var is_grounded: bool = player.is_on_floor() or is_zero_approx(vel.y)

	if not is_grounded and absf(vel.y) > 20.0:
		if vel.y < -20.0:
			play_visual_animation("jump")
		elif vel.y > 20.0:
			play_visual_animation("fall")
	else:
		# Check state machine state if landing
		var sm = player.get_node_or_null("StateMachine")
		if sm != null and sm.get("current_state") != null:
			var st_name: String = sm.current_state.name if sm.current_state is Node else ""
			if st_name == "Land":
				play_visual_animation("land")
				return

		var speed_x: float = absf(vel.x)
		if speed_x < 5.0:
			play_visual_animation("idle")
		elif speed_x < 140.0:
			play_visual_animation("walk_inplace")
		else:
			play_visual_animation("run_inplace")

func play_visual_animation(anim_name: String) -> void:
	if animation_player == null:
		return

	# Target animation lookup
	var target = anim_name
	if not animation_player.has_animation(target):
		if animation_player.has_animation(target.replace("_inplace", "")):
			target = target.replace("_inplace", "")

	if animation_player.has_animation(target):
		if current_animation_name != target or not animation_player.is_playing():
			current_animation_name = target
			animation_player.play(target)

# ==============================================================================
# COMBAT & DEFENSE SIGNAL HANDLERS
# ==============================================================================

func _on_attack_started(attack: AttackData) -> void:
	is_locked_action = true
	var a_id: StringName = attack.attack_id if attack != null else &""
	match a_id:
		&"light_1":
			play_visual_animation("attack_01")
		&"light_2":
			play_visual_animation("attack_02")
		&"light_3":
			play_visual_animation("attack_03")
		&"heavy_1":
			play_visual_animation("heavy_attack")
		_:
			play_visual_animation("attack_01")

func _on_attack_finished() -> void:
	is_locked_action = false

func _on_dodge_started(_dir: int) -> void:
	is_locked_action = true
	play_visual_animation("dodge_inplace")

func _on_dodge_completed() -> void:
	is_locked_action = false

func _on_parry_started() -> void:
	is_locked_action = true
	play_visual_animation("block_idle")
	# Automatically unlock after brief parry window
	get_tree().create_timer(0.25).timeout.connect(func(): is_locked_action = false)

func _on_damaged(_amount: float) -> void:
	var health = player.get_node_or_null("Components/HealthComponent")
	if health != null and health.has_method("is_dead") and health.is_dead():
		return
	is_locked_action = true
	hurt_timer = 0.35
	play_visual_animation("hurt")

func _on_died() -> void:
	is_locked_action = true
	hurt_timer = 0.0
	play_visual_animation("death")

func _on_respawned(_spawn_pos: Vector2 = Vector2.ZERO) -> void:
	is_locked_action = false
	hurt_timer = 0.0
	play_visual_animation("idle")

# ==============================================================================
# ANTI-GRAVITY INTERFACE PREPARATION
# ==============================================================================

func get_animation_for_state(state_name: String) -> String:
	return STATE_MAP.get(state_name, "")

func has_animation_for_state(state_name: String) -> bool:
	var anim_name: String = STATE_MAP.get(state_name, "")
	if anim_name.is_empty():
		return false
	return animation_player != null and animation_player.has_animation(anim_name)

func get_future_antigravity_states() -> Array[String]:
	return ["anti_gravity_start", "anti_gravity_idle", "anti_gravity_move", "anti_gravity_end"]
