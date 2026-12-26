extends RefCounted

const Path=preload("res://scripts/features/life_path.gd")
const Hearth=preload("res://scripts/features/lights/hearth_book.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")
const Planner=preload("res://scripts/features/lights/planner.gd")
const Residents=preload("res://scripts/features/lights/residents.gd")
const MODULES={
 "residents":Residents,
 "planner":Planner,
 "clubs":preload("res://scripts/features/lights/clubs.gd"),
 "build":preload("res://scripts/features/lights/build.gd"),
 "family":preload("res://scripts/features/lights/family.gd"),
 "kids":preload("res://scripts/features/lights/kids.gd"),
 "business":preload("res://scripts/features/lights/business.gd"),
 "town":preload("res://scripts/features/lights/town.gd")
}

static func valid(s):
 if not s.get("extensions",{}).has("lights"):return true
 if not Path.is_solo(s):return false
 var l=s.extensions.lights
 for id in l:
  if id=="years":continue # Validated before any use of age.
  if id==Hearth.KEY:
   if not Hearth.valid(l[id],s):return false
   continue
  if id==Hearth.Visits.KEY:
   if not Hearth.Visits.valid(l[id],s):return false
   continue
  if id==Walk.KEY:
   if not Walk.valid(l[id],s):return false
   continue
  if not MODULES.has(id) or not MODULES[id].valid(l[id],s):return false
 return true
