extends Resource

@export var lines: Array[String] = []
@export var zh: Dictionary = {}

func local(en: String, chinese: bool) -> String:
 return zh.get(en, en) if chinese else en
