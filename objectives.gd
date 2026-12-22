extends RefCounted
const L10N=preload("res://localization.gd")

const SIEGE=0
const CONVOY=1
const NIGHT=2
const REPAIR=3
const NAMES=["Flagship siege","Convoy escort","Night raid","Harbor repair"]
const NIGHT_TIME=60.0
const REPAIR_TIME=38.0
const REPAIR_LINE=535.0
const CONVOY_EXIT=1660.0
const CONVOY_TOTAL=3
const CONVOY_GOAL=2

static func for_stage(stage: int) -> int:
 match stage%10:
  2: return CONVOY
  6: return NIGHT
  7: return REPAIR
  _: return SIEGE

static func briefing(mission: int) -> String:
 match mission:
  CONVOY: return L10N.t("Three transports are crossing the sector. Get at least two through the green extraction marker. They sail on their own, so keep your fighting ships out in front.")
  NIGHT: return L10N.t("Enemy waves are coming through after dark. Keep the harbor afloat for 60 seconds. Leave the far base alone and keep fighters or AA ready for the raids.")
  REPAIR: return L10N.t("The harbor is damaged. Keep hostile surface ships and submarines outside the marked repair zone. Crews need 38 seconds of clear water; work stops while the zone is contested.")
  _: return L10N.t("Our fleet is standing by. Build your economy and counter the enemy fleet. Sink the flagship before finishing the enemy base.")
