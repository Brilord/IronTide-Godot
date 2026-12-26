extends RefCounted
## Layered visual upgrades. All coordinates are in the fictional game's pixels.

const UPGRADES=preload("res://harbor_upgrades.gd")

static func advance(now: Array[float], levels: Array[int], dt: float,classic: bool=false) -> void:
 # Only six existing art channels. Each tops out at the original extent.
 for i in range(mini(now.size(),mini(levels.size(),6))):
  now[i] = move_toward(clampf(now[i],0.0,5.0),UPGRADES.visual_level(levels[i],classic),dt*1.9)

static func draw(home: Node2D, sea: float, progress: Array[float], damage: float, time: float) -> void:
 var steel = Color("485760")
 var concrete = Color("78818a")
 var dark = Color("293942")
 var cream = Color("f3c066")
 var pier = 146.0 + 5.0 * progress[5] + 5.0 * progress[4]
 home.draw_rect(Rect2(0, sea - 10, pier, 26), dark)
 home.draw_rect(Rect2(0, sea - 12, pier, 6), concrete)
 for j in range(6):
  var px = 12.0 + j * 29.0
  if px < pier - 6.0:
   home.draw_rect(Rect2(px, sea + 14, 5, 14), steel)
 for j in range(5):
  var amount = clampf(progress[5] - j, 0.0, 1.0)
  if amount <= 0.0: continue
  var px = 19.0 + 31.0 * j
  var h = 16.0 * amount
  home.draw_rect(Rect2(px, sea - 15 - h, 21, h), steel)
  home.draw_line(Vector2(px, sea - 15 - h), Vector2(px + 21, sea - 15 - h), concrete, 2)
  for k in range(3):
   var xx = px + k * 6 + 4
   home.draw_line(Vector2(xx, sea-11), Vector2(xx+5, sea-11), cream, 1)
 # Factory gantry rises from its permanent footing; no sprite swaps.
 var lift = 10.0 + progress[2] * 10.0
 var gantry = Vector2(147 + progress[2] * 3.0, sea - 14)
 var cap = gantry - Vector2(0, lift)
 home.draw_line(gantry, cap, dark, 5)
 home.draw_line(gantry + Vector2(16,0), cap + Vector2(16,0), dark, 3)
 home.draw_line(cap - Vector2(7,0), cap + Vector2(24,0), steel, 4)
 home.draw_line(cap + Vector2(23,0), cap + Vector2(23, 8 + sin(time * 2.2)*3.0), cream, 1.5)
 if progress[2] > 1.0:
  home.draw_line(gantry, cap + Vector2(16,0), concrete, 2)
 # Warehouse and recycler modules grow individually along the front of the dock.
 for i in range(5):
  var wh = clampf(progress[4]-i, 0.0, 1.0)
  var rec = clampf(progress[1]-i, 0.0, 1.0)
  var x = 6.0 + 13.0 * i
  if wh > 0.0:
   home.draw_rect(Rect2(x, sea+3.0-9.0*wh, 10.0, 9.0*wh), Color("926144"))
   home.draw_line(Vector2(x+2,sea+1),Vector2(x+2,sea+3.0-8.0*wh),cream,1)
  if rec > 0.0:
   home.draw_rect(Rect2(79+x,sea+6.0-8.0*rec,9.0,8.0*rec),Color("477a70"))
   home.draw_line(Vector2(80+x,sea+5.0-8.0*rec),Vector2(86+x,sea+5.0-8.0*rec),concrete,1)
 # Supply docks gain lamps; the workshop adds lit repair bays.
 for i in range(5):
  var supply = clampf(progress[0]-i, 0.0, 1.0)
  var repair = clampf(progress[3]-i, 0.0, 1.0)
  var x = 20.0 + i * 24.0
  if supply > 0.0:
   home.draw_line(Vector2(x,sea-12),Vector2(x,sea-12-supply*22),dark,2)
   home.draw_circle(Vector2(x,sea-12-supply*22),2.5,Color(0.51,0.85,1.0,supply))
  if repair > 0.0:
   home.draw_rect(Rect2(x-4,sea+8,11,5),Color(0.47,0.92,0.70,repair*(0.64+0.35*sin(time*3-i))))
 if damage > 0.37:
  for i in range(5):
   var phase = fposmod(time*0.65 + i*0.22,1.0)
   var p = Vector2(101 + phase*40, sea - 65 - phase*52)
   home.draw_circle(p,6+phase*12,Color(0.16,0.19,0.22,(1-phase)*damage*0.45))
