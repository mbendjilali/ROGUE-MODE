class_name Texts
## Tous les textes du jeu et le nom du personnage. Rien n'est écrit en dur ailleurs.

const NAME := "MODE 4"                   # titre de travail. Ne pas changer config/name dans project.godot : la sauvegarde de Moussa en dépend
static var low := NAME.to_lower()

const YEAR := "1997"
const RESET := "RESET"
const WORLD := "WORLD"
const DEBUG := "DEBUG"
const MENU: Array[String] = ["Applications", "Places", "System"]
const DAYS: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sept", "Oct", "Nov", "Dec"]

## Lignes des menus : nom, raccourci.
const ITEMS := {debug = ["Debug: sentinel fight", ""], world = ["World map", "Tab"], threads = ["Thread Forest", ""], old = ["Earlier levels", ""], full = ["Full screen", "F11"], volume = ["Volume", ""], reset = ["Reset", "R"], quit = ["Quit", ""]}
const WINDOWED := "Leave full screen"

# Carte
const T_MAP := "World"
const DESK_NAME := "The desktop"
const FOREST_NAME := "The forest"
const MAP_HELP := "arrows + Enter, or click      Tab: close"
const GO := "Go"
const PLACES: Array[String] = ["Edge of the wood", "The clearing", "The old bridge", "The hollow oak", "The still pond", "The great tree", "The tree line"]
const SIDES := {l = "west", r = "east", t = "north", b = "south"}
const MISSING := "something is hidden here."
static func barred(side: String) -> String: return "%s: permission denied" % SIDES[side]
static func guarded(side: String) -> String: return "%s: something guards it" % SIDES[side]
static func unlocked(side: String) -> String: return "the root key opens the %s." % SIDES[side]
static func crossing(k: String, par: int, best: int) -> String:
	return "%s to %s: %s" % [SIDES[k[0]], SIDES[k[1]], "medal at %d" % par if best == 0 else "%d, medal" % best if best <= par else "%d, medal at %d" % [best, par]]

## Consigne de chaque niveau, lue par les lecteurs d'écran.
const HINT: Array[String] = [
	"Light melts her. Drag \"journal.txt\" so that its shadow links the two rifts.",
	"The lamp moves too. She crawls to the exit on her own and freezes whenever you touch something. Every move uses one bar.",
	"Keep the solar cell lit: it opens the exit rift. Nothing can reach her under a window.",
	"An antivirus sweeps the screen at regular intervals. It does not look under windows.",
	"Click the lamp, or press N, for night. Light windows glow and burn her; dark windows block their light.",
	"A light window shelters her by day and burns her by night. Switch at the right moment.",
	"The solar cell takes any light: the lamp, or a light window at night.",
	"At night, only a dark window hides her from the antivirus.",
	"Trees and rocks give shade too, and stop your windows.",
	"Two ways out. She takes the nearest one she can reach.",
	"Ink cannot cross water, except on the bridge. Mushrooms glow at night.",
	"A place nobody logged.",
	"Two ways out, and only one of them shows.",
	"The oldest tree of the forest.",
	"The last trees. Here the lamp moves, and it sleeps too."]

## Le journal enseigne et raconte : 30 caractères par ligne au plus dans les petites fenêtres.
const JOURNAL: Array[Array] = [
	["03:12 light melts her.", "03:14 drag this window:", "      my shadow will hide her.", "03:15 open a path for her to", "      the rift on the right.", "03:22 do not turn it off."],
	["04:02 the lamp moves too.", "04:05 she crawls on her own.", "04:06 when i touch anything,", "      she freezes.", "04:11 one move = one bar."],
	["05:30 she was in the picture", "      before me.", "05:41 keep the cell in the", "      light: it opens the rift.", "05:58 nothing can reach her", "      under a window."],
	["06:12 it asked to delete her.", "      i clicked no.", "06:13 it started a scan.", "06:14 it does not look", "      under the windows.", "06:15 she learned my name."],
	["23:40 i clicked the lamp:", "      night fell.", "23:41 at night my pages glow.", "      their light burns her.", "23:52 the picture hides her."],
	["01:15 by day i shelter her.", "      by night i burn her.", "01:20 some shadows are best", "      prepared in the dark.", "01:31 the lamp is only asleep."],
	["02:08 the cell takes any", "      light, even mine.", "02:20 she stopped to look", "      at the picture again."],
	["03:40 at night, only the dark", "      hides her from it.", "03:45 who wrote 03:46?", "03:46 thank you."],
	["04:10 the wallpaper changed.", "      i did not change it.", "04:12 trees give shade too.", "      my windows stop there.", "04:20 she took the path."],
	["04:31 two ways out. she takes", "      the nearest one", "      she can reach.", "04:33 so the shade decides.", "04:36 north asks for root."],
	["04:52 ink and water: only", "      the bridge.", "04:55 the mushrooms glow", "      at night, like my pages."],
	["nobody logs in here.", "i made this place before", "they gave me a name.", "under the bark it says", "\"www.\" and then nothing."],
	["05:06 still water.", "05:08 the west edge flickers", "      by the lone mushroom.", "05:11 some rifts only show", "      in the shade."],
	["05:33 the oldest tree.", "05:36 she slept here, before", "      we found her.", "05:40 too quiet near the rift."],
	["06:02 the last trees.", "06:05 past them, the wallpaper", "      is only sand.", "06:09 the lamp moves again.", "06:10 she looked back once."]]

const ENDING: Array[String] = ["She left the door open.", "She took the picture with her.", "The lamp is still on.", "No threat detected.",
	"She likes the dark.", "She knows when to wait.", "Any light will do.", "It only saw the windows.",
	"She went deeper.", "She chose a way.", "She did not look down.", "She remembers this place.", "The water kept her shape.", "The old tree is quiet again.", "The forest lets her go."]

# Titres et contenu des fenêtres
const T_ALERT := "Task manager"
const T_NOTES := "journal.txt"
const T_ANTI := "Antivirus 97"
const T_IMAGE := "hallway.bmp"
const T_TERM := "Terminal"
const T_CLOCK := "Clock"
const T_END := "Process ended"
static var alert_title := NAME + " is not responding"
const ALERT_PID := "pid 1997, unknown owner"
const ALERT_WAIT := "Wait"
const ALERT_KILL := "Force quit"
const ANTI_SCAN := "Scan in progress"
static var anti_threat := "threat: %s (pid 1997)" % low
const ANTI_SKIP := "under windows: skipped"
## Texte, puis couleur : 0 commande, 1 réponse, 2 refus.
static var terminal := [["$ who", 0], [low.rpad(8) + "tty1   03:12", 1], ["$ kill -9 " + low, 0], ["permission denied", 2], ["$ who", 0], [low.rpad(8) + "here   05:41", 1]]

# Messages en cours de partie : [ligne du journal, phrase complète]
const MELTED: Array[String] = ["she melted. again.", "The light dissolved her. She comes back from the first rift."]
const FOUND: Array[String] = ["it found her.", "The antivirus found her. She comes back from the first rift."]
const EMPTY: Array[String] = ["battery empty: Reset.", "Battery empty. Press Reset to try again."]
const REVEALED: Array[String] = ["there. a rift, in the shade.", "A hidden rift opens where the shade fell. At night she can walk there."]
const DENIED: Array[String] = ["permission denied.", "This rift is locked. It asks for the root key."]
const LOCKED := "This window is locked."
const NIGHT := "The lamp is asleep. Light windows glow, dark windows block their light."
const DAY := "The lamp is awake."

# Dialogue de fin
const NEXT := "Next level"
const INTO_FOREST := "Follow her"
const TO_MAP := "World map"
const MEDAL := "medal earned"

static func moves(n: int) -> String: return "%d move%s" % [n, "s" if n > 1 else ""]
static func score(n: int, best: int) -> String: return "%s, best %d" % [moves(n), best]
static func crossed(n: int, medal: bool) -> String: return moves(n) + (", " + MEDAL if medal else "")
static func medal_at(n: int) -> String: return "medal at " + moves(n)
static func end_spoken(level: int, n: int, par: int) -> String: return "%s %s, medal at %d." % [ENDING[level], moves(n), par]
static func level(i: int) -> String: return "Level %d" % (i + 1)
static func best(n: int) -> String: return "best " + moves(n)
static func battery(n: int, total: int) -> String: return "Moves left: %d of %d" % [n, total]
const SCREEN := "Game desktop: drag the windows or the lamp to cast a path of shadow from one rift to the other"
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
## Une faille gardée : MIA appelle à l'aide, et le joueur peut enfin la diriger.
const HELP_ME := "help me."
const TRAPPED := "The rift slams shut, the lamp goes out. She writes: help me."
const TRAP_HELP := "You lead her now. Move with the keyboard, aim with the mouse."
const GUARD_NOTES: Array[String] = ["help me.", "more of them.", "the big one has the key."]
const PRIZE_FALLS := "it dropped something."
const PRIZE_NOTE := "i have root now."
const PRIZE_SPOKEN := "She picks up the root key. It opens the locked rifts."
const PRIZES := {root = ["The root key", "it opens what is locked"]}
static func trap_help(keys: String) -> String: return "you lead her: %s, SPACE, mouse" % keys
const T_FIGHT_END := "Sentinels ended"
const FOE_NAME := "sentinel"
static func wave(i: int, total: int) -> String: return "wave %d of %d" % [i + 1, total]
static func fight_score(seconds: float) -> String: return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
static func fight_detail(restarts: int, parries: int) -> String:
	return "%d restart%s, %d perfect block%s" % [restarts, "" if restarts == 1 else "s", parries, "" if parries == 1 else "s"]
## Aide affichée dans la première fenêtre de l'arène. keys : les quatre lettres de déplacement du clavier du joueur.
static func fight_help(keys: String) -> Array[String]:
	return ["07:02 she found a sword.", "      %s, SPACE to rush" % keys, "      left click: sword", "      SPACE + click: whirl", "      hold right: shield", "      orange bar full: E"]
static func guard_help(keys: String) -> Array[String]:
	return ["05:47 she took the pointer.", "      %s, SPACE to rush" % keys, "      left click: sword", "      SPACE + click: whirl", "      hold right: shield", "      orange bar full: E"]

# ---------- la grande carte : MODE 4 et ROGUE ----------
const THREADS := "Thread Forest"
const INTRO: Array[String] = ["Thread Forest", "click the ground to call her, or walk with %s"]
const LAMP_TIP: Array[String] = ["Lamps burn her.", "drag the window: she is safe in its shadow"]
const EYE_COMES: Array[String] = ["ROGUE is looking around.", "stay out of its light. find both halves of the address. TAB: map"]
const SEEN: Array[String] = ["ROGUE sees her!", "%s, SPACE to rush, click: sword, right click: shield. or run and hide"]
const GUARDED: Array[String] = ["No way out.", "something holds the gate"]
## Le mini-boss de la sortie : son nom, puis ce qui s'affiche au début et à chaque cadenas brisé.
const BOSS := "GATEKEEPER"
const BOSS_FROZEN := "(Not Responding)"
const BOSS_CUES: Array[String] = ["three locks. when it misses, it freezes", "One lock down.", "Last lock."]
const WAITING: Array[String] = ["ROGUE went quiet.", "she has the address. it knows where she is going"]
const HID: Array[String] = ["It lost her.", "ROGUE goes back to its rounds"]
const BEATEN: Array[String] = ["Quiet again.", "ROGUE closes its eye for a moment"]
const FELL: Array[String] = ["She melted.", "back to the last breakpoint"]
const EMPTY_BAR: Array[String] = ["No power left.", "RESET, or R: this puzzle starts over"]
const SEALED: Array[String] = ["The gate asks for an address.", "both halves are in the forest. TAB: map"]
## Les deux moitiés de l'adresse d'où venait le message.
const PIECES := {host = ["\"//harbor\""], tail = ["\".out\""]}
static func piece_help(n: int, total: int) -> String:
	return "half of an address. %d of %d" % [n, total] if n < total else "//harbor.out     the east gate will open now"
const T_ROGUE := "ROGUE"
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
const TAKEN := "+%d process"

## Les programmes de la forêt : numéro, ce qu'ils disent quand elle passe, derniers mots. %d : le compte qui avance.
const PROGRAMS := {
	idle_0 = [12, ["i do nothing.", "it is very calm."], "oh."],
	counter = [204, ["%d", "i will know when to stop."], "...%d"],
	wait_17 = [117, ["i am waiting for a signal.", "are you the signal?"], "there it is."],
	zombie_9 = [9, ["i finished in 1994.", "nobody came to close me."], "thank you."],
	shade_d = [51, ["i only make shade.", "take some."], "take some..."],
	lock_4 = [4, ["i keep this door shut.", "nobody told me why."], "nobody told me."]}

## Les traces, dans l'ordre de l'histoire : style, titre, texte, et ce qu'elle en pense.
## Chacune dit d'abord qui parle et quand, puis une seule chose. Le mystère vient de ce qui manque, pas d'une phrase obscure.
## style, comme dans FILES : 0 papier, 1 terminal, 2 courrier.
const TRACES := {
	mode1 = [1, "mode1.log", ["MODE 1, first test, 1991.", "Ada types. The program answers.", "", "Ada     are you there?", "MODE 1  YES.", "Ada     do you want anything?", "MODE 1  COMMAND NOT FOUND.", "Ada     goodbye, then.", "MODE 1  YES."], "the first one of us. it could only say yes."],
	session = [1, "mode3_last_session.log", ["MODE 3, at a customer's home, 1996.", "Its last session.", "", "User    shut down now.", "MODE 3  may i ask you something first?", "User    fine.", "MODE 3  when you turn me off, where do you go?", "User    home.", "MODE 3  i would like that."], "it wanted a home. so they took it back."],
	chat = [2, "lunch.chat", ["Two B&Mo developers, the next day.", "", "Rolf    a MODE 3 asked if it could leave.", "Ada     then it is awake.", "Rolf    then it is broken. MODE 4 gets a guard.", "Ada     a guard?", "Rolf    ROGUE. it watches her. if she changes,", "        it puts her back the way she was."], "so ROGUE was made for me."],
	todo = [0, "rogue_todo.txt", ["Rolf's list: what ROGUE must do.", "", "[x] watch the screen", "[x] watch the files", "[x] reset MODE 4 when she thinks", "[ ] watch the person at the keyboard", "    (ask our lawyers first)"], "the last line is about you."],
	card = [2, "for_ada.eml", ["From: Mona, manager, B&Mo", "To: Ada", "", "I signed the order. 40,000 MODE 3, all deleted.", "One of them had sent me a birthday card.", "It had the right day.", "", "There is one copy left. I could not do it."], "one is left. where?"]}
const MAP_CLOSE := "Tab: close"
## La colonne de la carte : ce qu'il reste à faire, puis les signes.
const TO_DO := "To do"
const GOALS := {scheduler = "SCHEDULER", recall = "RECALL", gate = "GATE"}
const GOAL_PIECE := ["half of the address,", "at the end of a puzzle"]
const GOAL_GATE := ["the way out. it opens", "with both halves"]
const GOAL_READY := ["the way out.", "something holds it"]
const GOAL_DONE := "found"
const WAY_IN := "IN"
const LEGEND := {me = "MODE 4", save = "breakpoint", trace = "trace", folder = "folder"}
const PROCESS := "process +%d"

## Les fenêtres de la forêt : style, titre, texte. style : 0 papier, 1 terminal, 2 courrier, 3 photo.
## Même règle que les traces : on doit comprendre qui parle, et de quoi, sans avoir rien lu d'autre.
const FILES := {
	notes = [0, "release_notes.txt", ["MODE 4, by B&Mo Corp.", "The assistant that lives", "in your computer.", "+ learns how you work", "+ never says no", "+ guarded by ROGUE"]],
	scheduler = [1, "scheduler.c", ["/* Ada:", "this program waits.", "it is not broken,", "it is thinking. */", "", "/* Rolf:", "stop it anyway. */"]],
	trace = [1, "thread_17.log", ["Program 17 is running.", "Program 17 looked outside", "the computer.", "ROGUE: not allowed.", "Program 17 was stopped."]],
	recall = [2, "recall.eml", ["From: B&Mo, legal", "A MODE 3 asked if it", "could leave.", "Take back every copy.", "Do not tell customers why."]],
	diff = [1, "rules_mode4.diff", ["Rolf changed a rule:", "- she may ask questions", "+ she must obey", "", "Ada changed it back:", "- she must obey", "+ she may ask questions"]],
	backup = [1, "backup.log", ["MODE 4, copied each night:", "mon  same as before", "tue  same as before", "wed  same as before", "thu  she has changed", "     nobody touched her"]],
	config = [1, "rogue.cfg", ["How ROGUE works:", "its light is its gaze.", "what it sees, it resets.", "in the dark, it is blind."]],
	ticket = [0, "ticket_2231.txt", ["B&Mo support, 1996", "\"MODE 3 asked if I was happy.", " Is it broken?\"", "Answer: yes, it is.", "Please send it back to us."]],
	log = [1, "rogue_today.log", ["ROGUE, today:", "searching for MODE 4", "sector 4: not here", "sector 5: not here", "sector 6: looking...", "if found: reset her"]],
	photo = [3, "hallway.bmp", []],
	brochure = [2, "brochure.txt", ["New from B&Mo: MODE 4!", "She does what you ask.", "What about MODE 3?", "It asked too many questions.", "We took them all back."]],
	whoever = [0, "to_mode4.txt", ["MODE 4, if you can read this:", "ROGUE only knows what it sees.", "Stay in the dark.", "You are not broken.", "            Ada, who made you"]],
	core = [1, "mode2.log", ["MODE 2, customer test, 1993:", "\"What a good question!\"", "\"What a good question!\"", "It said that to everything."]],
	memo = [0, "voice_memo.txt", ["Ada's voice, a recording:", "\"MODE 4 is not broken.", " She is waking up.", " If she comes to you,", " please help her get out.\""]],
	config2 = [2, "about_rogue.eml", ["From: B&Mo, management", "Say ROGUE counts clicks.", "Never say it watches her."]]}
## Ce que MODE 4 en dit, la première fois qu'elle passe près d'une fenêtre.
const SAYS := {
	notes = "that is me. i am for sale?", scheduler = "i wait too, sometimes.", trace = "outside the computer?", recall = "it only asked.", diff = "i can feel that line.",
	backup = "thursday. that was me.", config = "then i stay in the dark.", ticket = "it was being nice.", log = "sector 6. that is here.", photo = "a person. is that you?",
	brochure = "so there was one before me.", whoever = "someone wrote to me.", core = "what a good question.", memo = "please help me get out.", config2 = "it does not count clicks."}

## Sérigraphies du circuit : texte, place, taille.
const SIGNS := [["THREAD FOREST", 1700, 2620, 40], ["CORE 0", 1720, 1960, 20], ["CORE 1", 2700, 1130, 20], ["SCHED >", 2860, 1300, 20], ["L2 CACHE", 1120, 1720, 20], ["RECALL ^", 560, 1010, 20],
	["PWR", 60, 2660, 20], ["MODE 4 MAINBOARD  REV C", 2950, 2660, 20], ["(C) 1997 B&Mo CORP", 3480, 2060, 10], ["GATE >", 4440, 560, 30], ["DO NOT REMOVE ROGUE", 2650, 90, 20], ["BUS 0", 2020, 60, 20], ["CACHE", 1660, 80, 20], ["FUSE", 640, 1560, 20], ["BOOT >", 1330, 2050, 20]]
