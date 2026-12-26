extends RefCounted

const SPEEDS=[0,1,2,4]
# Number of normal intervals per point lost. Zero freezes passive loss.
const DECAY=[1,2,0]

static func plan(s):
 return s.get("extensions",{}).get("lights",{}).get("planner",{})

static func speed(s):
 return int(plan(s).get("speed",1))

static func decay(s):
 return int(plan(s).get("decay",1))
