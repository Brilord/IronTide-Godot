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
 battle.cash=1200.0
 battle.upgrade(5)
 battle.upgrade(2)
 assert(battle.lv[5]==1 and battle.lv[2]==1)
 assert(battle.home_hp==battle.max_home())
 var dock: Array[float] = [0,0,0,0,0,0]
 battle.HARBOR.advance(dock,battle.lv,0.25)
 assert(dock[2]>0.0 and dock[2]<1.0 and dock[5]==dock[2])
 battle.HARBOR.advance(dock,battle.lv,1.0)
 assert(dock[2]==1.0 and dock[5]==1.0 and dock[4]==0.0)
 assert(battle.game_counter(2,6)>1.0 and battle.game_counter(9,8)>1.0)
 assert(battle.game_counter(0,4)<1.0)
 battle.form_enemy_squadron()
 assert(not battle.squadron.is_empty())
 battle.use_skill()
 assert(battle.skill_cd>0)
 battle.damage_base(1,battle.enemy_hp)
 assert(battle.boss_state==1)
 menu.finish_leave()
 await process_frame
 menu.queue_free()
 print("Iron Tide smoke checks passed")
 quit(0)
