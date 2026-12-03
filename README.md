A small Godot app for the Meta Quest 3 that streams the controllers' poses and
button state over USB. It is the headset half of Quest teleoperation for Viam:
the [quest Viam module](https://github.com/viam-labs/quest) receives the stream
on the robot and exposes it as a pose tracker and input controllers.

The app knows nothing about robots. It shows the room through passthrough, draws
a blue marker on the left controller and an orange one on the right, and sends
raw controller state.

<img width="1000" alt="51a9b02d1f8d4eeeafeba4b401f792b4" src="https://github.com/user-attachments/assets/fb2fd5e3-8751-47e5-a86a-b78af8cc0971" />

## What it sends

One JSON line per rendered frame (about 72 a second) over TCP to
`127.0.0.1:9001` on the headset:

```json
{
  "t_ms": 48213,
  "left":  { "tracked": true, "pos": [-0.21, 1.05, -0.33], "quat": [0.12, -0.03, 0.01, 0.99],
             "trigger": 0.0, "grip": 0.0, "stick": [0.0, 0.0], "ax": false, "by": false, "menu": false },
  "right": { "tracked": true, "pos": [0.24, 1.11, -0.41], "quat": [0.30, 0.05, -0.02, 0.95],
             "trigger": 0.52, "grip": 1.0, "stick": [0.0, 0.0], "ax": false, "by": false, "menu": false }
}
```

| Field | Meaning |
|---|---|
| `t_ms` | Milliseconds since the app started. |
| `tracked` | Whether the headset currently tracks this controller. Ignore the pose when false. |
| `pos` | Position in meters relative to the play-space origin, in OpenXR axes: X right, Y up, Z towards the user. |
| `quat` | Orientation as a quaternion: x, y, z, w. |
| `trigger`, `grip` | Index trigger and side grip, 0 to 1. |
| `stick` | Thumbstick x and y, -1 to 1. |
| `ax`, `by`, `menu` | A/X, B/Y and menu buttons. |

Values are sent raw. Converting to millimeters and Viam's axes is the module's job.

If nothing is listening, the app retries the connection once a second.

## Requirements

- Godot 4.7 with the Android export templates installed
- JDK 17 and the Android SDK, both set in Godot under Editor Settings → Export → Android
- A Quest 3 with developer mode on, and a USB cable to the headset's USB-C port (the other end can be USB-A or USB-C)
- `adb` on your PATH (it is in the Android SDK's `platform-tools`)

The [OpenXR Vendors plugin](https://github.com/GodotVR/godot_openxr_vendors)
is committed under `addons/`, so there is nothing to install from the AssetLib.

## Build and install

In Godot, open the project and run **Project → Install Android Build Template**
once. Then either press the remote deploy button with the headset plugged in, or
build from the command line:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --xr-mode off --path . --export-debug "Quest" build/quest-teleop.apk
adb install -r build/quest-teleop.apk
```

The app appears on the headset as **Viam Quest Teleop**, under Unknown Sources
in the app library.

## Run

Bridge the port over the cable, then start the app on the headset:

```sh
adb reverse tcp:9001 tcp:9001
```

To see the raw stream without the Viam module:

```sh
nc -lk 9001
```

`adb reverse` has to be run again after the cable is replugged or adb restarts.

## Things to know

- **Port 9000 does not work.** The Quest refuses to bind it for `adb reverse`,
  which is why the app uses 9001. Change it with the `port` property on the
  `XROrigin3D` node.
- **The stream stops when the headset is taken off.** The Quest pauses the app
  when its proximity sensor is uncovered.
- **On a desktop the app still runs,** but OpenXR does not start, so it sends
  the controllers' placeholder positions with `tracked: false`. This is enough to
  test a receiver.

## Project layout

| File | Purpose |
|---|---|
| `main.tscn` | The scene: XR origin, camera, two controllers with markers. |
| `main.gd` | Starts OpenXR and turns on passthrough. |
| `controller_pose_and_button_tcp_sender.gd` | Reads both controllers each frame and sends the JSON line. |
| `openxr_action_map.tres` | Godot's default OpenXR action map. |
| `export_presets.cfg` | The "Quest" Android export preset. |
