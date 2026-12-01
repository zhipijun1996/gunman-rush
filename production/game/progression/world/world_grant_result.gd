class_name WorldGrantResult
extends RefCounted
## A grant transaction reports the rights actually added by its accepted state change.
## Catalog metadata identifies an individual specimen when several items use the same counter.
const COUNTERS := {"health_fragment":"health_shard","resonance_fragment":"resonance_shard","equipment_capacity_collectible":"capacity_upgrades","attack_alloy":"attack_alloy","skill_core":"skill_core"}
const ABILITIES := {"intro_active_skill":"共鸣脉冲","W":"壁攀装置","H":"钩索","D":"二段跳","Q":"反冲保护"}
const RESOURCE_NAMES := {"note":"音符","health":"生命补给","time_energy":"时能补给","resonance":"共鸣补给"}

static func description(field: String,key: String,kind: StringName,id: String,title: String) -> Dictionary:
	return {"field":field,"key":key,"kind":kind,"id":id,"title":title}

static func catalog_item(row: Dictionary) -> Dictionary:
	var kind: String = row.reward_kind
	var item := str(row.get("formal_item_id",""))
	var title := str(row.display_name) if row.get("display_name") is String else ""
	if COUNTERS.has(kind):
		return description("inventory",COUNTERS[kind],kind,item,title)
	if kind in ["branch_material","exploration_tool"]:
		return description("inventory",item,kind,item,title)
	if kind in ["movement_ability","active_skill","weapon_unlock","key"]:
		var event: String=row.existing_world_event
		return description("flags",event,&"key" if kind=="key" else &"ability",event,ABILITIES.get(event,title))
	if kind=="main_story" and row.delivery_mode=="exchange" and row.get("formal_item_id") is String:
		return description("receipts",row.id,&"gear_epilogue",item,"齿轮回礼 · 终章")
	return {}

static func action_items(action: Dictionary) -> Array[Dictionary]:
	var items: Array[Dictionary]=[]
	for id: String in action.get("grant_presentation",{}):
		var art: Dictionary=action.grant_presentation[id]
		var entry:=description("inventory",id,&"inventory_item",id,art.title)
		entry.art_path=art.art_path
		items.append(entry)
	return items

static func action_error(action: Dictionary) -> String:
	var inventory: Variant=action.get("inventory_grants",{})
	var presentation: Variant=action.get("grant_presentation",{})
	if not inventory is Dictionary or not presentation is Dictionary: return "invalid_action_inventory"
	for id: Variant in presentation:
		var art: Variant=presentation[id]
		if not inventory.has(id) or not art is Dictionary or not art.get("title") is String or art.title.strip_edges().is_empty(): return "invalid_grant_presentation:"+str(id)
		var path: Variant=art.get("art_path")
		if not path is String or not path.begins_with("res://") or not ResourceLoader.exists(path,"Texture2D") or not load(path) is Texture2D:
			return "invalid_grant_art:"+str(id)
	for id: Variant in inventory:
		if not id is String or not WorldRoomValidation.number(inventory[id]) or inventory[id]<=0 or floorf(inventory[id])!=inventory[id]:
			return "invalid_action_inventory:"+str(id)
		if id!="time_gear" and not presentation.has(id) and WorldAcquisitionPresentation.inventory_kind(id)==&"":
			return "missing_grant_presentation:"+id
	return ""

static func resolve(before: Dictionary,after: Dictionary,descriptions: Array) -> Array[Dictionary]:
	var awards: Array[Dictionary]=[]
	var inventory_hints := {}
	for detail: Dictionary in descriptions:
		match detail.get("field",""):
			"inventory": inventory_hints[detail.key]=detail
			"flags","receipts":
				if detail.key in after[detail.field] and detail.key not in before[detail.field]:
					awards.append(detail)
			"resource":
				# The pickup measured the actor's live resource before staging the capped refill.
				if detail.quantity>0: awards.append(detail)
	for item: String in after.services.owned:
		var level := int(after.services.owned[item])
		var previous := int(before.services.owned.get(item,0))
		if level<=previous: continue
		var title: String=EquipmentCatalog.item(item).name
		if previous>0: title+=" Lv%d"%level
		awards.append(description("owned",item,&"equipment",item,title))
	for gear: String in after.gear_ids.carried:
		if gear not in before.gear_ids.carried and gear not in before.gear_ids.delivered:
			awards.append(description("gear",gear,&"gear",gear,"失步齿轮 "+gear))
	for key: String in after.inventory:
		var count:=int(after.inventory[key])-int(before.inventory.get(key,0))
		# These two counters mirror the unique gear ledger.
		if count<=0 or key in ["time_gear","delivered_gears"]: continue
		var award: Dictionary=inventory_hints.get(key,description("inventory",key,&"inventory_item",key,key))
		award=award.duplicate()
		award.quantity=count
		awards.append(award)
	return awards
