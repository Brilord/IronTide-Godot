extends RefCounted
## Authoritative combat upgrades, economy, level limits and preview values.
## Levels are battle-local; classic openings retain their original rules.
const MAX_LV:=15
const COUNT:=12
const PAGE_SIZE:=6
const NAMES=["Supply line","Recycler","Factory","Repairman","Warehouse","Base","Ammo depot","Fire control","AA intercept","Supply convoy","Nanite shield","Command post"]
const ICONS=["coins","restart","shipyard","refit","shield","harbor","cannon_hit","target","flak","fleet","shield","orders"]
const BASE_COST=[130,150,190,140,120,250,180,210,190,175,260,230]
const STEP_COST=[105,120,145,110,90,200,130,145,135,120,185,160]
const L10N=preload("res://localization.gd")

static func max_level(index: int,classic: bool=false) -> int:
 return (5 if index<PAGE_SIZE else 0) if classic else MAX_LV

static func zeros() -> Array[int]:
 var out: Array[int]=[]
 out.resize(COUNT)
 out.fill(0)
 return out

static func normalize(raw: Array,classic: bool=false) -> Array[int]:
 var out:=zeros()
 for i in range(mini(raw.size(),COUNT)):
  var v: Variant=raw[i]
  if (v is int or v is float) and is_finite(float(v)):
   out[i]=int(clampf(float(v),0.0,float(max_level(i,classic))))
 return out

# cost() takes the CURRENT level. Buying Lv1 through Lv5 keeps original prices.
# Integer compounding after Lv5 is deterministic and strictly increasing.
static func cost(index: int,level: int) -> int:
 var current:=clampi(level,0,MAX_LV-1)
 var price: int=BASE_COST[index]+mini(current,4)*STEP_COST[index]
 for i in range(maxi(0,current-4)):
  price=ceili(price*1.15)
 return price

static func tapered(level: int,early: float,late: float) -> float:
 var n:=clampi(level,0,MAX_LV)
 return mini(n,5)*early+maxi(n-5,0)*late

# 0 supply coins/s; 1 salvage fraction; 2 production multiplier;
# 3 per-second base heal; 4 coin capacity; 5 max HP before research;
# 6 reload-time multiplier; 7 defense damage multiplier; 8 AA damage multiplier;
# 9 convoy reserve delivered as each level is purchased; 10 damage multiplier;
# 11 commander cooldown seconds.
static func effect(index: int,level: int) -> float:
 var n:=clampi(level,0,MAX_LV)
 match index:
  0: return tapered(n,9.0,6.0)
  1: return .15+tapered(n,.12,.04)
  2: return 1.0+tapered(n,.3,.15)
  3: return tapered(n,3.0,2.0)
  4: return 1000.0+tapered(n,650.0,500.0)
  5: return 3000.0+tapered(n,600.0,450.0)
  6: return 1.0-.025*n
  7: return 1.0+.04*n
  8: return 1.0+.03*n
  9: return 75.0*n
  10: return 1.0-.03*n
  11: return maxf(27.0,45.0-1.2*n)
 return 0.0

static func dock_repair(level: int) -> float:
 return .035+tapered(level,.008,.004)

static func convoy_income(level: int) -> float:
 return 4.0*clampi(level,0,MAX_LV)

static func battery_cap(level: int,classic: bool=false) -> int:
 return 1+clampi(level,0,5) if classic else 1+ceili(clampi(level,0,MAX_LV)/3.0)

static func visual_level(level: int,classic: bool=false) -> float:
 return clampf(float(level),0.0,5.0) if classic else clampf(float(level)/3.0,0.0,5.0)

static func number(n: float) -> String:
 return str(int(roundf(n))) if is_equal_approx(n,roundf(n)) else ("%.2f"%n).rstrip("0").rstrip(".")

static func transition(a: float,b: float,maxed: bool) -> String:
 return number(a) if maxed else number(a)+"→"+number(b)

static func preview(index: int,level: int,limit: int=MAX_LV) -> String:
 var n:=mini(level+1,limit)
 var maxed:=level>=limit
 var a:=effect(index,level)
 var b:=effect(index,n)
 var value:=transition(a,b,maxed)
 match index:
  0: return L10N.t("+%s/s")%value
  1: return "%s%%"%transition(a*100.0,b*100.0,maxed)
  2: return "×"+value
  3: return L10N.t("%s%% · +%s/s")%[transition(dock_repair(level)*100.0,dock_repair(n)*100.0,maxed),value]
  4: return L10N.t("%s capacity")%value
  5: return L10N.t("%s HP")%value
  6: return L10N.t("%s%% reload")%transition(a*100.0,b*100.0,maxed)
  7,8: return L10N.t("+%s%% DMG")%transition((a-1.0)*100.0,(b-1.0)*100.0,maxed)
  9: return L10N.t("%s · +%s/s")%[value,transition(convoy_income(level),convoy_income(n),maxed)]
  10: return L10N.t("%s%% shield")%transition((1.0-a)*100.0,(1.0-b)*100.0,maxed)
  11: return L10N.t("%s sec")%value
 return value

static func description(index: int) -> String:
 return L10N.t(["Income per second","Salvage from enemy sinking","Shipyard production rate","Dock ship repair % / base HP per second","Coin storage capacity","Base maximum HP before research","Battery and fixed defense reload time %","Battery and fixed defense damage bonus","Damage to enemy aircraft","Convoy reserve per level and income per second","Home harbor damage reduction","Commander skill cooldown"][index])
