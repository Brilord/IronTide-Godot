extends RefCounted
const L10N=preload("res://localization.gd")
## Debrief evidence is per battle and never saved.
enum Cause {AIR, TORPEDO, OTHER}
var losses: Array[int]=[0,0,0]

func reset():
 losses.fill(0)

func record(cause: int):
 losses[cause]+=1

func tip(context: Dictionary) -> String:
 var total: int=losses[0]+losses[1]+losses[2]
 if losses[Cause.AIR]>=2 and losses[Cause.AIR]*2>total and context.aa!="":
  return L10N.t("Enemy aircraft sank %d of %d ships lost. Try deploying %s earlier.")%[losses[Cause.AIR],total,context.aa]
 if losses[Cause.TORPEDO]>=2 and losses[Cause.TORPEDO]*2>total:
  return L10N.t("Torpedoes sank %d of %d ships lost. Keep fast escorts ahead of slower ships.")%[losses[Cause.TORPEDO],total]
 if context.convoy:
  return L10N.t("Too many transports were lost. Launch escorts before the first transport reaches the middle.")
 if context.idle:
  return L10N.t("You ended with coins and an empty shipyard queue. Keep a ship building while the fleet fights.")
 return L10N.t("Try deploying a few cheap ships first. Add heavier ships once the front line is holding.")
