extends RefCounted
const BEGINNER=preload("res://beginner_ui.gd")
## Format battle HUD values and refresh controls from session state.

static func refresh_dock_copy(battle):
 if battle.projectile_drill:
  battle.dock_caption.text="Swipe for more   ·   Tap a card to fire"
  battle.queue_caption.text="PRACTICE ONLY"
  return
 battle.queue_caption.visible=not battle.dock_harbor and not battle.training
 battle.dock_caption.add_theme_color_override("font_color",battle.UI.GOLD if not battle.dock_harbor and not battle.training and battle.fleet_notice_time>0.0 else battle.UI.DIM)
 if battle.training: battle.dock_caption.text="PRACTICE ONLY  ·  YOUR SAVE IS SAFE"
 elif battle.dock_harbor: battle.dock_caption.text="HARBOR DEFENSES" if battle.harbor_defenses else "HARBOR UPGRADES"
 elif battle.fleet_notice_time>0.0: battle.dock_caption.text=battle.fleet_notice
 elif battle.simple_controls and battle.recommended_kind>=0: battle.dock_caption.text="Swipe for more   ·   Tap the gold ship"
 elif battle.simple_controls: battle.dock_caption.text="Swipe for more   ·   Tap a ready ship"
 else: battle.dock_caption.text="Swipe for more ships   ·   Tap to send"
 if battle.hacked_mode: battle.queue_caption.text="Free and instant"
 elif battle.orders.is_empty(): battle.queue_caption.text="Shipyard idle"
 else:
  var next: Dictionary=battle.orders[0]
  battle.queue_caption.text="%s: %ds%s"%[battle.DATA[next.kind].name,battle.ship_seconds(next),"  ·  +%d waiting"%(battle.orders.size()-1) if battle.orders.size()>1 else ""]

static func update_hud(battle):
 if battle.projectile_drill:
  refresh_dock_copy(battle)
  battle.hud.text="PROJECTILE TEST RANGE"
  battle.message.text="Tap a card below to try a shot." if battle.range_selected<0 else battle.SHOT_RANGE.CARDS[battle.range_selected][3]
  if battle.paused: battle.message.text="PAUSED"
  battle.UI.pictogram(battle.pause_button,"play" if battle.paused else "pause")
  battle.UI.touch_text(battle.pause_button,"Resume" if battle.paused else "Pause",18 if battle.simple_controls and not battle.projectile_drill else 15)
  return
 battle.refresh_orders()
 draw_objective_status(battle)
 refresh_ship_cards(battle)
 battle.refresh_dock_copy()
 refresh_harbor_cards(battle)
 refresh_command_controls(battle)

static func draw_objective_status(battle):
 battle.home_meter.value=maxf(0.0,battle.home_hp)/battle.max_home()*100.0
 battle.enemy_meter.visible=not battle.survival and not battle.training
 if battle.mission==battle.OBJ.CONVOY: battle.enemy_meter.value=float(battle.convoy_arrived)/battle.OBJ.CONVOY_GOAL*100.0
 elif battle.mission==battle.OBJ.NIGHT: battle.enemy_meter.value=clampf(battle.elapsed/battle.OBJ.NIGHT_TIME,0.0,1.0)*100.0
 elif battle.mission==battle.OBJ.REPAIR: battle.enemy_meter.value=clampf(battle.repair_work/battle.OBJ.REPAIR_TIME,0.0,1.0)*100.0
 else: battle.enemy_meter.value=maxf(0.0,battle.enemy_hp)/battle.max_enemy()*100.0
 battle.hud.text="STAGE %02d  |  COINS %d/%d  |  BASE %d%%  |  ENEMY %d%%" % [battle.stage,int(battle.cash),int(battle.capacity()),int(maxf(0,battle.home_hp)/battle.max_home()*100),int(maxf(0,battle.enemy_hp)/battle.max_enemy()*100)]
 if battle.training: battle.hud.text="LEARN TO PLAY    |    COINS %d"%int(battle.cash)
 if battle.hacked_mode: battle.hud.text="HACKED MODE  |  FREE FLEET  |  ENEMY %d%%"%int(maxf(0,battle.enemy_hp)/battle.max_enemy()*100)
 if battle.survival: battle.hud.text="SURVIVAL WAVE %d  |  COINS %d  |  BASE %d%%"%[battle.wave_number,int(battle.cash),int(maxf(0,battle.home_hp)/battle.max_home()*100)]
 if battle.mission!=battle.OBJ.SIEGE:
  var status: String=""
  match battle.mission:
   battle.OBJ.CONVOY: status="ESCORTED %d/%d  |  LOST %d"%[battle.convoy_arrived,battle.OBJ.CONVOY_GOAL,battle.convoy_lost]
   battle.OBJ.NIGHT: status="DAWN IN %ds"%ceili(maxf(0.0,battle.OBJ.NIGHT_TIME-battle.elapsed))
   battle.OBJ.REPAIR: status="REPAIR %d%%  |  %s"%[int(battle.repair_work/battle.OBJ.REPAIR_TIME*100), "BLOCKED" if battle.repair_blocked else "CLEAR"]
  battle.hud.text="%s  |  %s  |  BASE %d%%  |  $%d"%[battle.OBJ.NAMES[battle.mission].to_upper(),status,int(maxf(0.0,battle.home_hp)/battle.max_home()*100),int(battle.cash)]
 if not battle.classic_pacing.is_empty(): battle.hud.text="CLASSIC %02d  |  COINS %d  |  BASE %d%%  |  ENEMY %d%%"%[battle.stage,int(battle.cash),int(maxf(0,battle.home_hp)/battle.max_home()*100),int(maxf(0,battle.enemy_hp)/battle.max_enemy()*100)]
 if battle.weather==2: battle.hud.text+="  •  FOG"
 elif battle.weather==3: battle.hud.text+="  •  STORM"
 if battle.boss_state==1 and (battle.encounter!=battle.ENCOUNTER.STOCK or battle.classic_index>=0): battle.hud.text+="  /  P%d"%battle.flagship_phase
 var msg="Goal: Sink the flagship, then defeat the enemy base."
 if not battle.classic_pacing.is_empty() and battle.boss_state==0: msg="Damage the enemy harbor to draw out %s."%battle.boss_name
 if battle.projectile_drill: msg="Projectile drill: watch the splash, bubbles and underwater burst."
 if battle.survival: msg="Goal: Survive as many waves as you can."
 elif battle.boss_state==1: msg="Goal: Sink the flagship (%s) — harbor shielded." % battle.boss_name
 elif battle.boss_state==2: msg="Goal: Defeat the enemy base."
 if battle.mission!=battle.OBJ.SIEGE: msg=["","Goal: Get two transports to the green marker.","Goal: Protect your harbor until dawn.","Goal: Keep the orange zone clear while your harbor repairs."][battle.mission]
 if battle.simple_controls:
  battle.hud.text=BEGINNER.headline(battle)
  msg=BEGINNER.goal(battle)
 if battle.paused: msg="PAUSED"
 if battle.result!="": msg=battle.result.to_upper()+(" — sector complete" if battle.result=="Victory" else " — restart to try again")
 if battle.harbor_notice_time>0.0 and battle.result=="" and not battle.paused: msg=battle.harbor_notice
 battle.message.text="Practice battle  ·  Tap the highlighted button" if battle.training else msg

static func refresh_ship_cards(battle):
 var counts := {}
 for order in battle.orders:
  counts[order.kind]=int(counts.get(order.kind,0))+1
 var ids: Array=battle.fleet_ids()
 var recommendation: int=BEGINNER.recommended_ship(battle)
 if not battle.training and recommendation!=battle.recommended_kind:
  for index in range(ids.size()):
   if ids[index]==battle.recommended_kind or ids[index]==recommendation:
    battle.UI.action(battle.unit_buttons[index],ids[index]==recommendation,true)
  battle.recommended_kind=recommendation
 for index in range(ids.size()):
  var i: int=ids[index]
  var n: int=counts.get(i,0)
  var progress=0.0
  if not battle.orders.is_empty() and battle.orders[0].kind==i: progress=100.0*(1.0-battle.orders[0].left/battle.orders[0].total)
  var price: String=("%d coins · Ready" if battle.simple_controls else "$%d  ·  Ready")%battle.DATA[i].cost
  if battle.hacked_mode: price="Free · Instant"
  elif battle.training and n==0: price="%d coins"%battle.DATA[i].cost
  elif battle.stage<battle.UNLOCK[i] and not battle.training and battle.classic_pacing.is_empty(): price="Locked · Stage %d"%battle.UNLOCK[i]
  elif not battle.orders.is_empty() and battle.orders[0].kind==i:
   price="Building %ds"%battle.ship_seconds(battle.orders[0])
   if n>1: price+=" · +%d"%(n-1)
  elif n>0: price="Waiting ×%d"%n
  elif battle.cash<battle.DATA[i].cost: price="Short %d coins"%ceili(battle.DATA[i].cost-battle.cash)
  elif battle.orders.size()>=18: price="Shipyard full"
  if battle.paused: price="Paused"
  battle.UI.touch_text(battle.unit_buttons[index],battle.DATA[i].name+"\n"+price,17 if battle.simple_controls else 15)
  battle.unit_buttons[index].disabled=not battle.can_deploy(i)
  battle.progress_bars[index].value=progress
  battle.progress_bars[index].visible=battle.unit_buttons[index].visible and progress>0

static func refresh_harbor_cards(battle):
 for k in range(battle.DEFENSES.size()):
  var d: Dictionary=battle.DEFENSES[k]
  var cost_label: String="FREE" if battle.hacked_mode else ("STAGE %d"%d.stage if battle.stage<d.stage else "$%d"%battle.defense_price(k))
  battle.UI.touch_text(battle.defense_buttons[k],"%s\n%d/%d  %s"%[d.name,battle.defense_counts[k],d.cap,cost_label],14)
  battle.defense_buttons[k].disabled=not battle.can_build_defense(k)
 for i in range(6):
  battle.upgrade_buttons[i].text=battle.UPGRADE_NAMES[i]+"\nLv %d  %s"%[battle.lv[i],"MAX" if battle.lv[i]>=5 else "$%d"%battle.up_cost(i)]
  if battle.hacked_mode and battle.lv[i]<5: battle.upgrade_buttons[i].text=battle.UPGRADE_NAMES[i]+"\nLv %d  FREE"%battle.lv[i]
  battle.upgrade_buttons[i].disabled=not battle.active() or battle.lv[i]>=5 or (not battle.hacked_mode and battle.cash<battle.up_cost(i))
  if battle.training and i==0:
   battle.upgrade_buttons[i].text="Income\n%d coins"%battle.up_cost(i) if battle.training_step==1 else ("Income\nSend your boat first" if battle.training_step==0 else "Income upgraded")
   battle.upgrade_buttons[i].disabled=battle.training_step!=1
 battle.turret_button.text="Artillery %d/%d\n$%d"%[battle.turrets,1+battle.lv[5],battle.turret_cost()]
 if battle.hacked_mode: battle.turret_button.text="Artillery %d/%d\nFREE"%[battle.turrets,1+battle.lv[5]]
 battle.turret_button.disabled=not battle.active() or battle.turrets>=1+battle.lv[5] or (not battle.hacked_mode and battle.cash<battle.turret_cost())

static func refresh_command_controls(battle):
 battle.UI.touch_text(battle.artillery_button,"FIRE: ON" if battle.artillery_on else "FIRE: OFF")
 battle.aim_note.text="ARTILLERY   %d°"%int(battle.artillery_angle)
 battle.UI.touch_text(battle.aim_toggle,"Aim %d°\n%s"%[int(battle.artillery_angle),"FIRE ON" if battle.artillery_on else "FIRE OFF"])
 battle.UI.touch_text(battle.next_button,"Stages" if battle.result=="Victory" and not battle.hacked_mode and battle.classic_pacing.is_empty() else "Restart battle",17)
 battle.UI.pictogram(battle.pause_button,"play" if battle.paused else "pause")
 battle.UI.touch_text(battle.pause_button,"Resume" if battle.paused else "Pause",18 if battle.simple_controls and not battle.projectile_drill else 15)
 battle.UI.touch_text(battle.speed_button,"Speed %dx"%int(battle.speed),17)
 if is_instance_valid(battle.wave_button): battle.wave_button.disabled=not battle.active()
 var skill_names=["Full barrage","Supply drop","Emergency repair","Rapid build"]
 battle.skill_button.tooltip_text=skill_names[battle.commander%4]
 battle.UI.touch_text(battle.skill_button,(("Boost %ds" if battle.simple_controls else "Skill %ds")%ceili(battle.skill_cd)) if battle.skill_cd>0 else ("Boost ready" if battle.simple_controls else "Skill ready"))
 battle.skill_button.disabled=not battle.active() or battle.skill_cd>0.0
