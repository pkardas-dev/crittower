extends GutTest


func test_small_numbers() -> void:
	assert_eq(NumberFormatter.format(0.0), "0")
	assert_eq(NumberFormatter.format(12.0), "12")
	assert_eq(NumberFormatter.format(999.9), "999")


func test_named_suffixes() -> void:
	assert_eq(NumberFormatter.format(1000.0), "1K")
	assert_eq(NumberFormatter.format(1234.0), "1.2K")
	assert_eq(NumberFormatter.format(34_500_000.0), "34.5M")
	assert_eq(NumberFormatter.format(1_100_000_000.0), "1.1B")
	assert_eq(NumberFormatter.format(2.3e12), "2.3T")
	assert_eq(NumberFormatter.format(4_700_000.0), "4.7M")
	assert_eq(NumberFormatter.format(123_456.0), "123K")


func test_letter_suffixes() -> void:
	assert_eq(NumberFormatter.format(1.0e15), "1aa")
	assert_eq(NumberFormatter.format(1.0e18), "1ab")
	assert_eq(NumberFormatter.suffix_for(5 + 26), "ba")


func test_rounding_edge_moves_to_next_suffix() -> void:
	assert_eq(NumberFormatter.format(999_999.0), "999K")
	assert_eq(NumberFormatter.format(-1500.0), "-1.5K")
