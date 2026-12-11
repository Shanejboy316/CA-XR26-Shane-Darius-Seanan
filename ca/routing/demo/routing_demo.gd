extends Node3D

const POINTER = preload("res://addons/godot-xr-tools/functions/function_pointer.tscn")
const PICKUP = preload("res://addons/godot-xr-tools/functions/function_pickup.tscn")
const TARGET_LAYER := 1 << 20 # Godot physics layer 21.
const FLIGHT_TIME := 0.45
const HOP_TIME := 12.0
const AIM_TOLERANCE := deg_to_rad(3.0)
const FLICK_ANGLE := deg_to_rad(12.0)
const FLICK_TIME := 0.14
const FIST_POSE = preload("res://addons/hand_pose_detector/poses/fist.tres")
const PINCH_POSE = preload("res://addons/hand_pose_detector/poses/index_pinch.tres")

var packet_in_flight := false
var controller_pointers: Array[XRToolsFunctionPointer] = []
var hand_pointers: Array[XRToolsFunctionPointer] = []
var wand_laser: MeshInstance3D
var flick_holder: XRController3D
var flick_aim := Transform3D.IDENTITY
var steady_direction := Vector3.FORWARD
var steady_time := 0.0
var flick_time := 0.0
var last_selection_time: int = -300
const SELECTION_COOLDOWN: int = 300

var time_left := HOP_TIME
@export var router_stop_distance: float = 1.2
@onready var board = $WorldAnchor/BoardViewport/RoutingBoard
@onready var clock: Label = board.get_node("%Time")
@onready var volume: HSlider = board.get_node("%Volume")
@onready var volume_bar = $WorldAnchor/VolumeBar
@onready var targets: Array[StaticBody3D] = [$WorldAnchor/LeftTarget, $WorldAnchor/RightTarget]
@onready var packet_marker: MeshInstance3D = $WorldAnchor/PacketMarker
@onready var packet_start := packet_marker.position
@onready var room: Environment = $WorldEnvironment.environment
@onready var dark_backdrop := room.background_color
@onready var target_start_positions: Array[Vector3] = [targets[0].position, targets[1].position]
@onready var wand: XRToolsPickable = $PickableWand
@onready var muzzle: Marker3D = $PickableWand/Muzzle


func _ready() -> void:
	_create_wand_laser()
	var xr := XRServer.primary_interface
	var using_xr := xr != null and xr.is_initialized()
	get_viewport().use_xr = using_xr
	get_viewport().physics_object_picking = not using_xr
	set_process(using_xr)

	for i in targets.size():
		if using_xr:
			targets[i].connect("pointer_event", _on_pointer.bind(i))
		else:
			targets[i].input_event.connect(_on_mouse.bind(i))
	board.board_updated.connect(_update_targets)
	_update_targets()
	$Soundtrack.play()

	if using_xr:
		var passthrough := XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
		if passthrough in xr.get_supported_environment_blend_modes() and xr.set_environment_blend_mode(passthrough):
			get_viewport().transparent_bg = true
			$floor.hide()

		wand.action_pressed.connect(_on_wand_action)
		wand.freeze = true
		wand.dropped.connect(_place_wand.unbind(1))
		volume_bar.pointer_event.connect(_volume_pointer)
		$XROrigin3D/XRCamera3D.make_current()
		$WorldAnchor.hide()
		_add_pointer(&"left_hand")
		_add_pointer(&"right_hand")
		_add_hand_tracking("left")
		_add_hand_tracking("right")
		if xr.has_signal("pose_recentered"):
			xr.connect("pose_recentered", set_process.bind(true))
	else:
		volume_bar.input_event.connect(_volume_mouse)
		$floor.hide()
		$WorldAnchor.position.y = 1.6
		$DesktopCamera.position = $WorldAnchor.position + Vector3(0, 0, 0.75)
		$DesktopCamera.rotation_degrees.x = -9
		$DesktopCamera.make_current()


func _process(_delta: float) -> void:
	# Place the station once when head tracking starts, or when the player recentres.
	var head := XRServer.get_tracker(&"head") as XRPositionalTracker
	if head == null:
		return
	var pose := head.get_pose(&"default")
	if pose == null or pose.tracking_confidence == XRPose.XR_TRACKING_CONFIDENCE_NONE:
		return
	var head_transform: Transform3D = $XROrigin3D.global_transform * pose.get_adjusted_transform()
	$WorldAnchor.global_position = head_transform.origin
	$WorldAnchor.global_rotation = Vector3(0, head_transform.basis.get_euler().y, 0)
	$WorldAnchor.show()
	flick_holder = null
	_place_wand()
	set_process(false)


func _place_wand() -> void:
	if not wand.is_picked_up():
		wand.global_transform = $WorldAnchor.global_transform.translated_local(Vector3(0.3, -0.4, -0.5))


func _add_pointer(hand: StringName) -> void:
	var controller := XRController3D.new()
	controller.name = hand
	controller.tracker = hand
	controller.pose = &"aim"
	controller.show_when_tracked = true
	$XROrigin3D.add_child(controller)

	var pointer := POINTER.instantiate() as XRToolsFunctionPointer
	pointer.distance = 4.0
	pointer.collision_mask = TARGET_LAYER
	pointer.laser_length = XRToolsFunctionPointer.LaserLength.COLLIDE
	pointer.enabled = controller.get_has_tracking_data()
	controller.add_child(pointer)
	controller_pointers.append(pointer)
	
	var grip_controller := XRController3D.new()

	grip_controller.name = str(hand) + "_grip"
	grip_controller.tracker = hand
	grip_controller.pose = &"grip"
	grip_controller.show_when_tracked = true

	$XROrigin3D.add_child(grip_controller)

	_add_pickup(grip_controller)


func _update_targets() -> void:
	$Soundtrack.volume_linear = volume.value / 100.0
	volume_bar.collision_layer = TARGET_LAYER if volume.is_visible_in_tree() else 0
	room.background_color = Color("#d7e3e8") if board.light_mode else dark_backdrop
	packet_marker.visible = board.has_active_packet()

	var playing = board.has_active_packet()
	
	if not playing:
		reset_router_positions()

	for i in targets.size():
		var caption: String = board.get_target_text(i)
		var target := targets[i]

		target.get_node("Label").text = caption
		target.visible = not caption.is_empty()
		target.collision_layer = TARGET_LAYER if target.visible else 0

		var is_pc: bool = board.is_pc_target(i)
		target.get_node("PCModel").visible = is_pc
		target.get_node("RouterModel").visible = playing and not is_pc
		target.get_node("Mesh").visible = not playing

		# Keep the existing selectable body while matching the visible geometry.
		target.get_node("CollisionShape3D").set_deferred("disabled", playing)
		target.get_node("RouterCollision").set_deferred("disabled", not playing or is_pc)
		target.get_node("PCCollision").set_deferred("disabled", not is_pc)

		if playing:
			target.get_node("Label").position = Vector3(0, -0.2, 0.22)
		else:
			target.get_node("Label").position = Vector3(0, 0, 0.125)


func _set_volume_at(point: Vector3) -> void:
	var width: float = volume_bar.get_node("CollisionShape3D").shape.size.x
	volume.ratio = volume_bar.to_local(point).x / width + 0.5


func _volume_pointer(event: XRToolsPointerEvent) -> void:
	if event.event_type == XRToolsPointerEvent.Type.PRESSED:
		_set_volume_at(event.position)


func _volume_mouse(_camera, event, point, _normal, _shape) -> void:
	if event is InputEventMouse and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_set_volume_at(point)


func _on_pointer(event: XRToolsPointerEvent, index: int) -> void:
	if event.event_type != XRToolsPointerEvent.Type.PRESSED:
		return

	if board.has_active_packet():
		return

	_select_target(index)


func _on_mouse(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape: int, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_select_target(index)


func _select_target(index: int) -> void:
	var current_time := Time.get_ticks_msec()

	if current_time - last_selection_time < SELECTION_COOLDOWN:
		return

	last_selection_time = current_time
	
	if packet_in_flight or not targets[index].is_visible_in_tree():
		return

	if not board.has_active_packet():
		board.choose_target(index)
		return

	var correct: bool = board.is_correct_target(index)
	_answer_feedback(index, correct)
	if correct:
		packet_in_flight = true
		var destination := targets[index].position + Vector3(0, 0, 0.23)
		var move := create_tween()
		move.tween_property(packet_marker, "position", destination, FLIGHT_TIME)
		await move.finished
		packet_marker.position = packet_start
		packet_in_flight = false
		reset_router_positions()

	board.choose_target(index)


func _answer_feedback(index: int, correct: bool) -> void:
	var label: Label3D = targets[index].get_node("Label")
	var colour := Color.GREEN if correct else Color.TOMATO
	create_tween().tween_property(label, "modulate", Color.WHITE, FLIGHT_TIME).from(colour)

	$AnswerSound.stream = preload("res://audio/correct.wav") if correct else preload("res://audio/wrong.wav")
	$AnswerSound.play()

	var controller := wand.get_picked_up_by_controller()
	if controller and controller.tracker in [&"left_hand", &"right_hand"]:
		controller.trigger_haptic_pulse("haptic", 0.0, 0.35, 0.06 if correct else 0.16, 0.0)


func _physics_process(delta: float) -> void:
	_update_pointers()
	_check_wrist_flick(delta)

	if not board.timed_round or not board.has_active_packet():
		return

	if packet_in_flight:
		return

	if not $WorldAnchor.is_visible_in_tree():
		return

	time_left -= delta
	if time_left <= 0:
		reset_router_positions()
		board.router_timeout()
		return

	clock.text = "%ds" % ceili(time_left)
	var progress := 1.0 - time_left / HOP_TIME
	for i in targets.size():
		targets[i].position.z = lerpf(target_start_positions[i].z, -router_stop_distance, progress)


func reset_router_positions() -> void:
	time_left = HOP_TIME
	clock.text = "%ds" % ceili(time_left)
	for i in targets.size():
		targets[i].position = target_start_positions[i]


func _add_pickup(controller: XRController3D) -> void:
	var pickup := PICKUP.instantiate() as XRToolsFunctionPickup

	pickup.ranged_enable = false
	pickup.grab_distance = 0.3
	pickup.pickup_axis_action = "grip"
	pickup.action_button_action = "trigger_click"

	controller.add_child(pickup)


func _add_hand_tracking(side: String) -> void:

	# Convert a closed fist into a grip input
	var grab_action := HandPoseAction.new()
	grab_action.pose = FIST_POSE
	grab_action.action_type = HandPoseAction.ActionType.FLOAT
	grab_action.action_name = "grip"

	# Convert a pinch into a trigger input
	var fire_action := HandPoseAction.new()
	fire_action.pose = PINCH_POSE
	fire_action.action_type = HandPoseAction.ActionType.BOOL
	fire_action.action_name = "trigger_click"

	# Combine the gestures
	var action_map := HandPoseActionMap.new()
	action_map.actions.append(grab_action)
	action_map.actions.append(fire_action)

	# Create the hand pose detector
	var detector := HandPoseController.new()
	detector.name = side + "_hand_detector"

	detector.hand_tracker_name = "/user/hand_tracker/" + side

	detector.controller_tracker_name = ("/user/hand_pose_controller/" + side)

	detector.controller_pose_type = HandPoseController.PoseType.AIM
	detector.controller_action_map = action_map

	$XROrigin3D.add_child(detector)

	# Create the virtual controller
	var hand_controller := XRController3D.new()
	hand_controller.name = side + "_tracked_hand"
	hand_controller.tracker = detector.controller_tracker_name
	hand_controller.pose = &"default"
	hand_controller.show_when_tracked = true

	$XROrigin3D.add_child(hand_controller)

	# Reuse the same pickup functionality
	_add_pickup(hand_controller)
	
	var pointer := POINTER.instantiate() as XRToolsFunctionPointer

	pointer.distance = 4.0
	pointer.collision_mask = TARGET_LAYER
	pointer.active_button_action = "trigger_click"

	pointer.laser_length = (XRToolsFunctionPointer.LaserLength.COLLIDE)

	pointer.enabled = hand_controller.get_has_tracking_data()


	hand_controller.add_child(pointer)
	hand_pointers.append(pointer)

	# Allow the free hand to fire the wand
	hand_controller.button_pressed.connect(_on_hand_button_pressed.bind(hand_controller))


func _on_wand_action(_object) -> void:
	_fire_wand()

func _on_hand_button_pressed(button: String, controller: XRController3D) -> void:

	if button != "trigger_click":
		return

	if not wand.is_picked_up():
		return

	# Only use the free hand to fire
	if wand.get_picked_up_by_controller() == controller:
		return

	# Only allow this gesture when a tracked hand holds the wand
	var holder := wand.get_picked_up_by_controller()

	if holder == null:
		return

	if not str(holder.tracker).begins_with("/user/hand_pose_controller/"):
		return

	_fire_wand()

func _check_wrist_flick(delta: float) -> void:
	var holder := wand.get_picked_up_by_controller()
	if not holder or not holder.get_has_tracking_data() or holder.get_pose().tracking_confidence == XRPose.XR_TRACKING_CONFIDENCE_NONE:
		flick_holder = null
		return
	if not board.has_active_packet() or packet_in_flight:
		flick_holder = null
		return

	var aim := muzzle.global_transform
	var direction := -aim.basis.z.normalized()
	if holder != flick_holder:
		flick_holder = holder
		steady_direction = direction
		flick_aim = aim
		steady_time = 0.0
		flick_time = 0.0
		return

	if steady_direction.angle_to(direction) <= AIM_TOLERANCE:
		flick_aim = aim
		steady_time += delta
		flick_time = 0.0
		return

	var start_direction := -flick_aim.basis.z.normalized()
	var turn := start_direction.angle_to(direction)
	if steady_time < FLICK_TIME or (flick_time == 0.0 and turn >= FLICK_ANGLE):
		flick_holder = null
		return

	flick_time += delta
	if flick_time > FLICK_TIME:
		flick_holder = null
		return

	var down := direction.angle_to(Vector3.UP) - start_direction.angle_to(Vector3.UP)
	if down >= FLICK_ANGLE and down >= turn * 0.75:
		# Use the aim from before the flick so the packet stays on target.
		_fire_wand(flick_aim)
		flick_holder = null


func _fire_wand(aim: Transform3D = muzzle.global_transform) -> void:
	if not wand.is_picked_up():
		return

	if packet_in_flight:
		return

	# Calculate the shooting direction
	var start := aim.origin
	var direction := -aim.basis.z.normalized()
	var end := start + direction * 4.0

	# Create a ray that only detects routing targets
	var query := PhysicsRayQueryParameters3D.create(start, end, TARGET_LAYER)

	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [wand.get_rid()]

	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(query)

	if hit.is_empty():
		return
		
	# Check if the volume slider was hit
	if hit["collider"] == volume_bar:
		_set_volume_at(hit["position"])
		return

	# Check which router was hit
	for i in targets.size():
		if hit["collider"] == targets[i]:
			_select_target(i)
			return


func _update_pointers() -> void:
	var holding_wand := wand.is_picked_up()

	for i in range(min(hand_pointers.size(), controller_pointers.size())):
		var hand_controller := hand_pointers[i].get_parent() as XRController3D
		var physical_controller := controller_pointers[i].get_parent() as XRController3D

		var using_controller := physical_controller.get_has_tracking_data()
		var using_hand := hand_controller.get_has_tracking_data()

		var show_controller := using_controller and not holding_wand
		var show_hand := using_hand and not using_controller and not holding_wand

		controller_pointers[i].enabled = show_controller
		controller_pointers[i].visible = show_controller

		hand_pointers[i].enabled = show_hand
		hand_pointers[i].visible = show_hand

	if is_instance_valid(wand_laser):
		wand_laser.visible = holding_wand


func _create_wand_laser() -> void:
	wand_laser = MeshInstance3D.new()

	var laser_mesh := BoxMesh.new()
	laser_mesh.size = Vector3(0.005, 0.005, 4.0)
	wand_laser.mesh = laser_mesh

	var material := StandardMaterial3D.new()
	material.albedo_color = Color.RED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = Color.RED

	wand_laser.material_override = material

	muzzle.add_child(wand_laser)
	wand_laser.position = Vector3(0, 0, -2.0)
	wand_laser.hide()
