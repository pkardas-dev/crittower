extends GutTest
## The art direction sample builds in both styles.

const SAMPLE: PackedScene = preload("res://scenes/dev/art_sample.tscn")


func test_both_styles_build() -> void:
	for s: String in ["a", "b"]:
		var node: Node2D = SAMPLE.instantiate() as Node2D
		node.set(&"style", s)
		node.call(&"_build_b" if s == "b" else &"_build_a")
		assert_gt(node.get_child_count(), 10, "style %s has content" % s)
		node.free()
