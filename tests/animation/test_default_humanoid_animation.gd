extends Node

## Automated Test Suite for Default Humanoid Animation Test (Isolated)
## Verifies asset loading, animation registration, playback, skeleton integrity,
## in-place root motion isolation, and future anti-gravity state preparation.

const DefaultHumanoidTestScript = preload("res://tests/animation/default_humanoid_animation_test.gd")
const ANIM_DIR = "res://assets/characters/default_humanoid/animations/"
const TEST_SCENE_PATH = "res://tests/animation/DefaultHumanoidAnimationTest.tscn"

var _passed_count: int = 0
var _total_count: int = 0

const EXPECTED_FILES = [
	"Attack 1.fbx",
	"Attack 2.fbx",
	"Attack 3.fbx",
	"Death.fbx",
	"Dodging Back.fbx",
	"Falling To Landing.fbx",
	"Heavy Attack.fbx",
	"Idle.fbx",
	"Injured Hurting Idle.fbx",
	"Jumping.fbx",
	"Landing.fbx",
	"Running.fbx",
	"Standing Block Idle.fbx",
	"Stand To Roll.fbx",
	"Sweep Fall.fbx",
	"Walking.fbx"
]

const EXPECTED_ANIM_NAMES = [
	"idle",
	"walk",
	"run",
	"jump",
	"fall",
	"land",
	"dodge",
	"roll",
	"attack_01",
	"attack_02",
	"attack_03",
	"heavy_attack",
	"hurt",
	"death",
	"block_idle",
	"knockdown"
]

func _ready() -> void:
	print("\n==================================================")
	print(" RUNNING DEFAULT HUMANOID ANIMATION TEST SUITE")
	print("==================================================")
	
	_test_animation_source_files_exist()
	_test_test_scene_instantiation()
	_test_animation_registration()
	_test_skeleton_and_bone_integrity()
	_test_animation_playback()
	_test_root_motion_isolation()
	_test_anti_gravity_interface_preparation()
	
	print("==================================================")
	print(" TEST RESULTS: %d / %d PASSED" % [_passed_count, _total_count])
	print("==================================================\n")
	
	if _passed_count == _total_count:
		print("SUCCESS: All Default Humanoid Animation tests passed cleanly.")
		get_tree().quit(0)
	else:
		printerr("FAILURE: One or more animation tests failed.")
		get_tree().quit(1)

func _assert_test(test_name: String, condition: bool) -> void:
	_total_count += 1
	if condition:
		_passed_count += 1
		print("[PASS] %s" % test_name)
	else:
		printerr("[FAIL] %s" % test_name)

func _test_animation_source_files_exist() -> void:
	print("\n--- Testing Animation Source Files on Disk ---")
	for file_name in EXPECTED_FILES:
		var path = ANIM_DIR + file_name
		_assert_test("FBX file exists: %s" % file_name, FileAccess.file_exists(path))
		var res = load(path)
		_assert_test("FBX loads as PackedScene: %s" % file_name, res is PackedScene)

func _test_test_scene_instantiation() -> void:
	print("\n--- Testing DefaultHumanoidAnimationTest Scene ---")
	_assert_test("Scene file exists: %s" % TEST_SCENE_PATH, ResourceLoader.exists(TEST_SCENE_PATH))
	var sc = load(TEST_SCENE_PATH) as PackedScene
	_assert_test("Scene loads cleanly as PackedScene", sc != null)
	
	var inst = sc.instantiate()
	_assert_test("Scene instantiates", inst != null)
	_assert_test("Scene has test script attached", inst.get_script() == DefaultHumanoidTestScript)
	
	add_child(inst)
	inst._ready()
	
	_assert_test("DefaultHumanoid node present", inst.has_node("DefaultHumanoid"))
	_assert_test("Skeleton3D node present", inst.find_child("Skeleton3D", true, false) is Skeleton3D)
	_assert_test("AnimationPlayer node present", inst.find_child("AnimationPlayer", true, false) is AnimationPlayer)
	_assert_test("Cameras node present", inst.has_node("Cameras"))
	_assert_test("PerspCamera present", inst.has_node("Cameras/PerspCamera"))
	_assert_test("SideCamera present", inst.has_node("Cameras/SideCamera"))
	_assert_test("FrontCamera present", inst.has_node("Cameras/FrontCamera"))
	_assert_test("HUD present", inst.has_node("HUD"))
	
	inst.queue_free()

func _test_animation_registration() -> void:
	print("\n--- Testing Animation Registration & Aliases ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var ap: AnimationPlayer = inst.animation_player
	_assert_test("AnimationPlayer is valid", ap != null)
	
	for anim_name in EXPECTED_ANIM_NAMES:
		_assert_test("Animation registered: '%s'" % anim_name, ap.has_animation(anim_name))
		var anim = ap.get_animation(anim_name)
		_assert_test("Animation '%s' has duration > 0" % anim_name, anim.length > 0.0)
		_assert_test("Animation '%s' has tracks" % anim_name, anim.get_track_count() > 0)
		
	# Check loop modes
	_assert_test("Idle loops", ap.get_animation("idle").loop_mode == Animation.LOOP_LINEAR)
	_assert_test("Walk loops", ap.get_animation("walk").loop_mode == Animation.LOOP_LINEAR)
	_assert_test("Run loops", ap.get_animation("run").loop_mode == Animation.LOOP_LINEAR)
	_assert_test("Attack 1 does NOT loop", ap.get_animation("attack_01").loop_mode == Animation.LOOP_NONE)
	_assert_test("Death does NOT loop", ap.get_animation("death").loop_mode == Animation.LOOP_NONE)
	
	# Check aliases
	_assert_test("Alias normal_idle registered", ap.has_animation("normal_idle"))
	_assert_test("Alias normal_walk registered", ap.has_animation("normal_walk"))
	_assert_test("Alias normal_run registered", ap.has_animation("normal_run"))
	_assert_test("Alias fall_to_landing registered", ap.has_animation("fall_to_landing"))
	_assert_test("Alias dodge_roll registered", ap.has_animation("dodge_roll"))
	_assert_test("Alias sweep_fall registered", ap.has_animation("sweep_fall"))
	
	inst.queue_free()

func _test_skeleton_and_bone_integrity() -> void:
	print("\n--- Testing Skeleton and Mesh Hierarchy ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var sk: Skeleton3D = inst.skeleton
	_assert_test("Skeleton3D exists", sk != null)
	_assert_test("Skeleton has 65 bones", sk.get_bone_count() == 65)
	
	var required_bones = [
		"mixamorig_Hips",
		"mixamorig_Spine",
		"mixamorig_Spine1",
		"mixamorig_Spine2",
		"mixamorig_Neck",
		"mixamorig_Head",
		"mixamorig_LeftArm",
		"mixamorig_RightArm",
		"mixamorig_LeftForeArm",
		"mixamorig_RightForeArm",
		"mixamorig_LeftHand",
		"mixamorig_RightHand",
		"mixamorig_LeftUpLeg",
		"mixamorig_RightUpLeg",
		"mixamorig_LeftLeg",
		"mixamorig_RightLeg",
		"mixamorig_LeftFoot",
		"mixamorig_RightFoot"
	]
	
	for bone_name in required_bones:
		var b_idx = sk.find_bone(bone_name)
		_assert_test("Bone exists: %s" % bone_name, b_idx >= 0)
		
	var surface: MeshInstance3D = inst.find_child("Beta_Surface", true, false)
	var joints: MeshInstance3D = inst.find_child("Beta_Joints", true, false)
	_assert_test("Beta_Surface mesh exists", surface != null and surface.mesh != null)
	_assert_test("Beta_Joints mesh exists", joints != null and joints.mesh != null)
	
	inst.queue_free()

func _test_animation_playback() -> void:
	print("\n--- Testing Animation Playback ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var test_anims = ["idle", "walk", "run", "jump", "fall", "land", "dodge", "attack_01", "heavy_attack", "hurt", "death"]
	for a_name in test_anims:
		inst.play_animation_named(a_name)
		_assert_test("Playback active for: %s" % a_name, inst.animation_player.current_animation == a_name)
		_assert_test("Animation is playing: %s" % a_name, inst.animation_player.is_playing())
		inst.animation_player.advance(0.1)
		_assert_test("Animation advanced position > 0: %s" % a_name, inst.animation_player.current_animation_position > 0.0)
		
	# Test cycling
	inst.play_animation_by_index(0)
	_assert_test("Indexed play 0 is idle", inst.animation_player.current_animation == "idle")
	inst.cycle_animation(1)
	_assert_test("Cycling +1 is walk", inst.animation_player.current_animation == "walk")
	inst.cycle_animation(1)
	_assert_test("Cycling +2 is run", inst.animation_player.current_animation == "run")
	
	# Test pause / play
	inst.toggle_pause()
	_assert_test("Pause toggle pauses playback", inst.is_paused and not inst.animation_player.is_playing())
	inst.toggle_pause()
	_assert_test("Resume toggle resumes playback", not inst.is_paused and inst.animation_player.is_playing())
	
	inst.queue_free()

func _test_root_motion_isolation() -> void:
	print("\n--- Testing Root Motion Isolation & In-Place Mode ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var ap = inst.animation_player
	_assert_test("walk_inplace exists", ap.has_animation("walk_inplace"))
	_assert_test("run_inplace exists", ap.has_animation("run_inplace"))
	_assert_test("dodge_inplace exists", ap.has_animation("dodge_inplace"))
	
	var walk_in = ap.get_animation("walk_inplace")
	var hips_track = -1
	for t in range(walk_in.get_track_count()):
		if "Hips" in str(walk_in.track_get_path(t)) and walk_in.track_get_type(t) == Animation.TYPE_POSITION_3D:
			hips_track = t
			break
	_assert_test("walk_inplace has Hips position track", hips_track >= 0)
	if hips_track >= 0:
		var p_start = walk_in.position_track_interpolate(hips_track, 0.0)
		var p_end = walk_in.position_track_interpolate(hips_track, walk_in.length)
		_assert_test("walk_inplace start Z is anchored (0.0)", is_zero_approx(p_start.z))
		_assert_test("walk_inplace end Z is anchored (0.0)", is_zero_approx(p_end.z))
		_assert_test("walk_inplace Y bobbing is preserved", p_start.y > 0.9)
		
	# Test In-Place toggle in test scene
	inst.is_in_place_mode = false
	inst.play_animation_named("walk")
	_assert_test("Standard mode plays root-motion walk", inst.animation_player.current_animation == "walk")
	inst.toggle_in_place_mode()
	_assert_test("In-place toggle switches to walk_inplace", inst.animation_player.current_animation == "walk_inplace")
	
	inst.queue_free()

func _test_anti_gravity_interface_preparation() -> void:
	print("\n--- Testing Anti-Gravity State Interface Preparation ---")
	var sc = load(TEST_SCENE_PATH) as PackedScene
	var inst = sc.instantiate()
	add_child(inst)
	inst._ready()
	
	var base_states = [
		["normal_idle", "idle"],
		["normal_walk", "walk"],
		["normal_run", "run"],
		["jump", "jump"],
		["fall", "fall"],
		["land", "land"],
		["dodge", "dodge"],
		["attack", "attack_01"],
		["heavy_attack", "heavy_attack"],
		["hurt", "hurt"],
		["death", "death"]
	]
	
	for pair in base_states:
		var state_name = pair[0]
		var expected_anim = pair[1]
		_assert_test("State '%s' maps to '%s'" % [state_name, expected_anim], inst.get_animation_for_state(state_name) == expected_anim)
		_assert_test("has_animation_for_state('%s') is true" % state_name, inst.has_animation_for_state(state_name))
		
	var ag_states = inst.get_future_antigravity_states()
	_assert_test("Future AG states defined (4 states)", ag_states.size() == 4)
	_assert_test("Contains anti_gravity_start", "anti_gravity_start" in ag_states)
	_assert_test("Contains anti_gravity_idle", "anti_gravity_idle" in ag_states)
	_assert_test("Contains anti_gravity_move", "anti_gravity_move" in ag_states)
	_assert_test("Contains anti_gravity_end", "anti_gravity_end" in ag_states)
	_assert_test("Future AG states have no fake animation yet", inst.get_animation_for_state("anti_gravity_start") == "")
	
	inst.queue_free()
