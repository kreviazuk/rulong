extends Resource

@export var zh: Dictionary = {}

func line(english: String, chinese: bool) -> String:
 return zh.get(english, english) if chinese else english
