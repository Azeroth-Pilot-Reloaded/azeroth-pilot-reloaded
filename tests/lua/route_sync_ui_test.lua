-- Real group buttons and pooled confirmation/selection widgets, with an inert transport.
local env = dofile("tests/lua/route_browser_test_env.lua")
local L = LibStub("AceLocale-3.0"):GetLocale("APR")
L.GROUP_ROUTE_SYNC_INVITE = "Join %s?"
L.GROUP_ROUTE_SYNC_HELP = "Invite the party"
L.GROUP_ROUTE_SYNC_PENDING = "Pending"
L.GROUP_ROUTE_SYNC_FOLLOW = "Follow"
L.GROUP_ROUTE_SYNC_PERSONAL = "Personal"
L.GROUP_ROUTE_SYNC_LEAVE = "Leave"
DECLINE = "Decline"
APR.Username = "Player"
function GetNormalizedRealmName() return "Home" end
function APR:IsTemporaryRouteActive() return false end

local now, grouped, updates, shares, drags = 0, false, 0, 0, 0
local roster = { ["Guide-Home"] = "Guide", ["Guest-Far"] = "Guest-Far", ["Other-Home"] = "Other" }
function GetTime() return now end
function APR:UpdateStep() updates = updates + 1 end
APR.PathSharing = {}
function APR.PathSharing:IsAvailable() return grouped end
function APR.PathSharing:Roster()
    local copy = {}
    for key, name in pairs(roster) do copy[key] = name end
    return copy
end
function APR.PathSharing:SharePath() shares = shares + 1 end
function APR.PathSharing:Status(reason) self.reason = reason end

PartyScreenPanel = CreateFrame("Frame", nil, UIParent)
PartyFrameHeader = CreateFrame("Frame", nil, PartyScreenPanel)
PartyFrameHeader.MinimizeButton = CreateFrame("Button", nil, PartyFrameHeader)
PartyFrameHeader.Text = PartyFrameHeader:CreateFontString()
PartyFrameHeader:SetScript("OnMouseDown", function() drags = drags + 1 end)
-- Simulate native OnHide for the shared popup only, including cancellation by Escape.
local hide = env.methods.Hide
function env.methods:Hide()
    local shown = self:IsShown()
    hide(self)
    if self == APR.UI.selectionDialog and shown then self.scripts.OnHide(self) end
end

dofile("APR-Core/features/group/PartyProtocol.lua")
dofile("APR-Core/features/group/PathSharingProtocol.lua")
dofile("APR-Core/features/group/PathSharingUI.lua")
dofile("APR-Core/features/group/RouteSyncRules.lua")
dofile("APR-Core/features/group/RouteSync.lua")
dofile("APR-Core/features/group/RouteSyncUI.lua")
local sync, sharing = APR.RouteSync, APR.PathSharing
local sent = {}
function sync:Send(_, kind) sent[#sent + 1] = kind end
function sync:Watch() end
local button, share = PartyFrameHeader.RouteSyncButton, PartyFrameHeader.SharePathButton
assert(button and button.point[2] == share and PartyFrameHeader.Text.point[2] == button)
assert(not button:IsEnabled() and not share:IsEnabled())
grouped = true
sharing:RefreshShareControls()
assert(button:IsEnabled() and share:IsEnabled())
share.scripts.OnClick()
PartyFrameHeader.scripts.OnMouseDown()
assert(shares == 1 and drags == 1 and #sent == 0)
button.scripts.OnEnter(button)
assert(env.tooltip():find("Invite the party"))
env.setCombat(true)
button.scripts.OnClick()
assert(not sync.session and #sent == 0)
env.setCombat(false)
button.scripts.OnClick()
assert(button.active and #sent == 1 and sent[1] == "I" and shares == 1)
button.scripts.OnClick()
local dialog = assert(APR.UI.selectionDialog)
assert(dialog.description:GetText() == "Pending\nPlayer")
assert(#dialog.options == 1 and dialog.options[1].label == "Leave")
sync.session.members["Guest-Far"] = true
sync:RefreshButton()
assert(dialog.description:GetText() == "Pending\nPlayer, Guest-Far",
    "Unanswered invitations stay out of the participant list")
dialog:Choose(dialog.options[1])
assert(not sync.session and not button.active and sent[2] == "X")

local function invitation()
    local s = {
        host = "Guide-Home", me = "Player-Home", player = APR.PlayerID, profile = APR:GetSettingsProfile(),
        rev = 0, members = { ["Player-Home"] = true, ["Guide-Home"] = true }, follow = true,
        prompt = "invite", deadline = now + 30,
    }
    sync.session = s
    sync:RefreshButton()
    sync:Resume()
    return s
end

-- An unrelated visible dialog is never replaced by the header or a queued invitation.
local accepted = 0
APR.UI:ShowConfirmationDialog("Question", function() accepted = accepted + 1 end)
button.scripts.OnClick()
local guest = invitation()
assert(dialog.title:GetText() == "Question" and not guest.dialog)
dialog:Accept()
assert(accepted == 1)
env.setCombat(true)
sync:Resume()
assert(not dialog:IsShown())
env.setCombat(false)
sync:Resume()
assert(dialog:IsShown() and dialog.description:GetText() == "Join Guide?")
C_NameUtil = { GetMaskedNameNumber = function() return 67890 end }
C_CVar = { GetCVarBool = function() return true end }
sync:RefreshPlayerNames()
assert(dialog.description:GetText() == "Join 67890?" and guest.host == "Guide-Home")
C_NameUtil, C_CVar = nil, nil
sync:RefreshPlayerNames()
assert(dialog.description:GetText() == "Join Guide?")
assert(dialog.cancelButton:GetText() == "Decline" and #sent == 2)
local stale = dialog.onAccept
env.setCombat(true)
dialog:Accept()
assert(not guest.accepted and not guest.dialog and #sent == 2)
env.setCombat(false)
sync:Resume()
stale()
assert(dialog:IsShown() and not guest.accepted and #sent == 2, "A new prompt needs its own click")
dialog:Accept()
assert(guest.accepted and not guest.prompt and sent[3] == "Y")

guest.rev, guest.active, guest.deadline = 1, 1, nil
guest.members["Guest-Far"] = true
sync:RefreshButton()
button.scripts.OnClick()
assert(dialog.description:GetText() == "Follow\nGuide, Guest-Far, Player")
assert(#dialog.options == 3 and not dialog.options[1].enabled and dialog.options[2].enabled)
dialog:Choose(dialog.options[1])
assert(dialog:IsShown() and updates == 0)
dialog:Choose(dialog.options[2])
assert(not guest.follow and updates == 1 and not guest.dialog)
button.scripts.OnEnter(button)
assert(env.tooltip():find("Personal\nGuide, Guest%-Far, Player"))
button.scripts.OnClick()
assert(dialog.options[1].enabled and not dialog.options[2].enabled)
env.setCombat(true)
dialog:Choose(dialog.options[1])
assert(not guest.follow and updates == 1, "Combat cannot switch modes from a stale menu")
env.setCombat(false)
button.scripts.OnClick()
dialog:Choose(dialog.options[1])
assert(guest.follow and updates == 2)
button.scripts.OnClick()
dialog:Hide()
assert(sync.session == guest and not guest.dialog, "Closing the mode picker keeps the session")

-- Custom guides require their own approval. Long lists use the scrolled details viewport.
local applied = 0
guest.rev = guest.rev + 1
button.scripts.OnClick()
assert(dialog:IsShown() and #dialog.options == 1, "The new itinerary is still being prepared")
guest.prompt, guest.deadline, guest.imports = "custom", now + 60, {}
guest.import = function() applied = applied + 1 end
for i = 1, 80 do guest.imports[i] = { data = { label = "Test " .. i } } end
guest.imports[81] = { data = { label = "A|Ticon|t" } }
sync:Resume()
assert(dialog.description:GetText() == "Guide" and dialog.confirmationDetails)
assert(#dialog.options == 81 and dialog.options[1] == "A||Ticon||t")
assert(dialog:GetHeight() <= UIParent:GetHeight() and applied == 0)
local oldImport = dialog.onAccept
sync:CloseDialog(guest)
guest.rev = guest.rev + 1
oldImport()
assert(not dialog:IsShown() and applied == 0)
sync:Resume()
dialog:Accept()
assert(applied == 1 and not guest.import and not guest.imports)
sync:Stop()

local declined = invitation()
dialog:Hide()
assert(not sync.session and not declined.accepted and sent[#sent] == "X")
local expired = invitation()
now = expired.deadline
dialog:Accept()
assert(not sync.session and not expired.accepted and sharing.reason == "GROUP_PATH_SHARE_EXPIRED")
env.setCombat(true)
local queued = invitation()
now = queued.deadline
env.setCombat(false)
sync:Resume()
assert(not dialog:IsShown() and not sync.session, "Expired invitations cannot appear after combat")
local changed = invitation()
APR.settings.profile = {}
dialog:Accept()
assert(not sync.session and not changed.accepted)
local absent = invitation()
roster["Guide-Home"] = nil
dialog:Accept()
assert(not sync.session and not absent.accepted)

-- A timeout or late response cannot hide or resolve an unrelated generation of the same frame.
roster["Guide-Home"] = "Guide"
local old = invitation()
local oldAccept = dialog.onAccept
local owner, generation = old.dialog, old.generation
dialog:Hide()
APR.UI:ShowConfirmationDialog("New owner", function() accepted = accepted + 1 end)
old.dialog, old.generation = owner, generation
sync:CloseDialog(old)
oldAccept()
assert(dialog:IsShown() and not old.accepted)
dialog:Accept()
assert(accepted == 2)
grouped = false
sharing:RefreshShareControls()
assert(not share:IsEnabled() and not button:IsEnabled() and not button.active)
print("Route sync UI: opt-in, pooled dialog ownership, mode switching, roster and combat passed")
