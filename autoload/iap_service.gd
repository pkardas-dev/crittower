extends Node
## In-app purchase facade. Game code calls this; the backend is swapped per platform (Stage 8).

var _backend: IAPBackend = MockIAPBackend.new()


func is_available() -> bool:
	return _backend.is_available()
