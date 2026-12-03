// Server messages in English, Hindi and Hinglish (Agent B task B-30, Stage 5 groundwork). Decision D-140.
//
//   language_get              → {lang}
//   language_set {lang}       → {ok, lang}        "en" (default) | "hi" (Hindi) | "hinglish"
//
// Every player-facing refusal goes through socError (common.ts), which looks the English text up here and answers in
// the player's language. The language comes from the session variable `lang` (if the app sends one at sign-in), else
// from language_set. Anything not in the table, and every admin-only message, stays in English (the fallback).
// Messages with a number keep it: their templates use {n}. Native-speaker review is an owner question.
//
// How the language is known: player RPCs start with socMe(ctx, nk) (instead of requireUser) which notes who is
// asking for this request. The note is used for 5 seconds at most, so a reused runtime never applies one player's
// language to another request for long; an unknown language falls back to English.

const SOC_LANGS = ["en", "hi", "hinglish"];

let socLangNow: { nk: nkruntime.Nakama; user: string; vars: { [key: string]: string }; env: { [key: string]: string }; at: number; lang?: string } | null = null;

function socMe(ctx: nkruntime.Context, nk: nkruntime.Nakama): string {
  socLangNow = { nk: nk, user: String(ctx.userId || ""), vars: (ctx as any).vars || {}, env: (ctx as any).env || {}, at: Date.now() };
  return requireUser(ctx);
}

function socLang(): string {
  const n = socLangNow;
  if (!n || Date.now() - n.at > 5000) {
    return "en";
  }
  if (n.lang) {
    return n.lang;
  }
  let lang = String(n.vars.lang || "");
  if (SOC_LANGS.indexOf(lang) < 0 && n.user !== "") {
    try {
      lang = String(socRead(n.nk, n.user, "settings").lang || "");
    } catch (e) {
      lang = "";
    }
  }
  n.lang = SOC_LANGS.indexOf(lang) >= 0 ? lang : "en";
  return n.lang;
}

// [English, Hindi, Hinglish]. {n} = a number or date kept from the English text.
const SOC_MESSAGES: string[][] = [
  ["A crew already has that name.", "इस नाम की क्रू पहले से है।", "Is naam ki crew pehle se hai."],
  ["Already claimed today. Come back tomorrow.", "आज का इनाम ले चुके हो। कल फिर आना।", "Aaj ka reward le liya. Kal phir aana."],
  ["Already claimed.", "पहले ही ले चुके हो।", "Pehle hi le liya hai."],
  ["Already in your crew.", "पहले से तुम्हारी क्रू में है।", "Pehle se tumhari crew mein hai."],
  ["Already in your party.", "पहले से तुम्हारी पार्टी में है।", "Pehle se tumhari party mein hai."],
  ["Busy right now. Try again.", "अभी व्यस्त है। फिर से कोशिश करो।", "Abhi busy hai. Phir try karo."],
  ["Change your username in the game.", "यूज़रनेम गेम के अंदर ही बदलो।", "Username game ke andar hi badlo."],
  ["Confirm your age and accept the terms first.", "पहले अपनी उम्र कन्फ़र्म करो और शर्तें मानो।", "Pehle apni age confirm karo aur terms accept karo."],
  ["Connection list is full.", "कनेक्शन लिस्ट भर गई है।", "Connection list full ho gayi hai."],
  ["Couldn't finish the purchase. Your coins were returned.", "ख़रीदारी पूरी नहीं हुई। तुम्हारे कॉइन वापस कर दिए गए।", "Purchase poori nahi hui. Tumhare coins wapas kar diye."],
  ["Date connections come later.", "डेट कनेक्शन बाद में आएँगे।", "Date connections baad mein aayenge."],
  ["Date not found.", "डेट नहीं मिली।", "Date nahi mili."],
  ["Dates aren't available for you right now.", "अभी तुम्हारे लिए डेट्स उपलब्ध नहीं हैं।", "Abhi tumhare liye dates available nahi hain."],
  ["Dates open at Trust Level {n}. Check Trust in your profile to see how.", "डेट्स ट्रस्ट लेवल {n} पर खुलती हैं। कैसे, ये प्रोफ़ाइल में ट्रस्ट में देखो।", "Dates Trust Level {n} pe khulti hain. Kaise, ye profile mein Trust mein dekho."],
  ["Dating isn't available for you right now.", "अभी तुम्हारे लिए डेटिंग उपलब्ध नहीं है।", "Abhi tumhare liye dating available nahi hai."],
  ["Describe it in 1 to 30 characters.", "1 से 30 अक्षरों में बताओ।", "1 se 30 characters mein batao."],
  ["Describe the problem in 10 to 2,000 characters.", "समस्या 10 से 2,000 अक्षरों में बताओ।", "Problem 10 se 2,000 characters mein batao."],
  ["Enter a phone number with 10 to 15 digits.", "10 से 15 अंकों का फ़ोन नंबर डालो।", "10 se 15 digits ka phone number daalo."],
  ["Google sign-in isn't switched on yet.", "Google साइन-इन अभी चालू नहीं है।", "Google sign-in abhi on nahi hai."],
  ["Leave your crew first.", "पहले अपनी क्रू छोड़ो।", "Pehle apni crew chhodo."],
  ["Matchmaking is paused on your account. See your account notices.", "तुम्हारे अकाउंट पर मैचमेकिंग रुकी है। अकाउंट नोटिस देखो।", "Tumhare account pe matchmaking ruki hai. Account notices dekho."],
  ["Meeting new people isn't available for you right now.", "अभी तुम्हारे लिए नए लोगों से मिलना उपलब्ध नहीं है।", "Abhi tumhare liye naye logon se milna available nahi hai."],
  ["Messages can be 1 to {n} characters.", "मैसेज 1 से {n} अक्षरों का हो सकता है।", "Message 1 se {n} characters ka ho sakta hai."],
  ["Messages can be up to {n} characters.", "मैसेज ज़्यादा से ज़्यादा {n} अक्षरों का हो सकता है।", "Message zyada se zyada {n} characters ka ho sakta hai."],
  ["No other challenge is available.", "कोई और चैलेंज उपलब्ध नहीं है।", "Koi aur challenge available nahi hai."],
  ["Not allowed.", "इसकी अनुमति नहीं है।", "Iski permission nahi hai."],
  ["Not enough coins.", "कॉइन कम हैं।", "Coins kam hain."],
  ["Not finished yet.", "अभी पूरा नहीं हुआ।", "Abhi poora nahi hua."],
  ["Not found.", "नहीं मिला।", "Nahi mila."],
  ["Nothing to mark as read.", "पढ़ा हुआ करने के लिए कुछ नहीं है।", "Read mark karne ke liye kuch nahi hai."],
  ["Numbers can be shared only at reveal level 5.", "नंबर सिर्फ़ रिवील लेवल 5 पर शेयर हो सकते हैं।", "Number sirf reveal level 5 pe share ho sakte hain."],
  ["Once shared, your number can't be taken back. Confirm to continue.", "एक बार शेयर करने के बाद नंबर वापस नहीं लिया जा सकता। आगे बढ़ने के लिए कन्फ़र्म करो।", "Ek baar share karne ke baad number wapas nahi liya ja sakta. Aage badhne ke liye confirm karo."],
  ["Only the crew leader and officers can do that.", "ये सिर्फ़ क्रू लीडर और ऑफ़िसर कर सकते हैं।", "Ye sirf crew leader aur officers kar sakte hain."],
  ["Only the crew leader can do that.", "ये सिर्फ़ क्रू लीडर कर सकता है।", "Ye sirf crew leader kar sakta hai."],
  ["Only your connections.", "सिर्फ़ तुम्हारे कनेक्शन।", "Sirf tumhare connections."],
  ["Open to dating needs selfie verification, which is coming soon.", "डेटिंग के लिए सेल्फ़ी वेरिफ़िकेशन चाहिए, जो जल्द आ रहा है।", "Dating ke liye selfie verification chahiye, jo jaldi aa raha hai."],
  ["Open to dating opens at Trust Level {n}.", "डेटिंग ट्रस्ट लेवल {n} पर खुलती है।", "Dating Trust Level {n} pe khulti hai."],
  ["Open to meet new friends opens at Trust Level {n}.", "नए दोस्तों से मिलना ट्रस्ट लेवल {n} पर खुलता है।", "Naye doston se milna Trust Level {n} pe khulta hai."],
  ["Pick Friends or Dating.", "Friends या Dating चुनो।", "Friends ya Dating choose karo."],
  ["Pick Just Play, Friends or Dating.", "Just Play, Friends या Dating चुनो।", "Just Play, Friends ya Dating choose karo."],
  ["Pick a level from 1 to 5.", "1 से 5 तक लेवल चुनो।", "1 se 5 tak level choose karo."],
  ["It's their turn to pick the next card.", "अगला कार्ड चुनने की बारी उनकी है।", "Agla card choose karne ki baari unki hai."],
  ["Pick one of the answers.", "कोई एक जवाब चुनो।", "Koi ek answer choose karo."],
  ["This date has ended.", "ये डेट ख़त्म हो गई।", "Ye date khatam ho gayi."],
  ["Call not found.", "कॉल नहीं मिली।", "Call nahi mili."],
  ["Calls open at Reveal Level 2 with a connection.", "कॉल किसी कनेक्शन के साथ रिवील लेवल 2 पर खुलती हैं।", "Calls kisi connection ke saath Reveal Level 2 pe khulti hain."],
  ["The call couldn't start. Try again.", "कॉल शुरू नहीं हो पाई। फिर से कोशिश करो।", "Call start nahi ho payi. Phir try karo."],
  ["They can't take a call right now.", "वो अभी कॉल नहीं ले सकते।", "Wo abhi call nahi le sakte."],
  ["This call has ended.", "ये कॉल ख़त्म हो गई।", "Ye call khatam ho gayi."],
  ["Too many calls. Wait a little.", "बहुत सारी कॉल। थोड़ा रुको।", "Bahut saari calls. Thoda ruko."],
  ["You're already in a call.", "तुम पहले से एक कॉल में हो।", "Tum pehle se ek call mein ho."],
  ["Pick a member and a role (officer or member).", "एक सदस्य और रोल (officer या member) चुनो।", "Ek member aur role (officer ya member) choose karo."],
  ["Pick a member of your crew.", "अपनी क्रू का कोई सदस्य चुनो।", "Apni crew ka koi member choose karo."],
  ["Pick a region.", "एक इलाका चुनो।", "Ek region choose karo."],
  ["Pick a report reason.", "रिपोर्ट की वजह चुनो।", "Report ki wajah choose karo."],
  ["Pick a time within the next 30 days, or 0 for until you turn it off.", "अगले 30 दिनों में कोई समय चुनो, या 0 जब तक तुम बंद न करो।", "Agle 30 din mein koi time choose karo, ya 0 jab tak tum off na karo."],
  ["Pick a time within the next 7 days.", "अगले 7 दिनों में कोई समय चुनो।", "Agle 7 din mein koi time choose karo."],
  ["Pick a username first.", "पहले यूज़रनेम चुनो।", "Pehle username choose karo."],
  ["Pick a vouch.", "एक वाउच चुनो।", "Ek vouch choose karo."],
  ["Pick one of the emotes.", "कोई एक इमोट चुनो।", "Koi ek emote choose karo."],
  ["Pick one of the options for gender.", "जेंडर के लिए कोई एक विकल्प चुनो।", "Gender ke liye koi ek option choose karo."],
  ["Pick up to 5 vibe tags.", "ज़्यादा से ज़्यादा 5 वाइब टैग चुनो।", "Zyada se zyada 5 vibe tags choose karo."],
  ["Pick what your complaint is about.", "बताओ शिकायत किस बारे में है।", "Batao complaint kis baare mein hai."],
  ["Pick who you're interested in.", "चुनो तुम्हारी दिलचस्पी किसमें है।", "Choose karo tumhara interest kis mein hai."],
  ["Please describe it another way.", "कृपया इसे किसी और तरह से लिखो।", "Please ise kisi aur tarah se likho."],
  ["Quiet hours need a start and an end that differ.", "क्वाइट आवर्स का शुरू और ख़त्म होने का समय अलग होना चाहिए।", "Quiet hours ka start aur end time alag hona chahiye."],
  ["Room not found.", "रूम नहीं मिला।", "Room nahi mila."],
  ["Slow down a little.", "थोड़ा धीरे।", "Thoda dheere."],
  ["Someone already has that name.", "ये नाम पहले से किसी का है।", "Ye naam pehle se kisi ka hai."],
  ["Start with a letter or number, and don't end with a dot or use two dots.", "अक्षर या नंबर से शुरू करो, और आख़िर में डॉट या दो डॉट साथ में मत लगाओ।", "Letter ya number se shuru karo, aur end mein dot ya do dots saath mein mat lagao."],
  ["Tell us why in a few words.", "कुछ शब्दों में वजह बताओ।", "Kuch words mein wajah batao."],
  ["That Google account is already used by another player.", "ये Google अकाउंट पहले से किसी और खिलाड़ी का है।", "Ye Google account pehle se kisi aur player ka hai."],
  ["That Google sign-in didn't work. Try again.", "Google साइन-इन नहीं हुआ। फिर से कोशिश करो।", "Google sign-in nahi hua. Phir try karo."],
  ["That challenge isn't yours right now.", "ये चैलेंज अभी तुम्हारा नहीं है।", "Ye challenge abhi tumhara nahi hai."],
  ["That code doesn't work. Check it with the friend who sent it.", "ये कोड काम नहीं कर रहा। जिस दोस्त ने भेजा, उससे चेक करो।", "Ye code kaam nahi kar raha. Jis dost ne bheja, usse check karo."],
  ["That date spot isn't open yet.", "ये डेट वाली जगह अभी खुली नहीं है।", "Ye date spot abhi khula nahi hai."],
  ["That event challenge isn't running.", "ये इवेंट चैलेंज अभी नहीं चल रहा।", "Ye event challenge abhi nahi chal raha."],
  ["That item isn't in the store.", "ये आइटम स्टोर में नहीं है।", "Ye item store mein nahi hai."],
  ["That name isn't allowed.", "ये नाम इस्तेमाल नहीं हो सकता।", "Ye naam allowed nahi hai."],
  ["That name isn't allowed. Pick another one.", "ये नाम इस्तेमाल नहीं हो सकता। कोई और चुनो।", "Ye naam allowed nahi hai. Koi aur choose karo."],
  ["That name isn't available.", "ये नाम उपलब्ध नहीं है।", "Ye naam available nahi hai."],
  ["That party is full now.", "वो पार्टी अब भर गई है।", "Wo party ab full ho gayi hai."],
  ["That player isn't here.", "वो खिलाड़ी यहाँ नहीं है।", "Wo player yahan nahi hai."],
  ["That's enough reactions for this room.", "इस रूम के लिए इतने रिएक्शन काफ़ी हैं।", "Is room ke liye itne reactions kaafi hain."],
  ["That's one of your own codes. Send it to a friend.", "ये तुम्हारा अपना कोड है। इसे किसी दोस्त को भेजो।", "Ye tumhara apna code hai. Ise kisi dost ko bhejo."],
  ["The age range doesn't work.", "ये उम्र की रेंज सही नहीं है।", "Ye age range sahi nahi hai."],
  ["They're not taking invites right now. Try again later.", "वो अभी इनवाइट नहीं ले रहे। बाद में कोशिश करो।", "Wo abhi invites nahi le rahe. Baad mein try karo."],
  ["This afterparty has ended.", "ये आफ़्टरपार्टी ख़त्म हो गई।", "Ye afterparty khatam ho gayi."],
  ["This afterparty is full.", "ये आफ़्टरपार्टी भर गई है।", "Ye afterparty full hai."],
  ["This crew doesn't exist any more.", "ये क्रू अब नहीं है।", "Ye crew ab nahi hai."],
  ["This crew is full.", "ये क्रू भर गई है।", "Ye crew full hai."],
  ["This invite has expired.", "ये इनवाइट ख़त्म हो गया।", "Ye invite expire ho gaya."],
  ["This player can't get new requests right now.", "ये खिलाड़ी अभी नई रिक्वेस्ट नहीं ले सकता।", "Ye player abhi nayi requests nahi le sakta."],
  ["This request has expired.", "ये रिक्वेस्ट ख़त्म हो गई।", "Ye request expire ho gayi."],
  ["To delete your account, confirm with DELETE.", "अकाउंट डिलीट करने के लिए DELETE लिखकर कन्फ़र्म करो।", "Account delete karne ke liye DELETE likh kar confirm karo."],
  ["Too many checks. Wait a little and try again.", "बहुत बार चेक किया। थोड़ा रुककर फिर कोशिश करो।", "Bahut baar check kiya. Thoda ruk kar phir try karo."],
  ["Too many invites. Wait a little.", "बहुत सारे इनवाइट। थोड़ा रुको।", "Bahut saare invites. Thoda ruko."],
  ["Too many tries today. Try again tomorrow.", "आज बहुत बार कोशिश हो गई। कल फिर करना।", "Aaj bahut baar try ho gaya. Kal phir karna."],
  ["Too many tries. Wait an hour and check the code with your friend.", "बहुत बार कोशिश हो गई। एक घंटा रुको और दोस्त से कोड चेक करो।", "Bahut baar try ho gaya. Ek ghanta ruko aur dost se code check karo."],
  ["Too many tries. Wait an hour and try again.", "बहुत बार कोशिश हो गई। एक घंटा रुककर फिर करो।", "Bahut baar try ho gaya. Ek ghanta ruk kar phir karo."],
  ["Turn on Open to dating first.", "पहले Open to dating चालू करो।", "Pehle Open to dating on karo."],
  ["Turn on Open to meet new friends to see who else is.", "और कौन है ये देखने के लिए Open to meet चालू करो।", "Aur kaun hai ye dekhne ke liye Open to meet on karo."],
  ["Type a message.", "मैसेज लिखो।", "Message likho."],
  ["Unknown avatar.", "ये अवतार नहीं मिला।", "Ye avatar nahi mila."],
  ["Unknown player.", "ये खिलाड़ी नहीं मिला।", "Ye player nahi mila."],
  ["Use 3 to 16 characters.", "3 से 16 अक्षर इस्तेमाल करो।", "3 se 16 characters use karo."],
  ["Use 3 to 24 letters, numbers and single spaces.", "3 से 24 अक्षर, नंबर और एक-एक स्पेस इस्तेमाल करो।", "3 se 24 letters, numbers aur single spaces use karo."],
  ["Use a time like 22:00.", "22:00 जैसा समय लिखो।", "22:00 jaisa time likho."],
  ["Use at least one letter.", "कम से कम एक अक्षर इस्तेमाल करो।", "Kam se kam ek letter use karo."],
  ["Use only letters, numbers, _ and .", "सिर्फ़ अक्षर, नंबर, _ और . इस्तेमाल करो।", "Sirf letters, numbers, _ aur . use karo."],
  ["Use up to 20 letters.", "ज़्यादा से ज़्यादा 20 अक्षर इस्तेमाल करो।", "Zyada se zyada 20 letters use karo."],
  ["You already appealed this restriction.", "तुम इस रोक पर पहले ही अपील कर चुके हो।", "Tum is restriction pe pehle hi appeal kar chuke ho."],
  ["You already own this.", "ये पहले से तुम्हारा है।", "Ye pehle se tumhara hai."],
  ["You already vouched for this player in this match.", "इस मैच में तुम इस खिलाड़ी को पहले ही वाउच कर चुके हो।", "Is match mein tum is player ko pehle hi vouch kar chuke ho."],
  ["You both agreed already.", "तुम दोनों पहले ही मान चुके हो।", "Tum dono pehle hi agree kar chuke ho."],
  ["You both need to agree first.", "पहले तुम दोनों का मानना ज़रूरी है।", "Pehle tum dono ka agree karna zaroori hai."],
  ["You can change your username again on {n}.", "तुम {n} को फिर से यूज़रनेम बदल सकते हो।", "Tum {n} ko phir se username badal sakte ho."],
  ["You can download your data once a day.", "अपना डेटा दिन में एक बार डाउनलोड कर सकते हो।", "Apna data din mein ek baar download kar sakte ho."],
  ["You can invite your connections.", "तुम अपने कनेक्शन को इनवाइट कर सकते हो।", "Tum apne connections ko invite kar sakte ho."],
  ["You can only message your connections.", "तुम सिर्फ़ अपने कनेक्शन को मैसेज कर सकते हो।", "Tum sirf apne connections ko message kar sakte ho."],
  ["You can only play again with your last partner.", "दोबारा सिर्फ़ अपने पिछले पार्टनर के साथ खेल सकते हो।", "Dobara sirf apne pichhle partner ke saath khel sakte ho."],
  ["You can only swap a challenge you haven't started.", "सिर्फ़ वही चैलेंज बदल सकते हो जो शुरू नहीं किया।", "Sirf wahi challenge badal sakte ho jo shuru nahi kiya."],
  ["You can only vouch for players from a recent match.", "सिर्फ़ हाल के मैच के खिलाड़ियों को वाउच कर सकते हो।", "Sirf recent match ke players ko vouch kar sakte ho."],
  ["You can't ask again yet.", "अभी दोबारा नहीं पूछ सकते।", "Abhi dobara nahi pooch sakte."],
  ["You can't do this right now because of an account restriction. See your account notices.", "अकाउंट पर रोक की वजह से अभी ये नहीं कर सकते। अकाउंट नोटिस देखो।", "Account restriction ki wajah se abhi ye nahi kar sakte. Account notices dekho."],
  ["You can't invite this player to a date yet. Play a few more matches together.", "इस खिलाड़ी को अभी डेट पर इनवाइट नहीं कर सकते। साथ में कुछ और मैच खेलो।", "Is player ko abhi date pe invite nahi kar sakte. Saath mein kuch aur matches khelo."],
  ["You can't join this crew.", "तुम इस क्रू में नहीं जुड़ सकते।", "Tum is crew mein join nahi kar sakte."],
  ["You can't remove this member.", "तुम इस सदस्य को नहीं हटा सकते।", "Tum is member ko remove nahi kar sakte."],
  ["You can't send a request to this player.", "तुम इस खिलाड़ी को रिक्वेस्ट नहीं भेज सकते।", "Tum is player ko request nahi bhej sakte."],
  ["You can't send another request to this player yet.", "इस खिलाड़ी को अभी दूसरी रिक्वेस्ट नहीं भेज सकते।", "Is player ko abhi doosri request nahi bhej sakte."],
  ["You have a lot of requests waiting. Wait for some answers first.", "तुम्हारी बहुत सारी रिक्वेस्ट इंतज़ार में हैं। पहले कुछ जवाब आने दो।", "Tumhari bahut saari requests wait mein hain. Pehle kuch jawab aane do."],
  ["You left recent matches early, so you can queue again in {n} minute.", "तुमने हाल के मैच बीच में छोड़े, इसलिए {n} मिनट में फिर से क्यू कर सकते हो।", "Tumne recent matches beech mein chhode, isliye {n} minute mein phir se queue kar sakte ho."],
  ["You left recent matches early, so you can queue again in {n} minutes.", "तुमने हाल के मैच बीच में छोड़े, इसलिए {n} मिनट में फिर से क्यू कर सकते हो।", "Tumne recent matches beech mein chhode, isliye {n} minute mein phir se queue kar sakte ho."],
  ["You're already connected.", "तुम पहले से कनेक्टेड हो।", "Tum pehle se connected ho."],
  ["You're not in a crew.", "तुम किसी क्रू में नहीं हो।", "Tum kisi crew mein nahi ho."],
  ["You're not in a party.", "तुम किसी पार्टी में नहीं हो।", "Tum kisi party mein nahi ho."],
  ["You've already asked.", "तुम पहले ही पूछ चुके हो।", "Tum pehle hi pooch chuke ho."],
  ["You've already invited them. Wait for an answer.", "तुम उन्हें पहले ही इनवाइट कर चुके हो। जवाब का इंतज़ार करो।", "Tum unhe pehle hi invite kar chuke ho. Jawab ka wait karo."],
  ["You've already sent a request.", "तुम पहले ही रिक्वेस्ट भेज चुके हो।", "Tum pehle hi request bhej chuke ho."],
  ["You've given a lot of vouches today. Try again tomorrow.", "आज तुमने बहुत वाउच दिए। कल फिर करना।", "Aaj tumne bahut vouches diye. Kal phir karna."],
  ["You've looked at a lot of people this hour. Take a break and play a match.", "इस घंटे तुमने बहुत लोगों को देखा। थोड़ा ब्रेक लो और एक मैच खेलो।", "Is ghante tumne bahut logon ko dekha. Thoda break lo aur ek match khelo."],
  ["You've made a lot of crews today.", "आज तुमने बहुत क्रू बनाईं।", "Aaj tumne bahut crews banayi."],
  ["You've reached today's coin limit from challenges. Claim this one tomorrow.", "चैलेंज से आज की कॉइन लिमिट पूरी हो गई। ये वाला कल लेना।", "Challenges se aaj ki coin limit poori ho gayi. Ye wala kal lena."],
  ["You've sent 5 complaints today. We'll answer those first.", "आज तुमने 5 शिकायतें भेजीं। पहले हम उनका जवाब देंगे।", "Aaj tumne 5 complaints bheji. Pehle hum unka jawab denge."],
  ["You've sent a lot of crew invites today.", "आज तुमने बहुत क्रू इनवाइट भेजे।", "Aaj tumne bahut crew invites bheje."],
  ["You've sent a lot of invites today.", "आज तुमने बहुत इनवाइट भेजे।", "Aaj tumne bahut invites bheje."],
  ["You've sent a lot of messages today.", "आज तुमने बहुत मैसेज भेजे।", "Aaj tumne bahut messages bheje."],
  ["You've sent a lot of requests today. Try again tomorrow.", "आज तुमने बहुत रिक्वेस्ट भेजीं। कल फिर करना।", "Aaj tumne bahut requests bheji. Kal phir karna."],
  ["You've used this week's reroll.", "इस हफ़्ते का बदलाव इस्तेमाल हो चुका।", "Is hafte ka swap use ho chuka."],
  ["You've used today's reroll.", "आज का बदलाव इस्तेमाल हो चुका।", "Aaj ka swap use ho chuka."],
  ["Your party is full.", "तुम्हारी पार्टी भर गई है।", "Tumhari party full hai."],
  // H-4: the Lead's server functions (matchmaking, the 18+ gate, consent, block, mute and report).
  ["AFTERHOURS is for adults (18+). You can't try again for a while.", "AFTERHOURS सिर्फ़ बालिगों (18+) के लिए है। कुछ समय तक दोबारा कोशिश नहीं कर सकते।", "AFTERHOURS sirf adults (18+) ke liye hai. Kuch time tak dobara try nahi kar sakte."],
  ["Bad request.", "गलत अनुरोध।", "Galat request."],
  ["Enter your invite code first (closed beta).", "पहले अपना इनवाइट कोड डालो (क्लोज़्ड बीटा)।", "Pehle apna invite code daalo (closed beta)."],
  ["Everyone in your party must tap Ready first.", "पहले पार्टी में सबको Ready दबाना होगा।", "Pehle party mein sabko Ready dabana hoga."],
  ["Finding players…", "खिलाड़ी ढूँढ रहे हैं…", "Players dhoondh rahe hain…"],
  // SYS-M6: accusations
  ["No such case.", "ऐसा कोई केस नहीं है।", "Aisa koi case nahi hai."],
  ["You're not in a group for this case.", "आप इस केस के किसी ग्रुप में नहीं हैं।", "Aap is case ke kisi group mein nahi ho."],
  ["Pick one answer for every question.", "हर सवाल का एक जवाब चुनें।", "Har sawaal ka ek jawaab chuno."],
  ["Someone in your group just answered.", "आपके ग्रुप में किसी ने अभी जवाब दिया है।", "Aapke group mein kisi ne abhi jawaab diya hai."],
  ["Try again in {n} seconds.", "{n} सेकंड बाद फिर कोशिश करें।", "{n} second baad phir try karo."],
  ["Play another match before the next try.", "अगली कोशिश से पहले एक और मैच खेलें।", "Agli koshish se pehle ek aur match khelo."],
  ["Too many tries. Wait a minute.", "बहुत ज़्यादा कोशिशें। एक मिनट रुकें।", "Bahut zyada tries. Ek minute ruko."],
  ["Only a case your group solved can go in your Memory Book.", "सिर्फ़ आपके ग्रुप का सुलझाया हुआ केस ही आपकी मेमोरी बुक में जा सकता है।", "Sirf aapke group ka solve kiya hua case hi aapki Memory Book mein ja sakta hai."],
  // SYS-M5: evidence board
  ["Agree on the answer on your board first.", "पहले अपने बोर्ड पर जवाब पर सहमति बनाएँ।", "Pehle apne board par jawaab par agree karo."],
  ["Write something first.", "पहले कुछ लिखें।", "Pehle kuch likho."],
  ["That's too long.", "यह बहुत लंबा है।", "Yeh bahut lamba hai."],
  ["That note can't be posted.", "यह नोट नहीं लगाया जा सकता।", "Yeh note post nahi ho sakta."],
  ["This case is closed. The board is read-only now.", "यह केस बंद हो गया है। अब बोर्ड सिर्फ़ पढ़ा जा सकता है।", "Yeh case band ho gaya hai. Ab board sirf padha ja sakta hai."],
  ["Too many changes. Wait a moment.", "बहुत सारे बदलाव। थोड़ा रुकें।", "Bahut saare changes. Thoda ruko."],
  ["That clue isn't on your board.", "यह सुराग आपके बोर्ड पर नहीं है।", "Yeh clue aapke board par nahi hai."],
  ["The board is full. Remove something first.", "बोर्ड भर गया है। पहले कुछ हटाएँ।", "Board bhar gaya hai. Pehle kuch hatao."],
  ["You can only remove your own notes.", "आप सिर्फ़ अपने नोट हटा सकते हैं।", "Aap sirf apne notes hata sakte ho."],
  ["There's already an answer waiting for votes.", "एक जवाब पहले से वोट का इंतज़ार कर रहा है।", "Ek jawaab pehle se vote ka intezaar kar raha hai."],
  ["That vote has ended.", "वह वोट खत्म हो गया है।", "Woh vote khatam ho gaya hai."],
  // DR-005: street names
  ["This looks like a real full name. A street name keeps you private.", "यह किसी असली पूरे नाम जैसा लगता है। स्ट्रीट नेम आपको निजी रखता है।", "Yeh kisi asli poore naam jaisa lagta hai. Street name aapko private rakhta hai."],
  // DR-006: character record
  ["Bad appearance.", "गलत लुक सेटिंग।", "Galat look setting."],
  ["Only character settings can be saved, never a photo.", "सिर्फ़ कैरेक्टर की सेटिंग सेव होती है, फ़ोटो कभी नहीं।", "Sirf character ki settings save hoti hain, photo kabhi nahi."],
  ["Please update the app to save this look.", "यह लुक सेव करने के लिए ऐप अपडेट करें।", "Yeh look save karne ke liye app update karo."],
  ["You don't own that item.", "यह आइटम आपके पास नहीं है।", "Yeh item aapke paas nahi hai."],
  ["That item can't be used.", "यह आइटम इस्तेमाल नहीं हो सकता।", "Yeh item use nahi ho sakta."],
  ["You can change your face and hair again on {n}.", "आप अपना चेहरा और बाल {n} को फिर बदल सकते हैं।", "Aap apna chehra aur baal {n} ko phir badal sakte ho."],
  // DR-014: crew offers
  ["You can't send this player an offer.", "आप इस खिलाड़ी को ऑफ़र नहीं भेज सकते।", "Aap is player ko offer nahi bhej sakte."],
  ["Write a short pitch (up to 80 characters).", "छोटा सा पिच लिखें (80 अक्षर तक)।", "Chhota sa pitch likho (80 characters tak)."],
  ["That pitch can't be sent.", "यह पिच नहीं भेजा जा सकता।", "Yeh pitch bheja nahi ja sakta."],
  ["Your crew has sent a lot of offers today.", "आपके क्रू ने आज बहुत सारे ऑफ़र भेजे हैं।", "Aapke crew ne aaj bahut saare offers bheje hain."],
  ["This offer has expired.", "यह ऑफ़र खत्म हो गया है।", "Yeh offer khatam ho gaya hai."],
  ["This crew isn't available.", "यह क्रू उपलब्ध नहीं है।", "Yeh crew available nahi hai."],
  ["Finish your current trial first.", "पहले अपना मौजूदा ट्रायल पूरा करें।", "Pehle apna current trial poora karo."],
  ["There's no trial to decide.", "फ़ैसला करने के लिए कोई ट्रायल नहीं है।", "Decide karne ke liye koi trial nahi hai."],
  ["Decide after the trial job.", "ट्रायल जॉब के बाद फ़ैसला करें।", "Trial job ke baad decide karo."],
  // MM-004 / CON-002 / CON-003
  ["You can invite your connections, recent teammates, crewmates and people from your Afterparty.", "आप अपने कनेक्शन, हाल के साथियों, क्रू के साथियों और आफ़्टरपार्टी के लोगों को बुला सकते हैं।", "Aap apne connections, recent teammates, crewmates aur Afterparty ke logon ko invite kar sakte ho."],
  ["Pick who to send it to.", "चुनें कि किसे भेजना है।", "Choose karo kisko bhejna hai."],
  ["That's no longer waiting for you.", "यह अब आपका इंतज़ार नहीं कर रहा।", "Yeh ab aapka intezaar nahi kar raha."],
  ["The rematch vote has ended.", "रीमैच वोट खत्म हो गया है।", "Rematch vote khatam ho gaya hai."],
  // PRO-002 / PRO-008
  ["Keep your bio to 150 characters.", "अपना बायो 150 अक्षरों में रखें।", "Apna bio 150 characters mein rakho."],
  ["No phone numbers, links or handles in your bio.", "बायो में फ़ोन नंबर, लिंक या हैंडल नहीं।", "Bio mein phone number, link ya handle nahi."],
  ["That bio isn't allowed. Try different words.", "यह बायो इस्तेमाल नहीं हो सकता। दूसरे शब्द आज़माएँ।", "Yeh bio allowed nahi hai. Doosre words try karo."],
  ["Too many changes today. Try again tomorrow.", "आज बहुत सारे बदलाव हो गए। कल फिर कोशिश करें।", "Aaj bahut saare changes ho gaye. Kal phir try karo."],
  ["You don't own that frame.", "यह फ़्रेम आपके पास नहीं है।", "Yeh frame aapke paas nahi hai."],
  ["Pick up to 3 badges.", "ज़्यादा से ज़्यादा 3 बैज चुनें।", "Zyada se zyada 3 badges chuno."],
  ["You haven't earned that badge.", "आपने यह बैज नहीं कमाया है।", "Aapne yeh badge nahi kamaya hai."],
  // DR-077 / DR-078: partners
  ["You can't ask this player to be your partner yet.", "आप अभी इस खिलाड़ी को पार्टनर बनने के लिए नहीं कह सकते।", "Aap abhi is player ko partner banne ke liye nahi keh sakte."],
  ["You've sent a lot of partner requests today.", "आपने आज बहुत सारी पार्टनर रिक्वेस्ट भेजी हैं।", "Aapne aaj bahut saari partner requests bheji hain."],
  ["This request has expired.", "यह रिक्वेस्ट खत्म हो गई है।", "Yeh request khatam ho gayi hai."],
  ["You don't have a partner.", "आपका कोई पार्टनर नहीं है।", "Aapka koi partner nahi hai."],
  ["Only the owner can take an item out.", "सिर्फ़ मालिक ही आइटम निकाल सकता है।", "Sirf owner hi item nikaal sakta hai."],
  ["That request has expired.", "वह रिक्वेस्ट खत्म हो गई है।", "Woh request khatam ho gayi hai."],
  // SYS-W1: World service
  ["No such World.", "ऐसी कोई वर्ल्ड नहीं है।", "Aisi koi World nahi hai."],
  ["You already have a character in this World.", "इस वर्ल्ड में आपका पहले से एक कैरेक्टर है।", "Is World mein aapka pehle se ek character hai."],
  ["You don't have a character in this World.", "इस वर्ल्ड में आपका कोई कैरेक्टर नहीं है।", "Is World mein aapka koi character nahi hai."],
  ["Build your look first.", "पहले अपना लुक बनाएँ।", "Pehle apna look banao."],
  // DR-050: night clock
  ["The Last Run starts at 3:00.", "लास्ट रन 3:00 बजे शुरू होता है।", "Last Run 3:00 baje shuru hota hai."],
  ["You need a cache key.", "आपको कैश की चाबी चाहिए।", "Aapko cache ki chaabi chahiye."],
  ["Someone got there first.", "कोई पहले पहुँच गया।", "Koi pehle pahunch gaya."],
  ["Your crew has opened 2 caches tonight.", "आपके क्रू ने आज रात 2 कैश खोल लिए हैं।", "Aapke crew ne aaj raat 2 cache khol liye hain."],
  ["That night isn't over yet.", "वह रात अभी खत्म नहीं हुई है।", "Woh raat abhi khatam nahi hui hai."],
  ["Not enough money.", "पर्याप्त पैसे नहीं हैं।", "Kaafi paise nahi hain."],
  ["Finish your current job first.", "पहले अपना मौजूदा काम पूरा करें।", "Pehle apna current job poora karo."],
  ["You can switch lives again next night.", "आप अगली रात फिर लाइफ़ बदल सकते हैं।", "Aap agli raat phir life badal sakte ho."],
  ["Pick a life first.", "पहले एक लाइफ़ चुनें।", "Pehle ek life chuno."],
  ["That's not enough for this officer.", "इस अफ़सर के लिए यह काफ़ी नहीं है।", "Is officer ke liye yeh kaafi nahi hai."],
  ["You can't place a bounty on this player.", "आप इस खिलाड़ी पर इनाम नहीं रख सकते।", "Aap is player par bounty nahi rakh sakte."],
  ["You've placed a lot of bounties today.", "आपने आज बहुत सारे इनाम रखे हैं।", "Aapne aaj bahut saari bounties rakhi hain."],
  ["The crew bank doesn't have that much.", "क्रू बैंक में इतना पैसा नहीं है।", "Crew bank mein itna paisa nahi hai."],
  ["Your withdrawals from the crew bank are frozen by your officers.", "आपके ऑफ़िसरों ने क्रू बैंक से आपकी निकासी रोक दी है।", "Aapke officers ne crew bank se aapki nikaasi rok di hai."],
  ["That's over your daily limit for the crew bank.", "यह क्रू बैंक की आपकी रोज़ की सीमा से ज़्यादा है।", "Yeh crew bank ki aapki roz ki limit se zyada hai."],
  ["A second officer has to approve this.", "इसे किसी दूसरे ऑफ़िसर को मंज़ूर करना होगा।", "Ise kisi doosre officer ko manzoor karna hoga."],
  ["Your crew already has this.", "आपके क्रू के पास यह पहले से है।", "Aapke crew ke paas yeh pehle se hai."],
  ["You already live in a World. Moving has its own rules.", "आप पहले से एक वर्ल्ड में रहते हैं। जगह बदलने के अपने नियम हैं।", "Aap pehle se ek World mein rehte ho. Shift karne ke apne rules hain."],
  ["You can move to another World once every {n} days.", "आप हर {n} दिन में एक बार दूसरे वर्ल्ड में जा सकते हैं।", "Aap har {n} din mein ek baar doosre World mein ja sakte ho."],
  ["You can't move during a job, a crew trial or a war.", "जॉब, क्रू ट्रायल या जंग के दौरान आप जगह नहीं बदल सकते।", "Job, crew trial ya war ke dauraan aap shift nahi kar sakte."],
  ["Open the final vault first.", "पहले आख़िरी तिजोरी खोलो।", "Pehle aakhri tijori kholo."],
  ["Your crew already solved it.", "आपका क्रू इसे पहले ही सुलझा चुका है।", "Aapka crew ise pehle hi suljha chuka hai."],
  ["Your crew has used this week's accusations.", "आपके क्रू ने इस हफ़्ते के आरोप इस्तेमाल कर लिए हैं।", "Aapke crew ne is hafte ke accusations use kar liye hain."],
  ["Your crew has to wait before accusing again.", "आपके क्रू को फिर से आरोप लगाने से पहले रुकना होगा।", "Aapke crew ko phir se accuse karne se pehle rukna hoga."],
  ["Your crew already named its street.", "आपका क्रू अपनी गली का नाम रख चुका है।", "Aapka crew apni gali ka naam rakh chuka hai."],
  ["That street name can't be used.", "यह गली का नाम इस्तेमाल नहीं हो सकता।", "Yeh gali ka naam use nahi ho sakta."],
  ["You can't declare war on this crew right now.", "आप अभी इस क्रू से जंग नहीं छेड़ सकते।", "Aap abhi is crew se jung nahi chhed sakte."],
  ["There's nothing in the city that backs up that cause.", "शहर में ऐसा कुछ नहीं है जो इस वजह को सही ठहराए।", "Shehar mein aisa kuch nahi hai jo is wajah ko sahi thehraye."],
  ["That apology can't be used.", "यह माफ़ीनामा इस्तेमाल नहीं हो सकता।", "Yeh maafinama use nahi ho sakta."],
  ["This war isn't open for talks.", "यह जंग अभी बातचीत के लिए खुली नहीं है।", "Yeh jung abhi baatcheet ke liye khuli nahi hai."],
  ["These terms can't be carried out any more.", "ये शर्तें अब पूरी नहीं की जा सकतीं।", "Yeh shartein ab poori nahi ki ja saktin."],
  ["City protection isn't available for this war.", "इस जंग के लिए शहर की सुरक्षा उपलब्ध नहीं है।", "Is jung ke liye shehar ki suraksha available nahi hai."],
  ["That crew can't join this side.", "वह क्रू इस तरफ़ नहीं जुड़ सकता।", "Woh crew is side mein nahi jud sakta."],
  ["This contract isn't open.", "यह कॉन्ट्रैक्ट खुला नहीं है।", "Yeh contract khula nahi hai."],
  ["Your crew is in this war.", "आपका क्रू इस जंग में है।", "Aapka crew is jung mein hai."],
  ["You're already on this side.", "आप पहले से इस तरफ़ हैं।", "Aap pehle se is side par ho."],
  ["You're on the other side. Switching has its own rules.", "आप दूसरी तरफ़ हैं। तरफ़ बदलने के अपने नियम हैं।", "Aap doosri side par ho. Side badalne ke apne rules hain."],
  ["This contract isn't available.", "यह कॉन्ट्रैक्ट उपलब्ध नहीं है।", "Yeh contract available nahi hai."],
  ["This side has enough mercenaries.", "इस तरफ़ काफ़ी भाड़े के लड़ाके हैं।", "Is side par kaafi mercenaries hain."],
  ["This contract is full.", "यह कॉन्ट्रैक्ट भर गया है।", "Yeh contract bhar gaya hai."],
  ["You can't switch sides during a match.", "मैच के दौरान आप तरफ़ नहीं बदल सकते।", "Match ke dauraan aap side nahi badal sakte."],
  ["You've already switched sides in this war.", "आप इस जंग में पहले ही तरफ़ बदल चुके हैं।", "Aap is jung mein pehle hi side badal chuke ho."],
  ["That case isn't yours.", "यह केस आपका नहीं है।", "Yeh case aapka nahi hai."],
  ["Only a judge can do that.", "यह सिर्फ़ जज कर सकता है।", "Yeh sirf judge kar sakta hai."],
  ["This case isn't strong enough for a trial yet.", "यह केस अभी मुक़दमे के लिए काफ़ी मज़बूत नहीं है।", "Yeh case abhi trial ke liye kaafi mazboot nahi hai."],
  ["No such trial.", "ऐसा कोई मुक़दमा नहीं है।", "Aisa koi trial nahi hai."],
  ["This trial isn't running.", "यह मुक़दमा अभी नहीं चल रहा।", "Yeh trial abhi nahi chal raha."],
  ["You're not part of this trial.", "आप इस मुक़दमे का हिस्सा नहीं हैं।", "Aap is trial ka hissa nahi ho."],
  ["You can't speak right now.", "आप अभी नहीं बोल सकते।", "Aap abhi nahi bol sakte."],
  ["For real-world problems, use Report. Trials are about the game.", "असली दुनिया की समस्याओं के लिए रिपोर्ट करें। मुक़दमे खेल के बारे में हैं।", "Real duniya ki problems ke liye Report karo. Trials game ke baare mein hain."],
  ["That can't be said here.", "यह यहाँ नहीं कहा जा सकता।", "Yeh yahan nahi kaha ja sakta."],
  ["You can't do that now.", "आप अभी यह नहीं कर सकते।", "Aap abhi yeh nahi kar sakte."],
  ["You're not on this jury.", "आप इस जूरी में नहीं हैं।", "Aap is jury mein nahi ho."],
  ["This case has already been appealed.", "इस केस की अपील पहले ही हो चुकी है।", "Is case ki appeal pehle hi ho chuki hai."],
  ["The time to appeal has passed.", "अपील का समय निकल गया।", "Appeal ka time nikal gaya."],
  ["An appeal needs new evidence.", "अपील के लिए नया सबूत चाहिए।", "Appeal ke liye naya saboot chahiye."],
  ["You're not serving a sentence.", "आप कोई सज़ा नहीं काट रहे।", "Aap koi saza nahi kaat rahe."],
  ["Bail isn't available for this case.", "इस केस में ज़मानत उपलब्ध नहीं है।", "Is case mein zamaanat available nahi hai."],
  ["You already own as many businesses as allowed.", "आपके पास पहले से जितने बिज़नेस हो सकते हैं, उतने हैं।", "Aapke paas pehle se jitne business ho sakte hain, utne hain."],
  ["Someone already owns this.", "इसका मालिक पहले से कोई है।", "Iska maalik pehle se koi hai."],
  ["That isn't your business.", "यह आपका बिज़नेस नहीं है।", "Yeh aapka business nahi hai."],
  ["This player isn't available.", "यह खिलाड़ी उपलब्ध नहीं है।", "Yeh player available nahi hai."],
  ["That's below the minimum pay for this role.", "यह इस काम की न्यूनतम तनख़्वाह से कम है।", "Yeh is role ki minimum pay se kam hai."],
  ["That offer isn't open.", "वह ऑफ़र खुला नहीं है।", "Woh offer khula nahi hai."],
  ["You're already on a shift.", "आप पहले से शिफ़्ट पर हैं।", "Aap pehle se shift par ho."],
  ["The owner can't pay this shift right now.", "मालिक अभी इस शिफ़्ट के पैसे नहीं दे सकता।", "Owner abhi is shift ke paise nahi de sakta."],
  ["That's over today's laundering limit for this business.", "यह इस बिज़नेस की आज की सीमा से ज़्यादा है।", "Yeh is business ki aaj ki limit se zyada hai."],
  ["That market is already at its weekly limit.", "यह बाज़ार इस हफ़्ते की सीमा पर पहले से है।", "Yeh market is hafte ki limit par pehle se hai."],
  ["That hour can't be rolled back.", "वह घंटा वापस नहीं किया जा सकता।", "Woh ghanta wapas nahi kiya ja sakta."],
  ["You can't start a rumour about them.", "आप उनके बारे में अफ़वाह नहीं फैला सकते।", "Aap unke baare mein afwaah nahi faila sakte."],
  ["You've started a lot of rumours today.", "आपने आज बहुत अफ़वाहें फैलाई हैं।", "Aapne aaj bahut afwaahein failaayi hain."],
  ["Only the people it's about, or a reporter, can disprove a rumour.", "अफ़वाह को सिर्फ़ जिनके बारे में है वे, या कोई रिपोर्टर, ग़लत साबित कर सकता है।", "Afwaah ko sirf jinke baare mein hai woh, ya koi reporter, galat saabit kar sakta hai."],
  ["Disproving a rumour needs evidence.", "अफ़वाह ग़लत साबित करने के लिए सबूत चाहिए।", "Afwaah galat saabit karne ke liye saboot chahiye."],
  ["This rumour can't be disproved with that evidence.", "इस सबूत से यह अफ़वाह ग़लत साबित नहीं होती।", "Is saboot se yeh afwaah galat saabit nahi hoti."],
  ["There's no re-gear package for you right now.", "अभी आपके लिए कोई री-गियर पैकेज नहीं है।", "Abhi aapke liye koi re-gear package nahi hai."],
  ["Mentoring opens at Trust Level 3 with a clean record and 50 matches.", "मेंटर बनना ट्रस्ट लेवल 3, साफ़ रिकॉर्ड और 50 मैचों के बाद खुलता है।", "Mentor banna Trust Level 3, saaf record aur 50 matches ke baad khulta hai."],
  ["Turn on 'find a mentor' first.", "पहले 'मेंटर ढूँढो' चालू करो।", "Pehle 'mentor dhoondho' on karo."],
  ["You already have a mentor.", "आपका पहले से एक मेंटर है।", "Aapka pehle se ek mentor hai."],
  ["This mentor isn't available.", "यह मेंटर उपलब्ध नहीं है।", "Yeh mentor available nahi hai."],
  ["This request isn't open.", "यह रिक्वेस्ट खुली नहीं है।", "Yeh request khuli nahi hai."],
  ["You already guide as many mentees as allowed.", "आप पहले से जितने मेंटी हो सकते हैं, उतनों को सिखा रहे हैं।", "Aap pehle se jitne mentee ho sakte hain, utno ko guide kar rahe ho."],
  ["The Crossing isn't open in this World.", "इस वर्ल्ड में क्रॉसिंग अभी खुली नहीं है।", "Is World mein Crossing abhi khuli nahi hai."],
  ["You're already on the Crossing.", "आप पहले से क्रॉसिंग पर हैं।", "Aap pehle se Crossing par ho."],
  ["You can only build a camp at a camp site.", "कैंप सिर्फ़ कैंप साइट पर बन सकता है।", "Camp sirf camp site par ban sakta hai."],
  ["Your crew already has a camp here.", "आपके क्रू का यहाँ पहले से कैंप है।", "Aapke crew ka yahan pehle se camp hai."],
  ["You can't use this camp's storage.", "आप इस कैंप का स्टोरेज इस्तेमाल नहीं कर सकते।", "Aap is camp ka storage use nahi kar sakte."],
  ["This camp's storage is full.", "इस कैंप का स्टोरेज भर गया है।", "Is camp ka storage bhar gaya hai."],
  ["Only a guide can lead a convoy.", "काफ़िले का नेतृत्व सिर्फ़ गाइड कर सकता है।", "Convoy ko sirf guide lead kar sakta hai."],
  ["This convoy isn't open to you.", "यह काफ़िला आपके लिए खुला नहीं है।", "Yeh convoy aapke liye khula nahi hai."],
  ["This convoy is full.", "यह काफ़िला भर गया है।", "Yeh convoy bhar gaya hai."],
  ["That comment can't be posted.", "यह टिप्पणी पोस्ट नहीं हो सकती।", "Yeh comment post nahi ho sakta."],
  ["That's sold on the other island.", "यह दूसरे द्वीप पर बिकता है।", "Yeh doosre island par bikta hai."],
  ["That's more than this vehicle can carry.", "यह इस गाड़ी की क्षमता से ज़्यादा है।", "Yeh is gaadi ki capacity se zyada hai."],
  ["You don't have those goods here.", "आपके पास यहाँ वह माल नहीं है।", "Aapke paas yahan woh maal nahi hai."],
  ["This caravan isn't available.", "यह कारवाँ उपलब्ध नहीं है।", "Yeh caravan available nahi hai."],
  ["The caravan is still on the road.", "कारवाँ अभी रास्ते में है।", "Caravan abhi raaste mein hai."],
  ["Nominations aren't open.", "नामांकन अभी खुले नहीं हैं।", "Nominations abhi khule nahi hain."],
  ["Standing for office needs Trust Level 3, reputation 50 and a clean record on this island.", "चुनाव लड़ने के लिए ट्रस्ट लेवल 3, रेप्युटेशन 50 और इस द्वीप पर साफ़ रिकॉर्ड चाहिए।", "Election ladne ke liye Trust Level 3, reputation 50 aur is island par saaf record chahiye."],
  ["Only candidates can campaign, before voting starts.", "वोटिंग से पहले सिर्फ़ उम्मीदवार प्रचार कर सकते हैं।", "Voting se pehle sirf candidates campaign kar sakte hain."],
  ["Keep campaigns about the game: no real-world politics, religions or castes.", "प्रचार खेल के बारे में रखें: असली राजनीति, धर्म या जाति नहीं।", "Campaign game ke baare mein rakho: real politics, dharm ya jaati nahi."],
  ["That can't be posted.", "यह पोस्ट नहीं हो सकता।", "Yeh post nahi ho sakta."],
  ["Voting isn't open.", "वोटिंग अभी खुली नहीं है।", "Voting abhi khuli nahi hai."],
  ["You can vote on the island where your character lives.", "आप उसी द्वीप पर वोट कर सकते हैं जहाँ आपका किरदार रहता है।", "Aap usi island par vote kar sakte ho jahan aapka character rehta hai."],
  ["You've already voted for this office.", "आप इस पद के लिए पहले ही वोट कर चुके हैं।", "Aap is pad ke liye pehle hi vote kar chuke ho."],
  ["That isn't one of your powers.", "यह आपकी शक्तियों में नहीं है।", "Yeh aapki powers mein nahi hai."],
  ["That's outside the allowed range.", "यह अनुमत सीमा से बाहर है।", "Yeh allowed range se bahar hai."],
  ["Your crew doesn't hold the rebuild rights here.", "इस जगह को दोबारा बनाने का हक़ आपके क्रू के पास नहीं है।", "Is jagah ko dobara banane ka haq aapke crew ke paas nahi hai."],
  ["That task isn't allowed.", "यह काम अनुमत नहीं है।", "Yeh kaam allowed nahi hai."],
  ["That plan isn't yours to see.", "यह योजना आपके देखने के लिए नहीं है।", "Yeh plan aapke dekhne ke liye nahi hai."],
  ["Your handler has enough from you this week.", "आपके हैंडलर को इस हफ़्ते आपसे काफ़ी मिल चुका है।", "Aapke handler ko is hafte aapse kaafi mil chuka hai."],
  ["You need at least 2 pieces of evidence from your crew's log.", "आपको अपने क्रू के लॉग से कम से कम 2 सबूत चाहिए।", "Aapko apne crew ke log se kam se kam 2 saboot chahiye."],
  ["Not enough active members to vote.", "वोट के लिए पर्याप्त सक्रिय सदस्य नहीं हैं।", "Vote ke liye kaafi active members nahi hain."],
  ["This member was accused in the last 7 days.", "इस सदस्य पर पिछले 7 दिनों में आरोप लग चुका है।", "Is member par pichhle 7 din mein ilzaam lag chuka hai."],
  ["You can't vote on this one.", "आप इस पर वोट नहीं कर सकते।", "Aap is par vote nahi kar sakte."],
  ["Voting opens after the accused answers (or in 2 hours).", "आरोपी के जवाब देने के बाद (या 2 घंटे में) वोटिंग खुलेगी।", "Aaropi ke jawab dene ke baad (ya 2 ghante mein) voting khulegi."],
  ["Not at your rank.", "आपकी रैंक पर नहीं।", "Aapki rank par nahi."],
  ["That code doesn't work.", "यह कोड काम नहीं करता।", "Yeh code kaam nahi karta."],
  ["That cell is full.", "यह सेल भर चुका है।", "Yeh cell bhar chuka hai."],
  ["Only the Cell Leader can do that.", "यह सिर्फ़ सेल लीडर कर सकता है।", "Yeh sirf Cell Leader kar sakta hai."],
  ["Bring evidence from an operation you were part of.", "किसी ऐसे ऑपरेशन का सबूत लाएँ जिसमें आप शामिल थे।", "Kisi aise operation ka saboot laayein jismein aap shaamil the."],
  ["A League crew needs 3 to 8 players.", "लीग क्रू में 3 से 8 खिलाड़ी चाहिए।", "League crew mein 3 se 8 players chahiye."],
  ["Every player must be verified for this league.", "इस लीग के लिए हर खिलाड़ी का सत्यापन ज़रूरी है।", "Is league ke liye har player ka verification zaroori hai."],
  ["Entries for this season are closed.", "इस सीज़न की एंट्री बंद हो चुकी है।", "Is season ki entry band ho chuki hai."],
  ["Your crew is already in this season.", "आपका क्रू पहले से इस सीज़न में है।", "Aapka crew pehle se is season mein hai."],
  ["The League roster is locked.", "लीग रोस्टर लॉक हो चुका है।", "League roster lock ho chuka hai."],
  ["That crew isn't in the League this season.", "यह क्रू इस सीज़न लीग में नहीं है।", "Yeh crew is season League mein nahi hai."],
  ["Slots close on the qualifier cutoff.", "स्लॉट क्वालिफ़ायर की आख़िरी तारीख़ पर बंद होते हैं।", "Slots qualifier cutoff par band hote hain."],
  ["Use 3 to 20 letters and single spaces.", "3 से 20 अक्षर और एक-एक स्पेस इस्तेमाल करें।", "3 se 20 letters aur single spaces use karein."],
  ["You already have a House.", "आपका पहले से एक घराना है।", "Aapka pehle se ek House hai."],
  ["No House here.", "यहाँ कोई घराना नहीं है।", "Yahan koi House nahi hai."],
  ["This dossier is private.", "यह डोज़ियर निजी है।", "Yeh dossier private hai."],
  ["Retiring is for good. Confirm to continue.", "रिटायर करना हमेशा के लिए है। आगे बढ़ने के लिए पुष्टि करें।", "Retire karna hamesha ke liye hai. Aage badhne ke liye confirm karein."],
  ["Your House has no retired character in this World.", "इस वर्ल्ड में आपके घराने का कोई रिटायर किरदार नहीं है।", "Is World mein aapke House ka koi retired character nahi hai."],
  ["This truce offer is over.", "यह युद्धविराम प्रस्ताव ख़त्म हो चुका है।", "Yeh truce offer khatam ho chuka hai."],
  ["You've already made this choice.", "आप यह चुनाव पहले ही कर चुके हैं।", "Aap yeh choice pehle hi kar chuke hain."],
  ["You can change sides once a season.", "आप एक सीज़न में एक बार ही पक्ष बदल सकते हैं।", "Aap ek season mein ek baar hi side badal sakte hain."],
  ["Your crew doesn't hold that clue.", "आपके क्रू के पास यह सुराग नहीं है।", "Aapke crew ke paas yeh clue nahi hai."],
  ["Too many guesses. Try again later.", "बहुत ज़्यादा अंदाज़े। बाद में फिर कोशिश करें।", "Bahut zyada guesses. Baad mein phir try karein."],
  ["That event already exists.", "यह इवेंट पहले से मौजूद है।", "Yeh event pehle se hai."],
  ["Your crew hasn't qualified for this event.", "आपका क्रू इस इवेंट के लिए क्वालिफ़ाई नहीं हुआ है।", "Aapka crew is event ke liye qualify nahi hua hai."],
  ["The roster deadline has passed.", "रोस्टर की आख़िरी तारीख़ निकल चुकी है।", "Roster ki deadline nikal chuki hai."],
  ["You need at least 3 eligible players in this World.", "इस वर्ल्ड में कम से कम 3 योग्य खिलाड़ी चाहिए।", "Is World mein kam se kam 3 eligible players chahiye."],
  ["That player can't play in this event.", "यह खिलाड़ी इस इवेंट में नहीं खेल सकता।", "Yeh player is event mein nahi khel sakta."],
  ["Up to 4 players and 2 substitutes.", "ज़्यादा से ज़्यादा 4 खिलाड़ी और 2 सब्स्टीट्यूट।", "Zyada se zyada 4 players aur 2 substitutes."],
  ["This event isn't over yet.", "यह इवेंट अभी ख़त्म नहीं हुआ है।", "Yeh event abhi khatam nahi hua hai."],
  ["The ending is already scheduled.", "अंत पहले से तय है।", "Ending pehle se schedule hai."],
  ["No ending is scheduled yet.", "अभी कोई अंत तय नहीं है।", "Abhi koi ending schedule nahi hai."],
  ["The vote isn't open.", "वोटिंग खुली नहीं है।", "Voting khuli nahi hai."],
  ["You can vote with Trust Level 2 and 30 days in this World.", "ट्रस्ट लेवल 2 और इस वर्ल्ड में 30 दिन होने पर आप वोट कर सकते हैं।", "Trust Level 2 aur is World mein 30 din hone par aap vote kar sakte hain."],
  ["The Final Night isn't over yet.", "आख़िरी रात अभी ख़त्म नहीं हुई है।", "Final Night abhi khatam nahi hui hai."],
  ["This is a Legend World now. It can be visited, not changed.", "यह अब एक लीजेंड वर्ल्ड है। यहाँ घूम सकते हैं, बदल नहीं सकते।", "Yeh ab Legend World hai. Ghoom sakte ho, badal nahi sakte."],
  ["The World's ending isn't decided yet.", "वर्ल्ड का अंत अभी तय नहीं हुआ है।", "World ka ending abhi decide nahi hua hai."],
  ["This World isn't a Legend World.", "यह वर्ल्ड लीजेंड वर्ल्ड नहीं है।", "Yeh World Legend World nahi hai."],
  ["This World's Chain has already started.", "इस वर्ल्ड की चेन पहले ही शुरू हो चुकी है।", "Is World ki Chain pehle hi shuru ho chuki hai."],
  ["No Chain has started in this World yet.", "इस वर्ल्ड में अभी कोई चेन शुरू नहीं हुई है।", "Is World mein abhi koi Chain shuru nahi hui hai."],
  ["Only Steered Chains vote on the Drift.", "सिर्फ़ स्टीयर्ड चेन में ड्रिफ़्ट पर वोट होता है।", "Sirf Steered Chain mein Drift par vote hota hai."],
  ["A Drift vote is already open.", "ड्रिफ़्ट का वोट पहले से खुला है।", "Drift ka vote pehle se khula hai."],
  ["The vote isn't over yet.", "वोटिंग अभी ख़त्म नहीं हुई है।", "Vote abhi khatam nahi hua hai."],
  ["This isn't an Iron World.", "यह आयरन वर्ल्ड नहीं है।", "Yeh Iron World nahi hai."],
  ["You already have an Iron character.", "आपका एक आयरन कैरेक्टर पहले से है।", "Aapka ek Iron character pehle se hai."],
  ["Read the warning and confirm again.", "चेतावनी पढ़ें और फिर से पुष्टि करें।", "Warning padho aur phir se confirm karo."],
  ["You can't leave Iron after your first iron fight.", "पहली आयरन लड़ाई के बाद आयरन नहीं छोड़ सकते।", "Pehli iron fight ke baad Iron nahi chhod sakte."],
  ["Only marked iron fights can end a character.", "सिर्फ़ चिह्नित आयरन लड़ाइयाँ ही किसी कैरेक्टर को ख़त्म कर सकती हैं।", "Sirf marked iron fights hi character ko khatam kar sakti hain."],
  ["Iron characters can't retire. Leave Iron first if you haven't fought yet.", "आयरन कैरेक्टर रिटायर नहीं हो सकते। अगर अभी तक नहीं लड़े हैं तो पहले आयरन छोड़ें।", "Iron characters retire nahi ho sakte. Abhi tak nahi lade ho to pehle Iron chhodo."],
  ["There's no retirement to undo.", "वापस लेने के लिए कोई रिटायरमेंट नहीं है।", "Undo karne ke liye koi retirement nahi hai."],
  ["You've already undone a retirement for this character.", "इस कैरेक्टर का रिटायरमेंट आप पहले ही वापस ले चुके हैं।", "Is character ka retirement aap pehle hi undo kar chuke ho."],
  ["Check the World's cost first.", "पहले वर्ल्ड की लागत देखें।", "Pehle World ki cost dekho."],
  ["A merge is already planned for this World.", "इस वर्ल्ड का मर्ज पहले से तय है।", "Is World ka merge pehle se planned hai."],
  ["Players need 7 days' notice first.", "खिलाड़ियों को पहले 7 दिन की सूचना चाहिए।", "Players ko pehle 7 din ka notice chahiye."],
  ["Freeze both Worlds for the maintenance window first.", "मेंटेनेंस के लिए पहले दोनों वर्ल्ड फ़्रीज़ करें।", "Maintenance ke liye pehle dono World freeze karo."],
  ["Community cases aren't open yet.", "कम्युनिटी केस अभी शुरू नहीं हुए हैं।", "Community cases abhi open nahi hue hain."],
  ["You have 5 cases waiting for review already.", "आपके 5 केस पहले से रिव्यू के इंतज़ार में हैं।", "Aapke 5 cases pehle se review ka wait kar rahe hain."],
  ["Regions need an approved capacity plan first.", "रीजन के लिए पहले मंज़ूर क्षमता योजना चाहिए।", "Regions ke liye pehle approved capacity plan chahiye."],
  ["Travel to this region is paused while its servers are down.", "इस रीजन के सर्वर बंद हैं, इसलिए वहाँ जाना अभी रुका है।", "Is region ke servers down hain, isliye wahan jaana abhi ruka hai."],
  ["You're already travelling.", "आप पहले से सफ़र में हैं।", "Aap pehle se travel kar rahe ho."],
  ["You're already there.", "आप पहले से वहीं हैं।", "Aap pehle se wahin ho."],
  // SYS-M7: Case Files
  ["You've started a lot of cases. Try again later.", "आपने बहुत सारे केस शुरू किए हैं। बाद में फिर कोशिश करें।", "Aapne bahut saare case shuru kiye hain. Baad mein phir try karo."],
  ["Team up with one friend in a party first.", "पहले एक दोस्त के साथ पार्टी बनाएँ।", "Pehle ek dost ke saath party banao."],
  ["Only a case in your Memory Book can be replayed.", "सिर्फ़ आपकी मेमोरी बुक का केस दोबारा खेला जा सकता है।", "Sirf aapki Memory Book ka case dobara khela ja sakta hai."],
  ["This case can't be replayed any more.", "यह केस अब दोबारा नहीं खेला जा सकता।", "Yeh case ab dobara nahi khela ja sakta."],
  ["Matchmaking is busy. Try again in a moment.", "मैचमेकिंग अभी व्यस्त है। थोड़ी देर में फिर कोशिश करो।", "Matchmaking abhi busy hai. Thodi der mein phir try karo."],
  ["No game server is free right now — still trying…", "अभी कोई गेम सर्वर खाली नहीं है — कोशिश जारी है…", "Abhi koi game server free nahi hai — try kar rahe hain…"],
  ["Please accept the current terms, privacy notice and community rules to continue.", "आगे बढ़ने के लिए मौजूदा शर्तें, प्राइवेसी नोटिस और कम्युनिटी नियम मानो।", "Aage badhne ke liye current terms, privacy notice aur community rules accept karo."],
  ["Please enter a real date of birth.", "कृपया अपनी असली जन्मतिथि डालो।", "Please apni asli date of birth daalo."],
  ["Sign in first.", "पहले साइन इन करो।", "Pehle sign in karo."],
  ["That's you.", "ये तो तुम ही हो।", "Ye toh tum hi ho."],
  ["You've sent a lot of reports today. Our team is on it — try again tomorrow.", "आज तुमने बहुत रिपोर्ट भेजी हैं। हमारी टीम देख रही है — कल फिर कोशिश करो।", "Aaj tumne bahut reports bheji hain. Hamari team dekh rahi hai — kal phir try karo."],
  ["Your date of birth is already set and can't be changed.", "तुम्हारी जन्मतिथि पहले से सेट है और बदली नहीं जा सकती।", "Tumhari date of birth pehle se set hai aur badli nahi ja sakti."],
  ["Your partner can't play right now.", "तुम्हारा पार्टनर अभी नहीं खेल सकता।", "Tumhara partner abhi nahi khel sakta."],
];

let socMessageIndex: { exact: { [en: string]: string[] }; templates: { re: RegExp; row: string[] }[] } | null = null;

function socMessageTable(): { exact: { [en: string]: string[] }; templates: { re: RegExp; row: string[] }[] } {
  if (socMessageIndex) {
    return socMessageIndex;
  }
  const exact: { [en: string]: string[] } = {};
  const templates: { re: RegExp; row: string[] }[] = [];
  for (let i = 0; i < SOC_MESSAGES.length; i++) {
    const row = SOC_MESSAGES[i];
    if (row[0].indexOf("{n}") >= 0) {
      const pattern = row[0].replace(/[.*+?^${}()|[\]\\]/g, "\\$&").replace("\\{n\\}", "(.+?)");
      templates.push({ re: new RegExp("^" + pattern + "$"), row: row });
    } else {
      exact[row[0]] = row;
    }
  }
  socMessageIndex = { exact: exact, templates: templates };
  return socMessageIndex;
}

// `en` in the player's language (English when unknown).
function socT(en: string): string {
  const lang = socLang();
  if (lang === "en") {
    return en;
  }
  const col = lang === "hi" ? 1 : 2;
  const t = socMessageTable();
  if (t.exact[en]) {
    return t.exact[en][col];
  }
  for (let i = 0; i < t.templates.length; i++) {
    const m = t.templates[i].re.exec(en);
    if (m) {
      return t.templates[i].row[col].replace("{n}", m[1]);
    }
  }
  return en;
}

function rpcLanguageGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const lang = String(socRead(nk, me, "settings").lang || "en");
  return JSON.stringify({ lang: SOC_LANGS.indexOf(lang) >= 0 ? lang : "en" });
}

function rpcLanguageSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const lang = String(parseJson(payload).lang || "");
  if (SOC_LANGS.indexOf(lang) < 0) {
    throw socError("Pick English, Hindi or Hinglish.", 3);
  }
  socUpdate(nk, [{ userId: me, key: "settings", edit: function (v) { v.lang = lang; } }]);
  if (socLangNow) {
    socLangNow.lang = lang;                         // the answer to this call is already in the new language
  }
  return JSON.stringify({ ok: true, lang: lang });
}

// The server variables of the current player request (for B-37 pushes), or null.
function socRequestEnv(): { [key: string]: string } | null {
  return socLangNow && Date.now() - socLangNow.at <= 5000 ? socLangNow.env : null;
}
