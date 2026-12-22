"""Positive and negative examples of the public route declaration language."""

from copy import deepcopy
from pathlib import Path
import re
import tempfile
import unittest

from lupa.lua51 import LuaError

from tests.routes.route_loader import ROOT, load_routes
from tests.routes.route_schema import InvalidRoute, RouteSchema


def seq(*values):
    return dict(enumerate(values, 1))


def examples():
    """Representative declarations, independent of any real guide or expansion."""
    values = {}
    for names, value in (
        ("ChromiePick DropQuest ExitTutorial GetFP GroupTask LearnProfession LeaveQuest NpcDismount "
         "SetHS UseDalaHS UseFlightPath UseGarrisonHS UseHS WarMode Waypoint DenyNPC MerchantNPC "
         "RaidIcon SpellTrigger Zone NodeID QuestLineSkip ExtraLine Gossip Brewery SparringRing "
         "InterfaceVersion InterfaceVersionExact HasAchievement DontHaveAchievement HasAura "
         "DontHaveAura HasSpell IsQuestOnQuest IsQuestNotOnQuest IsQuestCompleted IsQuestUncompleted "
         "InVehicle PickedLoa _index SkipForPrimaryProfessions", 1),
        ("Bloodlust Boat Tram Zeppelin DeathSkip Dontskipvid ExtraActionB InstanceQuest IsAdventureMap IsCampaignQuest "
         "MountVehicle NoArrow NoAutoFlightMap NoAutoAccept NoAutoTurnIn NonSkippableWaypoint ResetRoute "
         "RouteCompleted SingleWaypointDisplayDistance SpecialETAHide UseGlider UseHSIfAvailable VehicleExit Hardcore SelfFound AlliedRace", True),
        ("Done DoneDB PickUp PickUpDB QpartDB WaypointDB LeaveQuests GossipOptionIDs Zones OnlyInZones "
         "SkipInZones DontHaveSpell IsQuestReadyForTurnIn IsOneOfQuestsCompleted IsOneOfQuestsUncompleted "
         "IsOneOfQuestsCompletedOnAccount IsOneOfQuestsUncompletedOnAccount IsQuestsCompleted "
         "IsQuestsUncompleted IsQuestsCompletedOnAccount IsQuestsUncompletedOnAccount", seq(1, 2)),
        ("Range ETA EmoteETA GossipETA Level MinLevel MaxLevel SkipForLvl BeLvl Grind", 12.5),
        ("Qpart QpartPart Fillers", {123: seq(1, 2)}),
        ("Name _comment ExtraLineText ExtraLineText12 TrigText TrigText12", "Example"),
        ("Reputation ReputationLevel SkipForReputation", {"factionID": 1, "level": 4, "type": "standard"}),
        ("EnterInstance LeaveInstance EnterScenario DoScenario LeaveScenario TakePortal", {"mapID": 1, "questID": 2}),
        ("BuyMerchant LootItems", seq({"itemID": 1, "quantity": 2, "questID": 3})),
        ("SellItems BankDeposit BankWithdraw DestroyItems", {"items": seq(1, {"itemID": 2, "text": "Item"}), "npcID": 3}),
    ):
        values.update((key, deepcopy(value)) for key in names.split())
    values.update({
        "Dungeon": "RFC",
        "KillNPC": {"npcID": 11520, "name": "Taragaman the Hungerer", "dungeonKey": "RFC"},
        'SkipIfCooldown': seq({'itemID': 6948, 'operator': '<', 'seconds': 2, 'once': True}),
        "Faction": "Horde", "Race": seq("Orc", "Troll"), "Class": seq("WARRIOR", 3),
        "ClassNot": "MAGE", "ClassSpec": 253, "Gender": 3, "Event": "Remix",
        "Money": {"copper": 10, "operator": "<"},
        "VendorMoney": {"copper": 102, "operator": ">=", "equippedSlots": seq(16), "includeEquipped": False},
        "ItemCount": {"itemIDs": seq(1, 2), "count": 2, "includeBank": True, "includeUsableToys": False},
        "EquippedItemStat": {"slot": 16, "stat": "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", "value": 3.5,
                             "operator": "<", "precision": 1, "allowMissing": False},
        "EquippedItem": {"slot": 16, "itemID": 123, "invert": True},
        "Collection": {"itemID": 123, "quantity": 2},
        "SkillGoal": {"skillID": 8888, "rank": 42},
        "Skill": {"skill": "cooking", "rank": 50, "operator": ">=", "maximum": True},
        "AnyOf": seq({"Class": "MAGE"}, {"Not": {"HasSpell": 123}}),
        "AllOf": seq({"IsQuestCompleted": 1}, {"AnyOf": seq({"MinLevel": 5}, {"Hardcore": True})}),
        "Not": {"AllOf": seq({"HasAura": 1}, {"Money": {"copper": 10}})},
        "Note": seq("First instruction", "Second instruction"), "PreviewImages": seq("image.jpg"),
        "SelfFoundNote": seq("Gather", "Craft"),
        "FillerPreviewImages": {1: seq("optional-image.jpg")},
        "Coord": {"x": -42.5, "y": 123.5}, "Coords": seq({"Zone": 1, "x": 1, "y": 2}),
        "MapMarkers": seq({"x": 15, "y": 30}),
        "ZoneStepTrigger": {"x": 1, "y": 2, "Range": 10, "mapID": 2},
        "Button": {"123-1": 123}, "SpellButton": {"123-1": "Spell"}, "ItemTarget": "player",
        "UseItem": {"itemID": 123, "itemSpellID": 456}, "UseSpell": {"spellID": 123},
        "Treasure": {"questID": 123, "itemID": 456},
        "Achievement": {"achievementID": 123, "criteriaID": 456, "criteriaIndex": 1, "questID": 2},
        "Scenario": {"scenarioID": 123, "stepID": 456, "criteriaID": 0, "criteriaIndex": 1, "questID": 2},
        "Group": {"questID": 123, "Number": 3}, "DroppableQuest": {"Qid": 123, "MobId": 456, "Text": "Target"},
        "Buffs": seq({"spellId": 123, "tooltipMessage": "Buff"}),
        "LootMoney": {"copper": 10, "includeEquipped": True, "equippedSlots": seq(16, 17)},
        "SpellETA": {"spellID": 123, "seconds": 3}, "Emote": {"emote": "salute", "npcID": 0, "manual": True},
        "EquipItem": {"itemID": 123, "slot": 16}, "TameBeast": {"npcID": 123, "spellID": 1515},
        "Repair": {"npcID": 123, "minDurability": 90},
        "LearnSkill": {"spellIDs": seq(123, 456), "npcID": 789},
    })
    return values


class RouteSchemaTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalog = load_routes([])
        cls.schema = RouteSchema(cls.catalog)

    def test_skill_goal_requires_positive_integer_rank_and_skill_id(self):
        self.schema.step({"SkillGoal": {"skillID": 8888, "rank": 42}}, "step")
        for goal in ({}, {"skillID": 8888}, {"rank": 42}, {"skillID": 0, "rank": 42},
                     {"skillID": 8888, "rank": 0}, {"skillID": 8888, "rank": 4.2},
                     {"skillID": 8888, "rank": True}, {"skillID": "8888", "rank": 42},
                     {"skillID": 8888, "rank": 42, "quantity": 5},
                     {"skillID": 8888, "rank": 42, "maximum": True}):
            with self.subTest(goal=goal), self.assertRaises(InvalidRoute):
                self.schema.step({"SkillGoal": goal}, "step")

    def test_raid_icon_accepts_scalar_or_nonempty_npc_list(self):
        for value in (12345, seq(12345, 67890), seq(12345, 12345), {"npcID": 12345},
                      seq({"npcID": 12345, "questID": 42, "objectiveIndex": 2}, 67890)):
            with self.subTest(value=value):
                self.schema.step({"RaidIcon": value}, "step")
        for value in (0, -1, 1.5, True, "12345", {}, seq(0), seq(1, "2"),
                      {2: 12345}, {"npcID": 12345, "questID": 0}, seq(seq(12345))):
            with self.subTest(invalid=value), self.assertRaises(InvalidRoute):
                self.schema.step({"RaidIcon": value}, "step")

    def test_every_declared_option_has_positive_and_negative_examples(self):
        data = examples()
        self.assertEqual(set(data), set(self.schema.step_fields) |
                         {"ExtraLineText", "ExtraLineText12", "TrigText", "TrigText12"})
        for name, value in data.items():
            with self.subTest(option=name):
                self.schema.step({name: value}, "step")
                with self.assertRaises(InvalidRoute):
                    self.schema.step({name: None}, "step")
                with self.assertRaisesRegex(InvalidRoute, "unknown field"):
                    self.schema.step({name + "Typo": value}, "step")

    def test_all_conditions_in_nested_and_parallel_contexts(self):
        for name in self.schema.condition_fields:
            value = examples()[name]
            with self.subTest(condition=name):
                condition = {"AnyOf": seq({"AllOf": seq({"Not": {name: value}})})}
                self.schema.validate("test", {"label": "Test", "steps": {}, "parallelSteps": seq(
                    {"conditions": condition, "steps": seq({"Note": "Example"})})})
                with self.assertRaises(InvalidRoute):
                    self.schema.condition({"Not": {name: None}}, "condition")

    def test_standalone_steps_cannot_contain_only_conditions_and_metadata(self):
        stubs = [{}, {"_index": 1, "_comment": "No instruction"}, {"SelfFoundNote": "No default instruction"}]
        stubs.extend({name: examples()[name], "_index": 1} for name in self.schema.condition_fields)
        for step in stubs:
            for content in (
                {"steps": seq(step)},
                {"steps": {}, "parallelSteps": seq({"conditions": {"Class": "MAGE"}, "steps": seq(step)})},
                {"scenarios": seq({"scenarioID": 1, "steps": seq(step)})},
                {"steps": seq({"scenarioID": 1, "steps": seq(step)})},
            ):
                with self.subTest(step=step, content=content), self.assertRaisesRegex(
                    InvalidRoute, "standalone step requires content beyond conditions and metadata"
                ):
                    self.schema.validate("synthetic", {"label": "Synthetic", **content})

        for instruction in (
            {"Note": "Keep this instruction"}, {"ExtraLineText": "Keep this hint"},
            {"Waypoint": 101}, {"BuyMerchant": seq({"itemID": 102, "quantity": 1})},
            {"Done": seq(103)}, {"RouteCompleted": True}, {"PickUp": {}},
        ):
            with self.subTest(instruction=instruction):
                self.schema.validate("synthetic", {"label": "Synthetic", "steps": seq(
                    {"IsQuestUncompleted": 104, "_index": 1, **instruction})})

    def test_dungeon_instance_ids_are_not_ui_map_ids(self):
        for name in ("EnterInstance", "LeaveInstance"):
            self.schema.step({name: {"dungeonKey": "ROL"}}, "step")
            self.schema.step({name: {"mapID": 1}}, "step")
            for invalid in ({}, {"instanceID": 16611}, {"dungeonKey": None}, {"dungeonKey": "unknown"}):
                with self.subTest(name=name, invalid=invalid), self.assertRaises(InvalidRoute):
                    self.schema.step({name: invalid}, "step")

    def test_instance_entrance_selection_requires_dungeon_context(self):
        self.schema.step({"EnterInstance": {"dungeonKey": "ROL", "entranceID": "invented-door"}}, "step")
        for rule in ({"mapID": 1, "entranceID": "invented-door"},
                     {"dungeonKey": "ROL", "entranceID": ""},
                     {"dungeonKey": "ROL", "entranceID": 1}):
            with self.subTest(rule=rule), self.assertRaises(InvalidRoute):
                self.schema.step({"EnterInstance": rule}, "step")
        with self.assertRaises(InvalidRoute):
            self.schema.step({"LeaveInstance": {"dungeonKey": "ROL", "entranceID": "invented-door"}}, "step")

    def test_recorded_world_coordinate_identity_is_optional_and_explicit(self):
        self.schema.step({"Coord": {"x": 12.5, "y": -40, "mapID": 2512, "instanceID": 0}}, "step")
        self.schema.step({"Coord": {"x": 12.5, "y": -40, "z": -4.5}}, "step")
        self.schema.step({"Coord": {"x": 12.5, "y": -40, "indoors": True}}, "step")
        self.schema.step({"Coords": seq({"Zone": 1, "x": 12, "y": 8, "z": 0},
                                        {"Zone": 2, "Coord": {"x": 15, "y": 16, "z": 100, "indoors": False}})}, "step")
        self.schema.step({"EnterScenario": {"mapID": 2269}}, "step")
        self.schema.step({"LeaveScenario": {"mapID": 2269}, "NoArrow": True}, "step")
        for invalid in ({"x": 1, "y": 2, "instanceID": -1}, {"x": 1, "y": 2, "instanceID": "2601"},
                        {"x": 1, "y": 2, "z": float("inf")}, {"x": 1, "y": 2, "z": "95"},
                        {"x": 1, "y": 2, "indoors": "true"}):
            with self.assertRaises(InvalidRoute):
                self.schema.step({"Coord": invalid}, "step")

    def test_static_search_markers(self):
        self.schema.step({"MapMarkers": seq({"x": -10, "y": 20},
                                            {"x": 30, "y": 40, "mapID": 1, "instanceID": 0})}, "step")
        for invalid in ({}, seq({"x": 1}), seq({"x": 1, "y": float("nan")}),
                        seq({"x": 1, "y": 2, "mapID": "1"}), "1,2"):
            with self.subTest(value=invalid), self.assertRaises(InvalidRoute):
                self.schema.step({"MapMarkers": invalid}, "step")

    def test_filler_preview_images(self):
        self.schema.step({"FillerPreviewImages": {12: seq("a.jpg", "b.jpg"), 34: seq("c.jpg")}}, "step")
        for invalid in ("image.jpg", {0: seq("image.jpg")}, {"12": seq("image.jpg")},
                        {12: {}}, {12: "image.jpg"}, {12: seq(1)}, {12: seq("")}):
            with self.subTest(value=invalid), self.assertRaises(InvalidRoute):
                self.schema.step({"FillerPreviewImages": invalid}, "step")

    def test_primary_profession_limit(self):
        for count in (1, 2, 3):
            self.schema.condition({"SkipForPrimaryProfessions": count}, "condition")
        for invalid in (0, -1, 1.5, True, "2", {}, seq(1, 2)):
            with self.subTest(value=invalid), self.assertRaises(InvalidRoute):
                self.schema.condition({"SkipForPrimaryProfessions": invalid}, "condition")

    def test_conditional_optional_merchant_purchases(self):
        self.schema.step({"BuyMerchant": seq({"itemID": 2678, "quantityFromItemID": 6889,
            "targetStock": True, "optional": True, "isSupply": True, "reserveCopper": 100,
            "conditions": {"Skill": {"skill": "cooking", "rank": 50, "operator": "<"}}})}, "step")
        self.schema.step({"BuyMerchant": seq({"itemID": 1, "quantity": 1,
                                              "isSupply": True, "supplyType": "drink"})}, "step")
        self.schema.step({"BuyMerchant": seq({"itemID": 1, "quantity": 1,
                                              "Achievement": {"achievementID": 20, "criteriaID": 42}})}, "step")
        for entry in ({"itemID": 1}, {"itemID": 1, "quantity": 1, "optional": "yes"},
                      {"itemID": 1, "quantity": 1, "Achievement": {"criteriaID": 42}},
                      {"itemID": 1, "quantity": 1, "isSupply": "yes"},
                      {"itemID": 1, "quantity": 1, "supplyType": "ammo"},
                      {"itemID": 1, "quantity": 1, "reserveCopper": -1},
                      {"itemID": 1, "quantityFromItemID": 0},
                      {"itemID": 1, "quantity": 1, "bagSlots": 0},
                      {"itemID": 1, "quantity": 1, "conditions": {"BuyMerchant": seq(1)}}):
            with self.subTest(entry=entry), self.assertRaises(InvalidRoute):
                self.schema.step({"BuyMerchant": seq(entry)}, "step")
        self.schema.step({"BuyMerchant": seq({"itemID": 1, "quantity": 1, "isSupply": False})}, "step")

    def test_classic_ammunition_slot_conditions(self):
        condition = {"EquippedItemStat": {"slot": 0, "stat": "LEVEL", "value": 30,
                                           "operator": "<=", "allowMissing": True}}
        self.schema.condition(condition, "condition")
        self.schema.step({"BuyMerchant": seq({"itemID": 3030, "quantity": 400,
                                              "conditions": condition})}, "step")
        for slot in (-1, 0.5, 20):
            with self.subTest(slot=slot), self.assertRaises(InvalidRoute):
                self.schema.condition({"EquippedItemStat": {
                    **condition["EquippedItemStat"], "slot": slot}}, "condition")

    def test_multiple_spell_buttons_for_one_quest_or_objective(self):
        for value in (2050, "Lesser Heal", seq(2050, 1243), seq(2050, "Power Word: Fortitude")):
            for key in ("5648", "5648-1"):
                with self.subTest(key=key, value=value):
                    self.schema.step({"SpellButton": {key: value}}, "step")
        for value in ({}, {2: 1243}, seq(2050, 0), seq(True), seq(""), seq(seq(2050)), seq(2050.5)):
            with self.subTest(value=value), self.assertRaises(InvalidRoute):
                self.schema.step({"SpellButton": {"5648": value}}, "step")

    def test_explicit_item_target_is_restricted_to_player(self):
        self.schema.step({"UseItem": {"itemID": 101}, "ItemTarget": "player"}, "step")
        self.schema.step({"Button": {"202": 101}, "ItemTarget": "player"}, "step")
        for target in ("target", "mouseover", "[@player]", "", 1, True):
            with self.subTest(target=target), self.assertRaises(InvalidRoute):
                self.schema.step({"Button": {"202": 101}, "ItemTarget": target}, "step")

    def test_multiple_item_buttons_for_one_quest_or_objective(self):
        for value in (12345, seq(12345, 67890)):
            for key in ("5648", "5648-1"):
                with self.subTest(key=key, value=value):
                    self.schema.step({"Button": {key: value}}, "step")
        for value in ({}, {2: 12345}, seq(12345, 0), seq(True), seq("Item"), seq(seq(12345)), seq(1.5)):
            with self.subTest(value=value), self.assertRaises(InvalidRoute):
                self.schema.step({"Button": {"5648": value}}, "step")

    def test_equipment_lists(self):
        for name in ("EquippedItem", "EquippedItemStat"):
            entry = examples()[name]
            with self.subTest(condition=name):
                value = seq(entry, {**entry, "slot": 17})
                self.schema.step({name: value}, "step")
                self.schema.condition({"AnyOf": seq({"Not": {name: value}})}, "condition")
                for invalid in ({}, seq({}), seq(entry, {**entry, "slot": 20}),
                                {2: entry}, {**value, "slot": 16}):
                    with self.assertRaises(InvalidRoute):
                        self.schema.condition({name: invalid}, "condition")

    def test_vendor_money_invalid_options(self):
        for invalid in ({}, {"copper": -1}, {"copper": 102, "operator": "="},
                        {"copper": 102, "equippedSlots": seq(20)},
                        {"copper": 102, "includeEquipped": 1}):
            with self.subTest(value=invalid), self.assertRaises(InvalidRoute):
                self.schema.condition({"VendorMoney": invalid}, "condition")

    def test_nested_objects_reject_unknown_fields(self):
        def mutations(value):
            if isinstance(value, dict):
                if any(isinstance(key, str) for key in value):
                    yield {**deepcopy(value), "unknownOption": True}
                for key, nested in value.items():
                    for replacement in mutations(nested):
                        yield {**deepcopy(value), key: replacement}
        for name, value in examples().items():
            for mutated in mutations(value):
                with self.subTest(option=name), self.assertRaises(InvalidRoute):
                    self.schema.step({name: mutated}, "step")

    def test_collection_quantity_from_skill(self):
        for goal in ({"skill": "cooking", "rank": 50}, {"skillID": 185, "rank": 10}):
            self.schema.step({"LootItems": seq({"itemID": 769, "quantityFromSkill": goal})}, "step")
        for goal in ({"rank": 50}, {"skill": "cooking"}, {"skill": "cooking", "rank": 0},
                     {"skill": "cooking", "rank": 10, "unknown": True}):
            with self.subTest(goal=goal), self.assertRaises(InvalidRoute):
                self.schema.step({"LootItems": seq({"itemID": 769, "quantityFromSkill": goal})}, "step")

    def test_metadata_prefabs_and_scenarios(self):
        route = {"label": "Example", "category": "Campaign", "expansion": "Midnight", "gameVersion": "retail",
                 "author": "APR", "authors": seq("One", "Two"), "community": True,
                 "source": "community", "description": "A route description",
                 "mapID": 1, "conditions": {"Level": 10, "AnyOf": seq({"Hardcore": False})},
                 "legacyLabels": seq("Old name"), "levelRange": {"min": 12, "max": 18},
                 "schedule": {"holidayID": 47, "reset": "daily"},
                 "autoStartOnMap": True, "notSkippable": True,
                 "hiddenFromSelection": True, "temporary": True, "sojournerAchievementID": 1, "delve": {},
                 "steps": seq({"Note": "Example"}), "scenarios": seq({"label": "Scenario", "scenarioID": 1,
                     "index": 1, "steps": seq({"Note": "Example"})}),
                 "parallelSteps": seq({"conditions": {"Class": 1}, "steps": seq({"Note": "Example"})}),
                 "requiredRoute": seq("previous"), "syncFallback": "standard",
                 "nextRoute": seq("next", {"route": "branch", "conditions": {"Race": "Orc"}}),
                 "prefab": {"leveling": 1, "speedrun": {"index": 2, "endLevel": 60, "conditions": {"MinLevel": 10}}}}
        self.assertEqual(set(route), set(self.schema.route_fields))
        self.schema.validate("test", route)
        area = {**route, "schedule": {"areaPoiID": 12, "reset": "repeatable", "scenarioID": 8}}
        self.schema.validate("test", area)
        self.schema.validate("test", {**area, "schedule": {**area["schedule"], "locationIndex": 3}})
        del area["mapID"]
        with self.assertRaises(InvalidRoute):
            self.schema.validate("test", area)
        for key in route:
            with self.subTest(field=key), self.assertRaises(InvalidRoute):
                self.schema.validate("test", {**route, key: None})
        for patch in ({"extRoute": {}}, {"conditions": {"HasSpell": 1}},
                      {"conditions": {"Not": {"Done": seq(1)}}}, {"syncFallback": ""},
                      {"schedule": {"holidayID": 0, "reset": "weekly"}},
                      {"schedule": {"holidayID": 3, "reset": "weekly", "locationIndex": 1}},
                      {"schedule": {"areaPoiID": 12, "reset": "repeatable", "locationIndex": 0}},
                      {"schedule": {"areaPoiID": 12, "reset": "repeatable", "locationIndex": 1.5}},
                      {"schedule": {"areaPoiID": 12, "reset": "occurrence"}},
                      {"schedule": {"holidayID": 3, "areaPoiID": 12, "reset": "daily"}},
                      {"prefab": {"leveling": {"index": 1, "conditons": {}}}},
                      {"prefab": {"speedrun": {"index": 1, "endLevel": 0}}},
                      {"prefab": {"speedrun": {"index": 1, "endLevel": "60"}}},
                      {"scenarios": seq({"scenarioID": 1, "steps": seq({"Unknown": True})})},
                      {"nextRoute": seq({"route": "next", "conditions": {"Done": seq(1)}})}):
            with self.subTest(patch=patch), self.assertRaises(InvalidRoute):
                self.schema.validate("test", {**route, **patch})

    def test_account_conditions_in_route_selection(self):
        route = {"label": "Example", "steps": {}}
        for name in ("IsQuestsCompletedOnAccount", "IsQuestsUncompletedOnAccount",
                     "IsOneOfQuestsCompletedOnAccount", "IsOneOfQuestsUncompletedOnAccount"):
            with self.subTest(field=name):
                condition = {name: seq(17, 18)}
                self.schema.validate("example", {**route, "conditions": condition})
                self.schema.validate("example", {**route, "conditions": {"AllOf": seq({"Not": condition})}})
                for invalid in ({}, seq(0), seq("17"), True):
                    with self.assertRaises(InvalidRoute):
                        self.schema.validate("example", {**route, "conditions": {name: invalid}})

    def test_level_range_metadata(self):
        for levels in ({"min": 4, "max": 12}, {"min": 13}, {"max": 18}, {"min": 9, "max": 9}):
            with self.subTest(levels=levels):
                self.schema.validate("fixture", {"label": "Invented", "steps": {}, "levelRange": levels})
        for levels in ({}, {"min": 0}, {"max": True}, {"min": "8"}, {"min": 1.5},
                       {"min": 20, "max": 19}, {"min": 4, "label": "text"}, seq(4, 12)):
            with self.subTest(levels=levels), self.assertRaises(InvalidRoute):
                self.schema.validate("fixture", {"label": "Invented", "steps": {}, "levelRange": levels})

    def test_supported_alternative_forms_and_empty_placeholders(self):
        for step in ({"LearnSkill": {"allAvailable": True}}, {"LearnSkill": {"spellID": 1}},
                     {"SellItems": {"junk": True}}, {"BankDeposit": seq(1, 2)},
                     {"Money": {"copper": 0, "operator": "~="}}, {"ItemCount": {"itemID": 1, "count": 0}},
                     {"Skill": {"skillID": 171}}, {"Skill": {"name": "Localized profession"}},
                     {"TakePortal": {"mapID": 1}}, {"TakePortal": {"questID": 1}},
                     {"SpellETA": {"itemID": 1, "seconds": 2}}, {"DontHaveSpell": 1},
                     {"Coords": {84: {"x": 1, "y": 2}, 85: {"Coord": {"x": 3, "y": 4}}}},
                     {"Coord": seq({"mapID": 84, "Coord": {"x": 1, "y": 2}})},
                     {"LootItems": seq({"itemID": 123})},
                     {"Note": "Text", "ExtraLineText2": seq("First", "Second")},
                     {"Grind": {"level": 10, "xp": -100}}, {"PickUp": {}, "Qpart": {1: {}}},
                     {"AnyOf": {}, "AllOf": {}}):
            with self.subTest(step=step):
                self.schema.step(step, "step")
        for profile in self.catalog.profiles:
            self.schema.step({"MinLevel": profile}, "step")

    def test_sell_items_optional_quest_link(self):
        for sale in ({"junk": True}, {"items": seq(7073, 7074)},
                     {"items": seq(7073), "junk": True, "npcID": 54}):
            with self.subTest(sale=sale):
                self.schema.step({"SellItems": {**sale, "questID": 4641}}, "step")
        for quest_id in (0, -1, True, "4641", seq(4641), 1.5):
            with self.subTest(quest_id=quest_id), self.assertRaises(InvalidRoute):
                self.schema.step({"SellItems": {"junk": True, "questID": quest_id}}, "step")
        with self.assertRaises(InvalidRoute):
            self.schema.step({"SellItems": {"questID": 4641}}, "step")

    def test_sell_items_equipped_slots(self):
        for sale in ({"equippedSlots": seq(16)}, {"equippedSlots": seq(16, 18), "junk": True},
                     {"equippedSlots": seq(16), "items": seq(36), "questID": 789}):
            with self.subTest(sale=sale):
                self.schema.step({"SellItems": sale}, "step")
        for slots in ({}, seq(0), seq(20), seq(True), seq("16"), seq(16.5), {2: 16}):
            with self.subTest(slots=slots), self.assertRaises(InvalidRoute):
                self.schema.step({"SellItems": {"equippedSlots": slots}}, "step")
        for action in ("BankDeposit", "BankWithdraw", "DestroyItems"):
            with self.subTest(action=action), self.assertRaises(InvalidRoute):
                self.schema.step({action: {"items": seq(36), "equippedSlots": seq(16)}}, "step")

    def test_invalid_types_ranges_required_fields_and_lists(self):
        for step in ({"PickUp": {2: 1}}, {"PickUp": {"1": 1}}, {"PickUp": seq(True)},
                     {"Coord": {"x": 1}}, {"Coord": {"x": float("nan"), "y": 1}},
                     {"Coord": {"x": 1, "y": float("inf")}}, {"UseItem": {"questID": 1}},
                     {"Qpart": {"123": seq(1)}}, {"Button": {"123-bad": 1}},
                     {"EquipItem": {"itemID": 1, "slot": 20}}, {"Class": "MAGGE"},
                     {"ClassSpec": 999999}, {"MinLevel": "missing-profile"}, {"MinLevel": {"level": 10, "xpp": 1}},
                     {"AnyOf": seq({"Done": seq(1)})}, {"Not": {"Money": {"copper": 1, "operator": "="}}},
                     {"Money": {"copper": -1}}, {"ItemCount": {"count": 1}}, {"TakePortal": {}},
                     {"LearnSkill": {"allAvailable": False}}, {"SellItems": {"junk": False}},
                     {"NoArrow": 1}, {"PreviewImages": "image.jpg"}, {"TrigTextBad": "text"}):
            with self.subTest(step=step), self.assertRaises(InvalidRoute):
                self.schema.step(step, "step")

    def test_outdoor_kill_requires_explicit_map_and_dungeon_contexts_must_match(self):
        outdoor = {"KillNPC": {"npcID": 3100, "name": "Boar"}, "Zone": 1411}
        self.schema.step(outdoor, "step")
        for invalid in ({"KillNPC": outdoor["KillNPC"]},
                        {**outdoor, "Zone": seq(1411)},
                        {**outdoor, "Dungeon": "RFC"},
                        {"Dungeon": "RFC", "KillNPC": {"npcID": 11517, "name": "boss", "dungeonKey": "WC"}}):
            with self.subTest(invalid=invalid), self.assertRaises(InvalidRoute):
                self.schema.step(invalid, "step")

    def test_schema_covers_engine_condition_and_primary_action_names(self):
        sources = "\n".join((ROOT / path).read_text(encoding="utf8") for path in
                            ("APR-Core/utils/RouteUtils.lua", "APR-Core/utils/RouteConditions.lua"))
        condition_names = set(re.findall(r"\b(?:conditions|c)\.([A-Z]\w*)", sources)) - {"WarMode"}
        self.assertEqual(condition_names, set(self.schema.condition_fields))
        source = (ROOT / "APR-Core/utils/StepUtils.lua").read_text(encoding="utf8")
        declarations = re.findall(r"APR\.(?:main|secondary)StepOptions\s*=\s*\{(.*?)\}", source, re.S)
        self.assertEqual(len(declarations), 2)
        actions = set(re.findall(r'"(\w+)"', " ".join(declarations)))
        self.assertFalse(actions - self.schema.step_fields.keys(), "New engine actions need a schema rule")

    def test_loader_rejects_lua_errors_unknown_constants_globals_and_duplicate_routes(self):
        for source in ("APR.RouteQuestStepList['x'] = {", "APR.RouteQuestStepList['x'] = {label = missing}",
                       "APR.RouteQuestStepList['x'] = {conditions = {Class = APR.Classes.Magge}}",
                       "APR.RouteQuestStepList['x'] = {}; APR.RouteQuestStepList['x'] = {}",
                       "APR.RouteQuestStepList['x'] = {steps = function() end}"):
            with self.subTest(source=source), tempfile.TemporaryDirectory() as directory:
                path = Path(directory) / "route.lua"
                path.write_text(source, encoding="utf8")
                with self.assertRaises((ValueError, LuaError)):
                    load_routes([path])

    def test_loader_preserves_unknown_fields_for_schema_errors(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "route.lua"
            path.write_text('APR.RouteQuestStepList["test"] = {label="Test", steps={{AnyOf={{Money={coppr=1}}}}}}', encoding="utf8")
            catalog = load_routes([path])
            with self.assertRaisesRegex(InvalidRoute, r"test.steps.*AnyOf.*Money"):
                RouteSchema(catalog).validate("test", catalog.routes["test"])
