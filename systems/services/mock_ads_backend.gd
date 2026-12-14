class_name MockAdsBackend
extends AdsBackend
## Desktop/debug backend: ads are always "ready" and grant rewards instantly (later stages).


func is_rewarded_ready() -> bool:
	return true
