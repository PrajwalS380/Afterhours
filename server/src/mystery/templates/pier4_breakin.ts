// Template: Pier 4 Break-in (Case File, SYS-M7). Fictional people and places in Kalapur's docks.
// 5 × 4 × 5 × 3 = 300 possible answers.

function mysTplPier4Breakin(): MysTemplate {
  return {
    id: "pier4_breakin",
    version: 1,
    title: { en: "Pier 4 Break-in", hi: "पियर 4 में सेंधमारी", hinglish: "Pier 4 Break-in" },
    story: {
      en: "Someone broke into Pier 4 tonight and left with a crate of radio parts. Work out who did it, where they broke in, at what time, and how they got in.",
      hi: "आज रात किसी ने पियर 4 में सेंध लगाई और रेडियो के पुर्ज़ों का एक बक्सा ले गया। पता लगाओ किसने किया, कहाँ सेंध लगी, किस समय, और वे अंदर कैसे आए।",
      hinglish: "Aaj raat kisi ne Pier 4 mein sendh lagayi aur radio parts ka ek crate le gaya. Pata lagao kisne kiya, kahan sendh lagi, kis time, aur woh andar kaise aaye.",
    },
    minClues: 3,
    realClues: 4,
    maxHerrings: 1,
    slots: [
      {
        id: "WHO",
        label: { en: "Who", hi: "किसने", hinglish: "Kisne" },
        candidates: [
          { id: "farhan", name: { en: "Farhan", hi: "फ़रहान", hinglish: "Farhan" } },
          { id: "lata", name: { en: "Lata", hi: "लता", hinglish: "Lata" } },
          { id: "bosco", name: { en: "Bosco", hi: "बॉस्को", hinglish: "Bosco" } },
          { id: "imran", name: { en: "Imran", hi: "इमरान", hinglish: "Imran" } },
          { id: "neha", name: { en: "Neha", hi: "नेहा", hinglish: "Neha" } },
        ],
        clause: {
          in: { en: "the break-in was done by {list}", hi: "सेंध {list} ने लगाई", hinglish: "sendh {list} ne lagayi" },
          notin: { en: "the break-in was not done by {list}", hi: "सेंध {list} ने नहीं लगाई", hinglish: "sendh {list} ne nahi lagayi" },
        },
      },
      {
        id: "WHERE",
        label: { en: "Where", hi: "कहाँ", hinglish: "Kahan" },
        candidates: [
          { id: "container_row", name: { en: "container row A", hi: "कंटेनर लाइन A", hinglish: "container line A" } },
          { id: "cold_store", name: { en: "the cold store", hi: "कोल्ड स्टोर", hinglish: "cold store" } },
          { id: "crane_cabin", name: { en: "the crane cabin", hi: "क्रेन केबिन", hinglish: "crane cabin" } },
          { id: "gate_office", name: { en: "the pier gate office", hi: "पियर गेट ऑफ़िस", hinglish: "pier gate office" } },
        ],
        clause: {
          in: { en: "the break-in was at {list}", hi: "सेंध {list} में लगी", hinglish: "sendh {list} mein lagi" },
          notin: { en: "the break-in was not at {list}", hi: "सेंध {list} में नहीं लगी", hinglish: "sendh {list} mein nahi lagi" },
        },
      },
      {
        id: "WHEN",
        label: { en: "When", hi: "कब", hinglish: "Kab" },
        candidates: [
          { id: "t22", name: { en: "10 PM", hi: "रात 10 बजे", hinglish: "raat 10 baje" } },
          { id: "t23", name: { en: "11 PM", hi: "रात 11 बजे", hinglish: "raat 11 baje" } },
          { id: "t00", name: { en: "midnight", hi: "आधी रात", hinglish: "aadhi raat" } },
          { id: "t01", name: { en: "1 AM", hi: "रात 1 बजे", hinglish: "raat 1 baje" } },
          { id: "t03", name: { en: "3 AM", hi: "रात 3 बजे", hinglish: "raat 3 baje" } },
        ],
        clause: {
          in: { en: "the time was {list}", hi: "समय {list} था", hinglish: "time {list} tha" },
          notin: { en: "the time was not {list}", hi: "समय {list} नहीं था", hinglish: "time {list} nahi tha" },
        },
      },
      {
        id: "HOW",
        label: { en: "How", hi: "कैसे", hinglish: "Kaise" },
        candidates: [
          { id: "bolt_cutters", name: { en: "bolt cutters", hi: "बोल्ट कटर", hinglish: "bolt cutter" } },
          { id: "forged_pass", name: { en: "a forged gate pass", hi: "नकली गेट पास", hinglish: "nakli gate pass" } },
          { id: "water_side", name: { en: "a boat on the water side", hi: "पानी की तरफ़ से नाव", hinglish: "paani ki taraf se naav" } },
        ],
        clause: {
          in: { en: "they got in with {list}", hi: "वे {list} से अंदर आए", hinglish: "woh {list} se andar aaye" },
          notin: { en: "they did not get in with {list}", hi: "वे {list} से अंदर नहीं आए", hinglish: "woh {list} se andar nahi aaye" },
        },
      },
    ],
    kinds: [
      { id: "document", lead: { en: "From a cargo manifest:", hi: "माल की सूची से:", hinglish: "Cargo manifest se:" }, spawnTags: ["office_desk", "container_interior"] },
      { id: "phone", lead: { en: "From a cracked phone's call log:", hi: "टूटे फ़ोन के कॉल लॉग से:", hinglish: "Toote phone ke call log se:" }, spawnTags: ["street_bench", "container_interior"] },
      { id: "key", lead: { en: "From a gate key and its sign-out sheet:", hi: "गेट की चाबी और उसकी साइन-आउट शीट से:", hinglish: "Gate ki chaabi aur uski sign-out sheet se:" }, spawnTags: ["locker", "office_desk"] },
      { id: "footage", lead: { en: "From a pier camera's memory card:", hi: "पियर कैमरे के मेमोरी कार्ड से:", hinglish: "Pier camera ke memory card se:" }, spawnTags: ["camera_box"] },
      { id: "witness", lead: { en: "From a crane driver's note:", hi: "एक क्रेन ड्राइवर के नोट से:", hinglish: "Ek crane driver ke note se:" }, spawnTags: ["tea_stall", "street_bench"] },
    ],
    herrings: [
      { kind: "document", text: { en: "Three crates of onions were moved to the wrong bay earlier in the evening.", hi: "शाम को प्याज़ के तीन बक्से गलत बे में रख दिए गए थे।", hinglish: "Shaam ko pyaaz ke teen crate galat bay mein rakh diye gaye the." } },
      { kind: "witness", text: { en: "The tea seller ran out of sugar long before closing.", hi: "चाय वाले की चीनी दुकान बंद होने से बहुत पहले खत्म हो गई।", hinglish: "Chai waale ki cheeni dukaan band hone se bahut pehle khatam ho gayi." } },
      { kind: "phone", text: { en: "A wrong-number call asked for a tailor shop.", hi: "एक गलत नंबर से किसी दर्ज़ी की दुकान के बारे में पूछा गया।", hinglish: "Ek wrong number se kisi darzi ki dukaan ke baare mein poocha gaya." } },
    ],
  };
}
