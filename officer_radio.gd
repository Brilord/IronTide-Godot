extends RefCounted
const L10N=preload("res://localization.gd")
# Fictional commanders have distinct radio voices; variants share their archetype.
const LINES={
 "counter_air":["Enemy air-defense fleet has adapted.","They are bringing air cover.","Enemy escorts are changing formation.","They are reacting to our aircraft."],
 "counter_sub":["Enemy sonar ships have joined their fleet.","They are preparing a sub screen.","Watch for enemy depth charges.","Enemy fleet is adding sub hunters."],
 "counter_heavy":["They are sending torpedo raiders.","Watch the torpedo screen.","Enemy raiders are closing in.","Our big ships need an escort."],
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
 return L10N.t(LINES.get(event,LINES["launch"])[posmod(commander,4)])

# Short, actionable bubble copy. Existing longer voice recordings stay intact.
const CHAT={
 "counter_air":["Enemy air defense! Mix in surface ships.","They are countering our planes!","Enemy AA ships! Send surface ships.","Planes need cover now."],
 "counter_sub":["Enemy sonar ships! Mix in surface ships.","They are hunting subs!","Sonar ships incoming!","Let's mix up our fleet."],
 "counter_heavy":["Torpedo raiders! Send escorts.","Protect our big ships with escorts.","Torpedo threat! Bring an escort.","Our heavy ships need a screen."],
 "launch":["Let's go! Tap a ready ship.","Ready? Send your first ship!","Tap a ship. I'll watch the base.","Let's protect our harbor!"],
 "sonar":["Submarine spotted! Send a sonar ship.","Look below! A corvette can help.","Hidden sub! Send a destroyer.","Sonar contact! Bring a sub hunter."],
 "air":["Planes incoming! Send air defense.","Watch the sky! Send an AA boat.","Air raid! Send an escort.","Enemy planes! Try a fighter or AA ship."],
 "repair":["A ship is hurt. It's heading home.","Our ship needs repairs. Give it cover.","Repairs underway. Protect that ship.","Let the damaged ship return safely."],
 "danger":["Our base needs help! Send ships.","Protect our home harbor!","Base health is low! Defend it.","They're near our base! Send help."],
 "skill":["Boost active! Keep sending ships.","Extra coins! Build more ships.","Base repair activated!","Build faster! Send your next ship."],
 "flag":["Big flagship! Defeat it first.","The enemy base has a shield. Sink the boss!","Focus on the flagship first.","There it is! Sink the boss first."],
 "send":["Nice! Your ship sails on its own.","Good job! The crew is on the way.","Ship ready. Let it sail!","Great! Your fleet is growing."],
 "victory":["We did it! Great job.","Nice work! The fleet is safe.","Mission complete!","Great teamwork!"],
 "defeat":["It's okay. Let's try again.","We'll try a different fleet next time.","Let's learn and try again.","Ready for another try?"]
}

static func chat(event: String,commander: int) -> String:
 return L10N.t(CHAT.get(event,CHAT["launch"])[posmod(commander,4)])
