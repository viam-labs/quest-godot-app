extends XROrigin3D
## Attached to the XROrigin3D node, so the hands are direct children.
## Sends both controllers' pose and button state as one JSON line per tick
## over TCP. Over USB-C the port is bridged with `adb reverse tcp:9001 tcp:9001`,
## so the app connects to localhost and the robot's module listens.

@export var host := "127.0.0.1"
@export var port := 9001
@export var send_hz := 60.0

@onready var hands := {
	"left": $LeftHand,
	"right": $RightHand,
}

var tcp := StreamPeerTCP.new()
var since_send := 0.0
var since_connect_attempt := 1.0

func _process(delta: float) -> void:
	tcp.poll()
	var status := tcp.get_status()
	if status == StreamPeerTCP.STATUS_NONE or status == StreamPeerTCP.STATUS_ERROR:
		# Retry once a second until something is listening.
		since_connect_attempt += delta
		if since_connect_attempt >= 1.0:
			since_connect_attempt = 0.0
			tcp.disconnect_from_host()
			tcp.connect_to_host(host, port)
		return
	if status != StreamPeerTCP.STATUS_CONNECTED:
		return

	since_send += delta
	if since_send < 1.0 / send_hz:
		return
	since_send = 0.0

	var msg := {"t_ms": Time.get_ticks_msec()}
	for hand in hands:
		var c: XRController3D = hands[hand]
		# Metres, relative to XROrigin3D, OpenXR axes (Y up). The receiver converts.
		var p := c.position
		var q := c.quaternion
		var stick := c.get_vector2("primary")
		msg[hand] = {
			"tracked": c.get_has_tracking_data(),
			"pos": [p.x, p.y, p.z],
			"quat": [q.x, q.y, q.z, q.w],
			"trigger": c.get_float("trigger"),
			"grip": c.get_float("grip"),
			"stick": [stick.x, stick.y],
			"ax": c.is_button_pressed("ax_button"),
			"by": c.is_button_pressed("by_button"),
			"menu": c.is_button_pressed("menu_button"),
		}
	tcp.put_data((JSON.stringify(msg) + "\n").to_utf8_buffer())
