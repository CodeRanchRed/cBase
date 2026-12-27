-- Client-only MetaPed overlay. Never write the character provider's saved outfit.
local invoke, ptr = Citizen.InvokeNative, Citizen.PointerValueInt
local active
local function variant(ped)
	invoke(0xCC8CA3E88256E58F, ped, false, true, true, true, false)
	invoke(0xAAB86462966168CE, ped, true)
end
local function read(hash, ped, index)
	return invoke(hash, ped, index, ptr(), ptr(), ptr(), ptr())
end
local function current()
	if active and (active.ped ~= PlayerPedId() or active.model ~= GetEntityModel(active.ped)) then
		active = nil
	end
	return active
end
local function restore(owner)
	local state = current()
	if not state or state.owner ~= owner then
		return false
	end
	for _, slot in ipairs(state.slots) do
		invoke(0xD710A5007C2AC539, state.ped, slot.category, 0)
		if slot.tag then
			invoke(0xBC6DF00D7A4A6819, state.ped, table.unpack(slot.tag))
		end
	end
	variant(state.ped)
	active = nil
	return true
end
local function wear(outfits)
	if current() then
		return false, "busy"
	end
	local ped = PlayerPedId()
	local model = GetEntityModel(ped)
	local sex = model == GetHashKey("mp_male") and "male" or model == GetHashKey("mp_female") and "female"
	local items = sex and type(outfits) == "table" and outfits[sex]
	if type(items) ~= "table" or not next(items) then
		return false, "unsupported"
	end
	local indexes = {}
	for i = 0, invoke(0x90403E8107B60E81, ped, Citizen.ResultAsInteger()) - 1 do
		indexes[invoke(0x9B90842304C938A7, ped, i, 0, Citizen.ResultAsInteger())] = i
	end
	local slots = {}
	for category, item in pairs(items) do
		if type(category) ~= "string" or (type(item) ~= "number" and type(item) ~= "string" and item ~= false) then
			return false, "invalid"
		end
		local slot = { category = GetHashKey(category), item = type(item) == "string" and GetHashKey(item) or item }
		local i = indexes[slot.category]
		if i then
			local d, a, n, m = read(0xA9C28516A6DC9D56, ped, i)
			slot.tag = { d, a, n, m, read(0xE7998FEC53A33BBE, ped, i) }
			for k = 1, 8 do
				if type(slot.tag[k]) ~= "number" then
					return false, "snapshot"
				end
			end
		end
		slots[#slots + 1] = slot
	end
	active = { owner = GetInvokingResource() or GetCurrentResourceName(), ped = ped, model = model, slots = slots }
	for _, slot in ipairs(slots) do
		invoke(0xD710A5007C2AC539, ped, slot.category, 0)
		if slot.item then
			invoke(0xD3A7B003ED343FD9, ped, slot.item, false, false, false)
			invoke(0xD3A7B003ED343FD9, ped, slot.item, false, true, false)
		end
	end
	variant(ped)
	return true
end
exports("WearWorkOutfit", wear)
exports("RestoreWorkOutfit", function()
	return restore(GetInvokingResource() or GetCurrentResourceName())
end)
exports("HasWorkOutfit", function()
	return current() ~= nil and active.owner == GetInvokingResource()
end)
AddEventHandler("onResourceStop", function(name)
	if active and (name == active.owner or name == GetCurrentResourceName()) then
		restore(active.owner)
	end
end)
