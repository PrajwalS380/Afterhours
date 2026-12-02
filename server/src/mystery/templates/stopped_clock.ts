// Template: The Stopped Clock (Case File, SYS-M7). Fictional people and places in Kalapur's old port.
// 6 × 4 × 6 × 3 = 432 possible answers.

function mysTplStoppedClock(): MysTemplate {
  return {
    id: "stopped_clock",
    version: 1,
    title: { en: "The Stopped Clock", hi: "रुकी हुई घड़ी", hinglish: "Ruki Hui Ghadi" },
    story: {
      en: "The old port clock tower stopped tonight, and a smuggling boat slipped out while the harbour lost track of time. Work out who stopped it, from where, at what time, and how.",
      hi: "आज रात पुराने बंदरगाह का घंटाघर रुक गया, और जब बंदरगाह समय भूल गया तब एक तस्करी की नाव निकल गई। पता लगाओ किसने रोका, कहाँ से, किस समय, और कैसे।",
      hinglish: "Aaj raat purane port ka clock tower ruk gaya, aur jab harbour time bhool gaya tab ek smuggling boat nikal gayi. Pata lagao kisne roka, kahan se, kis time, aur kaise.",
    },
    minClues: 3,
    realClues: 4,
    maxHerrings: 1,
    slots: [
      {
        id: "WHO",
        label: { en: "Who", hi: "किसने", hinglish: "Kisne" },
        candidates: [
          { id: "mohan", name: { en: "Mohan", hi: "मोहन", hinglish: "Mohan" } },
          { id: "rosy", name: { en: "Rosy", hi: "रोज़ी", hinglish: "Rosy" } },
          { id: "altaf", name: { en: "Altaf", hi: "अल्ताफ़", hinglish: "Altaf" } },
          { id: "priya", name: { en: "Priya", hi: "प्रिया", hinglish: "Priya" } },
          { id: "sunny", name: { en: "Sunny", hi: "सनी", hinglish: "Sunny" } },
          { id: "gita", name: { en: "Gita", hi: "गीता", hinglish: "Gita" } },
        ],
        clause: {
          in: { en: "the clock was stopped by {list}", hi: "घड़ी {list} ने रोकी", hinglish: "ghadi {list} ne roki" },
          notin: { en: "the clock was not stopped by {list}", hi: "घड़ी {list} ने नहीं रोकी", hinglish: "ghadi {list} ne nahi roki" },
        },
      },
      {
        id: "WHERE",
        label: { en: "Where", hi: "कहाँ", hinglish: "Kahan" },
        candidates: [
          { id: "clock_room", name: { en: "the clock room", hi: "घड़ी वाला कमरा", hinglish: "ghadi waala kamra" } },
          { id: "bell_stairs", name: { en: "the bell stairs", hi: "घंटे की सीढ़ियाँ", hinglish: "ghante ki seedhiyan" } },
          { id: "signal_hut", name: { en: "the signal hut", hi: "सिग्नल झोपड़ी", hinglish: "signal jhopdi" } },
          { id: "fuse_room", name: { en: "the fuse room", hi: "फ़्यूज़ रूम", hinglish: "fuse room" } },
        ],
        clause: {
          in: { en: "it was done from {list}", hi: "यह {list} से किया गया", hinglish: "yeh {list} se kiya gaya" },
          notin: { en: "it was not done from {list}", hi: "यह {list} से नहीं किया गया", hinglish: "yeh {list} se nahi kiya gaya" },
        },
      },
      {
        id: "WHEN",
        label: { en: "When", hi: "कब", hinglish: "Kab" },
        candidates: [
          { id: "t20", name: { en: "8 PM", hi: "रात 8 बजे", hinglish: "raat 8 baje" } },
          { id: "t21", name: { en: "9 PM", hi: "रात 9 बजे", hinglish: "raat 9 baje" } },
          { id: "t22", name: { en: "10 PM", hi: "रात 10 बजे", hinglish: "raat 10 baje" } },
          { id: "t23", name: { en: "11 PM", hi: "रात 11 बजे", hinglish: "raat 11 baje" } },
          { id: "t00", name: { en: "midnight", hi: "आधी रात", hinglish: "aadhi raat" } },
          { id: "t01", name: { en: "1 AM", hi: "रात 1 बजे", hinglish: "raat 1 baje" } },
        ],
        clause: {
          in: { en: "the clock was stopped at {list}", hi: "घड़ी {list} रोकी गई", hinglish: "ghadi {list} roki gayi" },
          notin: { en: "the clock was not stopped at {list}", hi: "घड़ी {list} नहीं रोकी गई", hinglish: "ghadi {list} nahi roki gayi" },
        },
      },
      {
        id: "HOW",
        label: { en: "How", hi: "कैसे", hinglish: "Kaise" },
        candidates: [
          { id: "jammed_gear", name: { en: "a jammed gear", hi: "अटका हुआ गियर", hinglish: "atka hua gear" } },
          { id: "cut_rope", name: { en: "a cut weight rope", hi: "कटी हुई वज़न की रस्सी", hinglish: "kati hui wazan ki rassi" } },
          { id: "pulled_fuse", name: { en: "a pulled fuse", hi: "निकाला गया फ़्यूज़", hinglish: "nikaala gaya fuse" } },
        ],
        clause: {
          in: { en: "it was stopped with {list}", hi: "उसे {list} से रोका गया", hinglish: "use {list} se roka gaya" },
          notin: { en: "it was not stopped with {list}", hi: "उसे {list} से नहीं रोका गया", hinglish: "use {list} se nahi roka gaya" },
        },
      },
    ],
    kinds: [
      { id: "document", lead: { en: "From the tower keeper's logbook:", hi: "घंटाघर के रखवाले की लॉगबुक से:", hinglish: "Tower keeper ki logbook se:" }, spawnTags: ["office_desk", "container_interior"] },
      { id: "phone", lead: { en: "From a phone left on the stairs:", hi: "सीढ़ियों पर छूटे फ़ोन से:", hinglish: "Seedhiyon par chhoote phone se:" }, spawnTags: ["street_bench", "container_interior"] },
      { id: "key", lead: { en: "From the tower key ring and its tags:", hi: "घंटाघर की चाबियों के गुच्छे और टैग से:", hinglish: "Tower ki chaabiyon ke guchhe aur tags se:" }, spawnTags: ["locker", "office_desk"] },
      { id: "footage", lead: { en: "From a shop's security camera:", hi: "एक दुकान के सिक्योरिटी कैमरे से:", hinglish: "Ek dukaan ke security camera se:" }, spawnTags: ["camera_box"] },
      { id: "witness", lead: { en: "From a boatman's note:", hi: "एक नाविक के नोट से:", hinglish: "Ek naavik ke note se:" }, spawnTags: ["tea_stall", "street_bench"] },
    ],
    herrings: [
      { kind: "document", text: { en: "The tower's last oiling was written down three weeks ago.", hi: "घंटाघर में आखिरी बार तेल तीन हफ़्ते पहले डाला गया था।", hinglish: "Tower mein aakhri baar oil teen hafte pehle daala gaya tha." } },
      { kind: "witness", text: { en: "Pigeons in the tower were restless all evening.", hi: "घंटाघर के कबूतर पूरी शाम बेचैन रहे।", hinglish: "Tower ke kabootar poori shaam bechain rahe." } },
      { kind: "footage", text: { en: "A delivery scooter circled the square twice looking for an address.", hi: "एक डिलीवरी स्कूटर पता ढूँढते हुए चौक के दो चक्कर लगा गया।", hinglish: "Ek delivery scooter address dhoondhte hue chowk ke do chakkar laga gaya." } },
    ],
  };
}
