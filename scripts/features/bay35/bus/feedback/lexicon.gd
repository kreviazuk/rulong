extends Resource

@export var zh: Dictionary = {}
# Three variants per destination, in Shift.GROUPS order. Keep the English
# line as the speech target even when the driver uses the Chinese interface.
@export var requests := PackedStringArray()

func line(en: String, chinese: bool) -> String:
 return zh.get(en, en) if chinese else en
