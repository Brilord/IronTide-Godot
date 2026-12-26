extends SceneTree

func _initialize():
 call_deferred("run")

func run():
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.muted=true
 menu.difficulty=2
 menu.research.fill(4)
 menu.ship_levels.fill(5)
 var saved: String=menu.backup_text()
 var plans: Array=[[0,1,2,1,2],[0,2,2,1,6],[0,18,2,3,18,3],[0,1,11,3,4],[0,18,2,3,18,4],[0,13,2,3,3,4,2,3,4]]
 for n in range(plans.size()):
  menu.launch_classic_opening(n)
  menu.start_battle()
  var b=menu.battle
  b.set_process(false)
  await process_frame
  b.rng.seed=419+n
  var p: Dictionary=b.classic_pacing
  assert(b.stage==n+1 and b.difficulty==1 and not b.hacked_mode and b.boss_state==0)
  assert(b.cash==p.coins and b.units.is_empty() and is_equal_approx(b.enemy_timer,p.start))
  assert(b.lv.count(0)==12 and b.upgrade_limit(0)==5 and b.upgrade_limit(6)==0)
  b.upgrade(6)
  assert(b.lv[6]==0 and b.cash==p.coins)
  assert(b.research.count(0)==b.research.size() and b.ship_levels.count(0)==b.ship_levels.size())
  assert(b.unit_buttons.size()==p.fleet.size() and b.fleet_ids()==p.fleet and not b.can_deploy(5))
  var next:=0
  var first_spawn:=0.0
  var flag_at:=0.0
  var first_group: Array[int]=[]
  var enemies_seen: Dictionary={}
  var roster: Array=plans[n]
  for step in range(9000):
   if step%5==0:
    if step>0 and b.lv[0]<2 and b.orders.size()<2 and b.cash>=b.up_cost(0):
     b.upgrade(0)
    else:
     var kind: int=roster[next%roster.size()]
     if b.orders.size()<2 and b.can_deploy(kind):
      b.deploy(kind)
      next+=1
    if b.skill_cd<=0.0 and b.boss_state==1: b.use_skill()
   b._process(.05)
   for u in b.units:
    if u.side==1 or u.boss or enemies_seen.has(u.uid): continue
    enemies_seen[u.uid]=true
    if first_spawn==0.0: first_spawn=b.elapsed
    if first_group.size()<p.waves[0].size(): first_group.append(u.kind)
   if b.boss_state==1 and flag_at==0.0:
    flag_at=b.elapsed
    assert(is_equal_approx(b.enemy_hp,b.max_enemy()*p.flag))
   if b.result!="": break
  print("Classic ",n+1,": first wave ",first_spawn,", flagship ",flag_at,", end ",b.elapsed," ",b.result,"  hp ",b.home_hp,"/",b.enemy_hp)
  assert(first_spawn>=p.start-.001 and first_spawn<=p.start+.051 and first_group==p.waves[0])
  assert(flag_at>first_spawn and b.result=="Victory","full playthrough must reach flagship and win")
  assert(menu.backup_text()==saved and b.lv.slice(6).count(0)==6)
  b.restart(false)
  assert(b.units.is_empty() and b.cash==p.coins and b.boss_state==0 and b.lv.count(0)==12)
  menu.finish_leave()
  assert(menu.battle==null)
  await process_frame
 print("Classic Openings checks passed: six wins, wave order, flagship gates, replay, and save isolation")
 quit()
