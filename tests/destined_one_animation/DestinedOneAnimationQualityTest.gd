extends Node3D

## Visual Quality & Staff Grip Inspection Scene for Destined One (Phase 14D)
## Provides interactive side-by-side review, real-time hand-to-staff grip metrics,
## slow-motion scrubbing, and visual diagnostic overlays.

@onready var camera: Camera3D = $Camera3D
@onready var ground: MeshInstance3D = $GroundPreview
@onready var character_root: Node3D = $DestinedOne
@onready var destined_ap: AnimationPlayer = $DestinedOne/AnimationPlayer
@onready var source_knight: Node3D = $SourceKnight
@onready var source_ap: AnimationPlayer = $SourceKnight/AnimationPlayer

# UI Elements
@onready var fps_label: Label = $CanvasLayer/UI/TopPanel/VBox/FPSLabel
@onready var anim_info_label: Label = $CanvasLayer/UI/TopPanel/VBox/AnimInfoLabel
@onready var grip_metric_label: Label = $CanvasLayer/UI/TopPanel/VBox/GripMetricLabel
@onready var quality_badge: Label = $CanvasLayer/UI/TopPanel/VBox/QualityBadge
@onready var anim_buttons_container: HFlowContainer = $CanvasLayer/UI/BottomPanel/AnimButtons
@onready var play_pause_btn: Button = $CanvasLayer/UI/ControlBar/PlayPauseBtn
@onready var speed_label: Label = $CanvasLayer/UI/ControlBar/SpeedLabel

const CANONICAL_CAM_SIZE: float = 4.8
const CANONICAL_CAM_POS: Vector3 = Vector3(-0.35, 0.90, 4.0)
const CANONICAL_CHAR_ROT: Vector3 = Vector3(0, -20, 0)

const ANIMATIONS: Array[String] = [
	"destined_idle",
	"destined_combat_idle",
	"destined_walk",
	"destined_run",
	"destined_jump",
	"destined_fall",
	"destined_land",
	"destined_dodge",
	"destined_dodge_recovery",
	"destined_light_01",
	"destined_light_02",
	"destined_light_03",
	"destined_heavy",
	"destined_heavy_charge",
	"destined_hurt",
	"destined_stagger",
	"destined_knockdown",
	"destined_getup"
]

const KNIGHT_ANIM_MAP: Dictionary = {
	"destined_idle": "idle",
	"destined_combat_idle": "idle",
	"destined_walk": "walk",
	"destined_run": "run",
	"destined_jump": "jump",
	"destined_fall": "jump",
	"destined_land": "idle",
	"destined_dodge": "dodge",
	"destined_dodge_recovery": "idle",
	"destined_light_01": "attack1",
	"destined_light_02": "attack2",
	"destined_light_03": "attack3",
	"destined_heavy": "heavy_attack",
	"destined_heavy_charge": "heavy_attack",
	"destined_hurt": "hit",
	"destined_stagger": "hit",
	"destined_knockdown": "death",
	"destined_getup": "idle"
}

var _current_anim_idx: int = 0
var _playback_speed: float = 1.0
var _is_paused: bool = false
var _is_ortho: bool = true
var _show_side_by_side: bool = false
var _show_markers: bool = true

var _destined_sk: Skeleton3D
var _r_attachment: BoneAttachment3D
var _l_attachment: BoneAttachment3D
var _staff_mesh: MeshInstance3D
var _r_marker: MeshInstance3D
var _l_marker: MeshInstance3D

func _ready() -> void:
	_destined_sk = character_root.find_child("Skeleton3D", true, false)
	_setup_staff_grip_system()
	_apply_destined_materials()
	_setup_animation_players()
	_update_camera_settings()
	_create_ui_buttons()
	
	if source_knight:
		source_knight.visible = _show_side_by_side
		
	play_animation_by_index(0)

func _process(_delta: float) -> void:
	_update_diagnostics_ui()

func _setup_staff_grip_system() -> void:
	if not _destined_sk:
		return
		
	# 1. Primary Grip: Right Hand BoneAttachment3D
	_r_attachment = BoneAttachment3D.new()
	_r_attachment.name = "RightHandAttachment"
	_r_attachment.bone_name = "hand_r"
	_destined_sk.add_child(_r_attachment)
	
	# Staff Grip Container
	var staff_grip = Node3D.new()
	staff_grip.name = "StaffGrip"
	_r_attachment.add_child(staff_grip)
	
	# Load staff mesh
	var w_scene = load("res://assets/characters/destined_one/source/weapon/Destined One - Born - Weapon.fbx")
	if w_scene:
		var w_inst = w_scene.instantiate()
		var mesh_inst: MeshInstance3D = w_inst.find_child("SK_Wukong_weapon_born_mo", true, false)
		if mesh_inst and mesh_inst.mesh:
			_staff_mesh = MeshInstance3D.new()
			_staff_mesh.name = "GoldenBandedStaffMesh"
			_staff_mesh.mesh = mesh_inst.mesh
			
			# Apply staff PBR materials
			var mat_a = load("res://assets/characters/destined_one/materials/MF_HGS_WuKong_JGB_01.tres")
			var mat_fx = load("res://assets/characters/destined_one/materials/M_wukong_weapon_fx.tres")
			if mat_a:
				_staff_mesh.set_surface_override_material(0, mat_a)
			if mat_fx:
				_staff_mesh.set_surface_override_material(1, mat_fx)
				
			# Center staff cylinder at origin and align with hand grip axis
			_staff_mesh.position = Vector3(0.030589, -1.089925, -1.712343)
			staff_grip.rotation_degrees = Vector3(0, 90, 0)
			staff_grip.add_child(_staff_mesh)
		w_inst.queue_free()
		
	# Primary Hand Marker (Red Sphere)
	_r_marker = _create_marker_sphere(Color(1.0, 0.2, 0.2, 0.9), 0.035)
	_r_marker.name = "HandRMarker"
	_r_attachment.add_child(_r_marker)
	
	# 2. Secondary Grip Tracking: Left Hand BoneAttachment3D
	_l_attachment = BoneAttachment3D.new()
	_l_attachment.name = "LeftHandAttachment"
	_l_attachment.bone_name = "hand_l"
	_destined_sk.add_child(_l_attachment)
	
	# Secondary Hand Marker (Blue Sphere)
	_l_marker = _create_marker_sphere(Color(0.2, 0.6, 1.0, 0.9), 0.035)
	_l_marker.name = "HandLMarker"
	_l_attachment.add_child(_l_marker)

func _create_marker_sphere(color: Color, radius: float) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	mi.mesh = sphere
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.set_surface_override_material(0, mat)
	return mi

func _setup_animation_players() -> void:
	var lib_path = "res://assets/characters/destined_one/animations/libraries/destined_one_animation_library.res"
	if ResourceLoader.exists(lib_path):
		var lib = load(lib_path)
		if destined_ap.has_animation_library(""):
			destined_ap.remove_animation_library("")
		destined_ap.add_animation_library("", lib)
		print("[QUALITY_TEST] Loaded Destined One retarget library.")
		
	if source_knight and source_ap:
		var knight_path = "res://assets/characters/knight_test/KnightCharacter.fbx"
		if ResourceLoader.exists(knight_path):
			var k_res = load(knight_path)
			var k_inst = k_res.instantiate()
			var k_ap: AnimationPlayer = k_inst.find_child("AnimationPlayer", true, false)
			if k_ap and k_ap.has_animation_library(""):
				var k_lib = k_ap.get_animation_library("")
				if source_ap.has_animation_library(""):
					source_ap.remove_animation_library("")
				source_ap.add_animation_library("", k_lib)
			k_inst.queue_free()

func play_animation_by_index(idx: int) -> void:
	if idx < 0 or idx >= ANIMATIONS.size():
		return
	_current_anim_idx = idx
	var anim_name = ANIMATIONS[_current_anim_idx]
	
	if destined_ap and destined_ap.has_animation(anim_name):
		destined_ap.play(anim_name)
		destined_ap.speed_scale = _playback_speed
		
	if source_knight and source_ap:
		var k_anim = KNIGHT_ANIM_MAP.get(anim_name, "idle")
		if source_ap.has_animation(k_anim):
			source_ap.play(k_anim)
			source_ap.speed_scale = _playback_speed

func _update_diagnostics_ui() -> void:
	if fps_label:
		var fps = Engine.get_frames_per_second()
		var mem = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
		fps_label.text = "FPS: %d | Memory: %.1f MB" % [fps, mem]
		
	var anim_name = ANIMATIONS[_current_anim_idx]
	var pos = destined_ap.current_animation_position if destined_ap else 0.0
	var len_a = destined_ap.current_animation_length if destined_ap else 0.0
	var frame_idx = int(pos * 60.0)
	var total_frames = int(len_a * 60.0)
	
	if anim_info_label:
		anim_info_label.text = "Animation: %s [%d/%d] | Time: %.2fs / %.2fs (Frame %d / %d)" % [
			anim_name.replace("destined_", "").to_upper(),
			_current_anim_idx + 1, ANIMATIONS.size(),
			pos, len_a, frame_idx, total_frames
		]
		
	# Compute Hand and Grip Distance Metrics
	if _r_attachment and _l_attachment and grip_metric_label:
		var r_pos = _r_attachment.global_position
		var l_pos = _l_attachment.global_position
		var hand_dist = r_pos.distance_to(l_pos)
		
		# Staff axis calculation (staff points along Z in grip space)
		var staff_axis = _r_attachment.global_transform.basis.z.normalized()
		var delta_l = l_pos - r_pos
		var proj = delta_l.dot(staff_axis)
		var perp_dist = (delta_l - staff_axis * proj).length()
		
		grip_metric_label.text = "Hand_R: (%.2f, %.2f, %.2f) | Hand_L: (%.2f, %.2f, %.2f)\nHand-to-Hand Span: %.2fm | Left-Hand to Staff Distance: %.2fm" % [
			r_pos.x, r_pos.y, r_pos.z,
			l_pos.x, l_pos.y, l_pos.z,
			hand_dist, perp_dist
		]

func next_animation() -> void:
	var next_idx = (_current_anim_idx + 1) % ANIMATIONS.size()
	play_animation_by_index(next_idx)

func prev_animation() -> void:
	var prev_idx = (_current_anim_idx - 1 + ANIMATIONS.size()) % ANIMATIONS.size()
	play_animation_by_index(prev_idx)

func toggle_play_pause() -> void:
	_is_paused = not _is_paused
	if destined_ap:
		if _is_paused:
			destined_ap.pause()
		else:
			destined_ap.play()
	if source_ap:
		if _is_paused:
			source_ap.pause()
		else:
			source_ap.play()
	if play_pause_btn:
		play_pause_btn.text = "Play" if _is_paused else "Pause"

func restart_animation() -> void:
	if destined_ap:
		destined_ap.seek(0.0, true)
	if source_ap:
		source_ap.seek(0.0, true)

func set_speed(speed: float) -> void:
	_playback_speed = speed
	if destined_ap:
		destined_ap.speed_scale = _playback_speed
	if source_ap:
		source_ap.speed_scale = _playback_speed
	if speed_label:
		speed_label.text = "Speed: %.2fx" % _playback_speed

func toggle_side_by_side() -> void:
	_show_side_by_side = not _show_side_by_side
	if source_knight:
		source_knight.visible = _show_side_by_side
		if _show_side_by_side and source_ap:
			var k_anim = KNIGHT_ANIM_MAP.get(ANIMATIONS[_current_anim_idx], "idle")
			source_ap.play(k_anim)
			source_ap.seek(destined_ap.current_animation_position, true)

func toggle_markers() -> void:
	_show_markers = not _show_markers
	if _r_marker:
		_r_marker.visible = _show_markers
	if _l_marker:
		_l_marker.visible = _show_markers

func toggle_projection() -> void:
	_is_ortho = not _is_ortho
	_update_camera_settings()

func toggle_ground() -> void:
	if ground:
		ground.visible = not ground.visible

func _update_camera_settings() -> void:
	if camera:
		if _is_ortho:
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = CANONICAL_CAM_SIZE
			camera.position = CANONICAL_CAM_POS
		else:
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			camera.fov = 45.0
			camera.position = CANONICAL_CAM_POS

func _create_ui_buttons() -> void:
	if not anim_buttons_container:
		return
	for c in anim_buttons_container.get_children():
		c.queue_free()
		
	for i in range(ANIMATIONS.size()):
		var a = ANIMATIONS[i]
		var btn = Button.new()
		btn.text = a.replace("destined_", "").capitalize()
		var captured_idx = i
		btn.pressed.connect(func(): play_animation_by_index(captured_idx))
		anim_buttons_container.add_child(btn)

func _apply_destined_materials() -> void:
	var mat_dir = "res://assets/characters/destined_one/materials/"
	var stack = [character_root]
	while stack.size() > 0:
		var n = stack.pop_back()
		if n is MeshInstance3D and n.mesh:
			for s in range(n.mesh.get_surface_count()):
				var orig_mat = n.mesh.surface_get_material(s)
				var mname = orig_mat.resource_name if orig_mat else ""
				if mname != "":
					var mat_path = mat_dir + mname + ".tres"
					if ResourceLoader.exists(mat_path):
						var custom_mat = load(mat_path)
						n.set_surface_override_material(s, custom_mat)
		for c in n.get_children():
			stack.append(c)
