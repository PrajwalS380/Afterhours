// Season template: The Tidewater Affair (SYS-W13). Fictional people, places and groups in Kalapur.
// 6 × 5 × 6 × 5 = 900 possible answers; 16 real clues in four tiers + up to 2 red herrings.

function mysSeasonTidewater(): MysSeasonTemplate {
  const t = (en: string, hi: string, hinglish: string): MysText => ({ en: en, hi: hi, hinglish: hinglish });
  return {
    id: "tidewater",
    version: 1,
    title: t("The Tidewater Affair", "टाइडवॉटर मामला", "Tidewater ka Maamla"),
    story: t(
      "The night the harbour lights went out, the Tidewater trust's deeds to the old docks vanished. Somebody in Kalapur knows who, how, where and why.",
      "जिस रात बंदरगाह की बत्तियाँ बुझीं, टाइडवॉटर ट्रस्ट के पुराने डॉक्स के कागज़ गायब हो गए। कालापुर में कोई जानता है — किसने, कैसे, कहाँ और क्यों।",
      "Jis raat harbour ki lights band hui, Tidewater trust ke purane docks ke kaagaz gayab ho gaye. Kalapur mein koi jaanta hai — kisne, kaise, kahan aur kyun."),
    minClues: 6,
    realClues: 16,
    maxHerrings: 2,
    weeks: 8,
    hintsFromWeek: 6,
    tiers: { street: 4, district: 4, perFaction: 2, final: 2 },
    factions: [
      { id: "syndicate", name: t("the Syndicate", "सिंडिकेट", "Syndicate") },
      { id: "dockers", name: t("the Dockers' Union", "डॉकर्स यूनियन", "Dockers' Union") },
      { id: "police", name: t("the Harbour Police", "हार्बर पुलिस", "Harbour Police") },
    ],
    vaults: ["salt_godown", "clock_relay", "customs_shed"],
    slots: [
      {
        id: "WHO", label: t("Who", "किसने", "Kisne"),
        candidates: [
          { id: "lalit", name: t("Lalit Varde", "ललित वर्दे", "Lalit Varde") },
          { id: "meera", name: t("Meera Kothari", "मीरा कोठारी", "Meera Kothari") },
          { id: "anton", name: t("Anton Fernandes", "एंटन फ़र्नांडिस", "Anton Fernandes") },
          { id: "zoya", name: t("Zoya Qureshi", "ज़ोया क़ुरैशी", "Zoya Qureshi") },
          { id: "bhola", name: t("Bhola Tandel", "भोला तांडेल", "Bhola Tandel") },
          { id: "rukmini", name: t("Rukmini Shetty", "रुक्मिणी शेट्टी", "Rukmini Shetty") },
        ],
        clause: {
          in: t("the deeds were taken by {list}", "कागज़ {list} ने लिए", "kaagaz {list} ne liye"),
          notin: t("the deeds were not taken by {list}", "कागज़ {list} ने नहीं लिए", "kaagaz {list} ne nahi liye"),
        },
      },
      {
        id: "HOW", label: t("How", "कैसे", "Kaise"),
        candidates: [
          { id: "seal", name: t("a forged customs seal", "नकली कस्टम्स मुहर", "nakli customs mohar") },
          { id: "crane", name: t("a bribed crane operator", "रिश्वत लेने वाला क्रेन ऑपरेटर", "rishwat wala crane operator") },
          { id: "manifest", name: t("a false ferry manifest", "झूठी फ़ेरी सूची", "jhoothi ferry list") },
          { id: "key", name: t("a copied vault key", "वॉल्ट की नकली चाबी", "vault ki nakli chaabi") },
          { id: "fire", name: t("a staged harbour fire", "बंदरगाह पर रचाई गई आग", "harbour par rachaayi gayi aag") },
        ],
        clause: {
          in: t("it was done with {list}", "यह {list} से किया गया", "yeh {list} se kiya gaya"),
          notin: t("it was not done with {list}", "यह {list} से नहीं किया गया", "yeh {list} se nahi kiya gaya"),
        },
      },
      {
        id: "WHERE", label: t("Where", "कहाँ", "Kahan"),
        candidates: [
          { id: "godown", name: t("the Salt Godown", "नमक गोदाम", "namak godown") },
          { id: "relay", name: t("the clock tower relay room", "घंटाघर का रिले कमरा", "ghantaghar ka relay kamra") },
          { id: "cold_store", name: t("the Pier 4 cold store", "पियर 4 कोल्ड स्टोर", "Pier 4 cold store") },
          { id: "ferry_office", name: t("the ferry office", "फ़ेरी दफ़्तर", "ferry daftar") },
          { id: "union_cellar", name: t("the tea-stall union cellar", "चाय यूनियन का तहख़ाना", "chai union ka tehkhana") },
          { id: "signal_hut", name: t("the rail bridge signal hut", "रेल पुल की सिग्नल झोंपड़ी", "rail pul ki signal jhopdi") },
        ],
        clause: {
          in: t("it happened at {list}", "यह {list} में हुआ", "yeh {list} mein hua"),
          notin: t("it did not happen at {list}", "यह {list} में नहीं हुआ", "yeh {list} mein nahi hua"),
        },
      },
      {
        id: "WHY", label: t("Why", "क्यों", "Kyun"),
        candidates: [
          { id: "debt", name: t("to bury an old debt", "पुराना कर्ज़ छिपाने के लिए", "purana karz chhupane ke liye") },
          { id: "sibling", name: t("to protect a sibling", "भाई-बहन को बचाने के लिए", "bhai-behen ko bachane ke liye") },
          { id: "union", name: t("to take over the union", "यूनियन पर क़ब्ज़े के लिए", "union par kabze ke liye") },
          { id: "revenge", name: t("revenge for an old fire", "पुरानी आग का बदला", "purani aag ka badla") },
          { id: "land", name: t("to sell the harbour land", "बंदरगाह की ज़मीन बेचने के लिए", "harbour ki zameen bechne ke liye") },
        ],
        clause: {
          in: t("the reason was {list}", "वजह {list} थी", "wajah {list} thi"),
          notin: t("the reason was not {list}", "वजह {list} नहीं थी", "wajah {list} nahi thi"),
        },
      },
    ],
    kinds: [
      { id: "document", lead: t("From a water-stained ledger page:", "पानी से भीगे बही के पन्ने से:", "Paani se bheege ledger page se:"), spawnTags: ["docks", "old_port"] },
      { id: "phone", lead: t("From a burner phone's messages:", "एक बर्नर फ़ोन के मैसेज से:", "Ek burner phone ke messages se:"), spawnTags: ["market", "harbour"] },
      { id: "key", lead: t("Scratched on a brass key tag:", "पीतल की चाबी के टैग पर खुरचा हुआ:", "Peetal ki chaabi ke tag par khurcha hua:"), spawnTags: ["docks", "harbour"] },
      { id: "footage", lead: t("From a grainy CCTV still:", "धुंधली सीसीटीवी तस्वीर से:", "Dhundhli CCTV photo se:"), spawnTags: ["old_port", "market"] },
      { id: "witness", lead: t("A night-shift witness says:", "रात की शिफ़्ट का एक गवाह कहता है:", "Raat ki shift ka ek gawah kehta hai:"), spawnTags: ["market", "docks"] },
    ],
    herrings: [
      { kind: "witness", text: t("The harbour lights flickered twice before they went out.", "बत्तियाँ बुझने से पहले दो बार टिमटिमाईं।", "Lights band hone se pehle do baar timtimaayi.") },
      { kind: "document", text: t("Someone paid the night watchman's tea bill in advance.", "किसी ने चौकीदार का चाय का बिल पहले ही चुका दिया।", "Kisi ne chowkidaar ka chai ka bill pehle hi chuka diya.") },
      { kind: "phone", text: t("A message just says: 'tide is late'.", "एक मैसेज में बस लिखा है: 'ज्वार देर से है'।", "Ek message mein bas likha hai: 'tide late hai'.") },
    ],
  };
}
