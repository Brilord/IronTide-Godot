extends SceneTree
const METRICS=preload("res://battle_frame_check.gd")

func _initialize():
 call_deferred("run")

func run():
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.muted=true
 menu.launch_classic_opening(2)
 menu.start_battle()
 var b=menu.battle
 b.set_process(false)
 await process_frame
 for style in [b.FX_BOMB,b.FX_AIR_TORP,b.FX_SHELL]:
  b.spawn(0,1)
  var ship: Dictionary=b.units.back()
  b.hit_unit(ship,1000.0,style)
  b.hit_unit(ship,1000.0,style)
 assert(b.battle_advice.losses==[2,0,1])
 assert(b.defeat_tip().contains("2 of 3") and b.defeat_tip().contains("AA Boat"))
 b.damage_base(-1,b.home_hp+1)
 b._process(.02)
 assert(b.debrief_line.text.contains("Enemy aircraft"))
 b.restart(false)
 assert(b.battle_advice.losses==[0,0,0] and not b.frame_panel.visible)
 var f=METRICS.new()
 var epoch:=1000000
 for i in range(145):
  epoch+=16667
  f.tick(epoch,true)
 assert(f.samples.size()==120 and f.line().contains("FPS 60") and f.line().contains("16.7"))
 for i in range(15):
  epoch+=50000
  f.tick(epoch,true)
 assert(f.line().contains("50.0"))
 f.tick(epoch,false)
 epoch+=8000000
 f.tick(epoch,true)
 assert(f.samples.size()==120 and f.line().contains("50.0"))
 f.record_load(140,520,80*1048576.0)
 f.record_load(80,100,60*1048576.0)
 assert(f.load_line().contains("140 ships / 520 shots") and f.load_line().contains("80 MiB"))
 f.reset()
 assert(f.peak_units==0 and f.peak_shots==0 and f.peak_memory_mib==0.0)
 assert(f.swipes==0 and f.accepted==0 and f.blocked==0 and f.samples.is_empty())
 print("Advice and frame checks passed: real hit attribution, replay reset, frame window and pause")
 quit()
