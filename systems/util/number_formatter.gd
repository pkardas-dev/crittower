class_name NumberFormatter
extends RefCounted
## 999, 1.2K, 34.5M, 1.1B, 2.3T, then aa, ab, ... az, ba, ...

const NAMED_SUFFIXES: PackedStringArray = ["", "K", "M", "B", "T"]


static func format(value: float) -> String:
	var v: float = absf(value)
	var sign_str: String = "-" if value < 0.0 else ""
	if v < 1000.0:
		return sign_str + str(int(floor(v)))
	var exponent: int = 0
	while v >= 1000.0:
		v /= 1000.0
		exponent += 1
	# Rounding can push 999.95 up to 1000.0: move to the next suffix.
	var text: String = _short(v)
	if text == "1000":
		exponent += 1
		text = "1"
	return sign_str + text + suffix_for(exponent)


static func suffix_for(exponent: int) -> String:
	if exponent < NAMED_SUFFIXES.size():
		return NAMED_SUFFIXES[exponent]
	var index: int = exponent - NAMED_SUFFIXES.size()
	@warning_ignore("integer_division")
	var first: int = index / 26
	var second: int = index % 26
	return char(97 + first) + char(97 + second)


static func _short(v: float) -> String:
	if v >= 100.0:
		return str(int(floor(v)))
	var tenths: float = floor(v * 10.0) / 10.0
	if is_equal_approx(tenths, floor(tenths)):
		return str(int(tenths))
	return "%.1f" % tenths
