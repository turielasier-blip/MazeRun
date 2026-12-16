extends Control
## Responsive virtual joystick. Drag anywhere inside the control to move.

var touch_id := -1
var stick_vector := Vector2.ZERO
var knob_position := Vector2.ZERO
var radius := 72.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(188, 188)
	set_process_input(true)

func _draw() -> void:
	var center := size * 0.5
	var outer := radius * minf(size.x, size.y) / 188.0
	var inner := outer * 0.44
	draw_circle(center, outer, Color(0.54, 0.68, 0.84, 0.18))
	draw_arc(center, outer, 0.0, TAU, 48, Color(0.78, 0.88, 1.0, 0.38), 2.0, true)
	var knob := center + stick_vector * (outer * 0.58)
	draw_circle(knob, inner, Color(0.72, 0.88, 1.0, 0.6))
	draw_arc(knob, inner, 0.0, TAU, 40, Color(0.92, 0.97, 1.0, 0.72), 2.0, true)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_id == -1:
			touch_id = event.index
			_update_stick(event.position)
			accept_event()
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			stick_vector = Vector2.ZERO
			queue_redraw()
			accept_event()
	elif event is InputEventScreenDrag and event.index == touch_id:
		_update_stick(event.position)
		accept_event()

func _update_stick(local_position: Vector2) -> void:
	var displacement := (local_position - size * 0.5) / (radius * minf(size.x, size.y) / 188.0)
	stick_vector = displacement.limit_length(1.0)
	queue_redraw()

func get_vector() -> Vector2:
	return stick_vector

