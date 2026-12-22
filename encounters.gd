extends RefCounted
const L10N=preload("res://localization.gd")
# Hand-authored fictional arcade encounters, not real-world operating data.
const STOCK=0
const BREAKWATER=1
const STORMGLASS=2
const SOUNDLESS=3
const NAMES={BREAKWATER:"Breakwater",STORMGLASS:"Stormglass",SOUNDLESS:"Soundless"}
const HULLS={BREAKWATER:4,STORMGLASS:5,SOUNDLESS:7}
const TIPS={
 BREAKWATER:"The Breakwater starts behind a shielded escort. Its armor weakens when it calls in reinforcements.",
 STORMGLASS:"Stormglass calls in a second wave of bombers at half hull. Fighters and AA escorts can intercept the raid.",
 SOUNDLESS:"Soundless surfaces on approach, then dives at half hull. Keep a sonar ship close enough to reveal it."
}
const GUARDS={BREAKWATER:[[1,10],[2,0]],STORMGLASS:[[13,9],[14,15,9]],SOUNDLESS:[[10],[6,10]]}

static func for_stage(stage: int) -> int:
 match stage:
  4: return BREAKWATER
  9: return STORMGLASS
  19: return SOUNDLESS
  _: return STOCK

static func title_for(encounter: int, fallback: String) -> String:
 return L10N.t(NAMES.get(encounter,fallback))
