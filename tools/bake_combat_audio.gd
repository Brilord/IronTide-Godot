extends SceneTree
## Developer tool: pre-render the original sound design to avoid first-shot synthesis stalls.
const AUDIO=preload("res://battle_audio.gd")
func _initialize():
 var dir: String=ProjectSettings.globalize_path("res://assets/combat_audio")
 DirAccess.make_dir_recursive_absolute(dir)
 for key in AUDIO.BAKED:
  for variant in range(3 if key in AUDIO.VARIED else 1):
   var cue: AudioStreamWAV=AUDIO.synthesize(key,variant)
   var error: Error=cue.save_to_wav("%s/%s_%d.wav"%[dir,key,variant])
   if error!=OK:
    push_error("Could not bake "+key)
    quit(1)
    return
 print("Baked combat audio.")
 quit()
