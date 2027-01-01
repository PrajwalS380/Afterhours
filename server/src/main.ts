// AFTERHOURS server-side logic running inside Nakama (OPS-005).
// Nakama finds registered functions by name, so every function here is a top-level named function.

const MODULE_VERSION = "0.1.0";

function InitModule(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, initializer: nkruntime.Initializer): void {
  initializer.registerRpc("healthcheck", rpcHealthcheck);
  initializer.registerRpc("dev_game_server", rpcDevGameServer);
  initializer.registerRpc("server_heartbeat", rpcServerHeartbeat);
  initializer.registerRpc("mm_regions", rpcMmRegions);
  initializer.registerRpc("outfit_slots_get", rpcOutfitSlotsGet);   // AVA-008 (D-1181)
  initializer.registerRpc("outfit_slot_save", rpcOutfitSlotSave);
  initializer.registerRpc("kv_purse_get", rpcKvPurseGet);         // S-24 coins on the server (kv/purse.ts)
  initializer.registerRpc("kv_purse_take", rpcKvPurseTake);
  initializer.registerRpc("kv_purse_tell", rpcKvPurseTell);
  initializer.registerRpc("kv_voice_lists", rpcKvVoiceLists);   // game servers only: who doesn't hear whom (kv/voices.ts)
  initializer.registerRpc("kv_voice_hush", rpcKvVoiceHush);     // game servers only: silent for good
  initializer.registerRpc("kv_voice_report", rpcKvVoiceReport); // game servers only: a voice is reported, with what was heard
  initializer.registerRpc("kv_voice_evidence", rpcKvVoiceEvidence);   // moderators: listen to it
  initializer.registerRpc("kv_night_said", rpcKvNightSaid);   // game servers only: what a shared night brings (kv/nights.ts)
  initializer.registerRpc("purchases_list", rpcPurchasesList);   // ECO-011 (D-1183)
  initializer.registerRpc("crew_progress_get", rpcCrewProgressGet);   // CRW-004 (D-1184)
  initializer.registerRpc("coin_packs_get", rpcCoinPacksGet);   // ECO-003 (D-1186): off until coin_packs is set
  initializer.registerRpc("coin_pack_verify", rpcCoinPackVerify);
  // ECO-004 refunds (Google RTDN). Nakama finds the function name by reading InitModule's top-level
  // statements and try blocks only (an if-block hides it and start-up fails), so this sits in a try.
  // Only the unit-test fakes, which lack the method, throw a TypeError here; anything else re-throws.
  try {
    initializer.registerPurchaseNotificationGoogle(billingOnGoogleNotice);
  } catch (e) {
    if (!(e instanceof TypeError)) { throw e; }
  }
  initializer.registerRpc("server_drain", rpcServerDrain);   // OPS-007 AC3: deploys wait for matches to end
  initializer.registerRpc("team_chat_check", rpcTeamChatCheck);   // PHN-003: the game server checks free team chat
  initializer.registerRpc("team_chat_report", rpcTeamChatReport);   // PHN-003: a player reports their duo partner in a match
  initializer.registerRpc("find_match", rpcFindMatch);
  initializer.registerRpc("ns_find", rpcNsFind);              // FUT-001 Night Shift (night_shift.ts)
  initializer.registerRpc("ns_get", rpcNsGet);
  initializer.registerRpc("ns_pick", rpcNsPick);
  initializer.registerRpc("ns_leave", rpcNsLeave);
  initializer.registerRpc("pass_get", rpcPassGet);            // PRG-005 Night Pass (pass.ts)
  initializer.registerRpc("pass_claim", rpcPassClaim);
  initializer.registerRpc("room_create", rpcRoomCreate);      // MM-007 private rooms (rooms.ts)
  initializer.registerRpc("room_join", rpcRoomJoin);
  initializer.registerRpc("room_get", rpcRoomGet);
  initializer.registerRpc("room_leave", rpcRoomLeave);
  initializer.registerRpc("room_set", rpcRoomSet);
  initializer.registerRpc("room_kick", rpcRoomKick);
  initializer.registerRpc("room_new_code", rpcRoomNewCode);
  initializer.registerRpc("room_start", rpcRoomStart);
  initializer.registerRpc("room_kv_who", rpcRoomKvWho);     // servers only: whose tickets are these (S-31)
  initializer.registerRpc("room_helper", rpcRoomHelper);      // S-29 rooms of KAALVANSH (rooms_kv.ts)
  initializer.registerRpc("room_invite", rpcRoomInvite);
  initializer.registerRpc("room_invites", rpcRoomInvites);
  initializer.registerRpc("room_keys", rpcRoomKeys);
  initializer.registerRpc("room_use_key", rpcRoomUseKey);
  initializer.registerRpc("hub_find", rpcHubFind);            // HUB-003 Night Market hub (hub.ts)
  initializer.registerRpc("hub_blocks", rpcHubBlocks);        // game servers only
  initializer.registerRpc("hub_report", rpcHubReport);        // game servers only
  initializer.registerRpc("mm_stats", rpcMmStats);
  initializer.registerRpc("mm_cancel", rpcMmCancel);
  initializer.registerRpc("ops_status", rpcOpsStatus);
  // Account gate (ACC-004/005): src/account.ts
  initializer.registerRpc("account_status", rpcAccountStatus);
  initializer.registerRpc("age_confirm", rpcAgeConfirm);
  initializer.registerRpc("consent_set", rpcConsentSet);
  // Safety (SAF-001/002/003): src/safety.ts
  initializer.registerRpc("block_player", rpcBlockPlayer);
  initializer.registerRpc("unblock_player", rpcUnblockPlayer);
  initializer.registerRpc("list_blocks", rpcListBlocks);
  initializer.registerRpc("mute_player", rpcMutePlayer);
  initializer.registerRpc("unmute_player", rpcUnmutePlayer);
  initializer.registerRpc("list_mutes", rpcListMutes);
  initializer.registerRpc("report_player", rpcReportPlayer);
  // Verify to use Dates (SAF-008, D-1197): src/verify.ts. Off until AH_VERIFY_MANUAL / AH_VERIFY_PROVIDER are set.
  initializer.registerRpc("verify_status", rpcVerifyStatus);
  initializer.registerRpc("verify_start", rpcVerifyStart);
  initializer.registerRpc("verify_submit", rpcVerifySubmit);
  initializer.registerRpc("verify_withdraw", rpcVerifyWithdraw);
  initializer.registerRpc("verify_review_list", rpcVerifyReviewList);
  initializer.registerRpc("verify_review_decide", rpcVerifyReviewDecide);
  initializer.registerRpc("verify_provider_result", rpcVerifyProviderResult);
  // Photo reveal storage (TRU-007, D-1198): src/photos.ts. Off until AH_PHOTOS=on.
  initializer.registerRpc("photo_status", rpcPhotoStatus);
  initializer.registerRpc("photo_upload", rpcPhotoUpload);
  initializer.registerRpc("photo_delete", rpcPhotoDelete);
  initializer.registerRpc("photo_view", rpcPhotoView);
  initializer.registerRpc("photo_review_list", rpcPhotoReviewList);
  initializer.registerRpc("photo_review_decide", rpcPhotoReviewDecide);
  // Voice for calls (PHN-004, D-1199): src/voice.ts. Off until AH_VOICE=on. The audio is relayed by a "voice" match.
  initializer.registerRpc("voice_current", rpcVoiceCurrent);
  initializer.registerRpc("voice_join", rpcVoiceJoin);
  initializer.registerRpc("voice_join_date", rpcVoiceJoinDate);
  // Inside a try, not an if: Nakama reads InitModule's top-level statements and try blocks to find the
  // handler names (an if-block hides them and start-up fails). Unit-test fakes without registerMatch throw a TypeError.
  try {
    initializer.registerMatch("voice", {
      matchInit: voiceMatchInit, matchJoinAttempt: voiceMatchJoinAttempt, matchJoin: voiceMatchJoin, matchLeave: voiceMatchLeave,
      matchLoop: voiceMatchLoop, matchTerminate: voiceMatchTerminate, matchSignal: voiceMatchSignal,
    });
  } catch (e) {
    if (!(e instanceof TypeError)) { throw e; }
  }
  // ---- AGENT B BLOCK (begin): social RPCs and hooks (server/src/social/). Agent B owns the lines between
  // these markers. Nakama finds functions only when they are registered directly inside InitModule —
  // never from a helper function — so every registration must be written here.
  // B-1: profiles, usernames, privacy, online status (social/profile.ts)
  initializer.registerRpc("username_check", rpcUsernameCheck);
  initializer.registerRpc("username_set", rpcUsernameSet);
  initializer.registerRpc("profile_get", rpcProfileGet);
  initializer.registerRpc("profile_update", rpcProfileUpdate);
  initializer.registerRpc("privacy_get", rpcPrivacyGet);
  initializer.registerRpc("privacy_set", rpcPrivacySet);
  initializer.registerRpc("presence_update", rpcPresenceUpdate);
  // B-2: connections and request limits (social/connections.ts)
  initializer.registerRpc("connection_request", rpcConnectionRequest);
  initializer.registerRpc("connection_respond", rpcConnectionRespond);
  initializer.registerRpc("connection_requests_incoming", rpcConnectionRequestsIncoming);
  initializer.registerRpc("connection_list", rpcConnectionList);
  initializer.registerRpc("connection_remove", rpcConnectionRemove);
  // B-3: recently played (social/recent.ts). match_roster is for game servers only (HTTP key, no user).
  initializer.registerRpc("match_roster", rpcMatchRoster);
  initializer.registerRpc("recently_played", rpcRecentlyPlayed);
  // B-4: vouches and Chemistry (social/trust.ts)
  initializer.registerRpc("vouch_give", rpcVouchGive);
  initializer.registerRpc("vouch_summary", rpcVouchSummary);
  initializer.registerRpc("chemistry_get", rpcChemistryGet);
  // B-5: delete account (social/delete.ts)
  initializer.registerRpc("account_delete", rpcAccountDelete);
  // B-6: chat between connections (social/chat.ts)
  initializer.registerRpc("chat_send", rpcChatSend);
  initializer.registerRpc("chat_history", rpcChatHistory);
  initializer.registerRpc("chat_threads", rpcChatThreads);
  // B-7: notifications center (social/notifications.ts)
  initializer.registerRpc("notifications_list", rpcNotificationsList);
  initializer.registerRpc("notifications_read", rpcNotificationsRead);
  // B-8: one match report → XP, levels, hidden MMR, match history (social/progress.ts). Game servers only.
  initializer.registerRpc("match_result", rpcMatchRoster);
  initializer.registerRpc("progress_get", rpcProgressGet);
  initializer.registerRpc("match_history", rpcMatchHistory);
  // B-9: party up and play again (social/party.ts)
  initializer.registerRpc("party_invite", rpcPartyInvite);
  initializer.registerRpc("party_accept", rpcPartyAccept);
  initializer.registerRpc("party_decline", rpcPartyDecline);
  initializer.registerRpc("party_leave", rpcPartyLeave);
  initializer.registerRpc("party_ready", rpcPartyReady);
  initializer.registerRpc("party_get", rpcPartyGet);
  initializer.registerRpc("play_again", rpcPlayAgain);
  // B-10: analytics counters, remote config, feature flags (social/liveops.ts)
  initializer.registerRpc("track", rpcTrack);
  initializer.registerRpc("config_get", rpcConfigGet);
  initializer.registerRpc("config_set", rpcConfigSet);
  initializer.registerRpc("config_rollback", rpcConfigRollback);
  initializer.registerRpc("analytics_day", rpcAnalyticsDay);
  // B-11: moderation backend (social/moderation.ts). mod_* need an admin (liveops.ts).
  initializer.registerRpc("mod_reports_list", rpcModReportsList);
  initializer.registerRpc("mod_report_resolve", rpcModReportResolve);
  initializer.registerRpc("mod_warn", rpcModWarn);
  initializer.registerRpc("mod_ban", rpcModBan);
  initializer.registerRpc("mod_unban", rpcModUnban);
  initializer.registerRpc("mod_appeals_list", rpcModAppealsList);
  initializer.registerRpc("mod_appeal_decide", rpcModAppealDecide);
  initializer.registerRpc("mod_audit_list", rpcModAuditList);
  initializer.registerRpc("mod_metrics", rpcModMetrics);
  initializer.registerRpc("mod_purge_deleted", rpcModPurgeDeleted);
  initializer.registerRpc("my_restrictions", rpcMyRestrictions);
  initializer.registerRpc("appeal_submit", rpcAppealSubmit);
  // B-12: Trust Level (social/trust_level.ts)
  initializer.registerRpc("trust_get", rpcTrustGet);
  // B-13: Slow Reveal and number sharing (social/reveal.ts)
  initializer.registerRpc("identity_set", rpcIdentitySet);
  initializer.registerRpc("reveal_set", rpcRevealSet);
  initializer.registerRpc("reveal_get", rpcRevealGet);
  initializer.registerRpc("numbers_request", rpcNumbersRequest);
  initializer.registerRpc("numbers_respond", rpcNumbersRespond);
  initializer.registerRpc("numbers_share", rpcNumbersShare);
  initializer.registerRpc("numbers_hide", rpcNumbersHide);
  // B-14: Date Night invites (social/dates.ts)
  initializer.registerRpc("date_invite", rpcDateInvite);
  initializer.registerRpc("date_respond", rpcDateRespond);
  initializer.registerRpc("date_list", rpcDateList);
  initializer.registerRpc("date_end", rpcDateEnd);
  initializer.registerRpc("date_prompts", rpcDatePrompts);
  // B-15: wallet and cosmetic store, test mode (social/economy.ts)
  initializer.registerRpc("wallet_get", rpcWalletGet);
  initializer.registerRpc("coins_claim_daily", rpcCoinsClaimDaily);
  initializer.registerRpc("store_list", rpcStoreList);
  initializer.registerRpc("store_buy", rpcStoreBuy);
  // B-16: crews (social/crews.ts)
  initializer.registerRpc("crew_create", rpcCrewCreate);
  initializer.registerRpc("crew_get", rpcCrewGet);
  initializer.registerRpc("crew_join", rpcCrewJoin);
  initializer.registerRpc("crew_requests", rpcCrewRequests);
  initializer.registerRpc("crew_request_respond", rpcCrewRequestRespond);
  initializer.registerRpc("crew_invite", rpcCrewInvite);
  initializer.registerRpc("crew_invite_respond", rpcCrewInviteRespond);
  initializer.registerRpc("crew_leave", rpcCrewLeave);
  initializer.registerRpc("crew_kick", rpcCrewKick);
  initializer.registerRpc("crew_role", rpcCrewRole);
  initializer.registerRpc("crew_make_leader", rpcCrewMakeLeader);
  initializer.registerRpc("crew_edit", rpcCrewEdit);
  initializer.registerRpc("crew_chat_send", rpcCrewChatSend);
  initializer.registerRpc("crew_chat_history", rpcCrewChatHistory);
  // B-17: data export (social/export.ts)
  initializer.registerRpc("account_export", rpcAccountExport);
  // B-19: Afterparty room after a match (opt-in, fixed emotes only).
  initializer.registerRpc("afterparty_join", rpcAfterpartyJoin);
  initializer.registerRpc("afterparty_get", rpcAfterpartyGet);
  initializer.registerRpc("afterparty_react", rpcAfterpartyReact);
  initializer.registerRpc("afterparty_leave", rpcAfterpartyLeave);
  // B-20: discovery modes and dating preferences.
  initializer.registerRpc("discovery_get", rpcDiscoveryGet);
  initializer.registerRpc("discovery_set", rpcDiscoverySet);
  initializer.registerRpc("discovery_browse", rpcDiscoveryBrowse);
  // B-21: Memory Book / shared history.
  initializer.registerRpc("memory_book", rpcMemoryBook);
  // B-22: daily and weekly challenges.
  initializer.registerRpc("challenges_get", rpcChallengesGet);
  initializer.registerRpc("challenge_claim", rpcChallengeClaim);
  initializer.registerRpc("challenge_reroll", rpcChallengeReroll);
  // B-23: grievance tracking (IT Rules 2021).
  initializer.registerRpc("grievance_submit", rpcGrievanceSubmit);
  initializer.registerRpc("grievance_list", rpcGrievanceList);
  initializer.registerRpc("mod_grievances_list", rpcModGrievancesList);
  initializer.registerRpc("mod_grievance_update", rpcModGrievanceUpdate);
  // B-24: do-not-disturb and quiet hours.
  initializer.registerRpc("dnd_get", rpcDndGet);
  initializer.registerRpc("dnd_set", rpcDndSet);
  // B-25: events and seasons.
  initializer.registerRpc("events_get", rpcEventsGet);
  initializer.registerRpc("event_claim", rpcEventClaim);
  // B-26: closed-beta invite codes (beta_gate in remote config).
  initializer.registerRpc("beta_status", rpcBetaStatus);
  initializer.registerRpc("beta_redeem", rpcBetaRedeem);
  initializer.registerRpc("beta_my_codes", rpcBetaMyCodes);
  initializer.registerRpc("beta_code_create", rpcBetaCodeCreate);
  initializer.registerRpc("beta_codes_list", rpcBetaCodesList);
  initializer.registerRpc("beta_code_revoke", rpcBetaCodeRevoke);
  initializer.registerRpc("beta_grant", rpcBetaGrant);
  // B-27: Google sign-in (off until AH_ALLOW_GOOGLE_AUTH=true) and linking it to an existing account.
  initializer.registerRpc("account_link_google", rpcAccountLinkGoogle);
  initializer.registerBeforeAuthenticateGoogle(beforeAuthenticateGoogleSocial);
  // B-28: data retention clean-up (admins).
  initializer.registerRpc("maintenance_run", rpcMaintenanceRun);
  // B-29: vouch and Chemistry abuse checks (moderator list).
  initializer.registerRpc("mod_trust_flags", rpcModTrustFlags);
  initializer.registerRpc("mod_trust_flag_clear", rpcModTrustFlagClear);
  // B-30: server messages in English, Hindi and Hinglish.
  initializer.registerRpc("language_get", rpcLanguageGet);
  initializer.registerRpc("language_set", rpcLanguageSet);
  // B-31: visible season ranks and the leaderboard.
  initializer.registerRpc("rank_get", rpcRankGet);
  initializer.registerRpc("leaderboard_get", rpcLeaderboardGet);
  // B-36: "I feel unsafe" (end, block, urgent report in one step) and help info.
  initializer.registerRpc("i_feel_unsafe", rpcIFeelUnsafe);
  initializer.registerRpc("help_info", rpcHelpInfo);
  // B-37: push notifications through Firebase (off until the owner sets the key and the "push" flag).
  initializer.registerRpc("push_register", rpcPushRegister);
  initializer.registerRpc("push_unregister", rpcPushUnregister);
  initializer.registerRpc("push_settings", rpcPushSettings);
  initializer.registerRpc("push_get", rpcPushGet);
  // B-35: Date Night session state (shared card, turns, this-or-that answers).
  initializer.registerRpc("date_room_join", rpcDateRoomJoin);
  initializer.registerRpc("date_room_get", rpcDateRoomGet);
  initializer.registerRpc("date_room_next", rpcDateRoomNext);
  initializer.registerRpc("date_room_answer", rpcDateRoomAnswer);
  initializer.registerRpc("date_room_move", rpcDateRoomMove);   // DATE-002 rooftop positions
  initializer.registerRpc("date_room_space", rpcDateRoomSpace);   // HUB-004 let my date come close
  initializer.registerRpc("date_room_photo", rpcDateRoomPhoto);   // DATE-008 photo mode
  initializer.registerRpc("date_room_photo_answer", rpcDateRoomPhotoAnswer);
  initializer.registerRpc("date_room_gentle", rpcDateRoomGentle);   // DATE-007 gentle interactions
  initializer.registerRpc("meet_plan_status", rpcMeetPlanStatus);   // DATE-011 planning to meet
  initializer.registerRpc("meet_plan_set", rpcMeetPlanSet);
  initializer.registerRpc("meet_plan_clear", rpcMeetPlanClear);
  initializer.registerRpc("date_challenge_start", rpcDateChallengeStart);   // DATE-005 duo challenges
  initializer.registerRpc("date_challenge_act", rpcDateChallengeAct);
  initializer.registerRpc("date_challenge_quit", rpcDateChallengeQuit);
  // B-34: voice-call signalling (offer, answer, ICE; the audio is phone to phone).
  initializer.registerRpc("call_start", rpcCallStart);
  initializer.registerRpc("call_answer", rpcCallAnswer);
  initializer.registerRpc("call_decline", rpcCallDecline);
  initializer.registerRpc("call_ice", rpcCallIce);
  initializer.registerRpc("call_get", rpcCallGet);
  initializer.registerRpc("call_hangup", rpcCallHangup);
  // Players can't change username / display name / avatar URL / location through Nakama's own account API.
  initializer.registerBeforeUpdateAccount(beforeUpdateAccountSocial);
  // B-5: Nakama's own account deletion runs the social cleanup first.
  initializer.registerBeforeDeleteAccount(beforeDeleteAccountSocial);
  // SYS-M6: accusations and answer checking (mystery/accuse.ts)
  initializer.registerRpc("mystery_accuse", rpcMysteryAccuse);
  initializer.registerRpc("mystery_status", rpcMysteryStatus);
  initializer.registerRpc("mystery_memory_keep", rpcMysteryMemoryKeep);
  initializer.registerRpc("mystery_clue_drops", rpcMysteryClueDrops);
  // SYS-M5: evidence board storage and votes (mystery/board.ts)
  initializer.registerRpc("board_get", rpcBoardGet);
  initializer.registerRpc("board_update", rpcBoardUpdate);
  initializer.registerRpc("board_propose", rpcBoardPropose);
  initializer.registerRpc("board_vote", rpcBoardVote);
  // SYS-M7: Case Files case serving (mystery/case_files.ts)
  initializer.registerRpc("case_file_templates", rpcCaseFileTemplates);
  initializer.registerRpc("case_file_start", rpcCaseFileStart);
  initializer.registerRpc("case_file_get", rpcCaseFileGet);
  initializer.registerRpc("case_file_secure", rpcCaseFileSecure);
  initializer.registerRpc("case_file_replay", rpcCaseFileReplay);
  // SP-005: single-player reward caps (social/economy.ts)
  initializer.registerRpc("reward_caps", rpcRewardCaps);
  // DR-002: first-launch bootstrap (social/bootstrap.ts)
  initializer.registerRpc("intro_bootstrap", rpcIntroBootstrap);
  initializer.registerRpc("intro_progress_set", rpcIntroProgressSet);
  // DR-005: consent status and street-name checks (social/identity.ts)
  initializer.registerRpc("consent_status", rpcConsentStatus);
  initializer.registerRpc("name_check", rpcNameCheck);
  initializer.registerRpc("name_set", rpcNameSet);
  // DR-006: character record (social/appearance.ts)
  initializer.registerRpc("appearance_set", rpcAppearanceSet);
  initializer.registerRpc("appearance_get", rpcAppearanceGet);
  initializer.registerRpc("appearance_report", rpcAppearanceReport);
  initializer.registerRpc("appearance_reset", rpcAppearanceReset);
  // DR-008: tutorial progress, rewards and Meera's state (social/tutorial.ts)
  initializer.registerRpc("tutorial_checkpoint", rpcTutorialCheckpoint);
  initializer.registerRpc("tutorial_state", rpcTutorialState);
  // DR-014: crew offers and the trial job (social/crew_offers.ts)
  initializer.registerRpc("crew_offers_pref", rpcCrewOffersPref);
  initializer.registerRpc("crew_recruit_list", rpcCrewRecruitList);
  initializer.registerRpc("crew_offer_send", rpcCrewOfferSend);
  initializer.registerRpc("crew_offers_list", rpcCrewOffersList);
  initializer.registerRpc("crew_offer_respond", rpcCrewOfferRespond);
  initializer.registerRpc("crew_trial_decide", rpcCrewTrialDecide);
  // DR-015: tonight's plan and the role call (social/crew_plan.ts)
  initializer.registerRpc("crew_plan_get", rpcCrewPlanGet);
  initializer.registerRpc("crew_plan_pin", rpcCrewPlanPin);
  initializer.registerRpc("crew_plan_suggest", rpcCrewPlanSuggest);
  initializer.registerRpc("crew_plan_approve", rpcCrewPlanApprove);
  initializer.registerRpc("crew_plan_answer", rpcCrewPlanAnswer);
  initializer.registerRpc("crew_plan_cancel", rpcCrewPlanCancel);
  initializer.registerRpc("crew_plan_finish", rpcCrewPlanFinish);
  // CON-002 / CON-003: paired emotes and the rematch vote in the Afterparty (social/afterparty.ts)
  initializer.registerRpc("afterparty_accept", rpcAfterpartyAccept);
  initializer.registerRpc("afterparty_rematch", rpcAfterpartyRematch);
  // PRO-008: earned badges and frames (social/badges.ts)
  initializer.registerRpc("badges_list", rpcBadgesList);
  // PRG-004: achievements (social/achievements.ts)
  initializer.registerRpc("achievements_get", rpcAchievementsGet);
  initializer.registerRpc("achievement_revoke", rpcAchievementRevoke);
  // LIVE-002: retention numbers and the onboarding funnel for admins (social/retention_stats.ts)
  initializer.registerRpc("retention_dashboard", rpcRetentionDashboard);
  // ACC-008: Play Integrity check (flag only) and sessions (social/account_security.ts)
  initializer.registerRpc("integrity_nonce", rpcIntegrityNonce);
  initializer.registerRpc("integrity_verify", rpcIntegrityVerify);
  initializer.registerRpc("session_seen", rpcSessionSeen);
  initializer.registerRpc("sessions_list", rpcSessionsList);
  initializer.registerRpc("sign_out_everywhere", rpcSignOutEverywhere);
  // SAF-016: cheat flags from game servers and confirming them (social/cheat_flags.ts)
  initializer.registerRpc("cheat_flag", rpcCheatFlag);
  initializer.registerRpc("mod_cheat_confirm", rpcModCheatConfirm);
  // ECO-005 edge case: retire a store item and refund its owners (social/economy.ts)
  initializer.registerRpc("store_item_retire", rpcStoreItemRetire);
  // DR-077 / DR-078: partners, two-key vault, shared memories, safe endings (social/partners.ts)
  initializer.registerRpc("partner_request", rpcPartnerRequest);
  initializer.registerRpc("partner_requests", rpcPartnerRequests);
  initializer.registerRpc("partner_respond", rpcPartnerRespond);
  initializer.registerRpc("partner_get", rpcPartnerGet);
  initializer.registerRpc("partner_public", rpcPartnerPublic);
  initializer.registerRpc("partner_vault_deposit", rpcPartnerVaultDeposit);
  initializer.registerRpc("partner_vault_withdraw", rpcPartnerVaultWithdraw);
  initializer.registerRpc("partner_vault_approve", rpcPartnerVaultApprove);
  initializer.registerRpc("partner_memory_add", rpcPartnerMemoryAdd);
  initializer.registerRpc("partner_memory_keep", rpcPartnerMemoryKeep);
  initializer.registerRpc("partner_memories_restore", rpcPartnerMemoriesRestore);
  initializer.registerRpc("partner_location", rpcPartnerLocation);
  initializer.registerRpc("partner_end", rpcPartnerEnd);
  initializer.registerRpc("partner_report", rpcPartnerReport);
  // SYS-W1: World service, Stage B code at ₹0 (world/world.ts; D-203: nothing always-on until approved)
  initializer.registerRpc("world_get", rpcWorldGet);
  initializer.registerRpc("world_tick", rpcWorldTick);
  initializer.registerRpc("world_create", rpcWorldCreate);
  initializer.registerRpc("world_freeze", rpcWorldFreeze);
  initializer.registerRpc("world_rollback", rpcWorldRollback);
  // SYS-W14: World event log and recaps (world/events.ts)
  initializer.registerRpc("world_events", rpcWorldEvents);
  initializer.registerRpc("world_recap", rpcWorldRecap);
  // SYS-W5: World characters (world/character.ts)
  initializer.registerRpc("character_create", rpcCharacterCreate);
  initializer.registerRpc("character_get", rpcCharacterGet);
  initializer.registerRpc("character_look_set", rpcCharacterLookSet);
  initializer.registerRpc("character_settings_set", rpcCharacterSettingsSet);
  initializer.registerRpc("character_ledger", rpcCharacterLedger);
  // DR-050: night clock, phases, midnight events, Last Run, contracts, dawn report (world/night.ts)
  initializer.registerRpc("night_state", rpcNightState);
  initializer.registerRpc("night_cache_open", rpcNightCacheOpen);
  initializer.registerRpc("night_contracts", rpcNightContracts);
  initializer.registerRpc("night_report", rpcNightReport);
  initializer.registerRpc("night_config_set", rpcNightConfigSet);
  initializer.registerRpc("night_briefing", rpcNightBriefing);   // DR-049 AC5: the 8 PM radio briefing (world/briefing.ts, Lead)
  initializer.registerRpc("night_contract_start", rpcNightContractStart);   // DR-051 (world/contracts.ts, Lead)
  initializer.registerRpc("night_contract_result", rpcNightContractResult);
  initializer.registerRpc("night_contract_play", rpcNightContractPlay);
  initializer.registerRpc("night_lastrun", rpcNightLastRun);                // DR-051 Last Run (world/lastrun.ts, Lead)
  initializer.registerRpc("night_lastrun_play", rpcNightLastRunPlay);
  initializer.registerRpc("night_lastrun_server", rpcNightLastRunServer);
  initializer.registerRpc("night_cache_claim", rpcNightCacheClaim);     // DR-051 part 2: book a game server
  // SYS-W10: World economy v1 (world/economy.ts, world/prices.ts)
  initializer.registerRpc("world_shop", rpcWorldShop);
  initializer.registerRpc("world_buy", rpcWorldBuy);
  initializer.registerRpc("world_prices_set", rpcWorldPricesSet);
  // DR-020: lives, ranks and missions (world/lives.ts)
  initializer.registerRpc("lives_catalogue", rpcLivesCatalogue);
  initializer.registerRpc("life_get", rpcLifeGet);
  initializer.registerRpc("life_set_active", rpcLifeSetActive);
  initializer.registerRpc("life_xp_event", rpcLifeXpEvent);
  initializer.registerRpc("life_missions", rpcLifeMissions);
  initializer.registerRpc("life_check", rpcLifeCheck);
  // Round 11c: the case list and board-note reports
  initializer.registerRpc("mystery_my_cases", rpcMysteryMyCases);
  initializer.registerRpc("mystery_note_report", rpcMysteryNoteReport);
  // DR-017: Heat, wanted board, bounties (world/heat.ts)
  initializer.registerRpc("heat_event", rpcHeatEvent);
  initializer.registerRpc("heat_get", rpcHeatGet);
  initializer.registerRpc("heat_bribe_quote", rpcHeatBribeQuote);
  initializer.registerRpc("heat_bribe", rpcHeatBribe);
  initializer.registerRpc("heat_change_look", rpcHeatChangeLook);
  initializer.registerRpc("wanted_board", rpcWantedBoard);
  initializer.registerRpc("bounty_place", rpcBountyPlace);
  initializer.registerRpc("bounty_city", rpcBountyCity);
  initializer.registerRpc("bounty_claim", rpcBountyClaim);
  initializer.registerRpc("heat_reset", rpcHeatReset);
  // DR-018: crew banks (world/crew_bank.ts)
  initializer.registerRpc("crew_bank_get", rpcCrewBankGet);
  initializer.registerRpc("crew_bank_loot", rpcCrewBankLoot);
  initializer.registerRpc("crew_split_set", rpcCrewSplitSet);
  initializer.registerRpc("crew_bank_withdraw", rpcCrewBankWithdraw);
  initializer.registerRpc("crew_bank_approve", rpcCrewBankApprove);
  initializer.registerRpc("crew_bank_freeze", rpcCrewBankFreeze);
  initializer.registerRpc("crew_upgrade_buy", rpcCrewUpgradeBuy);
  initializer.registerRpc("crew_bank_held", rpcCrewBankHeld);
  initializer.registerRpc("crew_leader_vote", rpcCrewLeaderVote);
  // SYS-W7: crew turf (world/turf.ts)
  initializer.registerRpc("turf_map", rpcTurfMap);
  initializer.registerRpc("turf_job_report", rpcTurfJobReport);
  // DR-012: the Kalapur Times (world/times.ts)
  initializer.registerRpc("times_get", rpcTimesGet);
  initializer.registerRpc("times_settings", rpcTimesSettings);
  // DR-011: choosing a World (world/worlds.ts)
  initializer.registerRpc("world_cards", rpcWorldCards);
  initializer.registerRpc("world_join", rpcWorldJoin);
  initializer.registerRpc("world_move", rpcWorldMove);
  initializer.registerRpc("world_health", rpcWorldHealth);
  // SYS-W13: the Great Mystery (mystery/season.ts)
  initializer.registerRpc("mystery_progress", rpcMysteryProgress);
  initializer.registerRpc("mystery_season_board", rpcMysterySeasonBoard);
  initializer.registerRpc("mystery_season_spawns", rpcMysterySeasonSpawns);
  initializer.registerRpc("mystery_season_release", rpcMysterySeasonRelease);
  // DR-023: final accusation, hints, the Drift date (mystery/final.ts)
  initializer.registerRpc("mystery_vault_open", rpcMysteryVaultOpen);
  initializer.registerRpc("mystery_final_accuse", rpcMysteryFinalAccuse);
  initializer.registerRpc("mystery_drift_set", rpcMysteryDriftSet);
  // DR-024: World history and the hall of fame (world/history.ts)
  initializer.registerRpc("history_get", rpcHistoryGet);
  initializer.registerRpc("history_optin", rpcHistoryOptin);
  initializer.registerRpc("history_street_name", rpcHistoryStreetName);
  initializer.registerRpc("history_chapter_build", rpcHistoryChapterBuild);
  // DR-053: crew wars (world/wars.ts)
  initializer.registerRpc("war_declare", rpcWarDeclare);
  initializer.registerRpc("war_vote", rpcWarVote);
  initializer.registerRpc("war_board", rpcWarBoard);
  initializer.registerRpc("war_score_event", rpcWarScoreEvent);
  initializer.registerRpc("war_treaty_propose", rpcWarTreatyPropose);
  initializer.registerRpc("war_treaty_accept", rpcWarTreatyAccept);
  initializer.registerRpc("war_protection", rpcWarProtection);
  // DR-054: mercenaries and alliances (world/mercs.ts)
  initializer.registerRpc("war_ally_invite", rpcWarAllyInvite);
  initializer.registerRpc("war_ally_accept", rpcWarAllyAccept);
  initializer.registerRpc("merc_contract_post", rpcMercContractPost);
  initializer.registerRpc("merc_contracts", rpcMercContracts);
  initializer.registerRpc("merc_sign", rpcMercSign);
  initializer.registerRpc("merc_switch", rpcMercSwitch);
  initializer.registerRpc("merc_contract_cancel", rpcMercContractCancel);
  initializer.registerRpc("merc_profile", rpcMercProfile);
  // DR-056: heist targets, generator and checker (world/heists.ts)
  // DR-021 (Lead): the weekly Siege of the Fort (world/siege.ts)
  initializer.registerRpc("siege_board", rpcSiegeBoard);
  initializer.registerRpc("siege_signup", rpcSiegeSignup);
  initializer.registerRpc("siege_withdraw", rpcSiegeWithdraw);
  initializer.registerRpc("siege_ally_invite", rpcSiegeAllyInvite);
  initializer.registerRpc("siege_ally_accept", rpcSiegeAllyAccept);
  initializer.registerRpc("siege_order", rpcSiegeOrder);
  initializer.registerRpc("siege_bots", rpcSiegeBots);
  initializer.registerRpc("siege_server", rpcSiegeServer);           // servers only
  initializer.registerRpc("siege_play", rpcSiegePlay);
  initializer.registerRpc("siege_who", rpcSiegeWho);           // servers only
  initializer.registerRpc("war_siege_list", rpcWarSiegeList);
  initializer.registerRpc("war_siege_book", rpcWarSiegeBook);
  initializer.registerRpc("war_siege_board", rpcWarSiegeBoard);
  initializer.registerRpc("war_siege_order", rpcWarSiegeOrder);
  initializer.registerRpc("war_siege_bots", rpcWarSiegeBots);
  initializer.registerRpc("war_siege_play", rpcWarSiegePlay);
  initializer.registerRpc("siege_checkpoint", rpcSiegeCheckpoint);   // servers only
  initializer.registerRpc("fight_night_play", rpcFightNightPlay);   // DR-019 fight nights (Lead)
  initializer.registerRpc("fight_night_who", rpcFightNightWho);     // servers only
  initializer.registerRpc("fight_profile", rpcFightProfile);
  initializer.registerRpc("prison_state", rpcPrisonState);           // DR-061 part 2 (Lead, D-1118): life inside
  initializer.registerRpc("prison_job_start", rpcPrisonJobStart);
  initializer.registerRpc("prison_job_finish", rpcPrisonJobFinish);
  initializer.registerRpc("prison_lesson_start", rpcPrisonLessonStart);
  initializer.registerRpc("prison_lesson_finish", rpcPrisonLessonFinish);
  initializer.registerRpc("prison_buy", rpcPrisonBuy);
  initializer.registerRpc("prison_caught", rpcPrisonCaught);
  initializer.registerRpc("prison_yard", rpcPrisonYard);
  initializer.registerRpc("prison_safe_cell", rpcPrisonSafeCell);
  initializer.registerRpc("prison_leave", rpcPrisonLeave);
  initializer.registerRpc("escape_plan", rpcEscapePlan);
  initializer.registerRpc("escape_start", rpcEscapeStart);
  initializer.registerRpc("escape_finish", rpcEscapeFinish);
  initializer.registerRpc("insider_prefs", rpcInsiderPrefs);
  initializer.registerRpc("insider_offer", rpcInsiderOffer);
  initializer.registerRpc("insider_answer", rpcInsiderAnswer);
  initializer.registerRpc("insider_quit", rpcInsiderQuit);
  initializer.registerRpc("insider_tasks", rpcInsiderTasks);
  initializer.registerRpc("plan_variant_get", rpcPlanVariantGet);
  initializer.registerRpc("info_copy", rpcInfoCopy);
  initializer.registerRpc("insider_report", rpcInsiderReport);
  initializer.registerRpc("insider_mark_plan", rpcInsiderMarkPlan);
  initializer.registerRpc("insider_canary", rpcInsiderCanary);
  initializer.registerRpc("insider_board", rpcInsiderBoard);
  initializer.registerRpc("trust_score", rpcTrustScore);
  initializer.registerRpc("insider_audit", rpcInsiderAudit);
  initializer.registerRpc("accuse_open", rpcAccuseOpen);
  initializer.registerRpc("accuse_get", rpcAccuseGet);
  initializer.registerRpc("accuse_statement", rpcAccuseStatement);
  initializer.registerRpc("accuse_vote", rpcAccuseVote);
  initializer.registerRpc("accuse_result", rpcAccuseResult);
  initializer.registerRpc("traitor_mark", rpcTraitorMark);
  initializer.registerRpc("business_life", rpcBusinessLife);
  initializer.registerRpc("business_loop_start", rpcBusinessLoopStart);
  initializer.registerRpc("business_loop_finish", rpcBusinessLoopFinish);
  initializer.registerRpc("business_fortify", rpcBusinessFortify);
  initializer.registerRpc("business_defence", rpcBusinessDefence);
  initializer.registerRpc("business_raid_call", rpcBusinessRaidCall);
  initializer.registerRpc("business_raids", rpcBusinessRaids);
  initializer.registerRpc("business_raid_report", rpcBusinessRaidReport);
  initializer.registerRpc("business_repair", rpcBusinessRepair);
  initializer.registerRpc("safehouse_spots", rpcSafehouseSpots);
  initializer.registerRpc("safehouse_get", rpcSafehouseGet);
  initializer.registerRpc("safehouse_pick", rpcSafehousePick);
  initializer.registerRpc("safehouse_fortify", rpcSafehouseFortify);
  initializer.registerRpc("safehouse_sighting", rpcSafehouseSighting);
  initializer.registerRpc("safehouse_leads", rpcSafehouseLeads);
  initializer.registerRpc("safehouse_raid_call", rpcSafehouseRaidCall);
  initializer.registerRpc("safehouse_raid_report", rpcSafehouseRaidReport);
  initializer.registerRpc("siege_result", rpcSiegeResult);           // servers only
  initializer.registerRpc("fort_job_report", rpcFortJobReport);      // servers only
  initializer.registerRpc("heist_targets", rpcHeistTargets);
  initializer.registerRpc("heist_layout", rpcHeistLayout);
  initializer.registerRpc("heist_result", rpcHeistResult);
  initializer.registerRpc("heist_play", rpcHeistPlay);       // DR-055 (Lead): a crew books its heist on a game server
  initializer.registerRpc("heist_server", rpcHeistServer);   // servers only: the booked heist's layout
  initializer.registerRpc("heist_scout_board", rpcHeistScoutBoard);   // DR-055 scouting + plan board (D-1092)
  initializer.registerRpc("heist_scout_start", rpcHeistScoutStart);
  initializer.registerRpc("heist_scout_finish", rpcHeistScoutFinish);
  initializer.registerRpc("heist_scout_bribe", rpcHeistScoutBribe);
  initializer.registerRpc("heist_plan_set", rpcHeistPlanSet);
  initializer.registerRpc("police_status", rpcPoliceStatus);                // DR-058 academy, duty, dispatch, arrests (D-1096)
  initializer.registerRpc("police_academy_pass", rpcPoliceAcademyPass);
  initializer.registerRpc("police_duty_set", rpcPoliceDutySet);
  initializer.registerRpc("police_calls", rpcPoliceCalls);
  initializer.registerRpc("police_arrest", rpcPoliceArrest);
  initializer.registerRpc("crime_scene_open", rpcCrimeSceneOpen);
  initializer.registerRpc("crime_scene_bag", rpcCrimeSceneBag);
  initializer.registerRpc("police_answer", rpcPoliceAnswer);
  // DR-059: evidence, warrants, case files (world/evidence.ts)
  initializer.registerRpc("evidence_collect", rpcEvidenceCollect);
  initializer.registerRpc("warrant_request", rpcWarrantRequest);
  initializer.registerRpc("warrant_decide", rpcWarrantDecide);
  initializer.registerRpc("police_case_get", rpcPoliceCaseGet);
  initializer.registerRpc("case_submit", rpcCaseSubmit);
  initializer.registerRpc("judge_appoint", rpcJudgeAppoint);
  // DR-060: courtroom trials (world/court.ts)
  initializer.registerRpc("jury_optin", rpcJuryOptin);
  initializer.registerRpc("trial_create", rpcTrialCreate);
  initializer.registerRpc("trial_state", rpcTrialState);
  initializer.registerRpc("trial_action", rpcTrialAction);
  initializer.registerRpc("trial_vote", rpcTrialVote);
  initializer.registerRpc("trial_appeal", rpcTrialAppeal);
  // DR-062: sentences, fines, bail, redemption (world/justice.ts)
  initializer.registerRpc("sentence_get", rpcSentenceGet);
  initializer.registerRpc("fine_pay", rpcFinePay);
  initializer.registerRpc("bail_post", rpcBailPost);
  initializer.registerRpc("redemption_status", rpcRedemptionStatus);
  initializer.registerRpc("jail_work_report", rpcJailWorkReport);
  initializer.registerRpc("escape_report", rpcEscapeReport);
  initializer.registerRpc("community_job_report", rpcCommunityJobReport);
  // DR-071: businesses (world/business.ts)
  initializer.registerRpc("property_list", rpcPropertyList);
  initializer.registerRpc("property_buy", rpcPropertyBuy);
  initializer.registerRpc("property_sell", rpcPropertySell);
  initializer.registerRpc("business_get", rpcBusinessGet);
  initializer.registerRpc("staff_hire", rpcStaffHire);
  initializer.registerRpc("staff_accept", rpcStaffAccept);
  initializer.registerRpc("staff_quit", rpcStaffQuit);
  initializer.registerRpc("staff_fire", rpcStaffFire);
  initializer.registerRpc("shift_start", rpcShiftStart);
  initializer.registerRpc("shift_report", rpcShiftReport);
  initializer.registerRpc("staff_rate", rpcStaffRate);
  initializer.registerRpc("business_income_report", rpcBusinessIncomeReport);
  initializer.registerRpc("launder", rpcLaunder);
  // DR-072: the economy monitor (world/econ_monitor.ts)
  initializer.registerRpc("econ_dashboard", rpcEconDashboard);
  initializer.registerRpc("econ_dials_set", rpcEconDialsSet);
  initializer.registerRpc("econ_event", rpcEconEvent);
  initializer.registerRpc("econ_rollback", rpcEconRollback);
  // DR-074: tips, rumours, fame, public figures (world/press.ts)
  initializer.registerRpc("tips_get", rpcTipsGet);
  initializer.registerRpc("rumour_start", rpcRumourStart);
  initializer.registerRpc("rumours_get", rpcRumoursGet);
  initializer.registerRpc("rumour_disprove", rpcRumourDisprove);
  initializer.registerRpc("rumour_report", rpcRumourReport);
  initializer.registerRpc("fame_get", rpcFameGet);
  // DR-035: catch-up, protection, returners (world/catchup.ts)
  initializer.registerRpc("catchup_status", rpcCatchupStatus);
  initializer.registerRpc("regear_claim", rpcRegearClaim);
  initializer.registerRpc("return_recap", rpcReturnRecap);
  initializer.registerRpc("catchup_pvp", rpcCatchupPvp);
  // DR-036: mentorship (social/mentors.ts)
  initializer.registerRpc("mentor_optin", rpcMentorOptin);
  initializer.registerRpc("mentee_optin", rpcMenteeOptin);
  initializer.registerRpc("mentor_matches", rpcMentorMatches);
  initializer.registerRpc("mentor_request", rpcMentorRequest);
  initializer.registerRpc("mentor_accept", rpcMentorAccept);
  initializer.registerRpc("mentorship_end", rpcMentorshipEnd);
  initializer.registerRpc("mentorship_report", rpcMentorshipReport);
  initializer.registerRpc("mentor_review", rpcMentorReview);
  initializer.registerRpc("mentor_status", rpcMentorStatus);
  // SYS-C1: the crash-safe Drift (world/drift.ts)
  initializer.registerRpc("drift_state", rpcDriftState);
  initializer.registerRpc("drift_tick", rpcDriftTick);
  initializer.registerRpc("drift_presence", rpcDriftPresence);
  initializer.registerRpc("drift_recap", rpcDriftRecap);
  initializer.registerRpc("drift_dry_run", rpcDriftDryRun);
  initializer.registerRpc("drift_pause", rpcDriftPause);
  // SYS-C4: the weather engine (world/weather.ts)
  initializer.registerRpc("weather_regions", rpcWeatherRegions);
  initializer.registerRpc("weather_now", rpcWeatherNow);
  initializer.registerRpc("weather_forecast", rpcWeatherForecast);
  // DR-026: the Crossing (world/crossing.ts)
  initializer.registerRpc("crossing_routes", rpcCrossingRoutes);
  initializer.registerRpc("crossing_start", rpcCrossingStart);
  initializer.registerRpc("crossing_state", rpcCrossingState);
  initializer.registerRpc("crossing_move", rpcCrossingMove);
  initializer.registerRpc("camp_build", rpcCampBuild);
  initializer.registerRpc("camp_store", rpcCampStore);
  initializer.registerRpc("camp_raid", rpcCampRaid);
  initializer.registerRpc("crossing_can_hit", rpcCrossingCanHit);
  initializer.registerRpc("convoy_create", rpcConvoyCreate);
  initializer.registerRpc("convoy_join", rpcConvoyJoin);
  initializer.registerRpc("convoy_leave", rpcConvoyLeave);
  initializer.registerRpc("convoy_complete", rpcConvoyComplete);
  initializer.registerRpc("convoy_abandon", rpcConvoyAbandon);
  initializer.registerRpc("convoy_rate", rpcConvoyRate);
  // DR-029: the Al Sahra land rush (world/claims.ts)
  initializer.registerRpc("alsahra_open", rpcAlsahraOpen);
  initializer.registerRpc("claim_status", rpcClaimStatus);
  initializer.registerRpc("claim_plant", rpcClaimPlant);
  // DR-030: carry-over and caravans (world/crossing.ts, world/caravans.ts)
  initializer.registerRpc("island_arrive", rpcIslandArrive);
  initializer.registerRpc("goods_buy", rpcGoodsBuy);
  initializer.registerRpc("caravan_load", rpcCaravanLoad);
  initializer.registerRpc("caravan_map", rpcCaravanMap);
  initializer.registerRpc("caravan_escort", rpcCaravanEscort);
  initializer.registerRpc("caravan_ambush", rpcCaravanAmbush);
  initializer.registerRpc("caravan_unload", rpcCaravanUnload);
  initializer.registerRpc("goods_sell", rpcGoodsSell);
  initializer.registerRpc("treasury_set", rpcTreasurySet);
  // DR-032: elections and bounded powers (world/elections.ts)
  initializer.registerRpc("election_status", rpcElectionStatus);
  initializer.registerRpc("election_nominate", rpcElectionNominate);
  initializer.registerRpc("campaign_post", rpcCampaignPost);
  initializer.registerRpc("campaign_report", rpcCampaignReport);
  initializer.registerRpc("vote_cast", rpcVoteCast);
  initializer.registerRpc("official_action", rpcOfficialAction);
  initializer.registerRpc("recall_petition", rpcRecallPetition);
  initializer.registerRpc("recall_vote", rpcRecallVote);
  initializer.registerRpc("election_extend", rpcElectionExtend);
  // DR-068: event calendar, district states, rebuild rights (world/calendar.ts, world/districts.ts)
  initializer.registerRpc("calendar_get", rpcCalendarGet);
  initializer.registerRpc("calendar_pause", rpcCalendarPause);
  initializer.registerRpc("district_states", rpcDistrictStates);
  initializer.registerRpc("rebuild_rights", rpcRebuildRights);
  initializer.registerRpc("rebuild_start", rpcRebuildStart);
  // DR-065 / DR-066: Insiders and crew accusations are registered above (the Lead's versions, used by the app).
  // DR-080: the Syndicate (world/syndicate.ts)
  initializer.registerRpc("syndicate_apply", rpcSyndicateApply);
  initializer.registerRpc("syndicate_test_result", rpcSyndicateTestResult);
  initializer.registerRpc("syndicate_me", rpcSyndicateMe);
  initializer.registerRpc("syndicate_cell_create", rpcSyndicateCellCreate);
  initializer.registerRpc("syndicate_cell_join", rpcSyndicateCellJoin);
  initializer.registerRpc("syndicate_cell", rpcSyndicateCell);
  initializer.registerRpc("syndicate_op_plan", rpcSyndicateOpPlan);
  initializer.registerRpc("syndicate_op_result", rpcSyndicateOpResult);
  initializer.registerRpc("syndicate_counter", rpcSyndicateCounter);
  initializer.registerRpc("syndicate_influence", rpcSyndicateInfluence);
  initializer.registerRpc("syndicate_defect", rpcSyndicateDefect);
  initializer.registerRpc("syndicate_leave", rpcSyndicateLeave);
  initializer.registerRpc("syndicate_season_end", rpcSyndicateSeasonEnd);
  initializer.registerRpc("syndicate_board", rpcSyndicateBoard);
  initializer.registerRpc("syndicate_boss_consent", rpcSyndicateBossConsent);
  initializer.registerRpc("syndicate_audit", rpcSyndicateAudit);
  // DR-086: the League of Worlds (social/league.ts)
  initializer.registerRpc("league_season", rpcLeagueSeason);
  initializer.registerRpc("league_register", rpcLeagueRegister);
  initializer.registerRpc("league_roster_change", rpcLeagueRosterChange);
  initializer.registerRpc("league_world_result", rpcLeagueWorldResult);
  initializer.registerRpc("league_ladder", rpcLeagueLadder);
  initializer.registerRpc("league_match_result", rpcLeagueMatchResult);
  initializer.registerRpc("league_rating", rpcLeagueRating);
  initializer.registerRpc("league_ping", rpcLeaguePing);
  initializer.registerRpc("league_city", rpcLeagueCity);
  initializer.registerRpc("league_qualifier_result", rpcLeagueQualifierResult);
  initializer.registerRpc("league_slots_close", rpcLeagueSlotsClose);
  initializer.registerRpc("league_slots", rpcLeagueSlots);
  initializer.registerRpc("league_student_verify", rpcLeagueStudentVerify);
  // DR-089: Houses, dossiers, apprentices (social/houses.ts)
  initializer.registerRpc("house_create", rpcHouseCreate);
  initializer.registerRpc("house_get", rpcHouseGet);
  initializer.registerRpc("dossier_set", rpcDossierSet);
  initializer.registerRpc("dossier_get", rpcDossierGet);
  initializer.registerRpc("house_retire", rpcHouseRetire);
  initializer.registerRpc("house_apprentice", rpcHouseApprentice);
  // DR-038: truces and Rift difficulty (world/truces.ts, world/difficulty.ts)
  initializer.registerRpc("truce_open", rpcTruceOpen);
  initializer.registerRpc("truce_answer", rpcTruceAnswer);
  initializer.registerRpc("truce_state", rpcTruceState);
  initializer.registerRpc("truce_end", rpcTruceEnd);
  initializer.registerRpc("truce_damage", rpcTruceDamage);
  initializer.registerRpc("difficulty_world", rpcDifficultyWorld);
  initializer.registerRpc("rift_progress", rpcRiftProgress);
  initializer.registerRpc("difficulty_get", rpcDifficultyGet);
  // DR-041: families and the hidden faction (world/families.ts)
  initializer.registerRpc("family_event", rpcFamilyEvent);
  initializer.registerRpc("family_standing", rpcFamilyStanding);
  initializer.registerRpc("family_access", rpcFamilyAccess);
  initializer.registerRpc("faction_choose", rpcFactionChoose);
  initializer.registerRpc("faction_get", rpcFactionGet);
  initializer.registerRpc("faction_change", rpcFactionChange);
  initializer.registerRpc("faction_audit", rpcFactionAudit);
  // DR-042: new clue types and the World tide (mystery/clue_types.ts, world/tides.ts)
  initializer.registerRpc("tide_get", rpcTideGet);
  initializer.registerRpc("mystery_puzzle_view", rpcMysteryPuzzleView);
  initializer.registerRpc("mystery_puzzle_solve", rpcMysteryPuzzleSolve);
  // DR-044: cross-World arenas (world/arenas.ts)
  initializer.registerRpc("arena_create", rpcArenaCreate);
  initializer.registerRpc("arena_events", rpcArenaEvents);
  initializer.registerRpc("arena_open_result", rpcArenaOpenResult);
  initializer.registerRpc("arena_qualify", rpcArenaQualify);
  initializer.registerRpc("arena_register", rpcArenaRegister);
  initializer.registerRpc("arena_roster_change", rpcArenaRosterChange);
  initializer.registerRpc("arena_pairings", rpcArenaPairings);
  initializer.registerRpc("arena_result", rpcArenaResult);
  initializer.registerRpc("arena_standings", rpcArenaStandings);
  initializer.registerRpc("arena_finish", rpcArenaFinish);
  // DR-047: the World's ending vote (world/ending.ts)
  initializer.registerRpc("ending_open", rpcEndingOpen);
  initializer.registerRpc("ending_rules", rpcEndingRules);
  initializer.registerRpc("ending_vote", rpcEndingVote);
  initializer.registerRpc("ending_siege", rpcEndingSiege);
  initializer.registerRpc("ending_compute", rpcEndingCompute);
  initializer.registerRpc("ending_get", rpcEndingGet);
  initializer.registerRpc("ending_postpone", rpcEndingPostpone);
  initializer.registerRpc("legend_archive", rpcLegendArchive);
  initializer.registerRpc("legend_get", rpcLegendGet);
  initializer.registerRpc("chain_carry", rpcChainCarry);
  initializer.registerRpc("chain_start", rpcChainStart);
  initializer.registerRpc("chain_get", rpcChainGet);
  initializer.registerRpc("chain_vote_open", rpcChainVoteOpen);
  initializer.registerRpc("chain_vote", rpcChainVote);
  initializer.registerRpc("chain_siege", rpcChainSiege);
  initializer.registerRpc("chain_vote_compute", rpcChainVoteCompute);
  initializer.registerRpc("cipher_glyphs", rpcCipherGlyphs);
  initializer.registerRpc("cipher_board", rpcCipherBoard);
  initializer.registerRpc("cipher_found", rpcCipherFound);
  initializer.registerRpc("cipher_solve", rpcCipherSolve);
  initializer.registerRpc("cipher_check", rpcCipherCheck);
  initializer.registerRpc("iron_world_set", rpcIronWorldSet);
  initializer.registerRpc("iron_optin", rpcIronOptin);
  initializer.registerRpc("iron_leave", rpcIronLeave);
  initializer.registerRpc("iron_fight_mark", rpcIronFightMark);
  initializer.registerRpc("iron_fall", rpcIronFall);
  initializer.registerRpc("iron_restore", rpcIronRestore);
  initializer.registerRpc("legacy_retire", rpcLegacyRetire);
  initializer.registerRpc("legacy_unretire", rpcLegacyUnretire);
  initializer.registerRpc("legacy_mentors", rpcLegacyMentors);
  initializer.registerRpc("legacy_statues", rpcLegacyStatues);
  initializer.registerRpc("wm_health", rpcWmHealth);
  initializer.registerRpc("wm_open_plan", rpcWmOpenPlan);
  initializer.registerRpc("wm_open", rpcWmOpen);
  initializer.registerRpc("wm_merge_plan", rpcWmMergePlan);
  initializer.registerRpc("wm_merge_choose", rpcWmMergeChoose);
  initializer.registerRpc("wm_merge_apply", rpcWmMergeApply);
  initializer.registerRpc("wm_archive_notice", rpcWmArchiveNotice);
  initializer.registerRpc("wm_notices", rpcWmNotices);
  initializer.registerRpc("community_check", rpcCommunityCheck);
  initializer.registerRpc("community_submit", rpcCommunitySubmit);
  initializer.registerRpc("community_mine", rpcCommunityMine);
  initializer.registerRpc("community_queue", rpcCommunityQueue);
  initializer.registerRpc("community_review", rpcCommunityReview);
  initializer.registerRpc("community_list", rpcCommunityList);
  initializer.registerRpc("community_play", rpcCommunityPlay);
  initializer.registerRpc("community_rate", rpcCommunityRate);
  initializer.registerRpc("community_report", rpcCommunityReport);
  initializer.registerRpc("community_recheck", rpcCommunityRecheck);
  initializer.registerRpc("region_open", rpcRegionOpen);
  initializer.registerRpc("region_status_set", rpcRegionStatusSet);
  initializer.registerRpc("region_travel", rpcRegionTravel);
  initializer.registerRpc("region_tick", rpcRegionTick);
  initializer.registerRpc("region_map", rpcRegionMap);
  initializer.registerRpc("region_route", rpcRegionRoute);
  // ---- AGENT B BLOCK (end)
  // KV-30: the player's own case (src/kv/case_calls.ts).
  initializer.registerRpc("kv_case", rpcKvCase);
  initializer.registerRpc("kv_case_board", rpcKvCaseBoard);
  initializer.registerRpc("kv_case_accuse", rpcKvCaseAccuse);
  initializer.registerRpc("kv_case_places", rpcKvCasePlaces);
  initializer.registerRpc("kv_case_find", rpcKvCaseFind);
  initializer.registerRpc("kv_night_find", rpcKvNightFind);   // KV-31: the way into a shared night (kv/night_find.ts)
  // ACC-009 AC3 (D-1028): moderators carry out deletion requests sent from the web page (src/admin_delete.ts).
  initializer.registerRpc("mod_account_delete", rpcModAccountDelete);
  initializer.registerBeforeAuthenticateDevice(beforeAuthenticateDevice);
  // T-40: Nakama's own client APIs for storage, friends, groups, chat channels, matchmaking, parties and status
  // would skip our block / privacy / safety rules (and let a client write records our code trusts). The app uses
  // only our RPCs, so they are all switched off.
  initializer.registerBeforeWriteStorageObjects(beforeWriteStorageObjects);
  initializer.registerBeforeDeleteStorageObjects(beforeDeleteStorageObjects);
  initializer.registerBeforeAddFriends(beforeAddFriends);
  initializer.registerBeforeCreateGroup(beforeCreateGroup);
  initializer.registerBeforeJoinGroup(beforeJoinGroup);
  initializer.registerBeforeAddGroupUsers(beforeAddGroupUsers);
  initializer.registerRtBefore("ChannelJoin", rtBeforeChannelJoin);
  initializer.registerRtBefore("ChannelMessageSend", rtBeforeChannelMessageSend);
  initializer.registerRtBefore("MatchmakerAdd", rtBeforeMatchmakerAdd);
  initializer.registerRtBefore("MatchCreate", rtBeforeMatchCreate);
  initializer.registerRtBefore("PartyCreate", rtBeforePartyCreate);
  initializer.registerRtBefore("StatusFollow", rtBeforeStatusFollow);
  logger.info("AFTERHOURS module %s loaded (device sign-in allowed: %s)", MODULE_VERSION, String(deviceAuthAllowed(ctx)));
}

// Health check used by the app's Connect screen and by deploy checks.
function rpcHealthcheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return JSON.stringify({ ok: true, module: MODULE_VERSION, node: ctx.node });
}

// Stage 0 only (D-27): tells a signed-in dev client where the single always-running game server is.
// Replaced by the match allocator (OPS-008) in Stage 1, which hands out a fresh token per match.
function rpcDevGameServer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (!ctx.userId) {
    throw Error("Sign in first.");
  }
  const host = ctx.env["GAME_SERVER_PUBLIC_HOST"];
  const port = parseInt(ctx.env["GAME_SERVER_PORT"] || "7777", 10);
  const token = ctx.env["GAME_SERVER_TOKEN"];
  if (!host || !token) {
    logger.error("dev_game_server: GAME_SERVER_PUBLIC_HOST or GAME_SERVER_TOKEN not set");
    throw Error("Game server not configured.");
  }
  return JSON.stringify({ host: host, port: port, token: token });
}

// Device-ID sign-in is for dev builds only (D-27). Production uses Google sign-in (ACC-002, Stage 2).
function beforeAuthenticateDevice(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama,
                                  data: nkruntime.AuthenticateDeviceRequest): nkruntime.AuthenticateDeviceRequest {
  if (!deviceAuthAllowed(ctx)) {
    logger.warn("Rejected device sign-in: AH_ALLOW_DEVICE_AUTH is not true on this server.");
    throw Error("Device sign-in is disabled on this server.");
  }
  // A device banned for cheating (L-8/B cheat flags) can't make or use any account (SAF-016).
  const deviceId = String((data && data.account && data.account.id) || "");
  if (socDeviceBanned(nk, deviceId)) {
    logger.warn("Rejected device sign-in: banned device.");   // no id in the log
    throw socError("This device can't use AFTERHOURS.", 7);
  }
  // Usernames are chosen only through username_set (D-100 rules: unique, filtered, rate-limited).
  data.username = undefined;
  return data;
}

// ---------------------------------------------------------------- built-in client APIs are off (T-40)
// One small named function per hook: Nakama finds registered functions by name.

function builtInApiOff(feature: string): any {
  return socError(feature + " isn't available. Please update the app.", 12);   // 12 = gRPC UNIMPLEMENTED; no stack
}
function beforeWriteStorageObjects(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, data: any): any { throw builtInApiOff("Storage"); }
function beforeDeleteStorageObjects(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, data: any): any { throw builtInApiOff("Storage"); }
function beforeAddFriends(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, data: any): any { throw builtInApiOff("Friends"); }
function beforeCreateGroup(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, data: any): any { throw builtInApiOff("Groups"); }
function beforeJoinGroup(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, data: any): any { throw builtInApiOff("Groups"); }
function beforeAddGroupUsers(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, data: any): any { throw builtInApiOff("Groups"); }
function rtBeforeChannelJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, envelope: any): any { throw builtInApiOff("Chat channels"); }
function rtBeforeChannelMessageSend(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, envelope: any): any { throw builtInApiOff("Chat channels"); }
function rtBeforeMatchmakerAdd(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, envelope: any): any { throw builtInApiOff("Matchmaker"); }
function rtBeforeMatchCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, envelope: any): any { throw builtInApiOff("Matches"); }
function rtBeforePartyCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, envelope: any): any { throw builtInApiOff("Parties"); }
function rtBeforeStatusFollow(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, envelope: any): any { throw builtInApiOff("Status"); }

function deviceAuthAllowed(ctx: nkruntime.Context): boolean {
  return ctx.env["AH_ALLOW_DEVICE_AUTH"] === "true";
}

// ---------------------------------------------------------------- match allocator (OPS-008)
// Game servers check in every few seconds (server_heartbeat, called with the runtime HTTP key).
// Players call find_match: we pick a server already in its lobby (strangers fill duos together) or an idle
// one, give that match a fresh token, and return host/port/token. The server learns the token on its next
// heartbeat. Each server process hosts one match and exits; Docker starts it again, clean.

const SYSTEM_USER = "00000000-0000-0000-0000-000000000000";
const SERVERS = "game_servers";
const STALE_MS = 10000;          // a server that hasn't checked in for 10 s is ignored
const MAX_HUMANS = 12;

interface GameServer {
  id: string; host: string; port: number; state: string; players: number; lastSeen: number;
  token?: string; seed?: number; assigned?: number; humansExpected?: number;
  reserved?: number;
  mode?: string;   // "last_call" | "clue_hunt" (L-2): the mode this match runs
  caseId?: string; // Clue Hunt: the case of this match (Agent B's mysCaseForMatch, SYS-M6)
  lobby?: string;  // a rematch lobby (CON-003): duos with the same key go to the same match
  mmrSum?: number; // LC-012: sum of the hidden MMR of every player sent here (never leaves Nakama)
  mmrCount?: number;
  _v?: string;     // storage version when read (not stored): lets find_match write only if unchanged   // seats handed out by find_match for the current token (T-38)
  cert?: string;   // the server's DTLS certificate (public); phones accept only this one (T-32)
  kv?: { [key: string]: any };  // a room of KAALVANSH: level, team size and rules (S-29)
  room?: boolean;  // a private room's match (MM-007): only the room's players, no MMR
  region?: string; // MM-006: where this game server runs (heartbeat, default "in-west")
  weather?: string; // SYS-C4 (D-1188): the weather this match starts with ("" = the default)
  ranked?: boolean; // a ranked queue match (MM-011): no bots, rank points, stricter leaver cool-down
  bots?: boolean;  // room matches: false = no bot teams (a lone player still gets a partner bot)
  handed?: number[];   // hub (HUB-003): when hub_find handed out seats (they count as taken for a short while)
}

function validCert(c: unknown): string {
  const pem = String(c || "");
  return pem.indexOf("-----BEGIN CERTIFICATE-----") === 0 && pem.length < 4096 ? pem : "";
}

function readServer(nk: nkruntime.Nakama, id: string): GameServer | null {
  const found = nk.storageRead([{ collection: SERVERS, key: id, userId: SYSTEM_USER }]);
  return found.length > 0 ? (found[0].value as GameServer) : null;
}

function writeServer(nk: nkruntime.Nakama, s: GameServer): void {
  nk.storageWrite([{ collection: SERVERS, key: s.id, userId: SYSTEM_USER, value: s, permissionRead: 0, permissionWrite: 0 }]);
}

// Writes only if nobody changed the record since we read `version` ("*" = only if it doesn't exist yet).
// false = someone else wrote first (e.g. find_match handed out a token): read again. Agent B found the race.
function writeServerIf(nk: nkruntime.Nakama, s: GameServer, version: string): boolean {
  const clean: { [key: string]: any } = {};
  for (const k in s) {
    if (k !== "_v") { clean[k] = (s as any)[k]; }
  }
  try {
    nk.storageWrite([{ collection: SERVERS, key: s.id, userId: SYSTEM_USER, value: clean, permissionRead: 0, permissionWrite: 0,
      version: version }]);
    return true;
  } catch (e) {
    return false;
  }
}

// Called by game servers (HTTP key only — never by players).
function rpcServerHeartbeat(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw Error("Servers only.");
  }
  const hb = parseJson(payload);
  if (typeof hb.id !== "string" || !/^[a-z0-9-]{1,40}$/.test(hb.id)) {
    throw Error("Bad server id.");
  }
  verifySweep(nk);   // SAF-008: waiting selfies never outlive 24 hours
  if (Math.random() < 1 / 600) {
    kvVoiceSweep(nk, Date.now());   // LB-6: voices that were reported don't stay longer than they're needed
  }
  const now = Date.now();
  for (let attempt = 0; attempt < 5; attempt++) {
    const found = nk.storageRead([{ collection: SERVERS, key: hb.id, userId: SYSTEM_USER }]);
    const prev: GameServer | null = found.length > 0 ? (socPlain(found[0].value) as GameServer) : null;
    const s: GameServer = {
      id: hb.id, host: String(hb.host || ""), port: Math.floor(Number(hb.port)) || 7777, state: String(hb.state || "idle"),
      players: Math.max(0, Math.floor(Number(hb.players)) || 0), lastSeen: now, cert: validCert(hb.cert),
      region: /^[a-z0-9-]{1,24}$/.test(String(hb.region || "")) ? String(hb.region) : undefined,
    };
    // A fresh process (state idle, 0 players) forgets any old assignment.
    if (prev && prev.token && !(s.state === "idle" && s.players === 0 && prev.assigned && now - prev.assigned > 30000)) {
      s.token = prev.token; s.seed = prev.seed; s.assigned = prev.assigned; s.humansExpected = prev.humansExpected; s.reserved = prev.reserved;
      s.mode = prev.mode; s.caseId = prev.caseId; s.lobby = prev.lobby; s.room = prev.room; s.ranked = prev.ranked; s.bots = prev.bots; s.kv = prev.kv; s.handed = prev.handed;
      s.mmrSum = prev.mmrSum; s.mmrCount = prev.mmrCount; s.weather = prev.weather;
    }
    if (writeServerIf(nk, s, found.length > 0 ? found[0].version : "*")) {
      if (prev && prev.room && prev.token && (s.state === "ended" || !s.token)) {
        roomMatchOver(nk, String(prev.lobby || ""), prev.token, now);   // the room waits five minutes for its people
      }
      return JSON.stringify(s.token ? { token: s.token, seed: s.seed, humans: s.humansExpected, mode: s.mode || "last_call",
        case_id: s.caseId || "", bots: s.bots !== false, room: s.room === true, weather: s.weather || "", kv: s.kv || null,
        bot_skill: mmBotSkill(Number(s.mmrCount || 0) > 0 ? Number(s.mmrSum) / Number(s.mmrCount) : MMR_START),
        team_chat: (socConfig(nk).values || {}).team_chat === true,   // PHN-003: free team chat, off by default
        squad_voice: (socConfig(nk).values || {}).squad_voice === true,
        closing: mmDraining(nk, now) } : {});   // FUT-009: squad voice, off by default
    }
  }
  throw Error("Busy, check in again.");
}

// find_match and mm_cancel live in matchmaking.ts (queue + duo forming, T-38).

// ---------------------------------------------------------------- match tickets (T-35)
// find_match gives each player a ticket: "<user id>.<signature>", signed for that one match token. The app passes
// it to the game server in its hello; the game server puts it in the match report; matchTicketUser() turns it
// back into the user id, so a game server can't credit (or blame) anyone who wasn't really in that match.

function matchTicket(ctx: nkruntime.Context, nk: nkruntime.Nakama, userId: string, matchToken: string): string {
  return userId + "." + matchTicketSig(ctx, nk, userId, matchToken);
}

// The user id of a valid ticket for this match token, or "" if the ticket is fake, for another match, or the
// server has no secret configured.
function matchTicketUser(ctx: nkruntime.Context, nk: nkruntime.Nakama, ticket: string, matchToken: string): string {
  const t = String(ticket || "");
  const dot = t.indexOf(".");
  if (dot <= 0 || !matchToken) {
    return "";
  }
  const userId = t.substring(0, dot);
  const sig = matchTicketSig(ctx, nk, userId, matchToken);
  return sig !== "" && t.substring(dot + 1) === sig ? userId : "";
}

function matchTicketSig(ctx: nkruntime.Context, nk: nkruntime.Nakama, userId: string, matchToken: string): string {
  const secret = ctx.env["GAME_SERVER_TOKEN"] || "";
  if (!secret || !userId || !matchToken) {
    return "";
  }
  return nk.base64UrlEncode(nk.hmacSha256Hash("ticket|" + userId + "|" + matchToken, secret), false);
}


// ---------------------------------------------------------------- free team chat (PHN-003, D-111)
// team_chat_check {text} → {allowed, text}   game servers only: the D-111 rule (teamChatAllowed in social/chat.ts).
// Contact details and masked words come back hidden; threats, sexual harassment, underage hints and money requests
// are not allowed. Only the verdict is logged, never the text.
function rpcTeamChatCheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const r = teamChatAllowed(String(parseJson(payload).text || "").substring(0, 400));
  if (!r.allowed) {
    logger.info("team chat refused: " + r.reasons.join(","));
  }
  return JSON.stringify({ allowed: r.allowed, text: r.text });
}


// team_chat_report {token, reporter, target, category, texts} → {ok}   game servers only (D-111's report button).
// A player reported their duo partner from inside the match. Both are named by their signed tickets for this match
// (matchTicketUser), so a game server can't file reports for people who weren't there, and the phone never learns
// anyone's account id. `texts` = the partner's last free-text lines as the game server forwarded them: kept as
// server-only evidence. Same limits as the report screen (one per target per gap, a daily cap).
const TEAM_REPORT_CATEGORIES = ["harassment", "sexual_content", "hate", "scam", "underage", "other"];

function rpcTeamChatReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const p = parseJson(payload || "{}");
  const token = String(p.token || "").substring(0, 200);
  const reporter = matchTicketUser(ctx, nk, String(p.reporter || "").substring(0, 200), token);
  const target = matchTicketUser(ctx, nk, String(p.target || "").substring(0, 200), token);
  const category = String(p.category || "");
  if (reporter === "" || target === "" || reporter === target) {
    throw socError("Not a player in this match.", 3);
  }
  if (TEAM_REPORT_CATEGORIES.indexOf(category) < 0) {
    throw socError("Pick a report reason.", 3);
  }
  const texts: string[] = (socIsArray(p.texts) ? p.texts : []).slice(-5).map(function (t: any) { return String(t || "").substring(0, 120); });
  const r = socFileReport(nk, logger, reporter, target, category, "chat-" + token.substring(0, 8), "in-match chat",
    { text: texts.join("\n").substring(0, 700), lines: texts.length, at: Date.now(), from: "game_server" });
  return JSON.stringify({ ok: true, duplicate: r.duplicate === true });
}
