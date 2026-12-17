extends RefCounted
## Hand-authored arcade demonstration cards. These never affect campaign state.
const CARDS = [
 ["Cannon", "Steel hit", "cannon_hit", "Steel hit: a sharp crack with a short metallic ring."],
 ["Cannon", "Water miss", "cannon_miss", "Water miss: a hollow slap and a falling sheet of spray."],
 ["Machine gun", "Tracer burst", "machine", "Tracer burst: short, bright streaks in quick succession."],
 ["Flak", "Air burst", "flak", "Air burst: a dry pop in front of the target plane."],
 ["Rocket", "Deck hit", "rocket", "Rocket: a bright trail ends in a deck flash."],
 ["Bomb", "Deck hit", "bomb_hit", "Deck hit: a flash above the hull and a metallic crack."],
 ["Bomb", "Water miss", "bomb_miss", "Water miss: the bomb sinks without another hit."],
 ["Torpedo", "Underwater", "torpedo", "Torpedo: a bubble wake followed by a muffled thump."],
 ["Air torpedo", "Splash + dive", "air_torpedo", "Air torpedo: watch it splash in, then run under the surface."],
 ["Depth charge", "Sink + burst", "depth", "Depth charge: splash, sinking bubbles, then a deep pulse."],
 ["Light gun", "Tracer volley", "tracer", "Light gun volley: compare the gun flashes with the machine gun."],
]

static func seed(b):
 for setup in [[2,1,320.0],[6,-1,765.0],[b.MONITOR,-1,932.0],[b.TORPEDO_BOMBER,1,466.0],[9,-1,891.0]]:
  b.spawn(setup[0],setup[1])
  var u: Dictionary=b.units.back()
  u.x=setup[2]
  u.last_x=u.x
  if u.kind==6:
   u.depth=.87
   u.detected=true
  elif b.DATA[u.kind].lane==0:
   u.visual_y=b.surface_anchor(u.kind,u.side,false,u.x,0.0)

static func fire_card(b,index: int):
 if not b.active() or not b.projectiles.is_empty(): return
 var a:=Vector2(350,299)
 var deck:=Vector2(928,303)
 var water:=Vector2(754,b.SEA+2)
 var below:=Vector2(766,b.SEA+41)
 var air:=Vector2(865,175)
 var high:=Vector2(472,204)
 var samples: Array = [
  [a,deck,46.0,b.FX_SHELL,1,false], [a,water,46.0,b.FX_SHELL,1,true],
  [a,deck,0.0,b.FX_MACHINE_GUN,5,false], [a,air,15.0,b.FX_FLAK,3,false],
  [a,deck,33.0,b.FX_ROCKET,1,false], [Vector2(895,155),deck,0.0,b.FX_BOMB,1,false],
  [Vector2(715,155),water,0.0,b.FX_BOMB,1,true], [Vector2(348,b.SEA+18),below,0.0,b.FX_TORPEDO,1,false],
  [high,below,0.0,b.FX_AIR_TORP,1,false], [a,below,41.0,b.FX_DEPTH,1,false],
  [a,deck,6.0,b.FX_TRACER,3,false],
 ]
 var s: Array=samples[index]
 b.fire_burst(s[0],s[1],1,0.0,{},s[2],s[3],s[4])
 for p in b.projectiles:
  p["range_miss"]=s[5]
 b.play_effect(b.weapon_cue(2,s[3]),s[0].x)
 if b.range_selected>=0: b.UI.action(b.unit_buttons[b.range_selected],false,true)
 b.range_selected=index
 b.UI.action(b.unit_buttons[index],true,true)
 b.update_hud()
