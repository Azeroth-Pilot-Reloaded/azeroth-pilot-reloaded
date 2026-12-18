local L = LibStub("AceLocale-3.0"):NewLocale("APR", "enUS", true)
if not L then return end


-- English fallbacks; localization exports may override these labels.
L["PICK_UP_FROM_NPC"] = "pick up from %s"
L["TURN_IN_TO_NPC"] = "turn in to %s"

--@localization(locale="enUS", format="lua_additive_table", handle-unlocalized="ignore")@
