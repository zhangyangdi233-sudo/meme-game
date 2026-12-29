extends SceneTree
## An exported build finds the hand-tracking sidecar it carries: inside a macOS app's Resources, else beside the
## executable (exports/_build/build_demo.sh puts it there).

const ReceiverScript = preload("res://framework/integrations/hand_tracking_receiver.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_assert_eq(
		ReceiverScript.bundled_helper_dir("/Applications/Aphasia.app/Contents/MacOS/Aphasia"),
		"/Applications/Aphasia.app/Contents/Resources/hand_tracking",
		"a macOS app carries the sidecar in its Resources"
	)
	_assert_eq(
		ReceiverScript.bundled_helper_dir("/private/var/folders/x/AppTranslocation/1/d/Aphasia.app/Contents/MacOS/Aphasia"),
		"/private/var/folders/x/AppTranslocation/1/d/Aphasia.app/Contents/Resources/hand_tracking",
		"a translocated macOS app still finds its own Resources"
	)
	_assert_eq(
		ReceiverScript.bundled_helper_dir("C:/Users/me/Desktop/Aphasia-demo-windows/Aphasia.exe"),
		"C:/Users/me/Desktop/Aphasia-demo-windows/hand_tracking",
		"a Windows build carries the sidecar beside the executable"
	)
	_assert_eq(
		ReceiverScript.bundled_helper_dir("/home/me/Aphasia-demo-linux/Aphasia.x86_64"),
		"/home/me/Aphasia-demo-linux/hand_tracking",
		"a Linux build looks beside the executable"
	)
	_assert_eq(
		ReceiverScript.bundled_helper_dir("/opt/MacOS/Aphasia"),
		"/opt/MacOS/hand_tracking",
		"a folder named MacOS outside an app bundle is not a bundle"
	)
	if _failures.is_empty():
		print("hand tracking bundle path tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, expected, actual])
