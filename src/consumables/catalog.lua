local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "Consumables"
local Consumables = ItruliaQoL:GetModule(moduleName)

Consumables.buffAura = "AURA"
Consumables.buffFood = "FOOD"
Consumables.buffWeapon = "WEAPON"

---@class ConsumableGroup
---@field key string
---@field label string
---@field buff string
---@field requiresFood boolean?
---@field items ConsumableEntry[]

---@class ConsumableEntry
---@field itemId number
---@field buffSpellId number?

---@type ConsumableGroup[]
Consumables.groups = {
    {
        key = "FLASK",
        label = "Flasks",
        buff = Consumables.buffAura,
        items = {
            { itemId = 13510, buffSpellId = 17626 },
            { itemId = 13512, buffSpellId = 17628 },
            { itemId = 13511, buffSpellId = 17627 },
            { itemId = 13513, buffSpellId = 17629 },
            { itemId = 13506, buffSpellId = 17624 },
            { itemId = 274273, buffSpellId = 1293740 },
            { itemId = 274274, buffSpellId = 1293741 },
            { itemId = 274275, buffSpellId = 1293742 },
            { itemId = 274276, buffSpellId = 1293743 },
        },
    },
    {
        key = "ELIXIR",
        label = "Elixirs",
        buff = Consumables.buffAura,
        items = {
            { itemId = 9206, buffSpellId = 11405 },
            { itemId = 250351, buffSpellId = 1250986 },
            { itemId = 247755, buffSpellId = 1245249 },
            { itemId = 5206, buffSpellId = 5665 },
            { itemId = 13453, buffSpellId = 17537 },
            { itemId = 9187, buffSpellId = 11334 },
            { itemId = 13452, buffSpellId = 17538 },
            { itemId = 250328, buffSpellId = 1250918 },
            { itemId = 12820, buffSpellId = 17038 },
            { itemId = 246948, buffSpellId = 17038 },
            { itemId = 13454, buffSpellId = 17539 },
            { itemId = 9155, buffSpellId = 11390 },
            { itemId = 9264, buffSpellId = 11474 },
            { itemId = 250343, buffSpellId = 1250972 },
            { itemId = 6373, buffSpellId = 7844 },
            { itemId = 21546, buffSpellId = 1310077 },
            { itemId = 17708, buffSpellId = 21920 },
            { itemId = 250337, buffSpellId = 1250940 },
            { itemId = 250338, buffSpellId = 1250941 },
            { itemId = 13447, buffSpellId = 17535 },
            { itemId = 250348, buffSpellId = 1250981 },
            { itemId = 250333, buffSpellId = 1250926 },
            { itemId = 9179, buffSpellId = 11396 },
            { itemId = 250347, buffSpellId = 1250979 },
            { itemId = 250341, buffSpellId = 1250948 },
            { itemId = 20007, buffSpellId = 24363 },
            { itemId = 250336, buffSpellId = 1250932 },
            { itemId = 250335, buffSpellId = 1250931 },
            { itemId = 250329, buffSpellId = 1250920 },
            { itemId = 13445, buffSpellId = 11348 },
            { itemId = 20004, buffSpellId = 24361 },
            { itemId = 9088, buffSpellId = 11371 },
        },
    },
    {
        key = "JUJU",
        label = "Juju",
        buff = Consumables.buffAura,
        items = {
            { itemId = 12451, buffSpellId = 16323 },
            { itemId = 12460, buffSpellId = 16329 },
            { itemId = 12455, buffSpellId = 16326 },
            { itemId = 12458, buffSpellId = 16327 },
        },
    },
    {
        key = "BLASTED_LANDS",
        label = "Blasted Lands",
        buff = Consumables.buffAura,
        items = {
            { itemId = 8410, buffSpellId = 10667 },
            { itemId = 8411, buffSpellId = 10668 },
            { itemId = 8412, buffSpellId = 10669 },
            { itemId = 8423, buffSpellId = 10692 },
            { itemId = 8424, buffSpellId = 10693 },
        },
    },
    {
        key = "FOOD",
        label = "Food",
        buff = Consumables.buffFood,
        items = {
            { itemId = 250081, buffSpellId = 1248406 },
            { itemId = 250068, buffSpellId = 1248406 },
            { itemId = 250070, buffSpellId = 1248422 },
            { itemId = 250071, buffSpellId = 1248422 },
            { itemId = 20452, buffSpellId = 1248422 },
            { itemId = 13934, buffSpellId = 1249519 },
            { itemId = 13928, buffSpellId = 1249523 },
            { itemId = 21023, buffSpellId = 25661 },
            { itemId = 13933, buffSpellId = 1249520 },
            { itemId = 13935, buffSpellId = 1249520 },
            { itemId = 249870, buffSpellId = 1249927 },
            { itemId = 249876, buffSpellId = 1249926 },
            { itemId = 250066, buffSpellId = 1248421 },
            { itemId = 250067, buffSpellId = 1248421 },
        },
    },
    {
        key = "SPECIAL_FOOD",
        label = "Special food",
        buff = Consumables.buffAura,
        requiresFood = true,
        items = {
            { itemId = 12217, buffSpellId = 15852 },
        },
    },
    {
        key = "ALCOHOL",
        label = "Alcohol",
        buff = Consumables.buffAura,
        items = {
            { itemId = 21151, buffSpellId = 25804 },
            { itemId = 18284, buffSpellId = 22790 },
            { itemId = 18269, buffSpellId = 22789 },
        },
    },
    {
        key = "WEAPON",
        label = "Weapon oils and stones",
        buff = Consumables.buffWeapon,
        items = {
            { itemId = 18262 },
            { itemId = 12404 },
            { itemId = 23122 },
            { itemId = 12643 },
            { itemId = 3824 },
            { itemId = 3829 },
            { itemId = 20749 },
            { itemId = 20750 },
            { itemId = 20748 },
        },
    },
    {
        key = "POTION",
        label = "Potions",
        buff = Consumables.buffAura,
        items = {
            { itemId = 250937, buffSpellId = 1251932 },
            { itemId = 250943, buffSpellId = 1251940 },
            { itemId = 13442, buffSpellId = 17528 },
            { itemId = 250949, buffSpellId = 1251948 },
            { itemId = 13455, buffSpellId = 17540 },
            { itemId = 13457, buffSpellId = 17543 },
            { itemId = 13458, buffSpellId = 17546 },
            { itemId = 13456, buffSpellId = 17544 },
            { itemId = 13459, buffSpellId = 17548 },
            { itemId = 13461, buffSpellId = 17549 },
            { itemId = 3387, buffSpellId = 3169 },
            { itemId = 5634, buffSpellId = 6615 },
        },
    },
}

local groupByItem = {}
local buffSpellByItem = {}
local foodBuffSpells = {}
local catalogOrder = {}

for _, group in ipairs(Consumables.groups) do
    for _, entry in ipairs(group.items) do
        groupByItem[entry.itemId] = group
        buffSpellByItem[entry.itemId] = entry.buffSpellId
        catalogOrder[#catalogOrder + 1] = entry.itemId

        if group.buff == Consumables.buffFood and entry.buffSpellId then
            foodBuffSpells[entry.buffSpellId] = true
        end
    end
end

---@return ConsumableGroup?
function Consumables:GetGroup(itemId)
    return groupByItem[itemId]
end

function Consumables:GetBuffSpellId(itemId)
    return buffSpellByItem[itemId]
end

function Consumables:GetFoodBuffSpells()
    return foodBuffSpells
end

function Consumables:GetCatalogItems()
    return catalogOrder
end
