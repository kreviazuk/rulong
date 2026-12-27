extends Resource

@export var zh: Dictionary = {}

func line(en: String, chinese: bool) -> String:
 return zh.get(en, en) if chinese else en
