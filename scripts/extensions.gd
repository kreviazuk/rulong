extends RefCounted

# Only explicitly bundled scripts run. Register new independent features here.
const Careers=preload("res://scripts/features/careers.gd")
const FEATURES=[
 preload("res://scripts/features/meal_greetings.gd"),
 preload("res://scripts/features/social.gd"),
 preload("res://scripts/features/services.gd"),
 preload("res://scripts/features/motors.gd"),
 preload("res://scripts/features/stories.gd"),
 preload("res://scripts/features/stall.gd"),
 preload("res://scripts/features/town_life.gd"),
 preload("res://scripts/features/seasons.gd"),
 preload("res://scripts/features/growing.gd"),
 preload("res://scripts/features/learning.gd"),
 preload("res://scripts/features/cafe_store.gd"),
 preload("res://scripts/features/cafe_guest_chat.gd"),
 preload("res://scripts/features/cafe_shift.gd"),
 preload("res://scripts/features/estate.gd"),
 preload("res://scripts/features/journey.gd"),
 preload("res://scripts/features/wardrobe.gd"),
 preload("res://scripts/features/soundscape.gd"),
]
static func configure(venues,sim,coast=false):
 if sim.local and not sim.s.extensions.get("seasons",{}).has("seed"):
  sim.extension_state("seasons").seed=randi_range(1,2147483647)
  sim.dirty=true
 venues.install(Careers.new(sim.careers.jobs))
 for module in FEATURES:venues.install(module.new())
 if coast:
  venues.install(preload("res://scripts/features/coast.gd").new())
  venues.install(preload("res://scripts/features/first_day.gd").new())
