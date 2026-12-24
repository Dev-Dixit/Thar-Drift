class_name Check
extends SceneTree
## Base for every test script: prints one "PASS name | value" line per check.

var failures: int = 0


func report(name: String, passed: bool, value: String) -> void:
	if not passed:
		failures += 1
	print("%s %s | %s" % ["PASS" if passed else "FAIL", name, value])


func done() -> void:
	# The sound thread needs a moment to let go of what was playing.
	await create_timer(0.4).timeout
	quit(1 if failures > 0 else 0)


## Command line value after "--key=value", for splitting work over processes.
func arg(key: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.get_slice("=", 1)
	return fallback
