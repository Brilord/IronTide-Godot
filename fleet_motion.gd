extends RefCounted
# Motion and condition in fictional arcade units (pixels, ticks, and hull points).
# This is a side-view spacing/feel model, not a real ship simulation.
const WITHDRAW_AT=.30
const REJOIN_AT=.65

static func ratio(ship: Dictionary) -> float:
 return clampf(ship.hp/maxf(ship.max_hp,1.0),0.0,1.0)

static func handling(ship: Dictionary) -> float:
 var hull_loss: float=clampf((.72-ratio(ship))/.72,0,1)
 return clampf(1.0-.22*hull_loss-.43*ship.condition,.46,1)

static func action_rate(ship: Dictionary) -> float:
 return 1.0-.33*ship.condition

static func record_damage(ship: Dictionary,points: float):
 var impact: float=clampf(points/maxf(1.0,ship.max_hp),0.0,1.0)
 if impact<=0.0: return
 ship.condition=clampf(ship.condition+impact*.93,0.0,1.0)
 ship.quiet=0.0

static func recover(ship: Dictionary,dt: float,aid: float=0.0):
 ship.quiet+=dt
 var relief: float=.07 if ship.quiet>2.2 else 0.0
 ship.condition=maxf(0.0,ship.condition-dt*(relief+aid))

static func fix_hull(ship: Dictionary,dt: float,rate: float,aid: float):
 ship.hp=minf(ship.max_hp,ship.hp+dt*rate)
 ship.condition=maxf(0.0,ship.condition-dt*aid)

static func step(ship: Dictionary,dt: float,speed: float,direction: float,destination: float,cap: float=INF):
 var desired: float=0.0
 var remaining: float=minf(direction*(destination-ship.x),cap-direction*ship.x)
 var acceleration: float=100.0+speed*1.14
 var brake: float=acceleration*1.60
 if remaining>0.0 and speed>0.0:
  desired=direction*minf(speed*handling(ship),sqrt(2.0*brake*remaining))
 var rate: float=brake if absf(desired)<absf(ship.velocity) or desired*ship.velocity<0 else acceleration
 ship.velocity=move_toward(ship.velocity,desired,dt*rate)
 var dx: float=ship.velocity*dt
 if speed>0.0 and dx*direction>0.0 and dx*direction>maxf(remaining,0.0):
  dx=direction*maxf(remaining,0.0)
  ship.velocity=0.0
 ship.x+=dx
 if absf(ship.velocity)>2.0: ship.heading=1 if ship.velocity>0 else -1
