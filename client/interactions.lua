-- Native prompts and nearest-point interaction targets. Hashes from RedLookup.
local invoke = Citizen.InvokeNative
local prompts, targets = {}, {}
local active
local resource = GetCurrentResourceName()

local function owner()
    return GetInvokingResource() or resource -- GET_INVOKING_RESOURCE
end

local function key(id)
    return owner() .. ':' .. id
end

local function create(label, control)
    local handle = invoke(0x04F97DE45A519419, Citizen.ResultAsInteger()) -- UiPromptRegisterBegin
    if not handle or handle == 0 then return end
    invoke(0xB5352B7494A08258, handle, control) -- UiPromptSetControlAction
    local text = invoke(0xFA925AC00EB830B9, 10, 'LITERAL_STRING', label, Citizen.ResultAsLong()) -- VarString
    invoke(0x5DD02A8318420DD7, handle, text) -- UiPromptSetText
    invoke(0xCC6656799977741B, handle, true) -- UiPromptSetStandardMode
    invoke(0x8A0FB4D03A630D21, handle, true) -- UiPromptSetEnabled
    invoke(0x71215ACCFDE075EE, handle, true) -- UiPromptSetVisible
    invoke(0xF7AA2696A22AD8B9, handle) -- UiPromptRegisterEnd
    return handle
end

local function clear(entry)
    if entry and entry.handle then
        invoke(0x00EDE88D4D13CF59, entry.handle) -- UiPromptDelete
        entry.handle = nil
    end
    if active == entry then active = nil end
end

local function completed(entry)
    return entry and entry.handle and invoke(0xC92AC953F0A982AE, entry.handle, 0,
        Citizen.ReturnResultAnyway(), Citizen.ResultAsInteger()) == 1 or false -- UiPromptHasStandardModeCompleted
end

function cBase.DeletePrompt(id)
    local k = key(id)
    clear(prompts[k])
    prompts[k] = nil
end

function cBase.CreatePrompt(id, label, control)
    cBase.DeletePrompt(id)
    local handle = create(label, control)
    if handle then prompts[key(id)] = { owner = owner(), handle = handle } end
    return handle
end

function cBase.PromptCompleted(id)
    return completed(prompts[key(id)])
end

function cBase.RemoveTarget(id)
    local k = key(id)
    clear(targets[k])
    targets[k] = nil
end

function cBase.AddTarget(id, coords, options)
    assert(options.label and options.control and options.onSelect, 'Missing target options')
    local point = vector3(coords.x, coords.y, coords.z)
    cBase.RemoveTarget(id)
    targets[key(id)] = {
        owner = owner(), id = id, point = point, distance = options.distance or 2.0,
        label = options.label, control = options.control, select = options.onSelect
    }
    return true
end

CreateThread(function()
    while true do
        local nearest, range
        if next(targets) then
            local ped = invoke(0x096275889B8E0EE0, Citizen.ResultAsInteger()) -- PlayerPedId
            local pos = invoke(0xA86D5F069399F44D, ped, true, false, Citizen.ResultAsVector()) -- GetEntityCoords
            for _, target in pairs(targets) do
                local distance = #(target.point - pos)
                if distance <= target.distance and (not range or distance < range) then
                    nearest, range = target, distance
                end
            end
        end
        if nearest ~= active then
            clear(active)
            if nearest then
                nearest.handle = create(nearest.label, nearest.control)
                if nearest.handle then active = nearest end
            end
        end
        if completed(active) then
            local ok, err = pcall(active.select, active.id)
            if not ok then print(err) end
        end
        Wait(active and 0 or 500)
    end
end)

AddEventHandler('onClientResourceStop', function(name)
    for _, entries in ipairs({ prompts, targets }) do
        for k, entry in pairs(entries) do
            if name == resource or entry.owner == name then
                clear(entry)
                entries[k] = nil
            end
        end
    end
end)

for _, name in ipairs({ 'CreatePrompt', 'DeletePrompt', 'PromptCompleted', 'AddTarget', 'RemoveTarget' }) do
    exports(name, cBase[name])
end
