extends RefCounted
const L10N=preload("res://localization.gd")
const BEGINNER=preload("res://beginner_ui.gd")
const ENDLESS=preload("res://endless.gd")
const HARBOR_CONTROLS=preload("res://harbor_controls.gd")
## Format battle HUD values and refresh controls from session state.

static func refresh_dock_copy(battle):
 if battle.projectile_drill:
  battle.dock_caption.text=L10N.t("Swipe for more   ·   Tap a card to fire")
  battle.queue_caption.text=L10N.t("PRACTICE ONLY")
  return
 battle.queue_caption.visible=not battle.dock_harbor and not battle.training
 battle.dock_caption.add_theme_color_override("font_color",battle.UI.GOLD if not battle.dock_harbor and not battle.training and battle.fleet_notice_time>0.0 else battle.UI.DIM)
 if battle.training: battle.dock_caption.text=L10N.t("PRACTICE ONLY  ·  YOUR SAVE IS SAFE")
 elif battle.dock_harbor: battle.dock_caption.text=L10N.t("HARBOR DEFENSES") if battle.harbor_defenses else L10N.t("HARBOR UPGRADES")
 elif battle.fleet_notice_time>0.0: battle.dock_caption.text=battle.fleet_notice
 elif battle.simple_controls and battle.recommended_kind>=0: battle.dock_caption.text=L10N.t("Swipe for more   ·   Tap the gold ship")
 elif battle.simple_controls: battle.dock_caption.text=L10N.t("Swipe for more   ·   Tap a ready ship")
 else: battle.dock_caption.text=L10N.t("Swipe for more ships   ·   Tap to send")
 if battle.hacked_mode: battle.queue_caption.text=L10N.t("Free and instant")
 elif battle.orders.is_empty(): battle.queue_caption.text=L10N.t("Shipyard idle")
 else:
  var next: Dictionary=battle.orders[0]
  battle.queue_caption.text=L10N.t("%s: %ds%s")%[L10N.t(battle.DATA[next.kind].name),battle.ship_seconds(next),L10N.t("  ·  +%d waiting")%(battle.orders.size()-1) if battle.orders.size()>1 else ""]

static func update_hud(battle):
 if battle.projectile_drill:
  refresh_dock_copy(battle)
  battle.hud.text=L10N.t("PROJECTILE TEST RANGE")
  battle.message.text=L10N.t("Tap a card below to try a shot.") if battle.range_selected<0 else L10N.t(battle.SHOT_RANGE.CARDS[battle.range_selected][3])
  if battle.paused: battle.message.text=L10N.t("PAUSED")
  battle.UI.pictogram(battle.pause_button,"play" if battle.paused else "pause")
  battle.UI.touch_text(battle.pause_button,L10N.t("Resume") if battle.paused else L10N.t("Pause"),18 if battle.simple_controls and not battle.projectile_drill else 15)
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
 battle.hud.text=L10N.t("STAGE %02d  |  COINS %d/%d  |  BASE %d%%  |  ENEMY %d%%") % [battle.stage,int(battle.cash),int(battle.capacity()),int(maxf(0,battle.home_hp)/battle.max_home()*100),int(maxf(0,battle.enemy_hp)/battle.max_enemy()*100)]
 if battle.training: battle.hud.text=L10N.t("LEARN TO PLAY    |    COINS %d")%int(battle.cash)
 if battle.hacked_mode: battle.hud.text=L10N.t("HACKED MODE  |  FREE FLEET  |  ENEMY %d%%")%int(maxf(0,battle.enemy_hp)/battle.max_enemy()*100)
 if battle.survival: battle.hud.text=ENDLESS.headline(battle.wave_number,battle.wave_phase,battle.wave_timer,battle.endless_best,int(battle.cash),int(maxf(0,battle.home_hp)/battle.max_home()*100))
 if battle.mission!=battle.OBJ.SIEGE:
  var status: String=""
  match battle.mission:
   battle.OBJ.CONVOY: status=L10N.t("ESCORTED %d/%d  |  LOST %d")%[battle.convoy_arrived,battle.OBJ.CONVOY_GOAL,battle.convoy_lost]
   battle.OBJ.NIGHT: status=L10N.t("DAWN IN %ds")%ceili(maxf(0.0,battle.OBJ.NIGHT_TIME-battle.elapsed))
   battle.OBJ.REPAIR: status=L10N.t("REPAIR %d%%  |  %s")%[int(battle.repair_work/battle.OBJ.REPAIR_TIME*100), L10N.t("BLOCKED") if battle.repair_blocked else L10N.t("CLEAR")]
  battle.hud.text=L10N.t("%s  |  %s  |  BASE %d%%  |  $%d")%[L10N.upper(battle.OBJ.NAMES[battle.mission]),status,int(maxf(0.0,battle.home_hp)/battle.max_home()*100),int(battle.cash)]
 if not battle.classic_pacing.is_empty(): battle.hud.text=L10N.t("CLASSIC %02d  |  COINS %d  |  BASE %d%%  |  ENEMY %d%%")%[battle.stage,int(battle.cash),int(maxf(0,battle.home_hp)/battle.max_home()*100),int(maxf(0,battle.enemy_hp)/battle.max_enemy()*100)]
 if battle.weather==2: battle.hud.text+=L10N.t("  •  FOG")
 elif battle.weather==3: battle.hud.text+=L10N.t("  •  STORM")
 if battle.boss_state==1 and (battle.encounter!=battle.ENCOUNTER.STOCK or battle.classic_index>=0): battle.hud.text+=L10N.t("  /  P%d")%battle.flagship_phase
 var msg=L10N.t("Goal: Sink the flagship, then defeat the enemy base.")
 if not battle.classic_pacing.is_empty() and battle.boss_state==0: msg=L10N.t("Damage the enemy harbor to draw out %s.")%battle.boss_name
 if battle.projectile_drill: msg=L10N.t("Projectile drill: watch the splash, bubbles and underwater burst.")
 if battle.survival: msg=L10N.t("Goal: Survive the waves — a boss every 5 waves.")
 elif battle.boss_state==1: msg=L10N.t("Goal: Sink the flagship (%s) — harbor shielded.") % battle.boss_name
 elif battle.boss_state==2: msg=L10N.t("Goal: Defeat the enemy base.")
 if battle.mission!=battle.OBJ.SIEGE: msg=["",L10N.t("Goal: Get two transports to the green marker."),L10N.t("Goal: Protect your harbor until dawn."),L10N.t("Goal: Keep the orange zone clear while your harbor repairs.")][battle.mission]
 if battle.simple_controls:
  battle.hud.text=BEGINNER.headline(battle)
  msg=BEGINNER.goal(battle)
 if battle.paused: msg=L10N.t("PAUSED")
 if battle.result!="": msg=L10N.upper(battle.result)+(L10N.t(" — sector complete") if battle.result=="Victory" else L10N.t(" — restart to try again"))
 var notice_visible: bool=battle.harbor_notice_time>0.0 and battle.result=="" and (not battle.paused or battle.dock_harbor)
 if notice_visible: msg=battle.harbor_notice
 battle.message.text=L10N.t("Practice battle  ·  Tap the highlighted button") if battle.training and not (notice_visible and battle.dock_harbor) else msg
 battle.message.add_theme_color_override("font_color",battle.UI.GOLD if notice_visible and (battle.dock_harbor or battle.survival) else battle.UI.DIM)
 if battle.survival:
  battle.UI.fit_rect_label(battle.hud,Rect2(90,4,637,27),battle.hud.text,17)
  battle.UI.fit_rect_label(battle.message,Rect2(90,31,652,27),battle.message.text,14)
  refresh_endless_overlay(battle)

static func refresh_endless_overlay(battle):
 if not is_instance_valid(battle.endless_panel): return
 var boss: Dictionary={}
 for u in battle.units:
  if u.uid==battle.endless_boss_uid and u.boss and u.hp>0.0:
   boss=u
   break
 battle.endless_panel.visible=battle.result=="" and battle.wave_phase==0 and not boss.is_empty()
 if not battle.endless_panel.visible: return
 var warning: bool=battle.endless_warning_timer>0.0
 var caption: String=L10N.t("WARNING · BOSS INBOUND") if warning else ENDLESS.boss_name(battle.wave_number)+("  ·  "+L10N.t("P%d")%battle.flagship_phase)
 battle.UI.fit_rect_label(battle.endless_title,Rect2(12,1,614,36),caption,19)
 battle.endless_title.modulate.a=(.76+.24*absf(sin(battle.endless_warning_timer*6.0))) if warning and not battle.reduced_effects else 1.0
 battle.endless_bar.visible=not warning
 battle.endless_bar.value=100.0*maxf(0.0,boss.hp)/boss.max_hp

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
  var price: String=(L10N.t("%d coins · Ready") if battle.simple_controls else L10N.t("$%d  ·  Ready"))%battle.DATA[i].cost
  if battle.hacked_mode: price=L10N.t("Free · Instant")
  elif battle.training and n==0: price=L10N.t("%d coins")%battle.DATA[i].cost
  elif battle.stage<battle.UNLOCK[i] and not battle.training and battle.classic_pacing.is_empty(): price=L10N.t("Locked · Stage %d")%battle.UNLOCK[i]
  elif not battle.orders.is_empty() and battle.orders[0].kind==i:
   price=L10N.t("Building %ds")%battle.ship_seconds(battle.orders[0])
   if n>1: price+=" · +%d"%(n-1)
  elif n>0: price=L10N.t("Waiting ×%d")%n
  elif battle.cash<battle.DATA[i].cost: price=L10N.t("Short %d coins")%ceili(battle.DATA[i].cost-battle.cash)
  elif battle.orders.size()>=18: price=L10N.t("Shipyard full")
  if battle.paused: price=L10N.t("Paused")
  battle.UI.touch_text(battle.unit_buttons[index],L10N.t(battle.DATA[i].name)+"\n"+price,17 if battle.simple_controls else 15)
  battle.unit_buttons[index].disabled=not battle.can_deploy(i)
  battle.progress_bars[index].value=progress
  battle.progress_bars[index].visible=battle.unit_buttons[index].visible and progress>0

static func refresh_harbor_cards(battle):
 for k in range(battle.DEFENSES.size()):
  var d: Dictionary=battle.DEFENSES[k]
  var state:=HARBOR_CONTROLS.defense_state(battle,k)
  var caption:=HARBOR_CONTROLS.card_text(L10N.t(d.name),"%d/%d"%[battle.defense_counts[k],d.cap],state)
  HARBOR_CONTROLS.format_card(battle.defense_buttons[k],caption,state)
 for i in range(battle.UPGRADES.COUNT):
  var state:=HARBOR_CONTROLS.upgrade_state(battle,i)
  var caption:=HARBOR_CONTROLS.upgrade_caption(battle,i,state)
  if battle.training and i==0:
   caption=L10N.t("Income\n%d coins")%battle.up_cost(i) if battle.training_step==1 else (L10N.t("Income\nSend your boat first") if battle.training_step==0 else L10N.t("Income upgraded"))
  HARBOR_CONTROLS.format_upgrade_card(battle.upgrade_buttons[i],caption,state,battle.lv[i],battle.upgrade_limit(i))
 var turret:=HARBOR_CONTROLS.turret_state(battle)
 var turret_caption:=HARBOR_CONTROLS.card_text(L10N.t("Harbor battery"),"%d/%d"%[battle.turrets,battle.battery_cap()],turret)
 HARBOR_CONTROLS.format_card(battle.turret_button,turret_caption,turret)

static func refresh_command_controls(battle):
 battle.UI.touch_text(battle.artillery_button,L10N.t("FIRE: ON") if battle.artillery_on else L10N.t("FIRE: OFF"))
 battle.aim_note.text=L10N.t("ARTILLERY   %d°")%int(battle.artillery_angle)
 HARBOR_CONTROLS.format_control(battle.aim_toggle,(L10N.t("Aim %d°\n%s")%[int(battle.artillery_angle),L10N.t("FIRE ON") if battle.artillery_on else L10N.t("FIRE OFF")]).replace("\n","  ·  "))
 battle.UI.touch_text(battle.next_button,L10N.t("Restart battle"),17)
 battle.UI.pictogram(battle.pause_button,"play" if battle.paused else "pause")
 battle.UI.touch_text(battle.pause_button,L10N.t("Resume") if battle.paused else L10N.t("Pause"),18 if battle.simple_controls and not battle.projectile_drill else 15)
 battle.UI.touch_text(battle.speed_button,L10N.t("Speed %dx")%int(battle.speed),17)
 if is_instance_valid(battle.wave_button): battle.wave_button.disabled=not battle.active()
 var skill_names=[L10N.t("Full barrage"),L10N.t("Supply drop"),L10N.t("Emergency repair"),L10N.t("Rapid build")]
 battle.skill_button.tooltip_text=skill_names[battle.commander%4]
 battle.UI.touch_text(battle.skill_button,((L10N.t("Boost %ds") if battle.simple_controls else L10N.t("Skill %ds"))%ceili(battle.skill_cd)) if battle.skill_cd>0 else (L10N.t("Boost ready") if battle.simple_controls else L10N.t("Skill ready")))
 battle.skill_button.disabled=not battle.active() or battle.skill_cd>0.0
