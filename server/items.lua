-- Inventory instance operations. Server resources only.
local function valid(n)
    return type(n) == 'number' and n > 0 and n <= 2147483647 and n % 1 == 0
end

local function redInventory()
    local inventory
    TriggerEvent('redemrp_inventory:getData', function(api) inventory = api end)
    return inventory
end

local function lookup(src, slot)
    if not valid(src) or not valid(slot) then return end
    local framework = cBase.framework
    if framework == 'vorp' then
        return exports.vorp_inventory:getItemById(src, slot)
    elseif framework == 'rsg' then
        return exports['rsg-inventory']:GetItemBySlot(src, slot)
    elseif framework == 'qbrcore' then
        local player = exports['qbr-core']:GetPlayer(src)
        if player then return player.PlayerData.items[slot], player.Functions end
    elseif framework == 'redemrp' then
        local api = redInventory()
        if not api then return end
        local items = api.getPlayerInventory(src)
        local row = items[slot]
        if not row then return end
        -- Empty metadata is a wildcard in RedEM. Never select another stack.
        if not next(row.meta or {}) then
            for i, other in ipairs(items) do
                if i ~= slot and other.name == row.name then return end
            end
        end
        local handle = api.getItem(src, row.name, row.meta or {})
        if handle.ItemAmount == row.amount then return row, handle end
    end
end

function cBase.GetItemMetadata(src, slot)
    local item = lookup(src, slot)
    if not item then return nil end
    local meta = item.metadata or item.info or item.meta
    return type(meta) == 'table' and meta or {}, item.name, item.amount or item.count
end

function cBase.AddItemWithMetadata(src, name, count, metadata)
    if not valid(src) or not valid(count) or type(name) ~= 'string' or name == ''
        or type(metadata) ~= 'table' then return false end
    local framework = cBase.framework
    if framework == 'vorp' then
        return exports.vorp_inventory:addItem(src, name, count, metadata) == true
    elseif framework == 'rsg' then
        return exports['rsg-inventory']:AddItem(src, name, count, false, metadata) == true
    elseif framework == 'qbrcore' then
        local player = exports['qbr-core']:GetPlayer(src)
        if not player then return false end
        -- Automatic stacking can discard new quality data.
        for slot = 1, Config.QbrInventorySlots do
            if not player.PlayerData.items[slot] then
                return player.Functions.AddItem(name, count, slot, metadata) == true
            end
        end
    elseif framework == 'redemrp' then
        local api = redInventory()
        if not api or not next(metadata) then return false end
        local item = api.getItem(src, name, metadata)
        if not item.ItemInfo or not item.AddItem then return false end
        -- RedEM may partially grant a batch on capacity failure.
        if count ~= 1 then return false end
        return item.AddItem(count, false) == true
    end
    return false
end

function cBase.SetItemMetadata(src, slot, metadata, expectedName)
    if type(metadata) ~= 'table' then return false end
    local item, handle = lookup(src, slot)
    if not item or (expectedName and item.name ~= expectedName) then return false end
    local framework = cBase.framework
    if framework == 'vorp' then
        return exports.vorp_inventory:setItemMetadata(src, slot, metadata, item.count) == true
    elseif framework == 'rsg' then
        return exports['rsg-inventory']:SetItemInfo(src, slot, metadata) == true
    elseif framework == 'qbrcore' then
        item.info = metadata
        handle.SetInventory(item, slot)
        handle.UpdatePlayerItems(slot)
        return true
    elseif framework == 'redemrp' and handle.ChangeMeta then
        handle.ChangeMeta(metadata)
        return true
    end
    return false
end

function cBase.RemoveItemBySlot(src, slot, count, expectedName)
    if not valid(count) then return false end
    local item, handle = lookup(src, slot)
    if not item or (expectedName and item.name ~= expectedName)
        or count > (item.amount or item.count or 0) then return false end
    local framework = cBase.framework
    if framework == 'vorp' then
        return exports.vorp_inventory:subItemById(src, slot, nil, false, count) == true
    elseif framework == 'rsg' then
        return exports['rsg-inventory']:RemoveItem(src, item.name, count, slot) == true
    elseif framework == 'qbrcore' then
        return handle.RemoveItem(item.name, count, slot) == true
    elseif framework == 'redemrp' and handle.RemoveItem then
        return handle.RemoveItem(count) == true
    end
    return false
end
