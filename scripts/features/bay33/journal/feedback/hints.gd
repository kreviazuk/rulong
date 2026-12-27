extends RefCounted

# These are facts from the moment of exposure, not a translation of free text.
const SUBJECTS = ["打保龄球", "赛马", "海钓", "旅行印章", "上大学", "创业", "买下小屋", "为公园投票", "做陶器", "驾驶火车", "恢复供电", "陪孩子上学"]
const SKY = {"Clear":"晴天", "Breezy":"微风", "Cloudy":"多云", "Light rain":"小雨", "Light snow":"小雪"}
const MODES = {"scene":"风景照", "selfie":"自拍", "pair":"合影", "legacy":"相册旧照"}

static func explain(mode:String, weather:String, topic:int) -> String:
 var parts = [MODES.get(mode, "照片")]
 if SKY.has(weather): parts.append(SKY[weather])
 if topic >= 0 and topic < SUBJECTS.size(): parts.append(SUBJECTS[topic])
 return "  ·  ".join(parts)
