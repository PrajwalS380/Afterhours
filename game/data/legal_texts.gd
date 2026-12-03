class_name LegalTexts
extends RefCounted
## Texts the player agrees to (ACC-005). DRAFTS written in plain language for the closed tests:
## a lawyer must review them before any public release (gate G3, docs/safety-and-compliance.md).
## When the meaning of a text changes, bump its version on the server (server/src/account.ts) so
## everyone is asked again.

const DRAFT_NOTE := "Draft for testing — final wording comes after legal review."

const SUMMARY := """In short:
• AFTERHOURS is for adults (18+) only.
• Be respectful. Harassment, hate, sexual messages nobody asked for, scams and cheating get accounts banned.
• Your real name, photos and contact details stay hidden until you choose to share them, step by step, with people you trust.
• We keep only what the game needs. We never sell your data.
• You can block and report anyone at any time; they are not told.
• You can delete your account in Profile → Delete account."""

const TERMS := """Terms of use (draft)

1. Who can play. You must be at least 18 years old. One account per person. Don't share your account.
2. Fair play. No cheats, bots, exploits or anything that gives an unfair advantage. We can't sell advantages either: everything you can buy is cosmetic.
3. How you treat people. Follow the community rules. We may warn you, limit features, or close your account if you break them.
4. Your content. Messages and names you create stay yours, but you let us show them to the people you send them to and use them to keep the game safe (for example, to check reports).
5. The game changes. Features, items and modes can change while the game is being built.
6. Ending. You can stop and delete your account at any time. We can close accounts that break these terms.
7. Contact. Questions or problems: through Settings → Help (coming soon)."""

const PRIVACY := """Privacy notice (draft)

What we collect: a random ID for your phone, your username, date of birth (to confirm you are 18+), your settings and privacy choices, who you connect with, chats you send, and basic match results.
Why: to run the game, match you with players, keep everyone safe, and fix problems.
What we don't do: sell your data, show your real name, photos or contact details before you choose to, or use your chats for advertising.
Optional: anonymous usage statistics and news about AFTERHOURS. Both are off unless you turn them on, and you can change them later.
Who can see what: you control who sees when you're online, your match history and who can send you requests (Profile → Privacy). Blocked players can't see you at all.
How long: we keep your account data while your account exists. Chat messages are deleted after 180 days and read notifications after 30 days. When you delete your account, your profile, connections and chats are removed; safety reports are kept for up to 180 days after that (or longer only if the law requires it), without your personal details.
Your rights: you can see, correct or delete your data. Data is processed under India's Digital Personal Data Protection Act, 2023."""

const GUIDELINES := """Community rules (draft)

• Respect. No harassment, threats, hate or bullying.
• Consent. No sexual messages, pictures or requests unless both people clearly want it — and never in public chats.
• Adults only. If someone seems to be under 18, report them right away.
• No scams. Never ask anyone for money, payments, UPI, gift cards or crypto.
• Privacy. Don't share anyone's personal details. Don't pressure people to share theirs.
• Fair play. No cheating, exploits or match fixing.
• Report and block whenever something feels wrong. Our team reviews every report."""


## DR-004 (AC4): the one line shown on top of each folded paper at the table.
static func summary_line(doc: String) -> String:
	match doc:
		"terms": return UiKit.t("Play fair, be 18 or older, and keep one account. We can close accounts that break the rules.")
		"privacy": return UiKit.t("We never sell your data, and your photo never leaves your phone.")
		"guidelines": return UiKit.t("Respect people: no hate, no harassment, no cheating. Block and report any time.")
	return ""


static func title(doc: String) -> String:
	match doc:
		"terms": return UiKit.t("Terms")
		"privacy": return UiKit.t("Privacy")
		"guidelines": return UiKit.t("Community Rules")
	return doc


static func full_text(doc: String) -> String:
	match doc:
		"terms": return tr_text(TERMS)
		"privacy": return tr_text(PRIVACY)
		"guidelines": return tr_text(GUIDELINES)
	return ""


static func tr_text(text: String) -> String:
	return TranslationServer.translate(text)
