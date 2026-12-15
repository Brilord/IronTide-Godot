extends SceneTree
const EXP=preload("res://expansion.gd")
func _initialize():
 call_deferred("run")
func run():
 assert(EXP.CHAPTERS.size()==10)
 assert(EXP.OFFICERS.size()==20)
 assert(EXP.chapter(1)==0 and EXP.chapter(100)==9)
 for i in range(20):
  assert(ResourceLoader.exists("res://assets/commander_%d.webp"%i))
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 await process_frame
 assert(is_instance_valid(menu.root))
 # Preserve Array[int] type on the dynamically instantiated campaign node.
 for i in range(3):
  menu.opened[i]=100
 menu.choose_difficulty(1)
 assert(menu.page==9)
 menu.commander=19
 menu.selected_stage=100
 menu.start_battle()
 await process_frame
 var battle=menu.battle
 assert(battle.stage==100)
 assert(battle.commander==19)
 battle.deploy(0)
 assert(battle.orders.size()==1)
 battle.use_skill()
 assert(battle.skill_cd>0)
 battle.damage_base(1,battle.enemy_hp)
 assert(battle.boss_state==1)
 menu.finish_leave()
 await process_frame
 menu.queue_free()
 print("Iron Tide smoke checks passed")
 quit(0)
