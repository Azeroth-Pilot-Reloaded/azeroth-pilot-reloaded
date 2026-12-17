-- Both navigation axes use the real dropdown, virtual rows and column buttons.
local env = dofile("tests/lua/route_browser_test_env.lua")
local browser = APR.RouteBrowser
function APR:GetRouteSelectionExpansions() return { "Ash", "Lake", "Peak", "Custom" } end
APR.RouteQuestStepList = {
    north = { label = "North", category = "Story", expansion = "Peak" },
    south = { label = "South", category = "Story", expansion = "Ash", community = true },
    locked = { label = "Locked", category = "Story", expansion = "Ash", visibility = "disabled" },
    other = { label = "Another", category = "Ash", expansion = "Lake" },
    hidden = { label = "Hidden", category = "Secret", expansion = "Lake", visibility = "hidden" },
}
APRCustomPath.test = { "Hidden" }
APR.settings.profile.routeFavorites = { south = true }
APR.ActiveRoute = "south"
browser:Show()
local nav = browser.navigation
local function navigate(index)
    local row = nav.active[index]
    assert(row:IsEnabled())
    row.scripts.OnClick(row)
    assert(nav.active[index].aprListRow.selected)
end
local function choose(index)
    browser.category.scripts.OnClick()
    local row = browser.category.menu.list.active[index]
    row.scripts.OnClick(row)
    assert(not browser.category.menu:IsShown())
end
local function search(text)
    browser.search:SetText(text)
    browser.search.scripts.OnTextChanged(browser.search)
end

assert(#nav.items == 9 and nav.items[1].count == 4 and nav.items[2].count == 1)
assert(nav.items[3].label == TYPE and not nav.active[3]:IsEnabled())
assert(nav.items[4].label == "Ash" and nav.items[4].count == 1)
assert(nav.items[5].label == "Story" and nav.items[5].count == 3)
assert(nav.items[6].label == EXPANSION_FILTER_TEXT and not nav.active[6]:IsEnabled())
assert(nav.items[7].label == "Peak" and nav.items[8].label == "Lake" and nav.items[9].label == "Ash")
assert(nav.active[9].aprListRow.selected and not nav.active[4].aprListRow.selected,
    "The active expansion and a type with the same label must remain distinct")
assert(#browser.list.items == 2 and browser.typeLabel:GetText() == TYPE)
local normalWidth = browser.headers.category:GetWidth()
navigate(4)
assert(not nav.active[9].aprListRow.selected and browser.list.items[1].key == "other")
assert(#browser.category.options == 2 and browser.category.options[2].value == "Lake")
navigate(5)
assert(browser.typeLabel:GetText() == EXPANSION_FILTER_TEXT)
assert(browser.headers.category:GetFontString():GetText() == EXPANSION_FILTER_TEXT)
assert(browser.headers.category:GetWidth() > normalWidth)
assert(browser.count:GetText() == "Story (3)" and browser.category.options[1].value == false)
assert(#browser.category.options == 3 and browser.category.options[2].value == "Peak"
    and browser.category.options[3].value == "Ash", "Only expansions with this type are offered")
browser.headers.category.scripts.OnClick()
assert(browser.filters.sort == "expansion" and browser.headers.category.icon:IsShown())
assert(browser.list.items[1].key == "south" and browser.list.items[3].key == "locked")
assert(browser.list.active[1].category:GetText() == "Ash")
browser.list.active[1].scripts.OnEnter(browser.list.active[1])
assert(env.tooltip():find("Ash · Story", 1, true))
browser.headers.category.scripts.OnClick()
assert(browser.list.items[1].key == "north" and browser.list.items[3].key == "locked")
assert(browser.list.active[1].category:GetText() == "Peak")
choose(3)
assert(browser.count:GetText() == "Story (2 / 3)" and nav.active[5].aprListRow.selected)
assert(not nav.active[9].aprListRow.selected)
browser.search.scripts.OnEnter(browser.search)
assert(env.tooltip():find("Story · Ash", 1, true))
search("North")
assert(#browser.list.items == 0 and browser.category.value == "Ash")
search("")
browser.favorites.scripts.OnClick()
assert(#browser.list.items == 1 and browser.list.items[1].key == "south")
browser.favorites.scripts.OnClick()
choose(1)
assert(#browser.list.items == 3 and not browser.filters.expansion)
for _, width in ipairs({ 600, 880, 1240 }) do
    browser.frame:SetSize(width, 780)
    browser:Layout()
    assert(browser.search:GetWidth() > 0 and browser.search.point[4] + browser.search:GetWidth() < browser.typeLabel.point[4])
    assert(browser.typeLabel.point[4] + browser.typeLabel:GetWidth() < browser.category.point[4])
    local row = browser.list.active[1]
    assert(row.name:GetWidth() >= 82)
    assert(row.category:IsShown() == browser.headers.category:IsShown())
    assert(row.category.point[4] + 10 == browser.headers.category.point[4])
end
choose(3)
navigate(8)
assert(browser.filters.sort == "category" and browser.filters.descending)
assert(browser.headers.category:GetFontString():GetText() == TYPE and browser.headers.category:GetWidth() == normalWidth)
assert(browser.list.active[1].category:GetText() == "Ash" and browser.category.value == false)
assert(browser.count:GetText() == "Lake (1)")
choose(2)
navigate(5)
assert(#browser.list.items == 3 and not browser.filters.expansion)
navigate(2)
assert(browser.typeLabel:GetText() == TYPE and #browser.list.items == 1 and browser.list.items[1].community)
navigate(5)
choose(3)
browser.reset.scripts.OnClick()
assert(browser.filters.sort == "label" and browser.typeLabel:GetText() == TYPE and #browser.list.items == 4)
navigate(5)
choose(3)
APR.RouteQuestStepList.south, APR.RouteQuestStepList.locked = nil, nil
browser:Refresh(true)
assert(browser.category.value == false and browser.count:GetText() == "Story (1)")
APR.RouteQuestStepList.north = nil
browser:Refresh(true)
assert(browser.typeLabel:GetText() == TYPE and nav.active[1].aprListRow.selected and #browser.list.items == 1)

-- Historical categories are display aliases only. Old imports may be shared or edited again.
APRData.CustomRoute = {
    imported = { label = "Imported", category = "Quêtes", steps = {} },
    another = { label = "Different", category = "Quest", steps = {} },
    unrelated = { label = "Solo", category = "Quest tour", steps = {} },
}
APR:LoadCustomRoutes()
browser:Refresh(true)
local level = APR.CATEGORIES.Leveling
local matches = APR.RouteCatalog:Filter(browser.records, { category = level, query = level })
assert(#matches == 2 and matches[1].key == "another" and matches[2].key == "imported")
assert(#APR.RouteCatalog:Filter(browser.records, { category = "Quest tour" }) == 1)
assert(APRData.CustomRoute.imported.category == "Quêtes" and APR.RouteQuestStepList.another.category == "Quest")
print("Retail route types: navigation, shared labels, filters, sorting, recycled rows and saved categories passed")
