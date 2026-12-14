class_name IAPBackend
extends RefCounted
## Interface for in-app purchase providers. Override in platform implementations.


func is_available() -> bool:
	return false
