-- The optional arrow caption preserves existing profiles and updates without a reload.
dofile("tests/lua/route_ui_test_env.lua")
UIParent:SetSize(1600, 900)
local locale = dofile("tests/lua/localization_test_env.lua")
locale.UI_ARROW_ACTION_TEXT = "Localized arrow action label"
locale.UI_ARROW_ACTION_TEXT_DESC = "Localized arrow action description"
local stub, defaults = LibStub, nil
function LibStub(name, ...)
    if name == "AceDB-3.0" then
        return {
            New = function(_, _, value)
                defaults = value
                return { profile = value.profile, char = {}, global = {}, RegisterCallback = function() end }
            end,
        }
    end
    if name == "AceConfig-3.0" then return { RegisterOptionsTable = function() end } end
    if name == "AceDBOptions-3.0" then return { GetOptionsTable = function() return { args = {} } end } end
    return stub(name, ...)
end
dofile("APR-Core/utils/TextStyleUtils.lua")
dofile("APR-Core/config/Config.lua")
function APR:CreateTextAppearanceDefaults() return {} end
function APR:IsRemixCharacter() return false end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
APR.Color.green, APR.Color.yellow, APR.Color.orange = {}, {}, {}
APR.LayoutEditor = {}
APR.title, APR.version = "APR", "test"
APR.routeconfig = { InitRouteConfig = function() return {} end }
APR.settings.CreateBlizzardLauncher = function() end
APR.settings:InitializeSettings()
assert(defaults.profile.arrowleft == nil and defaults.profile.arrowtop == nil,
    "Display-dependent defaults must not be stored by AceDB")
assert(defaults.profile.arrowActionText == false, "Action captions must default off")
APR.settings:createBlizzOptions()
local profile = APR.settings.profile
local options = APR.settings.optionsTable.args.group_Arrow.args.subgroup_Arrow.args
local caption = options.arrowActionText
assert(
    caption.name == locale.UI_ARROW_ACTION_TEXT and caption.desc == locale.UI_ARROW_ACTION_TEXT_DESC,
    "Arrow option text must come directly from the imported CurseForge translations"
)
assert(caption.get({ "arrowActionText" }) == false)
for _, key in ipairs({ "arrowActionText", "lockArrow", "arrowScale", "arrowTextScale", "arrowFPS" }) do
    profile.enableAddon, profile.showArrow = true, true
    assert(not options[key].disabled())
    profile.showArrow = false
    assert(options[key].disabled(), key .. " requires a visible arrow")
    profile.showArrow, profile.enableAddon = true, false
    assert(options[key].disabled(), key .. " requires APR to be enabled")
end
profile.enableAddon = true
local refreshes, sizes = {}, 0
function APR:UpdateStep() refreshes[#refreshes + 1] = "step" end
APR.Arrow = {
    UpdateTextAppearance = function() refreshes[#refreshes + 1] = "text" end,
    ApplySize = function() sizes = sizes + 1 end,
}
caption.set({ "arrowActionText" }, true)
assert(
    profile.arrowActionText and table.concat(refreshes, ",") == "step,text",
    "Enabling captions refreshes current actions before applying text appearance"
)
caption.set({ "arrowActionText" }, false)
assert(
    not profile.arrowActionText and table.concat(refreshes, ",") == "step,text,step,text",
    "Disabling captions refreshes immediately"
)
profile.arrowActionText, profile.arrowScale, profile.arrowTextScale = true, 2, 1.5
profile.arrowleft, profile.arrowtop = 320, -180
options.arrowReset.func()
assert(profile.arrowleft == nil and profile.arrowtop == nil, "Reset clears the saved position")
assert(not profile.arrowActionText and profile.arrowScale == 1 and profile.arrowTextScale == 1 and sizes == 1)
assert(
    table.concat(refreshes, ",") == "step,text,step,text,step,text",
    "Arrow reset removes the caption and refreshes current text"
)
APR.UpdateStep, APR.Arrow = nil, nil
caption.set({ "arrowActionText" }, true)
assert(profile.arrowActionText, "The setting remains safe before arrow initialization")
print("Arrow action settings: default, labels, enablement, immediate refresh and reset passed")
