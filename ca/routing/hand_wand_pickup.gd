extends XRToolsFunctionPickup

var hand_tracker_name: StringName
var open_time := 0.0


func _on_grip_pressed() -> void:
	if is_instance_valid(picked_up_object) or not is_instance_valid(closest_object) or not is_palm_tracked():
		return
	if not closest_object.can_pick_up(self):
		return

	var hand := XRServer.get_tracker(hand_tracker_name) as XRHandTracker
	var palm := hand.get_pose(&"default")
	if not palm or not palm.has_tracking_data:
		return
	# Snap the handle to the palm and point the tip along the hand's aim.
	var origin := XRHelpers.get_xr_origin(self)
	closest_object.global_transform = Transform3D(global_basis, origin.to_global(palm.get_adjusted_transform().origin))
	super._on_grip_pressed()


func _process(delta):
	super._process(delta)
	if not is_instance_valid(picked_up_object):
		open_time = 0.0
		if grip_pressed and is_instance_valid(closest_object):
			_on_grip_pressed()
		return

	var tip_direction := -picked_up_object.global_basis.z.normalized()
	if tip_direction.dot(Vector3.DOWN) < 0.8 or not _controller.is_button_pressed("release_wand") or not is_palm_tracked():
		open_time = 0.0
		return

	open_time += delta
	if open_time >= 0.6:
		open_time = 0.0
		drop_object()


func is_palm_tracked() -> bool:
	var hand := XRServer.get_tracker(hand_tracker_name) as XRHandTracker
	if not hand or not hand.has_tracking_data:
		return false
	var flags := hand.get_hand_joint_flags(XRHandTracker.HAND_JOINT_PALM)
	var tracked := XRHandTracker.HAND_JOINT_FLAG_POSITION_TRACKED | XRHandTracker.HAND_JOINT_FLAG_ORIENTATION_TRACKED
	return (flags & tracked) == tracked
