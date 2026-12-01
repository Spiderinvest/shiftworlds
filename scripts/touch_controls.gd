class_name TouchControls
extends CanvasLayer

## On-screen thumb buttons. They only ever press/release real Input actions, so
## gameplay sees exactly the same thing a keyboard sends — no direct calls.

const ACTIONS: Array = ["move_left", "move_right", "jump", "shift"]

var _wired: bool = false


func _ready() -> void:
	layer = 10
	visible = should_show()
	if not visible:
		return

	_wire("BtnLeft", "move_left")
	_wire("BtnRight", "move_right")
	_wire("BtnJump", "jump")
	_wire("BtnShift", "shift")
	_wired = true

	_disable_browser_touch_actions()


static func should_show() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("mobile"):
		return true
	return false


func _wire(button_name: String, action: String) -> void:
	var button: Button = find_child(button_name, true, false) as Button
	if button == null:
		return
	button.focus_mode = Control.FOCUS_NONE
	button.button_down.connect(_press.bind(action))
	button.button_up.connect(_release.bind(action))


func _press(action: String) -> void:
	Input.action_press(action)


func _release(action: String) -> void:
	Input.action_release(action)


func _release_all() -> void:
	for action in ACTIONS:
		Input.action_release(str(action))


func _notification(what: int) -> void:
	if not _wired:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()


## Browsers scroll and zoom on touch by default; the game canvas must opt out.
func _disable_browser_touch_actions() -> void:
	if not OS.has_feature("web"):
		return
	var bridge: Object = Engine.get_singleton("JavaScriptBridge")
	if bridge == null:
		return
	bridge.call("eval", "(function(){var c=document.querySelector('canvas')||document.getElementsByTagName('canvas')[0];if(c){c.style.touchAction='none';c.style.webkitTouchAction='none';c.style.msTouchAction='none';}})();")
