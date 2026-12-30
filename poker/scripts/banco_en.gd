## Conversa por voz em inglês: o mesmo que banco_falas.gd, para quem joga com o jogo em inglês.
## Os assuntos são os mesmos (quem responde é o mesmo bicho, com a mesma fala e legenda em inglês).
extends RefCounted

const TODOS := ["everybody", "everyone", "you all", "all of you", "you guys", "guys", "animals"]
const FRACOS := ["sim", "nao", "porque", "nossa", "espera", "feliz", "horas", "escuta", "para"]

const ASSUNTOS := [
	["segue", "joinha", ["follow me", "come with me", "follow", "walk with me", "let's go", "come along", "come on let's go", "stay with me", "come follow me", "can you follow me"]],
	["fica", "joinha", ["stay", "stay here", "stay there", "wait here", "wait there", "don't move", "stand still", "freeze", "stay put", "wait for me", "hold still"]],
	["vem", "", ["come here", "come over here", "over here", "get over here", "come closer", "come to me"]],
	["senta", "", ["sit", "sit down", "have a seat", "take a seat", "sit there", "sit here"]],
	["danca", "", ["dance", "dance with me", "let's dance", "start dancing", "do a dance", "show me your moves", "can you dance"]],
	["toca", "", ["play piano", "play the piano", "play some piano", "go play piano", "go play the piano", "play me a song", "play a song", "play something", "play some music", "can you play the piano"]],
	["para", "", ["stop", "stop it", "stop that", "stop dancing", "stop playing", "stop playing the piano", "knock it off", "cut it out", "enough", "quit it", "stop right there"]],
	["solta", "", ["you can go", "go away", "stop following me", "don't follow me", "leave me alone", "you're free", "you are free", "you may go", "get lost", "dismissed"]],
	["oi", "", ["hi", "hello", "hey", "hey there", "hi there", "good morning", "good evening", "good night", "good afternoon", "what's up", "howdy", "hello everyone", "hey guys"]],
	["tudobem", "", ["how are you", "how are you doing", "how's it going", "are you okay", "you okay", "you good", "how do you do", "how you doing", "are you alright"]],
	["quem", "", ["who are you", "what's your name", "what is your name", "your name", "introduce yourself", "where are you from"]],
	["provoca", "raise", ["i'm gonna beat you", "you're gonna lose", "you will lose", "i will beat you", "you suck", "loser", "you're bad", "you're a chicken", "coward", "i'm going to win", "you can't play"]],
	["elogio", "palmas", ["good job", "nice", "well done", "you're good", "you're great", "you're cute", "you're so cute", "cute", "beautiful", "handsome", "i love you", "i like you", "you're awesome", "awesome", "you're funny", "good boy", "good girl", "you're the best"]],
	["xinga", "shock", ["fuck you", "fuck off", "go fuck yourself", "fuck", "screw you", "shut up", "shut the fuck up", "idiot", "stupid", "you're stupid", "dumb", "dumbass", "moron", "asshole", "bitch", "son of a bitch", "piece of shit", "go to hell", "i hate you", "you're ugly", "ugly", "kiss my ass", "bastard", "jerk", "eat shit", "bullshit", "you idiot", "motherfucker", "suck my dick"]],
	["azar", "rir", ["i lost", "bad luck", "i'm losing", "i'm broke", "i lost everything", "unlucky"]],
	["sorte", "palmas", ["i won", "lucky", "good luck", "i'm rich", "jackpot", "too easy"]],
	["pressa", "", ["hurry up", "hurry", "your turn", "it's your turn", "come on", "play already", "faster", "wake up", "too slow"]],
	["piada", "rir", ["joke", "tell me a joke", "tell a joke", "make me laugh", "another joke", "say something funny"]],
	["musica", "", ["music", "sing", "sing a song", "i like this song", "jukebox", "turn it up"]],
	["bebida", "", ["beer", "drink", "want a drink", "water", "coffee", "wine", "whiskey", "i'm drunk", "are you drunk"]],
	["blefe", "olho", ["bluff", "you're bluffing", "liar", "cheater", "you're cheating", "show me your cards"]],
	["emprestimo", "nervoso", ["lend me", "lend me money", "give me money", "give me chips", "money", "chips"]],
	["obrigado", "", ["thanks", "thank you", "thank you so much", "thanks a lot", "i appreciate it"]],
	["desculpa", "", ["sorry", "i'm sorry", "my bad", "forgive me", "i apologize"]],
	["fome", "", ["i'm hungry", "hungry", "food", "pizza", "lunch", "dinner", "are you hungry", "breakfast"]],
	["tchau", "", ["bye", "goodbye", "bye bye", "see you", "see you later", "i have to go", "i'm leaving", "gotta go"]],
	["risada", "rir", ["haha", "that's funny", "so funny", "hilarious", "lol"]],
	["regras", "", ["how do i play", "how do you play", "what are the rules", "rules", "teach me"]],
	["ajuda", "", ["help", "help me", "what do i do", "can you help me", "give me a tip"]],
	["sono", "", ["i'm tired", "tired", "sleepy", "are you tired", "go to sleep"]],
	["calor", "", ["it's hot", "so hot", "hot"]], ["frio", "", ["it's cold", "so cold", "cold"]],
	["tiro", "shock", ["gun", "i'm gonna shoot", "i'm gonna shoot you", "shoot", "pistol", "shotgun", "bang bang"]],
	["banheiro", "rir", ["fart", "poop", "bathroom", "i farted", "pee", "you stink", "toilet"]],
	["idade", "", ["how old are you", "your age", "you're old", "are you old"]],
	["robo", "", ["are you a robot", "robot", "are you real", "you're a robot"]],
	["horas", "", ["what time is it", "it's late"]],
	["roupa", "", ["nice hat", "nice clothes", "i like your hat", "i like your clothes", "nice shirt"]],
	["segredo", "", ["tell me a secret", "secret", "gossip"]],
	["triste", "lose", ["i'm sad", "sad", "are you sad"]], ["feliz", "win", ["i'm happy", "happy", "are you happy"]],
	["bravo", "nervoso", ["i'm angry", "are you angry", "angry", "i'm mad", "are you mad"]],
	["sim", "check", ["yes", "yeah", "sure", "of course", "okay"]], ["nao", "fold", ["no", "nope", "no way", "never"]],
	["porque", "think", ["why", "what", "what do you mean", "really"]],
	["silencio", "shock", ["be quiet", "quiet", "silence", "stop talking"]],
	["escuta", "", ["can you hear me", "do you hear me", "are you listening", "listen", "testing"]],
	["espera", "think", ["wait", "hold on", "one second", "just a second", "calm down"]],
	["nossa", "shock", ["wow", "oh my god", "what the hell", "no way man", "holy shit"]],
]

const NOMES := {
	"tartaruga": ["granny cida", "granny", "grandma", "tortoise", "turtle"], "guaxinim": ["juca", "juca raccoon", "raccoon"],
	"coruja": ["professor owl", "professor", "owl", "bird"], "buldogue": ["bento", "bulldog", "dog"], "gata": ["madame felina", "madame", "felina", "cat", "kitty"],
	"ziriguidum": ["king", "lion", "king ziriguidum"], "jonento": ["jonento", "hippo", "fat hippo", "fatty"], "jubisco": ["jubisco", "fox"], "cavalo": ["joe gallop", "gallop", "horse", "crazy horse", "pony", "stallion"], "loba": ["lola moonlight", "lola", "wolf", "she wolf", "little red", "red riding hood", "singer"],
	"coaxo": ["dj croak", "dj", "croak", "frog"], "porco": ["baron bacon", "baron", "bacon", "pig", "piggy"], "galinha": ["miss cluck", "cluck", "chicken", "hen", "bird"],
	"jacare": ["valdir", "gator", "alligator", "crocodile"], "capivara": ["master capy", "master", "capy", "capybara"], "caramelo": ["caramelo", "caramel", "doggy", "dog", "puppy"],
	"burro": ["doctor donkey", "doctor", "donkey", "jackass"], "preguica": ["lindalva", "sloth", "lazy"], "tucano": ["commander bill", "commander", "bill", "toucan", "captain", "bird"],
	"ovelha": ["mary wool", "mary", "sheep", "lamb"], "chihuahua": ["tiny", "chihuahua", "little dog", "dog"], "macaco": ["zeke bigears", "zeke", "big ears", "monkey"],
	"rato": ["sparky ducttape", "sparky", "duct tape", "rat", "mouse", "electrician"],
	"pantera": ["rocky knockout", "rocky", "knockout", "panther", "pink panther", "champion"],
	"esquilo": ["zeke pinecone", "pinecone", "squirrel", "bushy tail"],
	"leopardo": ["misty blizzard", "misty", "blizzard", "leopard", "snow leopard"],
	"coelho": ["hatley hopper", "hatley", "hopper", "rabbit", "bunny"], "pato": ["mister lagoon", "lagoon", "duck", "ducky", "bird"], "maca": ["mister apple", "apple", "dealer", "fruit"], "bruna": ["bruna", "sausage", "sausage dog", "wiener", "dachshund"]}
const XINGA_BICHO := ["jackass", "donkey", "pig", "chicken", "fatty", "lazy"]
const COMUNS := ["professor", "doctor", "master", "king", "madame", "commander", "captain", "bill", "dj", "mary", "tiny", "dog", "puppy", "bird", "sausage", "bacon"]
