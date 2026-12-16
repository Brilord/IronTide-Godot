extends RefCounted
# Fictional commanders have distinct radio voices; variants share their archetype.
const LINES={
 "launch":["Fleet in formation. Awaiting your order.","Decks are clear. Let’s get everyone underway.","Systems green. Keep an eye on the harbor.","Already on station. Say the word."],
 "sonar":["Sonar contact below the surface. Screen the line.","Something’s moving under our convoy. Send a corvette.","A submerged contact just lit up the scope.","Got a blue contact. Don’t let it slip away."],
 "air":["Inbound raid. Keep the surface line under air cover.","Bombers inbound. Give our escorts some room.","High contacts on the scope. AA crews, stand by.","Incoming aircraft. I’d get fighters up now."],
 "repair":["Critical ship breaking off. Keep the line steady.","One of ours is heading home. Make room at the docks.","Damage control is underway. Let the tender through.","That ship is hurt. Cover her while she comes back."],
 "danger":["The harbor is taking fire. Re-form near the docks.","Harbor crews need cover. Bring the fleet home.","Hull integrity is low. Protect the repair teams.","They’re pushing the docks. Fall back and regroup."],
 "skill":["All batteries, take my mark.","Supplies released. Put them to use.","Repair teams are moving. Give them cover.","Launch crews ready. Send the next order."],
 "flag":["Enemy flagship on station. Fleet, hold the line.","That’s their flagship. Keep our escorts together.","Flagship confirmed on the scope.","There you are. Let’s bring the big one down."],
 "victory":["Objective complete. Bring the fleet home.","We made it. Stand down and count everyone in.","Mission confirmed. Repair crews are standing by.","That’s a wrap. See you back at the harbor."],
 "defeat":["Withdraw. The fleet is needed for the next operation.","Bring whoever you can back to port.","Signal lost. Recall all remaining units.","Not our day. Let’s get everyone out."],
}

static func line(event: String,commander: int) -> String:
 return LINES.get(event,LINES["launch"])[posmod(commander,4)]
