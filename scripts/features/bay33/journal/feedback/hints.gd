extends RefCounted

const Learner=preload("res://data/zh/bay33.json")

# These are facts from the moment of exposure, not a translation of free text.
static func explain(mode:String, weather:String, topic:int) -> String:
 var parts = [Learner.data.MODES.get(mode, Learner.data.photo)]
 if Learner.data.SKY.has(weather): parts.append(Learner.data.SKY[weather])
 if topic >= 0 and topic < Learner.data.SUBJECTS.size(): parts.append(Learner.data.SUBJECTS[topic])
 return "  ·  ".join(parts)
