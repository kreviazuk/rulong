extends RefCounted

const Forecast = preload("res://scripts/features/lights/forecast.gd")
const MOISTURE = {"Clear": 0.35, "Breezy": 0.42, "Cloudy": 0.68, "Light rain": 0.98, "Light snow": 0.83}
const WIND = {"Clear": 0.18, "Breezy": 0.92, "Cloudy": 0.34, "Light rain": 0.61, "Light snow": 0.28}

# Reconstruct the front even after a time skip, a reload or a return from indoors.
# Consecutive Breezy days can span a season boundary. One forecast week
# always includes a change. Never infer rain from the live day in a preview.
static func _history(day: int, minutes: int, weather: String) -> Array:
 var start := 0
 for date in range(day, maxi(0, day - 7), -1):
  var slots: Array = Forecast.changes(date)
  for i in range(slots.size() - 1, -1, -1):
   var at := int(slots[i][0]) + (date - day) * 1440
   if at > minutes:
    continue
   var sky: String = Forecast.SKY[slots[i][1]]
   if sky != weather:
    return [sky, float(minutes - start)]
   start = at
 return ["", -1.0]

static func derive(day: int, minutes: int, season: int, weather: String, preview: bool,
  blackout: bool, quality: int, previous: String = "", age: float = -1.0) -> Dictionary:
 if not preview and previous.is_empty():
  var history := _history(day, minutes, weather)
  previous = history[0]
  age = history[1]
 if not previous.is_empty():
  age = maxf(0.0, age)
 var dawn := smoothstep(330.0, 420.0, minutes) * (1.0 - smoothstep(476.0, 620.0, minutes))
 var night := 1.0 - smoothstep(360.0, 405.0, minutes) * (1.0 - smoothstep(1110.0, 1170.0, minutes))
 if blackout:
  night = 1.0
 var after_rain := previous == "Light rain" and age >= 0.0
 var damp := 1.0 - smoothstep(0.0, 180.0, age) if after_rain else 0.0
 var humidity := minf(1.0, float(MOISTURE[weather]) + dawn * 0.22 + damp * 0.3)
 var wind := float(WIND[weather])
 # A land breeze at night, with the strongest daytime onshore flow in summer.
 var angle := float([0.44, 0.20, -0.52, -0.83][season]) + night * PI
 var fog := dawn * humidity * (1.0 - wind * 0.56) * float([1.12, 0.90, 1.18, 0.85][season])
 var rainbow := 0.0
 if after_rain and weather in ["Clear", "Breezy", "Cloudy"]:
  rainbow = (1.0 - night) * (1.0 - smoothstep(8.0, 45.0, age))
  if weather == "Cloudy":
   rainbow *= 0.84
 var lightning := 0.0
 if weather == "Light rain":
  lightning = humidity * float([0.60, 0.90, 0.68, 0.48][season]) * (1.0 - night * 0.32)
 return {
  "season": season, "minutes": minutes, "weather": weather, "previous": previous,
  "age": age, "humidity": humidity, "fog": minf(fog, 1.0), "rainbow": rainbow,
  "lightning": lightning, "wind": wind, "wind_dir": Vector2.from_angle(angle),
  "night": night, "blackout": blackout, "quality": quality, "preview": preview,
 }
