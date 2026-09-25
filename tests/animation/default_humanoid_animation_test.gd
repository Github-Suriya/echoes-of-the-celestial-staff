class_name DefaultHumanoidAnimationTest
extends Node3D

## Isolated Temporary Test Scene for Default Humanoid Animations
## Evaluates visual quality of locomotion, combat, and state transitions
## WITHOUT modifying any existing characters or production gameplay code.

const ANIM_DIR = "res://assets/characters/default_humanoid/animations/"

# Animation file mapping as specified in requirements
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

# Looping animations
const LOOPING_ANIMATIONS: Array[String] = [
	"idle", "walk", "run", "block_idle", "hurt"
]

# Anti-Gravity State Interface Mapping (Future Preparation)
const STATE_MAP: Dictionary = {
	# Core baseline states
	"normal_idle": "idle",
	"normal_walk": "walk",
	"normal_run": "run",
	"jump": "jump",
	"fall": "fall",
	"land": "land",
	"dodge": "dodge",
	"attack": "attack_01",
	"heavy_attack": "heavy_attack",
	"hurt": "hurt",
	"death": "death",
	
	# Future Anti-Gravity states (placeholders - do not invent fake physics)
	"anti_gravity_start": "",
	"anti_gravity_idle": "",
	"anti_gravity_move": "",
	"anti_gravity_end": ""
}

# Ordered list for keypad cycling
const KEYPAD_ANIMATIONS: Array[Dictionary] = [
	{"key": "1", "name": "idle", "label": "1: Idle"},
	{"key": "2", "name": "walk", "label": "2: Walk"},
	{"key": "3", "name": "run", "label": "3: Run"},
	{"key": "4", "name": "jump", "label": "4: Jump"},
	{"key": "5", "name": "fall", "label": "5: Fall (Transition)"},
	{"key": "6", "name": "land", "label": "6: Land"},
	{"key": "7", "name": "dodge", "label": "7: Dodge Back"},
	{"key": "8", "name": "attack_01", "label": "8: Attack 1"},
	{"key": "9", "name": "attack_02", "label": "9: Attack 2"},
	{"key": "0", "name": "attack_03", "label": "0: Attack 3"},
	{"key": "Q", "name": "heavy_attack", "label": "Q: Heavy Attack"},
	{"key": "W", "name": "hurt", "label": "W: Hurt"},
	{"key": "E", "name": "death", "label": "E: Death"},
	{"key": "R", "name": "roll", "label": "R: Stand To Roll"},
	{"key": "B", "name": "block_idle", "label": "B: Block Idle"},
	{"key": "K", "name": "knockdown", "label": "K: Sweep Fall"}
]

@onready var character_root: Node3D = $DefaultHumanoid
@onready var animation_player: AnimationPlayer = $DefaultHumanoid/AnimationPlayer
@onready var skeleton: Skeleton3D = $DefaultHumanoid/Skeleton3D

@onready var cam_persp: Camera3D = $Cameras/PerspCamera
@onready var cam_side: Camera3D = $Cameras/SideCamera
@onready var cam_front: Camera3D = $Cameras/FrontCamera

@onready var hud: CanvasLayer = $HUD
@onready var anim_name_label: Label = $HUD/Panel/VBox/AnimNameLabel
@onready var anim_info_label: Label = $HUD/Panel/VBox/AnimInfoLabel
@onready var mode_label: Label = $HUD/Panel/VBox/ModeLabel
@onready var speed_label: Label = $HUD/Panel/VBox/SpeedLabel
@onready var btn_container: GridContainer = $HUD/Panel/VBox/GridContainer

var current_anim_index: int = 0
var is_in_place_mode: bool = false
var playback_speed: float = 1.0
var active_camera_index: int = 0 # 0: persp, 1: side, 2: front
var is_paused: bool = false

var registered_animation_names: Array[String] = []

func _ready() -> void:
	_setup_animation_library()
	_setup_cameras()
	_build_ui_buttons()
	_update_camera()
	play_animation_by_index(0)

func _process(_delta: float) -> void:
	_update_camera_tracking()
	_update_hud()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
		
	var key_code: Key = event.keycode
	
	match key_code:
		KEY_1: play_animation_named("idle")
		KEY_2: play_animation_named("walk")
		KEY_3: play_animation_named("run")
		KEY_4: play_animation_named("jump")
		KEY_5: play_animation_named("fall")
		KEY_6: play_animation_named("land")
		KEY_7: play_animation_named("dodge")
		KEY_8: play_animation_named("attack_01")
		KEY_9: play_animation_named("attack_02")
		KEY_0: play_animation_named("attack_03")
		KEY_Q: play_animation_named("heavy_attack")
		KEY_W: play_animation_named("hurt")
		KEY_E: play_animation_named("death")
		KEY_R: play_animation_named("roll")
		KEY_B: play_animation_named("block_idle")
		KEY_K: play_animation_named("knockdown")
		
		KEY_SPACE:
			toggle_pause()
		KEY_M:
			toggle_in_place_mode()
		KEY_C:
			cycle_camera()
		KEY_BRACKETLEFT:
			change_playback_speed(-0.25)
		KEY_BRACKETRIGHT:
			change_playback_speed(0.25)
		KEY_BACKSPACE, KEY_HOME:
			reset_character_position()
		KEY_LEFT:
			cycle_animation(-1)
		KEY_RIGHT:
			cycle_animation(1)

# ==============================================================================
# ANIMATION LIBRARY & IN-PLACE PROCESSING
# ==============================================================================

func _setup_animation_library() -> void:
	if not animation_player:
		push_error("DefaultHumanoidAnimationTest: Missing AnimationPlayer!")
		return
		
	var lib: AnimationLibrary
	if animation_player.has_animation_library(""):
		lib = animation_player.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		animation_player.add_animation_library("", lib)
		
	registered_animation_names.clear()
	
	for anim_key in ANIMATION_SOURCES.keys():
		var file_name: String = ANIMATION_SOURCES[anim_key]
		var file_path = ANIM_DIR + file_name
		
		if not ResourceLoader.exists(file_path):
			push_warning("Animation file does not exist: %s" % file_path)
			continue
			
		var scene_res = load(file_path) as PackedScene
		if not scene_res:
			push_warning("Failed to load PackedScene: %s" % file_path)
			continue
			
		var temp_inst = scene_res.instantiate()
		var temp_ap: AnimationPlayer = temp_inst.find_child("AnimationPlayer", true, false)
		
		if temp_ap and temp_ap.has_animation("mixamo_com"):
			var base_anim: Animation = temp_ap.get_animation("mixamo_com").duplicate()
			
			# Configure loop mode
			if anim_key in LOOPING_ANIMATIONS:
				base_anim.loop_mode = Animation.LOOP_LINEAR
			else:
				base_anim.loop_mode = Animation.LOOP_NONE
				
			# Add standard animation (retaining natural motion)
			lib.add_animation(anim_key, base_anim)
			registered_animation_names.append(anim_key)
			
			# Create in-place variant (isolating horizontal root motion, preserving vertical bob)
			var inplace_anim: Animation = _create_in_place_variant(base_anim)
			lib.add_animation(anim_key + "_inplace", inplace_anim)
			
		temp_inst.free()
		
	# Register aliases for clean state mappings
	_register_aliases(lib)
	print("DefaultHumanoidAnimationTest: Successfully registered %d primary animations." % registered_animation_names.size())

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
					# Keep X sway and Y bobbing; anchor Z to 0.0
					var inplace_val = Vector3(val.x - p0.x, val.y, 0.0)
					anim.track_set_key_value(t, k, inplace_val)
	return anim

func _register_aliases(lib: AnimationLibrary) -> void:
	var aliases = {
		"normal_idle": "idle",
		"normal_walk": "walk",
		"normal_run": "run",
		"fall_to_landing": "fall",
		"dodge_roll": "roll",
		"stand_to_roll": "roll",
		"sweep_fall": "knockdown"
	}
	for alias_name in aliases.keys():
		var target_name: String = aliases[alias_name]
		if lib.has_animation(target_name):
			lib.add_animation(alias_name, lib.get_animation(target_name))

# ==============================================================================
# PLAYBACK & CONTROL
# ==============================================================================

func play_animation_by_index(idx: int) -> void:
	if KEYPAD_ANIMATIONS.is_empty():
		return
	current_anim_index = wrapi(idx, 0, KEYPAD_ANIMATIONS.size())
	var anim_name: String = KEYPAD_ANIMATIONS[current_anim_index]["name"]
	play_animation_named(anim_name)

func play_animation_named(base_name: String) -> void:
	var target_anim = base_name + ("_inplace" if is_in_place_mode else "")
	if not animation_player.has_animation(target_anim):
		target_anim = base_name
		
	if animation_player.has_animation(target_anim):
		animation_player.speed_scale = playback_speed
		animation_player.play(target_anim)
		is_paused = false
		
		# Find index in KEYPAD_ANIMATIONS
		for i in range(KEYPAD_ANIMATIONS.size()):
			if KEYPAD_ANIMATIONS[i]["name"] == base_name:
				current_anim_index = i
				break

func cycle_animation(dir: int) -> void:
	play_animation_by_index(current_anim_index + dir)

func toggle_pause() -> void:
	if animation_player.is_playing():
		animation_player.pause()
		is_paused = true
	else:
		animation_player.play()
		is_paused = false

func toggle_in_place_mode() -> void:
	is_in_place_mode = not is_in_place_mode
	var cur_anim = KEYPAD_ANIMATIONS[current_anim_index]["name"]
	var cur_pos = animation_player.current_animation_position
	play_animation_named(cur_anim)
	animation_player.seek(cur_pos, true)

func change_playback_speed(delta: float) -> void:
	playback_speed = clampf(playback_speed + delta, 0.25, 2.0)
	animation_player.speed_scale = playback_speed

func set_playback_speed(speed: float) -> void:
	playback_speed = clampf(speed, 0.25, 2.0)
	animation_player.speed_scale = playback_speed

func reset_character_position() -> void:
	if character_root:
		character_root.global_position = Vector3.ZERO

# ==============================================================================
# CAMERA & TRACKING
# ==============================================================================

func _setup_cameras() -> void:
	# Perspective Camera (3/4 View)
	if cam_persp:
		cam_persp.fov = 60.0
	# Side Camera (Lateral Orthogonal View for 2D platformer evaluation)
	if cam_side:
		cam_side.fov = 50.0
	# Front Camera (Direct Sagittal View to check knee tracking / sideways drift)
	if cam_front:
		cam_front.fov = 50.0

func cycle_camera() -> void:
	active_camera_index = (active_camera_index + 1) % 3
	_update_camera()

func set_camera_view(view_idx: int) -> void:
	active_camera_index = clampi(view_idx, 0, 2)
	_update_camera()

func _update_camera() -> void:
	if cam_persp: cam_persp.current = (active_camera_index == 0)
	if cam_side: cam_side.current = (active_camera_index == 1)
	if cam_front: cam_front.current = (active_camera_index == 2)

func _update_camera_tracking() -> void:
	if not skeleton:
		return
	var hips_origin = skeleton.get_bone_global_pose(0).origin
	var target = Vector3(hips_origin.x, max(hips_origin.y, 0.7), hips_origin.z)
	
	if cam_persp and cam_persp.current:
		var eye = target + Vector3(2.4, 0.7, 2.4)
		cam_persp.global_position = eye
		cam_persp.look_at(target, Vector3.UP)
	elif cam_side and cam_side.current:
		var eye = target + Vector3(3.4, 0.1, 0.0)
		cam_side.global_position = eye
		cam_side.look_at(target, Vector3.UP)
	elif cam_front and cam_front.current:
		var eye = target + Vector3(0.0, 0.1, 3.4)
		cam_front.global_position = eye
		cam_front.look_at(target, Vector3.UP)

# ==============================================================================
# HUD & UI INTERACTION
# ==============================================================================

func _build_ui_buttons() -> void:
	if not btn_container:
		return
	for child in btn_container.get_children():
		child.queue_free()
		
	for i in range(KEYPAD_ANIMATIONS.size()):
		var item = KEYPAD_ANIMATIONS[i]
		var btn = Button.new()
		btn.text = item["label"]
		btn.custom_minimum_size = Vector2(130, 28)
		var anim_name = item["name"]
		btn.pressed.connect(func(): play_animation_named(anim_name))
		btn_container.add_child(btn)

	var pause_btn = get_node_or_null("HUD/Panel/VBox/ControlsHBox/PauseBtn")
	if pause_btn and not pause_btn.pressed.is_connected(toggle_pause):
		pause_btn.pressed.connect(toggle_pause)
	var mode_btn = get_node_or_null("HUD/Panel/VBox/ControlsHBox/ModeBtn")
	if mode_btn and not mode_btn.pressed.is_connected(toggle_in_place_mode):
		mode_btn.pressed.connect(toggle_in_place_mode)
	var cam_btn = get_node_or_null("HUD/Panel/VBox/ControlsHBox/CamBtn")
	if cam_btn and not cam_btn.pressed.is_connected(cycle_camera):
		cam_btn.pressed.connect(cycle_camera)
	var slow_btn = get_node_or_null("HUD/Panel/VBox/ControlsHBox/SlowBtn")
	if slow_btn and not slow_btn.pressed.is_connected(set_playback_speed.bind(0.5)):
		slow_btn.pressed.connect(set_playback_speed.bind(0.5))
	var normal_btn = get_node_or_null("HUD/Panel/VBox/ControlsHBox/NormalBtn")
	if normal_btn and not normal_btn.pressed.is_connected(set_playback_speed.bind(1.0)):
		normal_btn.pressed.connect(set_playback_speed.bind(1.0))
	var reset_btn = get_node_or_null("HUD/Panel/VBox/ControlsHBox/ResetBtn")
	if reset_btn and not reset_btn.pressed.is_connected(reset_character_position):
		reset_btn.pressed.connect(reset_character_position)

func _update_hud() -> void:
	if not anim_name_label or not animation_player:
		return
		
	var cur_name = animation_player.current_animation
	var length = animation_player.current_animation_length
	var pos = animation_player.current_animation_position
	
	anim_name_label.text = "ANIMATION: %s" % (cur_name if cur_name != "" else "None")
	anim_info_label.text = "Time: %.2fs / %.2fs  |  Loop: %s" % [
		pos, length, "Yes" if (cur_name in LOOPING_ANIMATIONS or cur_name.replace("_inplace", "") in LOOPING_ANIMATIONS) else "No"
	]
	mode_label.text = "Root Motion: %s (Key M to toggle)" % ("IN-PLACE" if is_in_place_mode else "FULL ROOT MOTION")
	speed_label.text = "Speed: %.2fx  |  State: %s" % [
		playback_speed, "PAUSED" if is_paused else "PLAYING"
	]

# ==============================================================================
# ANTI-GRAVITY PREPARATION INTERFACE
# ==============================================================================

func get_animation_for_state(state_name: String) -> String:
	return STATE_MAP.get(state_name, "")

func has_animation_for_state(state_name: String) -> bool:
	var anim_name: String = STATE_MAP.get(state_name, "")
	if anim_name.is_empty():
		return false
	return animation_player.has_animation(anim_name)

func get_supported_states() -> Array[String]:
	var result: Array[String] = []
	for st in STATE_MAP.keys():
		if not str(STATE_MAP[st]).is_empty():
			result.append(st)
	return result

func get_future_antigravity_states() -> Array[String]:
	return [
		"anti_gravity_start",
		"anti_gravity_idle",
		"anti_gravity_move",
		"anti_gravity_end"
	]
