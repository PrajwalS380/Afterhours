extends Node
## Base class for unit tests (decision T-12).
## A test file lives in tests/unit/, is named test_*.gd, extends this script
## and has methods named test_*. Each test method runs once.

var failures := PackedStringArray()


func assert_true(condition: bool, message: String = "") -> void:
	if not condition:
		failures.append("expected true. " + message)


func assert_false(condition: bool, message: String = "") -> void:
	if condition:
		failures.append("expected false. " + message)


func assert_near(actual: float, expected: float, tolerance: float, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("expected %.4f ± %.4f but got %.4f. %s" % [expected, tolerance, actual, message])


func assert_between(actual: float, low: float, high: float, message: String = "") -> void:
	if actual < low or actual > high:
		failures.append("expected between %.4f and %.4f but got %.4f. %s" % [low, high, actual, message])


## Values must have the same type: 1 and 1.0 are NOT equal here, on purpose.
func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("expected <%s> but got <%s>. %s" % [str(expected), str(actual), message])
