// Template: The Mehra Ledger (first night, DR-009). Fictional people and places in Kalapur's docks.
// 5 × 4 × 6 × 3 = 360 possible answers.

function mysTplMehraLedger(): MysTemplate {
  return {
    id: "mehra_ledger",
    version: 1,
    title: { en: "The Mehra Ledger", hi: "मेहरा की बही", hinglish: "Mehra ki Ledger" },
    story: {
      en: "Tonight someone took the Mehra family's shipping ledger at the docks. Work out who took it, where, at what time, and how they got in.",
      hi: "आज रात डॉक्स पर किसी ने मेहरा परिवार की शिपिंग बही उठा ली। पता लगाओ किसने ली, कहाँ, किस समय, और वे अंदर कैसे आए।",
      hinglish: "Aaj raat docks par kisi ne Mehra family ki shipping ledger utha li. Pata lagao kisne li, kahan, kis time, aur woh andar kaise aaye.",
    },
    minClues: 3,
    realClues: 4,
    maxHerrings: 1,
    slots: [
      {
        id: "WHO",
        label: { en: "Who", hi: "किसने", hinglish: "Kisne" },
        candidates: [
          { id: "rafiq", name: { en: "Rafiq", hi: "रफ़ीक", hinglish: "Rafiq" } },
          { id: "salma", name: { en: "Salma", hi: "सलमा", hinglish: "Salma" } },
          { id: "joseph", name: { en: "Joseph", hi: "जोसेफ़", hinglish: "Joseph" } },
          { id: "kiran", name: { en: "Kiran", hi: "किरण", hinglish: "Kiran" } },
          { id: "dev", name: { en: "Dev", hi: "देव", hinglish: "Dev" } },
        ],
        clause: {
          in: { en: "the ledger was taken by {list}", hi: "बही {list} ने उठाई", hinglish: "ledger {list} ne uthayi" },
          notin: { en: "the ledger was not taken by {list}", hi: "बही {list} ने नहीं उठाई", hinglish: "ledger {list} ne nahi uthayi" },
        },
      },
      {
        id: "WHERE",
        label: { en: "Where", hi: "कहाँ", hinglish: "Kahan" },
        candidates: [
          { id: "harbour_office", name: { en: "the harbour office", hi: "हार्बर ऑफ़िस", hinglish: "harbour office" } },
          { id: "customs_shed", name: { en: "the customs shed", hi: "कस्टम्स शेड", hinglish: "customs shed" } },
          { id: "net_market", name: { en: "the net market", hi: "जाल बाज़ार", hinglish: "jaal bazaar" } },
          { id: "ferry_ramp", name: { en: "the old ferry ramp", hi: "पुराना फ़ेरी घाट", hinglish: "purana ferry ghaat" } },
        ],
        clause: {
          in: { en: "it happened at {list}", hi: "यह {list} पर हुआ", hinglish: "yeh {list} par hua" },
          notin: { en: "it did not happen at {list}", hi: "यह {list} पर नहीं हुआ", hinglish: "yeh {list} par nahi hua" },
        },
      },
      {
        id: "WHEN",
        label: { en: "When", hi: "कब", hinglish: "Kab" },
        candidates: [
          { id: "t21", name: { en: "9 PM", hi: "रात 9 बजे", hinglish: "raat 9 baje" } },
          { id: "t22", name: { en: "10 PM", hi: "रात 10 बजे", hinglish: "raat 10 baje" } },
          { id: "t23", name: { en: "11 PM", hi: "रात 11 बजे", hinglish: "raat 11 baje" } },
          { id: "t00", name: { en: "midnight", hi: "आधी रात", hinglish: "aadhi raat" } },
          { id: "t01", name: { en: "1 AM", hi: "रात 1 बजे", hinglish: "raat 1 baje" } },
          { id: "t02", name: { en: "2 AM", hi: "रात 2 बजे", hinglish: "raat 2 baje" } },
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
          { id: "picked_lock", name: { en: "a picked lock", hi: "खोला गया ताला", hinglish: "khola gaya taala" } },
          { id: "copied_key", name: { en: "a copied key", hi: "नकली चाबी", hinglish: "nakli chaabi" } },
          { id: "roof_hatch", name: { en: "the roof hatch", hi: "छत का दरवाज़ा", hinglish: "chhat ka darwaaza" } },
        ],
        clause: {
          in: { en: "the way in was {list}", hi: "अंदर आने का रास्ता {list} था", hinglish: "andar aane ka raasta {list} tha" },
          notin: { en: "the way in was not {list}", hi: "अंदर आने का रास्ता {list} नहीं था", hinglish: "andar aane ka raasta {list} nahi tha" },
        },
      },
    ],
    kinds: [
      { id: "document", lead: { en: "From a torn ledger page:", hi: "बही के फटे पन्ने से:", hinglish: "Ledger ke phate panne se:" }, spawnTags: ["office_desk", "container_interior"] },
      { id: "phone", lead: { en: "From a dropped phone's messages:", hi: "गिरे हुए फ़ोन के मैसेज से:", hinglish: "Gire hue phone ke messages se:" }, spawnTags: ["street_bench", "container_interior"] },
      { id: "key", lead: { en: "From a key tag and the lock log:", hi: "चाबी के टैग और ताले के लॉग से:", hinglish: "Chaabi ke tag aur taale ke log se:" }, spawnTags: ["locker", "office_desk"] },
      { id: "footage", lead: { en: "From harbour camera footage:", hi: "हार्बर कैमरे की फ़ुटेज से:", hinglish: "Harbour camera ki footage se:" }, spawnTags: ["camera_box"] },
      { id: "witness", lead: { en: "From a dock worker's note:", hi: "एक डॉक मज़दूर के नोट से:", hinglish: "Ek dock mazdoor ke note se:" }, spawnTags: ["tea_stall", "street_bench"] },
    ],
    herrings: [
      { kind: "document", text: { en: "The office kettle was left on all night.", hi: "ऑफ़िस की केतली पूरी रात चालू रही।", hinglish: "Office ki kettle poori raat on rahi." } },
      { kind: "witness", text: { en: "A stray cat slept on the ledger desk until the rain started.", hi: "बारिश शुरू होने तक एक आवारा बिल्ली बही वाली मेज़ पर सोती रही।", hinglish: "Baarish shuru hone tak ek awaara billi ledger waali mez par soti rahi." } },
      { kind: "footage", text: { en: "A fishing boat's engine coughed twice near the breakwater.", hi: "ब्रेकवॉटर के पास एक मछली वाली नाव का इंजन दो बार खाँसा।", hinglish: "Breakwater ke paas ek fishing boat ka engine do baar khaansa." } },
    ],
  };
}
