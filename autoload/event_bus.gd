extends Node
## Global signal hub. Systems emit and listen here instead of referencing each other.
## Signals are added stage by stage; keep them documented and typed.

@warning_ignore("unused_signal")
signal app_paused
@warning_ignore("unused_signal")
signal app_resumed
