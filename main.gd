extends Node3D

var xr_interface: XRInterface

func _ready():
	xr_interface = XRServer.find_interface("OpenXR")
	if xr_interface and xr_interface.is_initialized():
		print("OpenXR initialized successfully")

		# Turn off v-sync!
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

		# Change our main viewport to output to the HMD
		get_viewport().use_xr = true

		if not enable_passthrough():
			print("Passthrough not supported, keeping the opaque background")
	else:
		print("OpenXR not initialized, please check if your headset is connected")

## Shows the real room behind the scene. Needs a fully transparent background
## so the headset can blend its cameras in wherever nothing is drawn.
func enable_passthrough() -> bool:
	var supported_modes = xr_interface.get_supported_environment_blend_modes()
	if not XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND in supported_modes:
		return false

	get_viewport().transparent_bg = true
	var environment: Environment = $WorldEnvironment.environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
	return true
