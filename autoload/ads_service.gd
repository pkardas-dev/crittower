extends Node
## Ads facade. Game code calls this; the backend is swapped per platform (Stage 8).

var _backend: AdsBackend = MockAdsBackend.new()


func is_rewarded_ready() -> bool:
	return _backend.is_rewarded_ready()
