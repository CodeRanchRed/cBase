-- Simulate two resources registering the same prompt and target IDs.
local owner, stop, loop, selected = 'one', nil, nil, 0
local live, serial = {}, 0
cBase = {}
function GetInvokingResource() return owner end
function GetCurrentResourceName() return 'cBase' end
function exports(name, fn) assert(cBase[name] == fn) end
function AddEventHandler(_, fn) stop = fn end
function CreateThread(fn) loop = coroutine.create(fn) end
Wait = coroutine.yield
function vector3(x) return setmetatable({ x = x }, { __sub = function(a,b) return string.rep('x', math.abs(a.x-b.x)) end }) end
local function noop() end
Citizen = { ResultAsInteger = noop, ResultAsLong = noop, ResultAsVector = noop,
    ReturnResultAnyway = noop, InvokeNative = function(hash, handle)
        if hash == 0x04F97DE45A519419 then -- UiPromptRegisterBegin
            serial = serial + 1
            live[serial] = true
            return serial
        elseif hash == 0x00EDE88D4D13CF59 then -- UiPromptDelete
            assert(live[handle])
            live[handle] = nil
        elseif hash == 0xA86D5F069399F44D then -- GetEntityCoords
            return vector3(0)
        elseif hash == 0xC92AC953F0A982AE then -- UiPromptHasStandardModeCompleted
            return 1
        end
    end }
dofile('client/interactions.lua')
cBase.CreatePrompt('p', 'Test', 1)
cBase.CreatePrompt('p', 'Test', 1)
assert(not live[1] and live[2])
owner = 'two'
cBase.CreatePrompt('p', 'Test', 1)
stop('one')
assert(not live[2] and live[3])
cBase.AddTarget('t', vector3(1), { label = 'Test', control = 1,
    onSelect = function(id) selected = selected + 1 cBase.RemoveTarget(id) end })
assert(coroutine.resume(loop))
assert(selected == 1 and not live[4])
stop('cBase')
assert(not next(live))
