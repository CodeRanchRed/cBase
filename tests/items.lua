-- Run from repository root with lua tests/items.lua
cBase, Config = {}, { QbrInventorySlots = 2 }
dofile('server/items.lua')
local item = { name = 'hammer', amount = 2, info = { quality = 75 } }
local items = { item }
local player = { PlayerData = { items = items }, Functions = {
    AddItem = function(name, count, slot, info)
        return name == 'hammer' and slot == 2 and count == 1 and info.quality == 90
    end,
    SetInventory = function(row, slot) items[slot] = row end,
    UpdatePlayerItems = function(slot) assert(slot == 1) end,
    RemoveItem = function(name, count, slot) return slot == 1 and count == 1 and name == 'hammer' end
} }
exports = {
    ['qbr-core'] = { GetPlayer = function() return player end },
    ['rsg-inventory'] = {
        GetItemBySlot = function(_, src, slot) return items[slot] end,
        SetItemInfo = function(_, src, slot, meta) items[slot].info = meta return true end,
        AddItem = function(_, src, name, count, slot, meta) return slot == false and meta.quality == 90 end,
        RemoveItem = function(_, src, name, count, slot) return name == 'hammer' and count == 1 and slot == 1 end
    },
    vorp_inventory = {
        getItemById = function(_, src, slot)
            if slot == 1 then return { metadata = item.info, name = item.name, count = 2 } end
        end,
        setItemMetadata = function(_, src, slot, meta, count) item.info = meta return count == 2 end,
        addItem = function(_, src, name, count, meta) return meta.quality == 90 end,
        subItemById = function(_, src, slot, cb, allow, count) return slot == 1 and count == 1 end
    }
}
function TriggerEvent(name, cb)
    assert(name == 'redemrp_inventory:getData')
    cb({
        getPlayerInventory = function() return { { name = item.name, amount = 2, meta = item.info } } end,
        getItem = function(src, key, meta)
            return {
                ItemInfo = {}, ItemAmount = 2,
                ChangeMeta = function(value) item.info = value end,
                AddItem = function(count, drop) return count == 1 and not drop and meta.quality == 90 end,
                RemoveItem = function(count) return count == 1 end
            }
        end
    })
end
for _, framework in ipairs({ 'qbrcore', 'rsg', 'vorp', 'redemrp' }) do
    cBase.framework = framework
    item.info = { quality = 75 }
    local meta, name, count = cBase.GetItemMetadata(9, 1)
    assert(meta.quality == 75 and name == 'hammer' and count == 2)
    assert(not cBase.GetItemMetadata(9, 3))
    assert(not cBase.RemoveItemBySlot(9, 1, 3))
    assert(not cBase.RemoveItemBySlot(9, 1, 1, 'axe'))
    assert(not cBase.SetItemMetadata(9, 1, {}, 'axe'))
    assert(not cBase.AddItemWithMetadata(9, 'hammer', -1, {}))
    assert(cBase.AddItemWithMetadata(9, 'hammer', 1, { quality = 90 }))
    assert(cBase.SetItemMetadata(9, 1, { quality = 85 }, name))
    assert(cBase.GetItemMetadata(9, 1).quality == 85)
    assert(cBase.RemoveItemBySlot(9, 1, 1, name))
end
