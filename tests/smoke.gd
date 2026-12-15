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
 battle.set_process(false)
 assert(EXP.SHIP_CLASSES.size()==14 and EXP.SHIP_UNLOCK.size()==14)
 assert(menu.ship_levels.size()==14 and battle.ship_levels.size()==14)
 assert(battle.unit_buttons[0].visible and not battle.unit_buttons[10].visible)
 battle.fleet_page_button.pressed.emit()
 assert(not battle.unit_buttons[0].visible and battle.unit_buttons[13].visible)
 battle.cash=1000
 battle.update_hud()
 battle.unit_buttons[13].pressed.emit()
 assert(battle.orders.size()==1 and battle.orders[0].kind==13)
 battle.orders.clear()
 battle.fleet_page_button.pressed.emit()
 assert(battle.unit_buttons[0].visible and not battle.unit_buttons[13].visible)
 for i in range(10,14):
  battle.spawn(i,1)
  assert(battle.units[-1].kind==i and battle.units[-1].hp>0)
  assert(battle.textures[battle.DATA[i].art] is Texture2D)
  assert(battle.textures[battle.DATA[i].art+"_enemy"] is Texture2D)
 battle.units.clear()
 battle.spawn(12,1)
 battle.spawn(0,1)
 battle.spawn(0,-1)
 battle.units[1].hp-=30
 battle.units[2].x=battle.units[0].x
 battle.units[2].hp-=30
 var before_heal: float=battle.units[1].hp
 var enemy_before: float=battle.units[2].hp
 battle.tender_tick(battle.units[0],0.5)
 assert(battle.units[1].hp>before_heal and battle.units[1].hp<=battle.units[1].max_hp)
 assert(battle.units[2].hp==enemy_before)
 assert(battle.game_counter(10,6)>1 and battle.game_counter(11,4)>1 and battle.game_counter(13,9)>1)
 battle.units.clear()
 assert(battle.projectile_style(11,0)==battle.FX_TORPEDO)
 assert(battle.projectile_style(13,2)==battle.FX_FLAK)
 assert(battle.projectile_style(10,1)==battle.FX_DEPTH)
 battle.fire_burst(Vector2.ZERO,Vector2(100,0),1,90.0,{},5,battle.FX_FLAK,3)
 assert(battle.projectiles.size()==3 and battle.projectiles[1].time<0.0)
 assert(is_equal_approx(battle.projectiles[0].damage+battle.projectiles[1].damage+battle.projectiles[2].damage,90.0))
 battle.projectiles.clear()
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
