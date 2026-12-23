// The pieces of level 1, "The call at 3:17" (docs/kaalvansh/bible/44-first-night.md).
// Rules: adults only, fictional, no holy things. Never remove or reorder a piece once players have cases.

type KvSense = "seen" | "heard" | "felt" | "smelled";
type KvReason = "hand" | "wrapped" | "away" | "leg" | "voice";
interface KvPerson { id: string; name: string; hand: "left" | "right"; item: string; }
interface KvClueText { sense: KvSense; text: string; big?: boolean; }   // big: longer than a forearm
interface KvVariant { id: string; a: KvClueText; b: KvClueText; }
interface KvPlace { house: string; kind: string; where: string; }

const KV1_PEOPLE: KvPerson[] = [
  { id: "kale", name: "Baba Kale", hand: "left", item: "A brass screw, thinner than a needle" },
  { id: "farid", name: "Farid", hand: "left", item: "A green cardamom pod, dried hard" },
  { id: "dsouza", name: "Mrs D'Souza", hand: "left", item: "A rent tag with no number" },
  { id: "javed", name: "Javed", hand: "left", item: "A taxi meter's lead seal" },
  { id: "rukmini", name: "Rukmini", hand: "right", item: "A pin with a red head" },
  { id: "sohan", name: "Sohan", hand: "right", item: "A porter's button, number 41" },
  { id: "sen", name: "Dr Sen", hand: "right", item: "A clip for a bandage" },
  { id: "bharucha", name: "Mr Bharucha", hand: "right", item: "Half a pawn ticket" },
  { id: "gopi", name: "Gopi", hand: "right", item: "The burnt end of a lamp wick" },
  { id: "hari", name: "Old Hari", hand: "right", item: "A knot from a fishing net" },
];

function kv1PersonName(id: string): string {
  return KV1_PEOPLE.filter(function (x) { return x.id === id; })[0].name;
}

// Every reason stands against one thing you know about the one who knelt there:
// which hand pressed the board, bare fingers, up three floors on foot, at 3:16, humming.
const KV1_REASONS: { [reason: string]: KvVariant[] } = {
  hand: [
    { id: "wax", a: { sense: "seen", text: "The past, eight seconds: the {hand} hand presses the board shut" }, b: { sense: "felt", text: "The wax was smoothed from one side. Only a {hand} thumb fits the hollow" } },
    { id: "lever", a: { sense: "seen", text: "The past, eight seconds: the {hand} hand holds the tool" }, b: { sense: "felt", text: "A lever mark on the edge a {hand} hand would use" } },
    { id: "knot", a: { sense: "seen", text: "The past, eight seconds: the {hand} hand ties the cloth" }, b: { sense: "felt", text: "The string is wound the way a {hand} hand winds it" } },
  ],
  wrapped: [
    { id: "burn", a: { sense: "heard", text: "{who}: \"That week I couldn't even hold a cup.\" Both hands were burnt" }, b: { sense: "seen", text: "A clinic slip from {day}: {who}, both hands wrapped, two weeks" } },
    { id: "hook", a: { sense: "heard", text: "A net maker remembers {day}: {who} had both hands in bandages, a hook had torn them" }, b: { sense: "smelled", text: "A thick pair of cotton hand wraps with a laundry mark: {who}, {day}. Still sharp with iodine" } },
    { id: "dye", a: { sense: "seen", text: "A photograph from {day}: {who} at a table, both hands in thick cloth, someone else holds the spoon" }, b: { sense: "heard", text: "The dyers' aunt: \"The bad vat. {who} wore my bandages from the Monday to the Friday.\"" } },
  ],
  away: [
    { id: "call", a: { sense: "seen", text: "The operator's slip from {day}: {who}, line 2, from 3:10 to 3:21" }, b: { sense: "heard", text: "The night operator: \"{who}? Talked until after the quarter hour. I had to ask for the line back.\"" } },
    { id: "tram", a: { sense: "felt", text: "A tram ticket kept by {who}, punched on {day} at 3:14, mill end. The hole is still sharp" }, b: { sense: "heard", text: "The conductor: \"{who} slept to the last stop that night. I woke them at half past three.\"" } },
    { id: "ferry", a: { sense: "seen", text: "The ferry's night book for {day}: {who}, on board from 2:50 to 3:35" }, b: { sense: "heard", text: "The ferry's bell man: \"{who} was sick over my rail the whole way.\"" } },
  ],
  leg: [
    { id: "plaster", a: { sense: "felt", big: true, text: "A plaster cast cut in two, heel to hip. Somebody wrote on it: \"{who}, {day}, no stairs\"" }, b: { sense: "heard", text: "The stairs woman: \"{who} slept on the ground floor that week. We carried up nothing but the soup.\"" } },
    { id: "chair", a: { sense: "seen", text: "A borrowing list: wheeled chair, to {who}, two weeks, from {day}" }, b: { sense: "heard", text: "The clinic's cleaner: \"{who} couldn't take one step then. I pushed the chair.\"" } },
    { id: "knee", a: { sense: "seen", text: "A letter from {day}: \"{who} still can't bend the knee and curses every stair.\"" }, b: { sense: "felt", big: true, text: "Two crutches with a paper tag: {who}, borrowed {day}. The rubber is worn through" } },
  ],
  voice: [
    { id: "cold", a: { sense: "heard", text: "{who} on a tape from {day}: only breath, no voice at all" }, b: { sense: "seen", text: "A pad from {day} on which {who} wrote every answer: \"No voice. Tea, please.\"" } },
    { id: "throat", a: { sense: "seen", text: "A doctor's order for {day}: {who} may not make a sound for ten days" }, b: { sense: "heard", text: "The flower seller: \"{who} paid with fingers that week. Not one word came out.\"" } },
    { id: "smoke", a: { sense: "smelled", text: "A throat lamp marked {who}, {day}. It still smells of camphor" }, b: { sense: "heard", text: "The radio man: \"I asked {who} to sing that week. Nothing came but air.\"" } },
  ],
};

const KV1_MOTIVES = [
  "I kept a promise to your father.", "I was paid, and never spent the money.", "I wanted to sell it, and couldn't.", "I was afraid of your brother.",
  "I owed your mother a life.", "I thought you would be dead by morning.", "I stole it, then was ashamed.", "I was told to by a voice on the telephone.",
];
// Who put it there, seen from today. "last_week" turns the case: nobody hid it eleven years ago.
const KV1_TURNS = [
  { id: "promise", day: "that Tuesday", past: "Someone kneels. A man cries, turned to the wall" },
  { id: "alone", day: "that Tuesday", past: "Someone kneels, listens at the door, and hums to stay calm" },
  { id: "last_week", day: "last Tuesday", past: "Eleven years ago there's nothing under the board. Only a week ago somebody kneels there" },
];
const KV1_LIES = [
  "saw a child carried out, and was told to forget it", "had come to borrow money from your mother", "was reading your father's letters",
  "had slept there, with nowhere else to go", "had come to say goodbye to someone", "was looking for something of their own",
];
const KV1_HINTS = [
  "{who} keeps one clock that stands at 3:16", "{who} hums a line of a song, one note flat, and stops when you come near", "{who} asks how you sleep, before you say your name",
  "{who} never walks over the third board of any floor", "{who} already knows which flat is yours", "{who} looks at your watch, and not at you",
];
const KV1_HOLDS = ["a key in oiled paper", "a key inside a cut candle", "a key sewn into a glove finger", "a key in a tin of buttons", "a key frozen in old resin", "a key tied to a dead wasp nest"];

// Where small things can lie in the six houses that can be entered (chapter 47, `spot` in contract 1).
const KV1_PLACES: KvPlace[] = [
  { house: "N3", kind: "furniture", where: "the telephone box in the stair hall" }, { house: "N3", kind: "loose_brick", where: "a loose brick on the second landing" }, { house: "N3", kind: "in_food", where: "Farid's sugar tin" },
  { house: "N4", kind: "in_machine", where: "the foot of the sewing machine" }, { house: "N4", kind: "behind_picture", where: "behind the tailor's mirror" }, { house: "N4", kind: "in_lining", where: "the hem of a coat nobody collected" },
  { house: "N6", kind: "in_clock", where: "a long clock in the watch stall" }, { house: "N6", kind: "furniture", where: "the eleventh tiny drawer" }, { house: "S3", kind: "in_water", where: "under a bucket of flowers" },
  { house: "S3", kind: "behind_picture", where: "behind the sisters' calendar" }, { house: "S4", kind: "furniture", where: "the third shelf of the pawn store" }, { house: "S4", kind: "in_book", where: "the pawn ledger" },
  { house: "S6", kind: "in_machine", where: "a radio without its back" }, { house: "S6", kind: "roof", where: "a tin box below the aerials" },
];
const KV1_BIG_PLACES: KvPlace[] = [
  { house: "N3", kind: "furniture", where: "the coal cellar below the stairs" }, { house: "N4", kind: "furniture", where: "the tailor's back store" }, { house: "N6", kind: "furniture", where: "the case of a tall clock without its works" },
  { house: "S4", kind: "furniture", where: "the last row of the pawn store" }, { house: "S6", kind: "roof", where: "under the tarpaulin by the aerials" },
];
