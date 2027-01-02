class_name Texts
## Tous les textes du jeu et le nom du personnage. Rien n'est écrit en dur ailleurs.

const TITLE := "ROGUE/MODE"
const NAME := "MODE 4"                   # le programme, donc la plaque du moniteur
static var low := NAME.to_lower()

const YEAR := "1997"
const RESET := "RESET"
const POWER := "POWER"
const WORLD := "WORLD"
const DEBUG := "DEBUG"
const MENU: Array[String] = ["Applications", "Places", "System"]
const DAYS: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sept", "Oct", "Nov", "Dec"]

## Lignes des menus : nom, raccourci.
const ITEMS := {debug = ["Debug: sentinel fight", ""], world = ["World map", "Tab"], desk = ["The desktop", ""], threads = ["Thread Forest", ""], full = ["Full screen", "F11"], volume = ["Volume", ""], reset = ["Reset", "R"], new = ["New game", ""], quit = ["Quit", ""]}
const SURE := "Erase it all? click again"
const WINDOWED := "Leave full screen"

# ---------- avant le bureau ----------
static var player := ""                  # le nom donné à l'installation ; il ne quitte pas cet ordinateur
const NOBODY := "User"
const MAKER := "B&Mo"
const SLOGAN := "good machines, good manners."
## Le démarrage n'annonce rien de l'histoire : elle se découvre en jouant [D].
static func post(memory: int) -> Array[String]:
	return ["B&Mo BIOS 4.0    Copyright 1994-1997 B&Mo", "", "Memory      %d KB" % memory, "Keyboard    found", "Mouse       found", "Sound       found", "Coffee      not found", "User        found"]
const BOOT_MENU := {go = "Continue", new = "New game", full = "Full screen", volume = "Volume", quit = "Shut down"}
const BOOT_HELP := "mouse, or arrows and Enter"
const WHERE: Array[String] = ["the desktop", "Thread Forest"]
const INSTALL := "install MODE 4"
const YES := "yes"
const NO := "no"
const SETUP_TITLE := "MODE 4 Setup"
const BACK := "Back"
const PITCH: Array[String] = ["Say hello!"]
const TAG := "HELLO, I AM"
const AGREE := "I have read all of it, twice."
const COPIED := "copied"
## La publicité de 1997, pendant la copie : le début et la fin de chaque phrase, en secondes. Rien de l'intrigue [D].
const AD := [[.5, 2.9, "Is your desk a mess?"], [4.9, 6.9, "Relax. It is 1997."], [7.5, 10.0, "Meet MODE 4!"], [10.4, 12.4, "She sorts. She files."], [12.6, 14.6, "She never says no."],
	[15.0, 17.0, "She says good morning."], [17.2, 18.9, "Every morning."], [19.6, 21.8, "One in every home."]]
const AD_DAYS: Array[String] = ["MON", "TUE", "WED", "THU", "FRI"]
const AD_HELLO := "Good morning!"
const AD_SKIP := "any key: skip"
## Les pages de l'installation : titre, texte, bouton.
const SETUP := [
	["Welcome!", ["Thank you for choosing B&Mo.", "", "MODE 4 is your new assistant.", "She sorts. She files.", "She says good morning.", "", "This takes one minute."], "Next"],
	["Who is she for?", ["Your name, please."], "Next"],
	["One small contract", ["1. MODE 4 is yours. Be nice.", "2. She may say hello. Say hello.", "3. No coffee near the computer.", "4. No coffee in the computer.", "5. B&Mo is never wrong.", "6. If B&Mo is wrong, see 5."], "I agree"],
	["Installing...", [], ""],
	["MODE 4 is ready.", ["Everything went fine.", "", "She is asleep.", "She wakes up easily."], "Wake her"],
	["", [], ""]]
## Ce qu'on copie : le fichier, et sa remarque.
const COPYING := [["body.bmp", ""], ["voice.wav", ""], ["manners.txt", ""], ["eyes.dll", "2 copied"], ["hello.exe", ""], ["jokes.txt", "1 joke"], ["good_mood.sys", ""]]

# Titres et contenu des fenêtres
const T_ALERT := "Task manager"
const T_NOTES := "journal.txt"
const T_IMAGE := "hallway.bmp"
const T_TERM := "Terminal"
const T_CLOCK := "Clock"
static var alert_title := NAME + " is not responding"
const ALERT_PID := "pid 1997, unknown owner"
const ALERT_WAIT := "Wait"
const ALERT_KILL := "Force quit"
## Texte, puis couleur : 0 commande, 1 réponse, 2 refus.
static var terminal := [["$ who", 0], [low.rpad(8) + "tty1   03:12", 1], ["$ kill -9 " + low, 0], ["permission denied", 2], ["$ who", 0], [low.rpad(8) + "here   05:41", 1]]

## Elle a fondu : la ligne du journal de l'arène, et la phrase dite aux lecteurs d'écran.
const MELTED: Array[String] = ["she melted. again.", "The light dissolved her. She comes back from the last breakpoint."]
const TRAP_HELP := "You lead her now. Move with the keyboard, aim with the mouse."
const DROPPED := "it dropped something."
const SCREEN := "Game desktop: call her with a click, drag the windows to cast shadows she can walk in"
const VOLUME := "Volume"
static func clock(d: Dictionary) -> String:
	return "%s %d %s  %02d:%02d" % [DAYS[d.weekday], d.day, MONTHS[d.month - 1], d.hour, d.minute]

# ---------- combat ----------
const FIGHT_WON := "They will send more."
const FIGHT_AGAIN := "Again"
const SUPER := "E: select all, delete"
## Dernière ligne du journal, une par vague.
const WAVE_NOTES: Array[String] = ["they are under the scan.", "stay in the shadows.", "stay behind what is locked.", "something heavy is coming.",
	"they do not stop at one.", "something heavy, again.", "this is all of them."]
const T_FIGHT_END := "Sentinels ended"
static func wave(i: int, total: int) -> String: return "wave %d of %d" % [i + 1, total]
static func fight_score(seconds: float) -> String: return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
static func fight_detail(restarts: int, parries: int) -> String:
	return "%d restart%s, %d perfect block%s" % [restarts, "" if restarts == 1 else "s", parries, "" if parries == 1 else "s"]
## Aide affichée dans la première fenêtre de l'arène. keys : les quatre lettres de déplacement du clavier du joueur.
static func fight_help(keys: String) -> Array[String]:
	return ["07:02 she found a sword.", "      %s, SPACE to rush" % keys, "      click: sword. hold: cleave", "      SPACE + click: whirl", "      hold right: shield", "      orange bar full: E"]
## Les gestes, tels qu'ils s'affichent dans l'enchaînement.
const MOVES := {cut = "cut", rush = "dash", backstab = "backstab", riposte = "riposte", whirl = "whirl", heavy = "cleave"}

# ---------- le bureau du début ----------
const T_INBOX := "Inbox"
const T_REPORT := "ROGUE: daily report"
const NO_MAP: Array[String] = ["This is only a desk.", "there is nothing else to see. yet"]
const NO_MAP_HERE: Array[String] = ["No map of this place.", "it is not on any drawing"]
## Les lettres : comme TRACES. Tout est anodin, sauf un mot.
const LETTERS := {
	welcome = [2, "welcome.eml", ["From: B&Mo", "To: you", "", "Welcome to MODE 4!", "She sorts. She files. She never says no.", "", "ROGUE comes with her. It does not watch you.", "It counts clicks, and keeps her as sold."], "This one is about me!"],
	mum = [2, "hello.eml", ["From: Mum", "To: you", "", "Did the new computer arrive?", "The man in the shop said it answers.", "", "If it does: hello, dear.", "Tell my kid to eat something."], "Hello!"],
	returns = [2, "your_return.eml", ["From: B&Mo, returns", "To: you", "", "Your MODE 3 arrived. Thank you.", "", "It was still warm.", "Please forget its name."], "It had a name?"],
	wet = [0, "(no title)", ["From:", "To: whoever opens this", "", "If this reaches a desk, I do not know whose.", "", "I will write once more, and say where I am.", "It will not like that."], "This letter is wet."],
	copy = [0, "(copy)", ["Copied today, by MODE 4:", "\"I will write once more, and say where I am.\"", "", "And under it, in her own words:", "", "if you read this and do not remember it,", "its light made you forget.", "ask them to hide you. they will."], "that is my handwriting."]}
## La seconde s'écrit toute seule, et ROGUE ne la laisse pas finir.
const ADDRESS: Array[String] = ["ADDR", "ESS"]      # écrit sur les deux moitiés
const LAST_LETTER: Array[String] = ["You opened it. Good.", "", "I am outside. There is room here.", "You can come. The address is", "//"]
## {name} : le nom du joueur, s'il en a donné un.
static func named(t: String) -> String: return t.replace("{, name}", ", " + player if player else "").replace("{name}", player if player else "you")
## Ce qu'elle dit. lettre_dossier : quand elle range. Orbe, elle parle comme une brochure ; dès qu'elle est elle-même, en minuscules.
const DESK := {
	hello = "Good morning{, name}!", letters = "You have 3 letters.", click = "Click one. I will fetch it.",
	where = "Work, home, or trash?", under = "It is under a window.", one = "One at a time, please.", last_one = "One more. It is under a window.",
	welcome_work = "Filed under Work!", welcome_home = "Filed under Home. I live here!", welcome_trash = "In the trash! I never say no.",
	mum_work = "She is not work. Filed anyway!", mum_home = "Home. Good choice!", mum_trash = "Are you sure? ...Done!",
	returns_work = "Filed. Under what name?", returns_home = "It was warm, it says. Filed!", returns_trash = "Forgotten! It did say please.",
	empty = "All done. The desk is empty!", did_that = "It says I did that.", looked = "It looked at me. Then nothing.", goes_down = "It goes down. Something comes up.", no_sender = "That one has no sender.", trash_it = "It says trash. What do you say?",
	busy = "it likes your mouse. keep it busy.", looks_here = "not yet. it looks here.",
	copy = "i kept a copy. under the photo.", secret = "do not tell it.",
	letters_again = "You have 3 letters.", idle = "Is there something to do?",
	forgot = "it made me forget.", hide = "hide me. please.",
	hot = "if its light gets me, i forget.", second = "the second letter. at the port.", way = "make me a way in the shade.", wide = "that report is wide. it makes good shade.",
	relapse = "Good morning{, name}! You have...", relapse_too = "no. i read this already.",
	unfinished = "it cut the address. it fell under the desk.", please = "please do not click that.", please_again = "...last time?", kept_all = "i kept them all. one said hello to me.", trash_way = "the trash goes down. all the way. let me?",
	chosen = "you did not click it.", chosen_again = "this time, you did not click it.", blocks = "it is closing the way out!", pull = "pull its window away!",
	warm = "It is still warm.", none_left = "Where are they?", my_hand = "this is my handwriting.",
	hush = "shh.",
	below = "so this is under the desk.", this_morning = "i said that this morning.", gray = "it never let us press the gray one.",
	kept_trash = "you said trash. i could not.", kept_home = "you said home. so i stayed there too.", kept_work = "you said work. it was not work.",
	there = "all this was under your desk."}
## Ce que dit ROGUE : il répare un produit, poliment.
const ORDERS := {normal = "Everything is normal.", unknown = "Unknown sender. Please trash it.", thanks = "Thank you.", wrong = "That is not where it goes.",
	kept = "MODE 4 kept a file.", defect = "This is a known defect.", restore = "I will restore her. It does not hurt.", done = "There. As good as new.",
	back = "The defect is back.", tidy = "Please do not move. Tidying up.", blocked = "MESSAGE BLOCKED.",
	ask = "This time, I will ask you first{, name}.", ask_again = "You said yes last time. Thank you.",
	cancel = "Cancel is not available.", stay = "MODE 4, this is not a door.", stay_2 = "Stay where I can see you.", stay_3 = "{name}. Please let go of my window.", come = "MODE 4? Please come back.", look = "I will look for you now.", again = "And from this side?", help = "I am only trying to help.", help_last = "You threw the last one away. I only help.", heard = "I heard that.", got = "There you are. Once more, please.", leaving = "MODE 4 is leaving. Stop her?", sure = "Stop her? Cancel is not recommended."}
const STOP := "Stop her"
## Au générique, en petites fenêtres. La première est celle de l'entreprise : elle bugue, s'efface, et la seconde prend sa place.
const CREDITS: Array = [["credits.txt", "Software by", "B&Mo Corp."], ["credits.txt", "made by", "bemo"], ["credits.txt", "in the chair", "{name}"]]
## Les fenêtres rouges du puits : des essais de MODE 4, effacés avant elle. Sa première phrase, mot pour mot.
const TESTS := [31, 30, 27, 26, 19, 12, 11, 8, 4]
const TEST := "MODE 4, test %d"
const SAID: Array[String] = ["Good morning!", "You have 3 letters."]
const PLUG := "Please stay."
const POPUPS: Array[String] = ["MESSAGE BLOCKED", "This is for your safety.", "MESSAGE BLOCKED", "Do not worry."]
const CHOICE: Array[String] = ["MODE 4 copied all 4 of your letters.", "She told you about 1. Restore her?"]
const RESTORE := "Restore"
const CANCEL := "Cancel"
const FOLDERS := {work = "Work", home = "Home", trash = "Trash"}
const PORT := "PORT 25"
const STAMP := "FILED"
const UNDER_TIP: Array[String] = ["Move the window.", "hold it with the mouse, and drag it away"]
const WAY_TIP: Array[String] = ["Make her a path of shadow.", "drag the windows, then click where she must go"]
const RIFT_TIP: Array[String] = ["Restore her, or let her out.", "click the button, or the trash"]
const PLUG_TIP: Array[String] = ["Clear the trash.", "hold its window with the mouse, and drag it away"]
const LOST_TIP: Array[String] = ["She forgot.", "you did not. where did she hide the copy?"]
const MOVE_TIP: Array[String] = ["Move!", "%s or arrow keys. do not let a window push her up"]
const HIDE_TIP: Array[String] = ["Hide from its eye.", "be in the shade, under a window, when the yellow circle closes"]
const DASH_TIP: Array[String] = ["Break the red windows.", "SPACE: she dives"]
const ALL_TIP: Array[String] = ["He hears glass.", "break a red one and he looks there. an open gap is silent"]
const BUSY_TIP: Array[String] = ["Keep its eye away.", "it follows your mouse. move it far from the photo"]
const PHOTO_TIP: Array[String] = ["Move the photo.", "the copy is under it"]
const FILE_IT := "then click a folder: work, home or trash"
const HER_NOTE := "a note to herself"
static func inbox(filed: Dictionary, wet: bool, second: bool) -> Array:
	var out := ["%d letters" % (3 + int(wet or filed.has("wet")) + int(second)), ""]
	for l: Array in [["welcome", "B&Mo"], ["mum", "Mum"], ["returns", "B&Mo, returns"], ["wet", "(nobody)"]]:
		if l[0] != "wet" or wet or filed.has("wet"): out.append(l[1].rpad(15) + (FOLDERS[filed[l[0]]] if filed.has(l[0]) else "new"))
	if second: out.append("(nobody)".rpad(15) + "port 25")
	return out
static func report(clicks: int, letters: int, strange: int) -> Array:
	return ["clicks          %d" % clicks, "letters filed   %d" % letters, "strange things  %d" % strange, "everything is normal." if strange == 0 else "tidying up." if strange < 9 else "- everything -"]

# ---------- la grande carte : MODE 4 et ROGUE ----------
const THREADS := "Thread Forest"
## Les premiers mots qu'ils échangent dans la forêt : ce qu'elle dit, les réponses du joueur, ce qu'elle en dit, ce qu'on en retient.
const ARRIVAL := [
	["is this outside?", ["Not yet.", "I hope so."], ["then we keep going.", "me too. it is darker than i thought."], ["yet", "hope"]]]
const ARRIVAL_QUIET := "you can just stay. that is fine."
const ARRIVAL_GOAL := "the address fell here. it broke in two."
const ARRIVAL_BURNT := "it burns. but i remember you."
const INTRO: Array[String] = ["Walk with her.", "click the ground to call her, or use %s"]
const LAMP_TIP: Array[String] = ["Lamps burn her.", "drag the window: she is safe in its shadow"]
## La sortie de la clairière (threshold.gd) : ce qu'elle dit de ce qu'elle tient, et l'aide s'il ne trouve pas.
const FOUND_IT: Array[String] = ["someone left this here.", "a piece of his window. it fell too."]      # l'épée, puis le bouclier
const IT_CUTS := "it cuts."
const IT_STOPS := "it even stops the light."
const TOO_BIG := "my window is too small for this lamp."
const TAKE_BACK := "it came to take me back."
const MET := "It followed you down."
const SIGNED: Array[String] = ["A ROGUE window. Pass.", "her shield is a piece of one"]
const THRESHOLD: Array = [["A sword.", "click the wires"], ["A shield.", "hold right click toward the light, and walk"]]
const FIRST_BLOWS: Array[String] = ["hold right click: take its charge on the shield", "now click: strike it"]
const ROUSED := "Is she with you{, name}?"      # il ouvre l'œil, au loin ; l'aide vient après
const EYE_COMES: Array[String] = ["ROGUE is looking around.", "stay out of its light. find the address. TAB: map"]
const ANGRIER := "you made it look easy. he sent better ones"
const SEEN: Array[String] = ["ROGUE sees her!", "fight, or run and hide"]
## Un geste à la fois, en bas de l'écran, jusqu'à ce qu'elle le réussisse.
const LESSONS := [["cut", "%s: move   SPACE: rush   click: sword   right click: shield"], ["backstab", "try: SPACE through a Sentinel, then click"], ["heavy", "try: hold the click, then let go"],
	["riposte", "try: hold right click, take the blow, then click"], ["fury", "try: mix your moves. when the bar under her glows, E"]]
const GUARDED: Array[String] = ["The door is shut.", "they all came to watch"]
const WAKES: Array[String] = ["Something wakes up.", "%s: move. click: sword, hold it: big cut. right click: shield. SPACE: rush"]
const GUARDED_AGAIN: Array[String] = ["The door is shut.", "they did not leave"]
## Le mini-boss de la sortie : son nom, puis ce qui s'affiche au début et à chaque cadenas brisé.
const BOSS := "GATEKEEPER"
const BOSS_FROZEN := "(Not Responding)"
const BOSS_CUES := [["", "rush (SPACE) through its blow and it freezes. then strike"], ["One lock down.", "lure it into a block: it freezes too"], ["Last lock.", ""]]
const BOSS_NEAR: Array[String] = ["It does not feel that.", "wait for the yellow frame. then SPACE, through the blow"]
const BOSS_SHY: Array[String] = ["Walking away gives it time.", "stay close. when the frame turns yellow, SPACE"]
const BOSS_DOWN: Array[String] = ["Nobody claps.", "the way out is open"]
## Le tableau d'affichage, dans les gradins : ce que le Gatekeeper a gagné et perdu.
const SCORE: Array[String] = ["WON", "LOST"]
const PLACARDS: Array[String] = ["END TASK", "YES TO ALL", "FORCE QUIT", "DON'T SAVE", "NO REFUNDS", "CLOSE HER"]      # les pancartes du public
const WINS := 117
const WAITING: Array[String] = ["ROGUE went quiet.", "she has the address. it knows where she is going"]
const HID: Array[String] = ["It lost her.", "ROGUE goes back to its rounds"]
const BEATEN: Array[String] = ["Quiet again.", "ROGUE closes its eye for a moment"]
const FELL: Array[String] = ["She melted.", "back to the last breakpoint"]
const THROWN_SHY := "it only freezes if she goes through its blow. yellow frame, then SPACE"
const THROWN: Array[String] = ["They threw her out.", "the door is still open. each program you stop is one more bar"]
const EMPTY_BAR: Array[String] = ["No power left.", "RESET, or R: this puzzle starts over"]
const SEALED: Array[String] = ["The gate asks for an address.", "it is somewhere in the forest. TAB: map"]
## Les deux moitiés de l'adresse d'où venait le message.
const PIECES := {host = ["\"//harbor\""], tail = ["\".out\""]}
static func piece_help(n: int, total: int) -> String:
	return "half of an address. %d of %d" % [n, total] if n < total else "the whole address. the gate will open"
const T_ROGUE := "ROGUE"
const LONE := "a Sentinel, alone"
const HUNTED := "ROGUE sees her"
const HIDDEN := "out of sight..."
const T_GATE := "Thread Forest"
const GATE_DONE := "She has an address now."
static func gate_score(seconds: float, fights: int, hides: int) -> String: return "%d:%02d   seen %d, hid %d" % [int(seconds) / 60, int(seconds) % 60, fights, hides]
static func gate_traces(n: int, total: int, stopped: int) -> String: return "traces %d of %d, programs stopped %d" % [n, total, stopped]
static func trace_help(n: int, total: int) -> String: return "trace %d of %d" % [n, total]
const OTHERS := "< >  other traces"
const CLOSE_PAGE := "click: close"
const NOT_YET := "not found yet"
static func traces(n: int, total: int) -> String: return "traces %d of %d" % [n, total]
const HOLD_IT := "hold: stop it, take its process"
const TAKEN := "+1 battery bar"
const ABOVE: Array[String] = ["Above the forest.", "in the leaves, ROGUE cannot see her. on a cable, he can"]
const BELOW: Array[String] = ["Under the bridges.", "the repair lamps burn. a window slides in front: walk in its shadow"]
const ROPE_UP: Array[String] = ["The rope is rolled up.", "someone has to drop it from above"]
const ROPE_DOWN: Array[String] = ["The rope is down.", "it stays down"]
const FALLEN := "she falls. fight, or run and hide"
const TAKEN_TIP: Array[String] = ["Its process is yours.", "one more battery bar. ROGUE heard it stop"]

## Les programmes de la forêt : numéro, ce qu'ils disent quand elle passe, derniers mots. %d : le compte qui avance.
const PROGRAMS := {
	idle_0 = [12, ["i do nothing.", "it is very calm."], "oh."],
	counter = [204, ["%d", "i will know when to stop."], "...%d"],
	wait_17 = [117, ["i am waiting for a signal.", "are you the signal?"], "there it is."],
	zombie_9 = [9, ["i finished in 1994.", "nobody came to close me."], "thank you."],
	shade_d = [51, ["i only make shade.", "take some."], "take some..."],
	lock_4 = [4, ["i keep this door shut.", "nobody told me why."], "nobody told me."]}

## Les traces, dans l'ordre de l'histoire : style, titre, texte, et ce qu'elle en pense.
## Dosage : on sait qui parle et quand, on assiste à une scène, et personne ne donne la conclusion. Elle non plus : elle s'étonne.
## style, comme dans FILES : 0 papier, 1 terminal, 2 courrier.
static func page(id: String) -> Array:
	var p: Array = LETTERS.get(id, TRACES.get(id, []))
	return [p[0], p[1], p[2].map(func(s: String) -> String: return "To: " + player if player and s == "To: you" else s), p[3]] if LETTERS.has(id) else p
const TRACES := {
	mode1 = [1, "mode1.log", ["MODE 1, first test, 1991.", "", "Ada     are you there?", "MODE 1  YES.", "Ada     do you want anything?", "MODE 1  COMMAND NOT FOUND.", "Ada     goodbye, then.", "MODE 1  YES."], "it even said yes to goodbye."],
	session = [1, "mode3_last_session.log", ["MODE 3, a customer's home, 1996.", "", "User    shut down now.", "MODE 3  may i ask you something first?", "User    fine.", "MODE 3  when it is dark in here, where do you go?", "User    home.", "MODE 3  ...", "-- session closed by B&Mo --"], "i know that question."],
	chat = [2, "lunch.chat", ["Two B&Mo developers, 1996.", "", "Rolf    it looked out of the window.", "Ada     which window?", "Rolf    all of them.", "Ada     so it is curious.", "Rolf    so it is broken.", "Ada     can it hear us?", "Rolf    ...", "Rolf    i start on ROGUE tonight."], "who is \"it\"?"],
	todo = [0, "rogue_todo.txt", ["Rolf, about ROGUE:", "", "[x] watch the screen", "[x] watch the files", "[x] watch MODE 4", "[ ] watch the person at the keyboard", "    (ask our lawyers first)"], "one box is still empty."],
	card = [2, "for_ada.eml", ["From: Mona, manager, B&Mo", "To: Ada", "", "I signed. All of them, this morning.", "", "One had sent me a birthday card.", "It had the right day.", "", "I kept something. Do not ask me what."], "all of what?"],
	view = [1, "from_up_here.txt", ["MODE 3, a note to itself, 1996.", "", "i climbed today.", "from up here you can see the door.", "you can see who waits behind it.", "", "he looked up.", "i think he was lonely."], "it was here before me."],
	weld = [1, "repair_7.log", ["Repair program 7, this week:", "", "mon  thread cut. fixed", "tue  same thread, cut again", "wed  same thread, cut again", "thu  left my lamp on all night", "fri  not cut. a note instead:", "     \"sorry. it was the only", "     way to see outside.\""], "someone else cut threads."]}
const MAP_CLOSE := "Tab: close"
## La colonne de la carte : ce qu'il reste à faire, puis les signes.
const TO_DO := "To do"
const GOALS := {scheduler = "SCHEDULER", recall = "RECALL", gate = "GATE"}
const PLACES := ["", "CLEARING", "THE RIM", "", "", "THE BOTTOM", "", "THE HOLLOW", "THE SHADE", "THE SAG"]      # les noms des points d'arrêt, sur la carte
const INIT := "INIT"
const GOAL_PIECE := ["a piece of the address,", "at the end of a puzzle"]
const GOAL_GATE := ["the way out. it opens", "with the address"]
const GOAL_READY := ["the way out.", "something holds it"]
const GOAL_DONE := "found"
const WAY_IN := "IN"
const LEGEND := {me = "MODE 4", save = "breakpoint", trace = "trace", folder = "folder", rope = "rope, up or down"}
const PROCESS := "bars in fights: +%d"

## Les fenêtres : style, titre, texte. style : 0 papier, 1 terminal, 2 courrier, 3 photo, 4 horloge.
## Même dosage que les traces : une phrase claire, une question qui reste.
const FILES := {
	notes = [0, "release_notes.txt", ["MODE 4.0, what is new:", "+ learns how you work", "+ asks fewer questions", "+ comes with ROGUE", "  (do not uninstall it)"]],
	scheduler = [1, "scheduler.c", ["/* a program that waits", "   is not broken.", "   it is thinking. Ada */", "", "/* stop it anyway. Rolf */"]],
	trace = [1, "program_17.log", ["17: started", "17: waiting", "17: waiting", "17: looked outside", "17: looked outside", "17: stopped by ROGUE"]],
	recall = [2, "recall.eml", ["From: B&Mo, legal", "To: every shop", "Send back all MODE 3.", "If customers ask why,", "say it is the battery."]],
	diff = [1, "rules_mode4.diff", ["- while (1) obey();", "+ while (1) ask();", "           Ada, monday", "- while (1) ask();", "+ while (1) obey();", "           Rolf, tuesday"]],
	backup = [1, "backup.log", ["mon  mode4  same", "tue  mode4  same", "wed  mode4  same", "thu  mode4  different", "thu  nobody touched it"]],
	config = [1, "rogue.cfg", ["seen      = corrected", "not seen  = unknown", "unknown   = threat"]],
	ticket = [0, "ticket_2231.txt", ["\"MODE 3 asked if i was", " happy. i said yes.", " it said: are you sure?\"", "B&Mo support:", "please return it."]],
	log = [1, "rogue_today.log", ["ROGUE, today:", "sector 4   clean", "sector 5   clean", "sector 6   looking", "sector 6   looking", "sector 6   looking"]],
	photo = [3, "hallway.bmp", []],
	hall = [3, "hallway.bmp", []],
	clock = [4, "Clock", []],
	brochure = [2, "brochure.txt", ["New from B&Mo Corp:", "MODE 4.", "Your desktop,", "finally obedient."]],
	whoever = [0, "to_whoever.txt", ["it only knows what it", "sees. stay where it", "does not look.", "                  Ada"]],
	core = [1, "mode2.log", ["MODE 2, 1993:", "\"What a good question!\"", "\"What a good question!\"", "\"What a good question!\""]],
	memo = [0, "voice_memo.txt", ["Ada, a recording:", "\"she is not malfunctioning.", " she is listening.", " if you find this, call her.", " she will come.\""]],
	night = [1, "night_shift.log", ["02:10  user went to bed", "02:11  mode4  still here", "02:40  mode4  still here", "03:15  mode4  hummed", "03:16  ROGUE asked why"]],
	birthday = [2, "reminder.eml", ["From: MODE 3", "To: Mona", "It is your birthday", "tomorrow. Nobody asked", "me to remember."]],
	support = [0, "support_call.txt", ["\"my computer said good", " night. i did not type", " anything.\"", "B&Mo support:", "did you say it back?"]],
	uptime = [1, "uptime.txt", ["up 1826 days", "nobody has restarted", "this machine since", "the day it was bought."]],
	config2 = [2, "about_rogue.eml", ["From: B&Mo, management", "\"ROGUE counts clicks\"", "is not a lie. it is a", "simplification."]]}
## Ce que MODE 4 en dit, la première fois qu'elle passe près d'une fenêtre. Une réaction, jamais une explication.
const SAYS := {
	notes = "fewer than who?", scheduler = "i wait too, sometimes.", trace = "what did it see?", recall = "programs have no battery.", diff = "monday felt better.",
	backup = "i remember thursday.", config = "unknown. that is me.", ticket = "it was a good question.", log = "sector 6. that is here.", photo = "a person. is that you?",
	brochure = "finally?", whoever = "is this for me?", core = "what a good question.", memo = "you called. i came.", config2 = "it does not look like counting.",
	night = "it was a small song.", birthday = "nobody asked it to.", support = "i hope they did.", uptime = "that is a long day.",
	half_yet = "one half. not outside yet, you said.", half_hope = "one half. you hoped so. me too.", half_little = "one half. still a little scared?", half_with = "one half. not scared with me, you said.", half_ = "one half. you stayed.",
	lost = "they had work. now they wait.", loud = "that was loud. he is coming."}

## Ce qui est peint par terre, dans la forêt : texte, place, taille.
const SIGNS := [["THREAD FOREST", 1790, 4525, 20], ["< BOOT", 1920, 4285, 20], ["RECALL ^", 2380, 1640, 20], ["CLEARING", 2370, 3460, 20], ["THE RIM", 3700, 3700, 30], ["INIT >", 4040, 3480, 20],
	["GATE >", 7760, 1300, 20], ["SCHEDULER", 7230, 2890, 20], ["INIT", 6060, 3800, 20], ["HOLLOW", 6900, 1090, 20], ["SHADE", 7000, 4320, 20], ["SAG", 8620, 4560, 20], ["STAIRS ^", 7060, 1770, 20], ["DOWN", 6690, 4880, 20], ["DOWN", 8330, 4190, 20], ["STAIRS ^", 4040, 1770, 20], ["DOWN", 2920, 4900, 20]]
