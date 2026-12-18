extends RefCounted
## Local rolling frame intervals and routed Fleet inputs. No telemetry is uploaded.
const SAMPLE_COUNT=120
var samples := PackedFloat32Array()
var cursor:=0
var swipes:=0
var accepted:=0
var blocked:=0
var until_write:=0.0
var last_usec:=0

func reset():
 samples.clear()
 cursor=0
 swipes=0
 accepted=0
 blocked=0
 until_write=0.0
 last_usec=0

func tick(now_usec: int, sampling: bool) -> bool:
 if not sampling:
  last_usec=0
  return false
 var previous:=last_usec
 last_usec=now_usec
 if previous==0 or now_usec<=previous: return false
 var ms:=float(now_usec-previous)/1000.0
 if samples.size()<SAMPLE_COUNT: samples.append(ms)
 else:
  samples[cursor]=ms
  cursor=(cursor+1)%SAMPLE_COUNT
 until_write+=ms
 if until_write<500.0: return false
 until_write=0.0
 return true

func line() -> String:
 if samples.is_empty(): return "Measuring frames…"
 var ordered:=samples.duplicate()
 ordered.sort()
 var total:=0.0
 for ms in ordered: total+=ms
 var index:=ceili(ordered.size()*.95)-1
 return "FPS %.0f   •   95%% of frames ≤ %.1f ms"%[1000.0*ordered.size()/total,ordered[index]]
