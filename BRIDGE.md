# Inventory and interaction bridge

Server resources obtain the API with `local base = exports.cBase:GetBase()`.
Use a numeric server ID, positive integer count and positive integer slot.
Never forward client metadata or trust client item selections. Read the stack
immediately before mutation and recheck its identity, quantity and quality.

- `base.AddItemWithMetadata(src, name, count, metadata)` returns a boolean.
- `base.GetItemMetadata(src, slot)` returns metadata, name and count, or nil.
- `base.SetItemMetadata(src, slot, metadata, expectedName)` updates the whole stack.
  Pass the complete metadata table. VORP merges keys and can consolidate stacks.
- `base.RemoveItemBySlot(src, slot, count, expectedName)` removes from one stack.
  Both mutations return a boolean. Pass the optional expected name to reject mismatches.

These calls do not implement transactions. Use unique items for individual repairs.
VORP uses the crafted item ID. RSG requires GetItemBySlot and SetItemInfo.
QBR uses a free slot for grants. Match Config.QbrInventorySlots to the core.
RedEM uses the current one-based getPlayerInventory position, which can change.
RedEM rejects ambiguous empty metadata lookups and accepts only one item with
nonempty metadata per grant because the backend can partially fill larger requests.
Do not retry failed batch grants as independent units without reconciliation.

## Client exports

Use direct exports to associate registrations with the calling resource.
IDs are resource-local strings. Re-registering replaces the previous entry.

- `exports.cBase:CreatePrompt(id, label, control)` returns a native handle.
- `exports.cBase:PromptCompleted(id)` checks a standard prompt while active.
- `exports.cBase:DeletePrompt(id)` releases it.
- `exports.cBase:AddTarget(id, coords, options)` registers a proximity point.
  Supply x, y, z and options.label, options.control, options.onSelect(id)
  and optionally options.distance in metres (default 2). Only the nearest
  in-range point displays its native prompt. Validate actions on the server.
- `exports.cBase:RemoveTarget(id)` unregisters the point.

Remove interactions when unavailable. Resource stop also clears registrations.
Native references from [RedLookup](https://redlookup.com/natives), compiled from
alloc8or, femga and Cfx.re (CC BY-NC-SA 4.0).

## Verification

Run `lua tests/items.lua` and `lua tests/interactions.lua` from the repository root.
On a staging RedM server, grant two different qualities of the same item, update
one, remove one and reconnect to check persistence. Repeat with a full inventory.
Walk between two points and restart the consuming resource and cBase separately.
Check prompt visibility, callback count and cleanup on each restart.
