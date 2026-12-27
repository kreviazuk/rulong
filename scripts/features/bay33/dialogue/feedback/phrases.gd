extends RefCounted

const Learner=preload("res://data/zh/bay33.json")

# Optional learner examples only. Choosing a phrase fills the existing editor;
# it does not send anything, add a memory or stand in for a resident's answer.
# Shared outings change with the setting. Phone news stays attributed to the
# speaker, without suggesting that the listener attended the event.
static func example(s):
 var line=s.line.to_lower()
 for row in Learner.data.FOLLOW_UP:
  if row[0] in line and row[1]!=s.last:return [row[1],row[2]]
 var topic=s.event.get("topic","")
 if topic!="" and s.event.line in s.line:
  if topic in Learner.data.OUTINGS:return Learner.data.OUTINGS[topic][int(s.place=="Harbor")]
  if topic in Learner.data.NEWS:return Learner.data.NEWS[topic]
 for row in Learner.data.STARTERS:
  if row[0] in line and row[1]!=s.last:return [row[1],row[2]]
 var i=3 if s.phase=="reply" else (2 if s.place=="Harbor" else 1)
 if s.last==Learner.data.FREE[i][0]:i=0 if i!=3 else (2 if s.place=="Harbor" else 1)
 return Learner.data.FREE[i]

static func tip(correction):
 var tip_en=correction.get("tip","")
 if "really like" in tip_en:return Learner.data.really
 if "job title" in tip_en:return Learner.data.article
 return Learner.data.past
