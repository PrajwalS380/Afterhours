class_name KvWords
extends RefCounted
## Words that reach the screen without standing in the code that shows them (AD-4): the names of the islands come out of the
## list of levels, and what the server says comes over the line. Written down here so that they get their Hindi.


## What the server says, as the phone should show it.
static func of(said: String) -> String:
	return TranslationServer.translate(said) if said != "" else ""


static func tr_s(s: String) -> String:
	return TranslationServer.translate(s)


static func islands() -> Array[String]:
	return [tr_s("Kalapur"), tr_s("Himavat"), tr_s("Al Sahra"), tr_s("The Salt Stair"), tr_s("Nilambur Deep"), tr_s("The Frozen Fall"), tr_s("Highmere"),
		tr_s("The Ashfall Rift"), tr_s("Port Verona"), tr_s("The Glass Canyon"), tr_s("Cielo Roto"), tr_s("The Hanging Forest"), tr_s("Oranthe"),
		tr_s("The Rust Plain"), tr_s("The Quiet Yards"), tr_s("The Drowned Shelf"), tr_s("Shinrai"), tr_s("The White Nothing"), tr_s("The Twelfth Hour"),
		tr_s("The Root Bridge"), tr_s("Vanagiri"), tr_s("The Storm Wall"), tr_s("The Tin Coast"), tr_s("The Long Way Home"), tr_s("Kalapur, again")]


static func server() -> Array[String]:
	return [tr_s("The game is being updated. Try again in a few minutes."), tr_s("Every island is full right now. Try again in a moment."),
		tr_s("No game server is free right now. Try again in a moment."), tr_s("Busy right now. Try again."), tr_s("The room is busy. Try again in a moment."),
		tr_s("No room with that code. Check it with your friend."), tr_s("Room codes have 6 letters and numbers."), tr_s("Couldn't make a room code. Try again."),
		tr_s("This room is full."), tr_s("This room has closed."), tr_s("That team is full."), tr_s("You can't join this room."), tr_s("You're not in a room."),
		tr_s("Only the host can change the rules."), tr_s("Only the room owner can do that."), tr_s("Only the room owner can change the mode."),
		tr_s("Only the room owner can switch bots on or off."), tr_s("The host invites people to this room."), tr_s("That player isn't in your room."),
		tr_s("Someone in the room can't play right now."), tr_s("Your friends are still playing. Wait for them."), tr_s("Too many people here for that mode."),
		tr_s("Confirm your age and accept the terms first."), tr_s("Enter your invite code first (closed beta)."),
		tr_s("You've made a lot of rooms. Try again later."), tr_s("Too many tries. Wait a while before joining a room."),
		tr_s("You've changed the code a lot. Try again later."), tr_s("This mode has no teams of that size."),
		tr_s("That rule doesn't exist."), tr_s("This rule needs a Master Key."),
		tr_s("Helpers need a Room Key."), tr_s("You have no more places for helpers."),
		tr_s("You can invite friends, crew and people you just played with."), tr_s("Already in your room."),
		tr_s("Too many invites. Wait a little."), tr_s("This invite has expired."),
		tr_s("Pick a Room Key or a Master Key."), tr_s("Try again."),
		tr_s("You have no Room Key."), tr_s("You have no Master Key."),
		tr_s("Not connected to the AFTERHOURS server."), tr_s("No connection · check internet"),
		tr_s("No match · try again soon"),
		tr_s("Nothing heard from the server"), tr_s("Could not reach the game server."),
		tr_s("Disconnected by the game server."), tr_s("Game server did not answer")]
