// Starting word lists for the chat filter (SAF-004). SMALL ON PURPOSE: moderators own and grow these
// (English + Hinglish now, Hindi next). Matching ignores case, repeated letters ("fuuuck") and look-alike
// characters ("sh1t"), and joins spelled-out letters ("f u c k").
// Categories: slur and profanity are masked depending on the receiver's filter setting; threat and
// sexual (harassment) are masked at "standard" and above and ALWAYS queued for moderator review.

const SAFETY_WORDS: { [cat: string]: string[] } = {
  slur: ["bitch", "bastard", "whore", "slut", "randi", "chutiya", "chutia", "madarchod", "behenchod", "bhenchod",
    "harami", "kutta", "kutti", "kamina", "gandu", "retard", "faggot", "chakka"],
  // Not "kill"/"shoot": normal talk in a shooter ("nice kill"). Real threats are caught as phrases below.
  threat: ["rape", "maarunga", "marunga"],
  sexual: ["nudes", "nude", "boobs", "dick", "pussy", "sexting", "nangi", "nanga"],
  profanity: ["fuck", "fucking", "shit", "bullshit", "asshole", "dickhead", "bc", "mc", "bsdk", "lodu", "lavde"],
};

// Whole phrases checked on the full message (for review, not masking). [phrase, category]
const SAFETY_PHRASES: string[][] = [
  ["i will kill you", "threat"], ["ill kill you", "threat"], ["i ll kill you", "threat"], ["i know where you live", "threat"], ["acid attack", "threat"],
  ["maar dunga", "threat"], ["jaan se maar", "threat"], ["i will find you", "threat"], ["your address", "threat"],
  ["send nudes", "sexual"], ["send pics", "sexual"], ["show me your body", "sexual"], ["video call naked", "sexual"],
  ["how old are you", "age_check"], ["are you under 18", "age_check"], ["i am 15", "underage"], ["i am 16", "underage"],
  ["i am 17", "underage"], ["im 15", "underage"], ["im 16", "underage"], ["im 17", "underage"],
];
