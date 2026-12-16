extends SceneTree
const ART = preload("res://ship_art.gd")

func _initialize():
 call_deferred("test")

func test():
 var battle=load("res://Main.tscn").instantiate()
 battle.configured=true
 battle.hacked_mode=true
 battle.muted=true
 var start:int=Time.get_ticks_msec()
 root.add_child(battle)
 battle.set_process(false)
 var cold: int=Time.get_ticks_msec()-start
 var types:=0
 for kind in range(battle.DATA.size()):
  var d: Dictionary=battle.DATA[kind]
  if d.lane!=0: continue
  types+=1
  for side in [-1,1]:
   var skin: Dictionary=battle.skin_for(kind,side)
   var width: float=d.width
   var tex: Texture2D=skin.tex
   assert(tex.get_width()==int(skin.size.x))
   var name: String=d.art+("_enemy" if side==-1 and d.art!="convoy" else "")
   var suffix: String="png" if kind<10 else "svg"
   var original: Texture2D=load("res://assets/%s.%s"%[name,suffix])
   var src:=original.get_image()
   var dst:=tex.get_image()
   assert(src.get_size()==dst.get_size())
   for point in [Vector2i(0,0),Vector2i(dst.get_width()/2,dst.get_height()/2),Vector2i(dst.get_width()/2,int(skin.bottom)-2)]:
    assert(absf(src.get_pixelv(point).a-dst.get_pixelv(point).a)<.006,"finish must preserve the original alpha")
   for height in [false,true]:
    battle.weather=3 if height else 0
    for t in range(20):
     for factor in [1.0,1.9]:
      var y: float=battle.surface_anchor(kind,side,factor>1.0,354.0,t*.47)
      var row: float=ART.cut_row(skin,width*factor,y,battle.SEA)
      var span: Vector2=skin.extents[int(roundf(row-1))]
      assert(row<skin.bottom and span.y-span.x>skin.size.x*.20,"live hull must intersect water regardless of wave")
 battle.restart(false)
 battle.enemy_timer=1000.0
 for i in range(3): battle.spawn(3,1)
 assert(battle.units[0].y!=battle.units[1].y,"formation lanes stay separate in simulation")
 assert(absf(battle.units[0].visual_y-battle.units[1].visual_y)<.01,"formation rows share the rendered waterline")
 battle.spawn(6,1)
 battle.spawn(9,1)
 battle._process(.02)
 assert(battle.units[3].visual_y>battle.SEA+12.0 and battle.units[4].visual_y<battle.SEA-55.0,"submerged and flying units keep separate layers")
 print("Waterline checks passed: ",types," surface types, both fleets, all wave phases; cold battle setup ",cold," ms")
 battle.queue_free()
 quit()
