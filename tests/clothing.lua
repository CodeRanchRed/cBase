local api, owner, restored, stop = {}, "job", false
function exports(name, fn)
	api[name] = fn
end
function GetInvokingResource()
	return owner
end
function GetCurrentResourceName()
	return "cBase"
end
function PlayerPedId()
	return 42
end
function GetHashKey(name)
	return name
end
function GetEntityModel()
	return "mp_female"
end
function AddEventHandler(_, fn)
	stop = fn
end
Citizen = {
	PointerValueInt = function()
		return 0
	end,
	ResultAsInteger = function()
		return 0
	end,
}
function Citizen.InvokeNative(hash, ped, ...)
	if hash == 0x90403E8107B60E81 then
		return 1
	end
	if hash == 0x9B90842304C938A7 then
		return "pants"
	end
	if hash == 0xA9C28516A6DC9D56 then
		return 1, 2, 3, 4
	end
	if hash == 0xE7998FEC53A33BBE then
		return 5, 6, 7, 8
	end
	if hash == 0xBC6DF00D7A4A6819 then
		restored = table.concat({ ... }, ",") == "1,2,3,4,5,6,7,8"
	end
end
dofile("client/clothing.lua")
assert(not api.WearWorkOutfit({ male = { pants = 1 } }))
assert(api.WearWorkOutfit({ female = { pants = 2 } }))
assert(api.HasWorkOutfit())
owner = "other"
assert(not api.RestoreWorkOutfit())
assert(not api.WearWorkOutfit({ female = { pants = 3 } }))
stop("job")
assert(restored and not api.HasWorkOutfit())
print("PASS clothing snapshot, ownership and stop cleanup")
