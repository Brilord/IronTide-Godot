extends RefCounted
## The displayed state is requested only by the current battle. A stale scene
## leaving the tree cannot switch off another battle's keep-awake request.
static var awake_owner: int=0

static func keep_awake(owner: Node, enabled: bool):
 var id:=owner.get_instance_id()
 if enabled:
  if awake_owner==id: return
  awake_owner=id
  DisplayServer.screen_set_keep_on(true)
 elif awake_owner==id:
  awake_owner=0
  DisplayServer.screen_set_keep_on(false)

static func menu_idle():
 if awake_owner!=0 and is_instance_id_valid(awake_owner): return
 awake_owner=0
 DisplayServer.screen_set_keep_on(false)
