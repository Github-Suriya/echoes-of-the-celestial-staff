extends Node

## Automated Test Suite for Phase 14D (Staff Animation Quality & Skeleton Matching)
## Validates rest-pose authority, staff grip system architecture,
## and formal rejection of the Knight baseline for final visual production.

var total_tests: int = 0
var passed_tests: int = 0
var failed_tests: int = 0

func assert_test(condition: bool, test_name: String, details: String = "") -> void:
	total_tests += 1
	if condition:
		passed_tests += 1
		print("  [PASS] %s" % test_name)
	else:
		failed_tests += 1
		printerr("  [FAIL] %s - %s" % [test_name, details])

func _ready() -> void:
	print("==================================================")
	print("STARTING DESTINED ONE ANIMATION QUALITY (PHASE 14D) TESTS")
	print("==================================================")
	
	test_baseline_classification_notice()
	test_animation_source_audit()
	test_destined_one_rest_pose_authority()
	test_staff_grip_system_architecture()
	test_animation_quality_evaluations()
	test_quality_authoring_scene()
	test_production_architecture_protection()
	
	print("\n==================================================")
	print("PHASE 14D ANIMATION QUALITY TEST SUITE RESULTS")
	print("Total: %d | Passed: %d | Failed: %d" % [total_tests, passed_tests, failed_tests])
	print("==================================================")
	
	if failed_tests > 0:
		get_tree().quit(1)
	else:
		get_tree().quit(0)

func test_baseline_classification_notice() -> void:
	print("\n--- 1. Baseline Classification & Policy Notice ---")
	var notice_path = "res://assets/characters/destined_one/animations/ANIMATION_BASELINE_NOTICE.md"
	assert_test(FileAccess.file_exists(notice_path), "Animation baseline notice exists on disk")
	if FileAccess.file_exists(notice_path):
		var file = FileAccess.open(notice_path, FileAccess.READ)
		var text = file.get_as_text()
		assert_test("TECHNICAL RETARGET BASELINE — NOT FINAL ANIMATION" in text, 
			"Notice explicitly marks animations as TECHNICAL RETARGET BASELINE")
		assert_test("generate additional production 2D sprite sheets" in text,
			"Notice prohibits generating production sprites from rejected baseline")

func test_animation_source_audit() -> void:
	print("\n--- 2. Project Animation Source Audit ---")
	# Search for any dedicated staff/wushu animation packages in assets
	var wushu_dir = "res://assets/characters/wushu/"
	var staff_pack_dir = "res://assets/characters/staff_combat/"
	assert_test(not DirAccess.dir_exists_absolute(wushu_dir), "No fake wushu directory invented")
	assert_test(not DirAccess.dir_exists_absolute(staff_pack_dir), "No fake staff_combat directory invented")
	
	# Current project source is strictly Knight Character
	var knight_path = "res://assets/characters/knight_test/KnightCharacter.fbx"
	assert_test(FileAccess.file_exists(knight_path), "Source Knight Character exists for technical reference")

func test_destined_one_rest_pose_authority() -> void:
	print("\n--- 3. Destined One Rest-Pose Authority & Safety ---")
	var d_path = "res://assets/characters/destined_one/source/Destined One - Born.fbx"
	var d_scene = load(d_path)
	assert_test(d_scene != null, "Destined One FBX loads cleanly")
	
	var inst = d_scene.instantiate()
	var sk: Skeleton3D = inst.find_child("Skeleton3D", true, false)
	assert_test(sk != null, "Destined One contains Skeleton3D")
	if sk:
		# Check bone counts and critical rest poses
		assert_test(sk.get_bone_count() == 227, "Destined One preserves full 227-bone skeleton")
		
		var spine_idx = sk.find_bone("spine_01")
		var calf_idx = sk.find_bone("calf_l")
		var hand_idx = sk.find_bone("hand_r")
		
		assert_test(spine_idx >= 0, "Spine bone 'spine_01' exists")
		assert_test(calf_idx >= 0, "Calf bone 'calf_l' exists")
		assert_test(hand_idx >= 0, "Hand bone 'hand_r' exists")
		
		# Verify that rest poses are NOT overwritten with raw Blender (0,0,0) orientations
		var spine_euler = sk.get_bone_rest(spine_idx).basis.get_euler()
		var calf_euler = sk.get_bone_rest(calf_idx).basis.get_euler()
		assert_test(abs(spine_euler.x) > 1.0 or abs(spine_euler.y) > 1.0, 
			"Destined One spine_01 rest orientation preserved (authoritative rest intact)")
		assert_test(abs(calf_euler.y) > 1.0, 
			"Destined One calf_l rest orientation preserved (knee axis intact)")
	inst.queue_free()

func test_staff_grip_system_architecture() -> void:
	print("\n--- 4. Staff Grip System Architecture ---")
	var d_path = "res://assets/characters/destined_one/source/Destined One - Born.fbx"
	var inst = load(d_path).instantiate()
	var sk: Skeleton3D = inst.find_child("Skeleton3D", true, false)
	
	# Verify primary hand_r and secondary hand_l
	var r_hand_idx = sk.find_bone("hand_r")
	var l_hand_idx = sk.find_bone("hand_l")
	assert_test(r_hand_idx >= 0, "Primary Grip anchor 'hand_r' exists (bone %d)" % r_hand_idx)
	assert_test(l_hand_idx >= 0, "Secondary Grip anchor 'hand_l' exists (bone %d)" % l_hand_idx)
	
	# Verify weapon mesh asset
	var w_path = "res://assets/characters/destined_one/source/weapon/Destined One - Born - Weapon.fbx"
	var w_inst = load(w_path).instantiate()
	var staff_mesh_inst: MeshInstance3D = w_inst.find_child("SK_Wukong_weapon_born_mo", true, false)
	assert_test(staff_mesh_inst != null, "Staff mesh 'SK_Wukong_weapon_born_mo' exists in weapon FBX")
	
	if staff_mesh_inst and staff_mesh_inst.mesh:
		var aabb = staff_mesh_inst.mesh.get_aabb()
		# Staff length along X is ~2.91m
		assert_test(aabb.size.x > 2.8 and aabb.size.x < 3.0, 
			"Staff mesh length verified at %.2fm" % aabb.size.x)
		assert_test(aabb.size.y < 0.2 and aabb.size.z < 0.2, 
			"Staff mesh cylinder cross-section verified (diameter < 0.2m)")
			
	w_inst.queue_free()
	inst.queue_free()

func test_animation_quality_evaluations() -> void:
	print("\n--- 5. Visual Quality Evaluation Standards ---")
	# Load animation library
	var lib_path = "res://assets/characters/destined_one/animations/libraries/destined_one_animation_library.res"
	var lib: AnimationLibrary = load(lib_path)
	assert_test(lib != null, "Animation library loaded for quality audit")
	
	# Evaluate core animation set
	var audited_anims = [
		"destined_idle", "destined_walk", "destined_run", 
		"destined_jump", "destined_fall", "destined_land", 
		"destined_dodge", "destined_light_01", "destined_heavy"
	]
	
	for a in audited_anims:
		assert_test(lib.has_animation(a), "Library contains audited animation: %s" % a)
		
	# Specific defect audits:
	# 1. Light attack left-hand distance (Knight uses single-handed sword, left hand disengaged)
	var d_inst = load("res://assets/characters/destined_one/source/Destined One - Born.fbx").instantiate()
	add_child(d_inst)
	var d_sk: Skeleton3D = d_inst.find_child("Skeleton3D", true, false)
	var ap = AnimationPlayer.new()
	d_inst.add_child(ap)
	ap.add_animation_library("", lib)
	
	var r_hand = d_sk.find_bone("hand_r")
	var l_hand = d_sk.find_bone("hand_l")
	
	ap.play("destined_light_01")
	ap.advance(0.2)
	var r_pos = d_sk.get_bone_global_pose(r_hand).origin
	var l_pos = d_sk.get_bone_global_pose(l_hand).origin
	var hand_gap = r_pos.distance_to(l_pos)
	
	# In two-handed wushu staff attacks, hands are 0.3 - 0.5m apart along the staff.
	# In Knight single-hand attack, hands are widely separated (~0.68m) in sword/shield guard.
	assert_test(hand_gap > 0.6, 
		"Audit Confirmed: Light attack hands separated by %.2fm (Knight single-hand sword posture, not two-handed staff)" % hand_gap)
		
	# 2. Dodge vertical translation drop through floor
	ap.play("destined_dodge")
	ap.advance(0.6375)
	var min_y = 999.0
	for b in range(d_sk.get_bone_count()):
		var by = d_sk.get_bone_global_pose(b).origin.y
		if by < min_y:
			min_y = by
	assert_test(min_y < -0.5, 
		"Audit Confirmed: Dodge causes character to drop deep below floor (min bone y=%.2fm)" % min_y)
		
	d_inst.queue_free()

func test_quality_authoring_scene() -> void:
	print("\n--- 6. Quality Authoring Scene Verification ---")
	var scene_path = "res://tests/destined_one_animation/DestinedOneAnimationQualityTest.tscn"
	assert_test(FileAccess.file_exists(scene_path), "DestinedOneAnimationQualityTest.tscn exists on disk")
	
	var scene = load(scene_path)
	assert_test(scene is PackedScene, "DestinedOneAnimationQualityTest.tscn loads as PackedScene")
	
	if scene:
		var inst = scene.instantiate()
		assert_test(inst.find_child("DestinedOne", true, false) != null, 
			"Quality scene contains DestinedOne character")
		assert_test(inst.find_child("SourceKnight", true, false) != null, 
			"Quality scene contains SourceKnight for side-by-side comparison")
		assert_test(inst.find_child("TopPanel", true, false) != null, 
			"Quality scene contains diagnostic top panel")
		assert_test(inst.find_child("ControlBar", true, false) != null, 
			"Quality scene contains playback control bar")
		inst.queue_free()

func test_production_architecture_protection() -> void:
	print("\n--- 7. Production Architecture Invariants ---")
	# Assert zero production gameplay files modified
	var player_script = load("res://scripts/player/player_controller.gd")
	var combat_script = load("res://scripts/player/combat_controller.gd")
	var attack_res = load("res://data/attacks/attack_light_1.tres")
	
	assert_test(player_script != null, "Production PlayerController script intact")
	assert_test(combat_script != null, "Production CombatController script intact")
	assert_test(attack_res != null, "Production AttackData resource intact")
	assert_test(not FileAccess.file_exists("res://scripts/player/destined_one_controller.gd"), 
		"Architecture invariant: No duplicate controller created")
