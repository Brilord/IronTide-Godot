extends RefCounted
## Ordered simulation passes. The battle session owns mutable match state.
## Keep sensor updates before targeting, and resolve objectives after effects cleanup.
const OPENINGS=preload("res://classic_openings.gd")
const RULES=preload("res://combat_rules.gd")
const ENDLESS=preload("res://endless.gd")
const L10N=preload("res://localization.gd")

static func advance(battle,dt: float):
 advance_economy(battle,dt)
 launch_ready_ships(battle,dt)
 spawn_enemy_group(battle,dt)
 advance_ship_poses(battle,dt)
 refresh_sensors(battle,dt)
 advance_fleet(battle,dt)
 advance_defenses(battle,dt)
 advance_sorties(battle,dt)
 advance_projectiles(battle,dt)
 remove_spent_objects(battle,dt)
 if battle.survival: clear_endless_wave(battle)
 finish_objective(battle,dt)

static func advance_economy(battle,dt: float):
 battle.elapsed+=dt
 battle.HARBOR.advance(battle.harbor_progress,battle.lv,dt,not battle.classic_pacing.is_empty())
 battle.turret_progress=move_toward(battle.turret_progress,float(battle.turrets),dt*2.2)
 battle.skill_cd=maxf(0.0,battle.skill_cd-dt)
 battle.skill_timer=maxf(0.0,battle.skill_timer-dt)
 var income: float=19.0+battle.stage*0.55 if battle.classic_pacing.is_empty() else battle.classic_pacing.income
 battle.gain_cash(dt*(income+battle.UPGRADES.effect(0,battle.lv[0])+battle.UPGRADES.convoy_income(battle.lv[9])+battle.research[5]*2.0))
 battle.home_hp=minf(battle.max_home(),battle.home_hp+dt*battle.UPGRADES.effect(3,battle.lv[3]))

static func launch_ready_ships(battle,dt: float):
 if not battle.orders.is_empty() and battle.units.size()<battle.regular_unit_limit():
  battle.orders[0].left-=dt*battle.shipyard_rate()
  if battle.orders[0].left<=0:
   battle.spawn(battle.orders[0].kind,1)
   battle.orders.pop_front()

static func advance_endless(battle,dt: float):
 battle.endless_warning_timer=maxf(0.0,battle.endless_warning_timer-dt)
 battle.wave_timer=maxf(0.0,battle.wave_timer-dt)
 if battle.wave_phase==1:
  if battle.wave_timer<=0.0:
   battle.wave_number+=1
   battle.start_endless_wave()
  else: return
 if ENDLESS.is_boss_wave(battle.wave_number) and battle.endless_boss_uid<0:
  if battle.units.size()<battle.MAX_UNITS: battle.spawn_endless_boss()
  else: return
 if battle.wave_timer<=0.0 and not battle.wave_queue.is_empty() and battle.units.size()<battle.MAX_UNITS:
  battle.spawn(battle.wave_queue.pop_front(),-1)
  battle.wave_timer=ENDLESS.spawn_interval(battle.wave_number)

static func clear_endless_wave(battle):
 if battle.home_hp<=0.0 or battle.wave_phase!=0 or not battle.wave_queue.is_empty(): return
 if ENDLESS.is_boss_wave(battle.wave_number) and (battle.endless_boss_uid<0 or battle.boss_state!=2): return
 if battle.units.any(func(u):return u.side==-1 and u.hp>0.0): return
 var reward: int=ENDLESS.wave_reward(battle.wave_number)
 battle.gain_cash(reward)
 battle.wave_phase=1
 battle.wave_timer=ENDLESS.BREAK_SECONDS
 if ENDLESS.is_boss_wave(battle.wave_number) and battle.harbor_notice_time>0.0 and battle.harbor_notice.begins_with(L10N.t("BOSS SUNK · +%d coins")%ENDLESS.boss_reward(battle.wave_number)):
  battle.harbor_notice=L10N.t("BOSS SUNK +%d · WAVE %d CLEAR +%d · NEXT 6s")%[ENDLESS.boss_reward(battle.wave_number),battle.wave_number,reward]
 else:
  battle.harbor_notice=L10N.t("WAVE %d CLEAR · +%d coins · Next in 6s")%[battle.wave_number,reward]
 battle.harbor_notice_time=ENDLESS.BREAK_SECONDS
 battle.play_sound("ping",1.38,-2.0)

static func spawn_enemy_group(battle,dt: float):
 if battle.survival:
  advance_endless(battle,dt)
  return
 if not battle.classic_pacing.is_empty():
  OPENINGS.send_wave_ship(battle,dt)
  return
 battle.enemy_timer-=dt
 if not battle.training and battle.enemy_timer<=0 and battle.units.size()<battle.regular_unit_limit():
  if battle.squadron.is_empty(): battle.form_enemy_squadron()
  var next_kind: int = battle.squadron.pop_front()
  if not battle.squadron_adapted and not battle.enemy_bias.is_empty() and battle.squadron_number%3==0 and battle.squadron.is_empty():
   var favored: int = battle.enemy_bias[battle.squadron_number % battle.enemy_bias.size()]
   if battle.stage>=battle.UNLOCK[favored] and battle.elapsed>=battle.UNLOCK[favored]*9: next_kind=favored
  battle.spawn(next_kind,-1)
  if battle.mission==battle.OBJ.CONVOY:
   battle.units[-1].x=1970.0+battle.squadron.size()*45
   battle.units[-1].last_x=battle.units[-1].x
  elif battle.mission==battle.OBJ.NIGHT or battle.mission==battle.OBJ.REPAIR:
   battle.units[-1].x=1720.0+battle.squadron.size()*90
   battle.units[-1].last_x=battle.units[-1].x
  var break_time=maxf(3.4,7.8-battle.stage*0.045-(battle.wave_number-1)*0.2)
  battle.enemy_timer=(break_time if battle.squadron.is_empty() else 1.15)*[1.25,1.0,0.8][battle.difficulty]*(0.77 if battle.mission==battle.OBJ.NIGHT else 1.0)

static func advance_ship_poses(battle,dt: float):
 battle.maintain_fleet(dt)
 for u in battle.units:
  var actual_speed: float=absf(u.x-u.last_x)/maxf(dt,0.001)
  u.wake=lerpf(u.wake,clampf(actual_speed/67.0,0.0,1.25),minf(1.0,dt*6.0))
  u.last_x=u.x
  u.age+=dt
  if battle.DATA[u.kind].lane==1:
   u.depth=clampf(0.5+sin(u.age*0.64)*0.48,0.0,1.0)
   if u.kind==battle.SUB_FORTRESS: u.depth=.88
   if u.boss and (battle.encounter==battle.ENCOUNTER.SOUNDLESS or (battle.classic_index>=0 and u.kind==7)):
    u.depth=minf(u.depth,.36) if battle.flagship_phase==1 else maxf(u.depth,.54)
   u.y=battle.SEA+15+u.depth*57.0
  elif battle.is_bomber(u.kind):
   var cruising_y: float=187.0 if u.kind==battle.TORPEDO_BOMBER else (143.0 if u.kind==battle.LEVEL_BOMBER else 151.0)
   var target_y: float=cruising_y+sin(u.age*1.85)*6.0
   if u.kind==battle.DIVE_BOMBER and (u.run==1 or (u.run==0 and not battle.nearest_target(u,1,136.0).is_empty())):
    target_y+=78.0
   u.y=move_toward(u.y,target_y,dt*127.0)
  elif battle.DATA[u.kind].lane==2:
   u.y=195.0+sin(u.age*1.7)*18.0+(u.kind%2)*35.0
  if battle.DATA[u.kind].lane==0: u.visual_y=battle.surface_anchor(u.kind,u.side,u.boss,u.x,battle.elapsed)
  else: u.visual_y=u.y+sin(u.age*2.0)*1.5
  if battle.DATA[u.kind].lane==0 and u.hp>0.0 and u.x>=battle.camera_x-165.0 and u.x<=battle.camera_x+battle.W+165.0 and battle.elapsed>=u.next_smoke:
   var severity: float=maxf(1.0-u.hp/u.max_hp,u.condition)
   if severity>=.47 and battle.contact_visible(u):
    var width: float=battle.hull_width(u)
    var hot: bool=severity>.76
    var drift: float=u.velocity
    battle.atmosphere.plume(Vector2(u.x-float(u.heading)*width*.16,u.visual_y-width*.26),clampf(width/120.0,.67,1.43),drift,hot)
    u.next_smoke=battle.elapsed+lerpf(.48,.20,severity)*(1.8 if battle.low_power else 1.0)

static func refresh_sensors(battle,dt: float):
 battle.fog_timer-=dt
 if battle.fog_timer<=0.0:
  battle.update_fog()
  battle.fog_timer=.20
 battle.sonar_timer-=dt
 if battle.sonar_timer<=0.0:
  battle.sonar_timer=battle.SONAR_TICK
  battle.update_contacts()

static func advance_fleet(battle,dt: float):
 var engine_distance: float=INF
 var engine_x: float=INF
 for u in battle.units:
  if u.hp<=0: continue
  if u.kind==battle.TRANSPORT:
   u.x=move_toward(u.x,battle.OBJ.CONVOY_EXIT,battle.DATA[battle.TRANSPORT].speed*dt)
   if u.x>=battle.OBJ.CONVOY_EXIT:
    battle.convoy_arrived+=1
    u.hp=0.0
    battle.play_sound("ping",1.38,-2.0)
   continue
  var d: Dictionary=battle.DATA[u.kind]
  if u.kind==battle.SUPPORT_KIND:
   battle.tender_tick(u,dt)
   continue
  if battle.is_bomber(u.kind):
   var gap: float=absf(u.x-battle.camera_x-battle.W*.5)
   if gap<engine_distance and u.age>.15:
    engine_distance=gap
    engine_x=u.x
   battle.bomber_tick(u,dt)
   continue
  if battle.retreat_surface(u,dt): continue
  u.cool=maxf(0,u.cool-dt*(battle.NAV.action_rate(u) if d.lane==0 else 1.0))
  var reach: float=RULES.weapon_reach(u,int(battle.research[2]))
  var target=battle.nearest_target(u,d.mask,reach)
  var can_base: bool=battle.base_gap(u)<=reach and battle.base_target_allowed(u.side) and (int(d.mask)&1)!=0
  var open_formation: bool=target.is_empty() and (int(d.mask)&1)!=0 and battle.can_open_siege_formation(u)
  var siege_goal: float=battle.siege_approach(u,reach) if open_formation else u.x
  if not target.is_empty() or can_base:
   if d.lane==0 and not u.fixed:
    battle.surface_step(u,dt,siege_goal,open_formation and (siege_goal-u.x)*u.side>1.0,open_formation)
   if u.cool<=0:
    var dest=battle.base_aim(u) if target.is_empty() else Vector2(target.x,target.visual_y-8)
    var target_lane: int=0 if target.is_empty() else battle.DATA[target.kind].lane
    var style: int=battle.projectile_style(u.kind,target_lane)
    var arc: float=[40.0,0.0,0.0,1.0,12.0,22.0,0.0][style]
    var pivot: Vector2=battle.weapon_mount(u)
    if style==battle.FX_DEPTH: pivot=Vector2(u.x-u.side*d.width*0.30,(battle.SEA-6.0 if d.lane==0 else u.visual_y-3.0))
    var direction: Vector2=pivot.direction_to(dest)
    if direction.is_zero_approx(): direction=Vector2(u.side,0)
    u.aim=direction.angle()
    var bonus: float=(1.0+0.012*(battle.stage-1)+battle.officer_bonus+battle.research[0]*0.05+battle.refit_level(u.kind)*0.05) if u.side==1 else (ENDLESS.damage_scale(battle.wave_number) if battle.survival else 1.0+(battle.wave_number-1)*0.05)
    if u.side==1 and d.lane==2: bonus+=battle.research[3]*0.05
    if u.side==1 and u.kind in [4,5,7]: bonus+=battle.research[{4:6,5:8,7:7}[u.kind]]*0.09
    if u.side==1 and u.fixed: bonus*=battle.UPGRADES.effect(7,battle.lv[7])
    if u.side==1 and battle.commander%4==0 and battle.skill_timer>0.0: bonus*=1.6
    if not target.is_empty(): bonus*=battle.game_counter(u.kind,target.kind)
    elif u.kind==battle.MONITOR: bonus*=1.55
    elif u.kind==battle.AA_BOAT: bonus*=battle.game_counter(u.kind,-1)
    if battle.rng.randf()<0.09: bonus*=1.5
    if u.kind==5 and style!=battle.FX_TORPEDO and battle.flights.size()<48:
     battle.flights.append({"origin":Vector2(u.x,u.y-25),"target_pos":dest,"target":target,"side":u.side,"time":0.0,"damage":d.dmg*bonus,"dropped":false})
    else:
     var start: Vector2=pivot+direction*battle.barrel_length(u,style)
     if style==battle.FX_MACHINE_GUN and not battle.reduced_effects and battle.muzzle_glows.size()<(35 if battle.low_power else 70):
      battle.muzzle_glows.append({"p":start,"dir":direction,"life":0.24})
     if style==battle.FX_TORPEDO:
      start.y=maxf(battle.SEA+5.0,start.y)
      dest.y=maxf(battle.SEA+4.0,dest.y)
     battle.fire_burst(start,dest,u.side,d.dmg*(2.3 if u.boss else 1.0)*bonus,target,arc,style,battle.projectile_burst_size(u.kind,style))
    if u.kind!=5: battle.play_effect(battle.weapon_cue(u.kind,style),u.x,2 if u.kind in [4,battle.MONITOR] else 1)
    u.cool=d.rate*(battle.UPGRADES.effect(6,battle.lv[6]) if u.side==1 and u.fixed else 1.0)
  elif not u.fixed:
   var stop: float=(330.0 if battle.training and battle.training_step<3 else battle.FIELD-115) if u.side==1 else 115.0
   if d.lane==0:
    battle.surface_step(u,dt,siege_goal if open_formation else stop,not (battle.command==battle.HOLD and u.side==1),open_formation)
   else:
    u.x=move_toward(u.x,stop,d.speed*dt*(0.65 if u.boss else 1.0))
 if engine_distance<battle.W*0.82 and battle.units.any(func(u):return u.side==-1 and battle.is_bomber(u.kind) and absf(u.x-battle.camera_x-battle.W*.5)<battle.W*.82):
  battle.air_seen_at=battle.elapsed
  if not battle.warn_air and battle.radio_cool<=0.0:
   battle.radio("air")
   battle.warn_air=true
 elif battle.elapsed-battle.air_seen_at>9.0: battle.warn_air=false
 if battle.home_hp<battle.max_home()*.30 and not battle.warn_base:
  battle.radio("danger",true)
  battle.warn_base=true
 elif battle.home_hp>battle.max_home()*.48: battle.warn_base=false
 battle.set_engines(engine_x,engine_distance,dt)

static func advance_defenses(battle,dt: float):
 battle.tick_defenses(dt)
 battle.turret_timer-=dt
 if battle.turrets>0 and battle.artillery_on and battle.turret_timer<=0:
  var range_art: float=350.0+battle.artillery_angle*14.0
  var t=battle.nearest_target({"side":1,"x":100.0},5,range_art)
  if not t.is_empty():
   battle.fire_burst(Vector2(110,battle.SEA-70),Vector2(t.x,t.y-7),1,48.0*battle.turrets*battle.UPGRADES.effect(7,battle.lv[7]),t,battle.artillery_angle*2.2,battle.FX_SHELL,mini(4,battle.turrets+1))
   battle.play_effect("heavy",110.0,2)
   battle.turret_timer=2.4*battle.UPGRADES.effect(6,battle.lv[6])

static func advance_sorties(battle,dt: float):
 for f in battle.flights:
  f.time+=dt
  if f.time>=1.5 and not f.dropped:
   f.dropped=true
   var dest: Vector2=f.target_pos
   var target: Dictionary=f.target
   if not target.is_empty() and target.hp>0: dest=Vector2(target.x,target.y-8)
   battle.fire_burst(Vector2(dest.x,battle.SEA-145),dest,f.side,f.damage,target,0.0,battle.FX_BOMB,2)
   battle.play_effect("drop",dest.x,1)
 battle.flights=battle.flights.filter(func(f):return f.time<3.0)

static func advance_projectiles(battle,dt: float):
 for p in battle.projectiles:
  var before: float=p.time
  p.time+=dt
  battle.tick_shot_entry(p,before)
  if p.time>=p.flight:
   if p.has("range_miss"):
    present_impact(battle,p,p.b,not p.range_miss)
    continue
   if p.blast>0.0:
    battle.resolve_bomb(p)
    continue
   var t: Dictionary=p.target
   var center: Vector2=battle.projectile_endpoint(p,1.0)
   var hit: bool=t.is_empty() or (t.hp>0 and (not battle.is_submerged(t) or t.detected))
   if t.is_empty(): battle.damage_base(p.side,p.damage)
   elif hit:
    battle.hit_unit(t,p.damage,p.kind)
   present_impact(battle,p,center,hit)
 battle.projectiles=battle.projectiles.filter(func(p):return p.time<p.flight)

static func present_impact(battle,p: Dictionary,center: Vector2,hit: bool):
 var style: int=p.kind
 if style in [battle.FX_DEPTH,battle.FX_TORPEDO,battle.FX_AIR_TORP]:
  battle.cue_at("deep_burst",center.x)
  if battle.shot_in_view(center.x):
   battle.shot_art.water_pulse(center,style==battle.FX_DEPTH)
   battle.atmosphere.blast_wave(Vector2(center.x,battle.SEA+2.0),21.0 if style==battle.FX_DEPTH else 17.0,true)
   battle.atmosphere.ring(Vector2(center.x,battle.SEA),.82 if style==battle.FX_DEPTH else .55)
  return
 var wet: bool=not hit and style in [battle.FX_SHELL,battle.FX_BOMB]
 if style in [battle.FX_BOMB,battle.FX_SHELL,battle.FX_ROCKET]:
  battle.cue_at("water_miss" if wet else "deck_hit",center.x)
 if p.has("range_miss") and style==battle.FX_FLAK: battle.play_effect("flak",center.x,2,.85)
 var heavy: bool=style in [battle.FX_SHELL,battle.FX_BOMB,battle.FX_ROCKET]
 if heavy:
  var size: float=clampf(14.0+sqrt(maxf(0.0,float(p.damage)))*1.55,15.0,43.0)
  battle.add_impact(center,battle.FX_SPLASH if wet else battle.FX_DECK_BLAST,size,.64 if wet else .78)
 else:
  battle.add_impact(center,style,5.0 if style==battle.FX_MACHINE_GUN else 11.0,.18 if style==battle.FX_MACHINE_GUN else .39)
 if wet and style==battle.FX_BOMB and battle.shot_in_view(center.x): battle.shot_art.missed_bomb(center.x,p.side)

static func remove_spent_objects(battle,dt: float):
 battle.units=battle.units.filter(func(u):return u.hp>0)
 for glow in battle.muzzle_glows: glow.life-=dt
 battle.muzzle_glows=battle.muzzle_glows.filter(func(glow):return glow.life>0)
 for e in battle.effects: e.life-=dt
 battle.effects=battle.effects.filter(func(e):return e.life>0)

static func finish_objective(battle,dt: float):
 battle.result=battle.tick_objective(dt)
 if battle.result=="Defeat":
  if battle.survival: battle.survival_done.emit(battle.endless_cleared())
 elif battle.result=="Victory":
  if not battle.hacked_mode and not battle.training and battle.classic_pacing.is_empty():
   battle.unlocked=mini(battle.MAX_STAGE,maxi(battle.unlocked,battle.stage+1))
   var stars: int=1+int(battle.home_hp>=battle.max_home()*0.50)+int(battle.home_hp>=battle.max_home()*0.80)
   if battle.configured: battle.battle_won.emit(battle.stage,battle.difficulty,stars)
   else: battle.save_progress()
 if battle.result!="": battle.show_debrief()
