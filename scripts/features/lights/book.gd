extends RefCounted

const Path=preload("res://scripts/features/life_path.gd")
const Hearth=preload("res://scripts/features/lights/hearth_book.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")
const Planner=preload("res://scripts/features/lights/planner.gd")
const Residents=preload("res://scripts/features/lights/residents.gd")
const Bonds=preload("res://scripts/features/lights/bonds.gd")
const Town=preload("res://scripts/features/lights/living_town.gd")
const Vitality=preload("res://scripts/features/lights/vitality.gd")
const Circles=preload("res://scripts/features/lights/circles.gd")
const Street=preload("res://scripts/features/lights/street_events.gd")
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

const Calls=preload("res://scripts/features/lights/call_book.gd")
const Roots=preload("res://scripts/features/lights/roots.gd")
const Tensions=preload("res://scripts/features/lights/tensions.gd")
const Routines=preload("res://scripts/features/lights/routines.gd")
const Commons=preload("res://scripts/features/lights/commons.gd")
const Pets=preload("res://scripts/features/lights/pets.gd")
const Moving=preload("res://scripts/features/lights/moving.gd")
const Shopfront=preload("res://scripts/features/lights/shopfront.gd")
const Forecast=preload("res://scripts/features/lights/forecast.gd")
const Bequest=preload("res://scripts/features/lights/bequest.gd")
const SHORE={"pets":Pets,"forecast":Forecast,"shopfront":Shopfront,"moving":Moving,"bequest":Bequest}
const EXPLORE={
 "ties":preload("res://scripts/features/lights/ties.gd"),
 "childhood":preload("res://scripts/features/lights/childhood.gd"),
 "lanes":preload("res://scripts/features/lights/lanes.gd"),
 "cinema":preload("res://scripts/features/lights/cinema.gd"),
 "cases":preload("res://scripts/features/lights/cases.gd"),
 "islet":preload("res://scripts/features/lights/islet.gd")
}
const CITY={
 "gazette":preload("res://scripts/features/lights/gazette.gd"),
 "phone":preload("res://scripts/features/lights/phone.gd"),
 "chapters":preload("res://scripts/features/lights/chapters.gd"),
 "parcels":preload("res://scripts/features/lights/parcels.gd"),
 "metro":preload("res://scripts/features/lights/metro.gd"),
 "drive":preload("res://scripts/features/lights/drive.gd"),
 "trips":preload("res://scripts/features/lights/trips.gd"),
 "letters":preload("res://scripts/features/lights/letters.gd"),
 "league":preload("res://scripts/features/lights/league.gd"),
 "ranch":preload("res://scripts/features/lights/ranch.gd"),
 "marina":preload("res://scripts/features/lights/marina.gd"),
 "craft":preload("res://scripts/features/lights/craft.gd")
}
const Hall=preload("res://scripts/features/quay/hall.gd")
const Voyage=preload("res://scripts/features/bay32/liner/rules/voyage.gd")
const Logbook=preload("res://scripts/features/bay32/yacht/logbook.gd")
const Draft=preload("res://scripts/features/bay33/interior/rules/draft.gd")
const GuestBook=preload("res://scripts/features/bay33/visitors/rules/book.gd")
const ChatBook=preload("res://scripts/features/bay33/dialogue/rules/memory.gd")
const PhotoBook=preload("res://scripts/features/bay33/journal/rules/book.gd")
const Holiday=preload("res://scripts/features/bay34/save.gd")
const EXTRA={Draft.KEY:Draft,GuestBook.KEY:GuestBook,ChatBook.KEY:ChatBook,PhotoBook.KEY:PhotoBook,Voyage.KEY:Voyage,Logbook.KEY:Logbook,"quay":Hall.Passport,"school":preload("res://scripts/features/lights/school_book.gd"),"commons":Commons,"roots":Roots,"tensions":Tensions,"routines":Routines,"calls":Calls,"sidewalk":Street,"circles":Circles,"bonds":Bonds,"vitality":Vitality,"stories":Town,"hearth":Hearth,"visits":Hearth.Visits,"walk":Walk}

static func valid(s):
 if not s.get("extensions",{}).has("lights"):return true
 if not Path.is_solo(s):return false
 var l=s.extensions.lights
 for id in l:
  if id=="years":continue # Validated before any use of age.
  if Holiday.BOOKS.has(id):
   if not Holiday.valid(id,l[id],s):return false
   continue
  var book=CITY.get(id,EXTRA.get(id,SHORE.get(id,EXPLORE.get(id,MODULES.get(id)))))
  if book==null or not book.valid(l[id],s):return false
 return true
