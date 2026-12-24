//CYBERPUNK BUILD - rebuild and delete before release
/proc/cyberpunk_area_turfs(area/target_area)
	var/list/turfs = list()
	if(!target_area)
		return turfs
	for(var/list/zlevel_turfs as anything in target_area.get_zlevel_turf_lists())
		turfs += zlevel_turfs
	return turfs

/proc/cyberpunk_is_apartment_area(area/target_area)
	if(istype(target_area, /area/station/commons/dorms/persistent_apartment) || istype(target_area, /area/station/commons/dorms/apartment1) || istype(target_area, /area/station/commons/dorms/apartment2))
		return TRUE
	if(istype(target_area, /area/cyberpunk/city/housing/apartment))
		return TRUE
	return islist(target_area?.cyberpunk_world_tags) && ("apartment" in target_area.cyberpunk_world_tags)

/proc/cyberpunk_is_business_area(area/target_area)
	if(istype(target_area, /area/station/service/business))
		return TRUE
	if(istype(target_area, /area/cyberpunk/city/business))
		return TRUE
	return islist(target_area?.cyberpunk_world_tags) && ("business" in target_area.cyberpunk_world_tags)

/obj/structure/cyberpunk_vehicle_parking
	name = "vehicle parking anchor"
	desc = "A parking anchor for persistent vehicles."
	icon = 'icons/obj/structures.dmi'
	icon_state = "rack"
	anchored = TRUE
	density = FALSE

/obj/structure/cyberpunk_vehicle_parking/examine(mob/user)
	. = ..()
	. += span_notice("Стоянка предприятия. Личный зарегистрированный транспорт сохраняется через терминал гаража.")

/proc/cyberpunk_persistent_read_var(datum/source, var_name, fallback = null)
	if(!source || !(var_name in source.vars))
		return fallback
	return source.vars[var_name]

/proc/cyberpunk_persistent_write_var(datum/target, var_name, value)
	if(!target || !(var_name in target.vars))
		return FALSE
	target.vars[var_name] = value
	return TRUE

/proc/cyberpunk_persistent_capture_reagents(atom/movable/thing)
	var/list/reagent_records = list()
	if(!thing?.reagents)
		return reagent_records
	for(var/datum/reagent/reagent as anything in thing.reagents.reagent_list)
		reagent_records += list(list(
			"type" = "[reagent.type]",
			"volume" = reagent.volume,
		))
	return reagent_records

/proc/cyberpunk_persistent_capture_movable(atom/movable/thing, turf/base_turf, turf/center, obj/machinery/active_terminal, depth = 0, allow_vehicle = FALSE, personal = FALSE, equipment_only = FALSE)
	if(istype(thing, /obj/structure/cyberpunk_nomad_body) || istype(thing, /obj/structure/nomad_hatch))
		return null
	var/obj/item/gear = thing
	if(!personal && istype(gear) && (gear.cp13_asset_id || gear.cp13_issued))
		return null
	if(!thing || thing == active_terminal || istype(thing, /obj/structure/holopay) || istype(thing, /obj/machinery/cyberpunk_garage_terminal) || ismob(thing) || istype(thing, /obj/item/cyberpunk_business_delivery_crate) || istype(thing, /obj/vehicle/ridden/cyberpunk/avi/warehouse))
		return null
	// A folded beacon returns to the terminal on restore. Only the deployed pad has a position.
	if(istype(thing, /obj/item/cyberpunk_business_beacon))
		return null
	var/is_persistent_vehicle = allow_vehicle && istype(thing, /obj/vehicle/sealed/car/cyberpunk)
	if(!(isitem(thing) || istype(thing, /obj/machinery) || istype(thing, /obj/structure) || is_persistent_vehicle))
		return null
	var/list/req_access = cyberpunk_persistent_read_var(thing, "req_access")
	var/list/req_one_access = cyberpunk_persistent_read_var(thing, "req_one_access")
	var/list/machine_module_types = list()
	var/obj/machinery/machine = thing
	if(istype(machine) && length(machine.cyberpunk_machine_modules))
		for(var/datum/cyberpunk_machine_module/module as anything in machine.cyberpunk_machine_modules)
			if(cyberpunk_reorganized_corporations())
				machine_module_types += list(list("type" = "[module.type]", "manufacturer" = module.manufacturer))
			else
				machine_module_types += "[module.type]"
	var/list/vending_stock = list()
	var/obj/machinery/vending/vendor = thing
	if(istype(vendor))
		for(var/datum/data/vending_product/record as anything in vendor.product_records + vendor.coin_records + vendor.hidden_records)
			vending_stock += list(list(
				"path" = "[record.product_path]",
				"name" = record.name,
				"amount" = record.amount,
				"max_amount" = record.max_amount,
				"warehouse_items" = record.cyberpunk_warehouse_items?.Copy(),
			))
	var/obj/item/gun/gun = thing
	var/list/entry = list(
		"type" = "[thing.type]",
		"cyberpunk_weapon_serial" = istype(gun) ? gun.cyberpunk_weapon_serial : null,
		"name" = thing.name,
		"desc" = thing.desc,
		"x" = base_turf.x - center.x,
		"y" = base_turf.y - center.y,
		"z" = base_turf.z - center.z,
		"dir" = thing.dir,
		"pixel_x" = thing.pixel_x,
		"pixel_y" = thing.pixel_y,
		"pixel_z" = thing.pixel_z,
		"anchored" = thing.anchored,
		"density" = thing.density,
		"opacity" = thing.opacity,
		"alpha" = thing.alpha,
		"color" = thing.color,
		"icon_state" = thing.icon_state,
		"base_icon_state" = cyberpunk_persistent_read_var(thing, "base_icon_state"),
		"integrity" = cyberpunk_persistent_read_var(thing, "atom_integrity"),
		"max_integrity" = cyberpunk_persistent_read_var(thing, "max_integrity"),
		"machine_stat" = cyberpunk_persistent_read_var(thing, "machine_stat"),
		"manufacturer" = cyberpunk_persistent_read_var(thing, "manufacturer"),
		"corp_manufacturer" = cyberpunk_persistent_read_var(thing, "corp_manufacturer"),
		"cyberpunk_business_id" = cyberpunk_persistent_read_var(thing, "cyberpunk_business_id"),
		"cyberpunk_business_warehouse_linked" = cyberpunk_persistent_read_var(thing, "cyberpunk_business_warehouse_linked"),
		"cyberpunk_business_auto_restock" = cyberpunk_persistent_read_var(thing, "cyberpunk_business_auto_restock"),
		"cyberpunk_business_markup_percent" = cyberpunk_persistent_read_var(thing, "cyberpunk_business_markup_percent"),
		"cyberpunk_business_minimum_stock" = cyberpunk_persistent_read_var(thing, "cyberpunk_business_minimum_stock"),
		"cyberpunk_unload_business_id" = cyberpunk_persistent_read_var(thing, "business_id"),
		"cyberpunk_unload_business_name" = cyberpunk_persistent_read_var(thing, "business_name"),
		"cyberpunk_machine_modules" = machine_module_types,
		"cyberpunk_vending_stock" = vending_stock,
		"vending_credits" = istype(vendor) ? vendor.credits_contained : null,
		"business_bus_issued" = istype(vendor) ? vendor.business_bus_issued : null,
		"cyberpunk_corporate_markup" = istype(vendor) ? vendor.cyberpunk_corporate_markup_percent : null,
		"req_access" = islist(req_access) ? req_access.Copy() : null,
		"req_one_access" = islist(req_one_access) ? req_one_access.Copy() : null,
	)
	var/obj/machinery/door/door = thing
	if(istype(door))
		var/list/access_keys = list()
		for(var/datum/cyberpunk_crypto_key/key as anything in door.cyberpunk_crypto_keys)
			if(key.type == /datum/cyberpunk_crypto_key)
				access_keys += list(list("name" = key.name, "owner" = key.owner, "code" = key.code))
		entry["door_access_keys"] = access_keys
		entry["door_public_access"] = door.cyberpunk_public_access
		entry["door_requires_device_key"] = door.cyberpunk_requires_device_key
	var/list/reagent_records = cyberpunk_persistent_capture_reagents(thing)
	if(thing.reagents)
		entry["reagents"] = reagent_records
	var/obj/item/item = thing
	if(istype(item))
		if(isnum(item.custom_price) && item.custom_price > 0)
			entry["custom_price"] = item.custom_price
		entry["item_quality"] = item.cyberpunk_quality
		entry["item_manufacturer"] = item.get_cyberpunk_manufacturer()
		entry["resource_quality"] = item.resource_quality
		if(item.cyberpunk_recovered_scrap)
			entry["recovered_scrap"] = TRUE
			entry["scrap_analyzed"] = item.cyberpunk_scrap_analyzed
		entry["weapon_assembled"] = item.cyberpunk_weapon_assembled
		if(item.cyberpunk_equipment_form)
			entry["equipment_material"] = item.cyberpunk_equipment_material
		if(item.cyberpunk_weapon_form)
			entry["weapon_material"] = item.cyberpunk_weapon_material
		var/obj/item/stack/stack = item
		var/units = istype(stack) ? stack.get_amount() : 1
		if(istype(stack))
			entry["stack_amount"] = units
		var/list/materials = list()
		for(var/datum/material/material as anything in item.custom_materials)
			materials["[material.type]"] = item.custom_materials[material] / max(units, 1)
		entry["item_materials"] = materials
		var/list/modules = list()
		for(var/datum/cyberpunk_item_module/module as anything in item.cyberpunk_modules)
			modules += list(list("type" = "[module.type]", "quality" = module.quality, "manufacturer" = module.manufacturer, "tier" = module.module_tier, "variant" = module.module_variant))
		entry["item_modules"] = modules
		var/obj/item/cyberpunk_item_module/module_item = item
		if(istype(module_item))
			entry["module_tier"] = module_item.module_tier
			entry["module_variant"] = module_item.module_variant
		var/obj/item/seeds/seed = item
		if(istype(seed))
			entry["plant_genetics"] = seed.cyberpunk_capture_genetics()
	var/obj/item/clothing/clothing = thing
	if(istype(clothing) && islist(clothing.cyberpunk_custom_design_data))
		entry["clothing_design"] = clothing.cyberpunk_custom_design_data.Copy()
	if(istype(machine) && islist(machine.component_parts) && depth < 3)
		var/list/parts = list()
		for(var/datum/component as anything in machine.component_parts)
			var/list/part_record
			if(istype(component, /datum/stock_part))
				part_record = list("stock_part" = "[component.type]")
			else if(isitem(component))
				part_record = cyberpunk_persistent_capture_movable(component, base_turf, center, active_terminal, depth + 1, equipment_only = equipment_only)
			if(part_record)
				part_record["wear"] = machine.get_cyberpunk_component_wear(component)
				parts += list(part_record)
		if(length(parts) == length(machine.component_parts))
			entry["machine_parts"] = parts
		else if(equipment_only)
			return null
		entry["machine_failure"] = machine.cyberpunk_machine_failure_state
	if(is_persistent_vehicle)
		var/obj/vehicle/sealed/car/cyberpunk/vehicle = thing
		entry["cyberpunk_vehicle"] = vehicle.cyberpunk_to_persistent_record()
	if(equipment_only)
		entry -= "reagents"
		entry -= "vending_credits"
		for(var/list/row as anything in entry["cyberpunk_vending_stock"])
			row["amount"] = 0
			row -= "warehouse_items"
	if(!equipment_only && depth < 3 && length(thing.contents))
		var/list/content_records = list()
		var/obj/machinery/reagentgrinder/grinder = thing
		if(istype(grinder))
			entry["has_machine_slots"] = TRUE
		for(var/atom/movable/content as anything in thing.contents)
			if(islist(entry["machine_parts"]) && (content in machine.component_parts))
				continue
			var/list/content_entry = cyberpunk_persistent_capture_movable(content, base_turf, center, active_terminal, depth + 1)
			if(content_entry)
				if(istype(grinder) && content == grinder.beaker)
					content_entry["machine_slot"] = "beaker"
				content_records += list(content_entry)
		if(length(content_records))
			entry["contents"] = content_records
	var/obj/structure/cable/cable = thing
	if(istype(cable))
		entry["cable_layer"] = cable.cable_layer
		entry["banned_links"] = cable.banned_links
	var/obj/machinery/power/cyberpunk_generator/corporate_collector/collector = thing
	if(istype(collector))
		entry["collector"] = collector.capture_billing()
	return entry

/proc/cyberpunk_persistent_capture_parked_vehicles(obj/structure/cyberpunk_vehicle_parking/parking, area/target_area, turf/center, obj/machinery/active_terminal, list/captured_vehicles)
	var/list/entries = list()
	if(!parking || !target_area || !center)
		return entries
	for(var/turf/nearby_turf as anything in range(1, parking))
		if(!nearby_turf || get_area(nearby_turf) != target_area)
			continue
		for(var/obj/vehicle/sealed/car/cyberpunk/vehicle as anything in nearby_turf.contents)
			if(vehicle.registered_owner || vehicle.towed_body || captured_vehicles[vehicle])
				continue
			var/list/entry = cyberpunk_persistent_capture_movable(vehicle, nearby_turf, center, active_terminal, allow_vehicle = TRUE)
			if(!entry)
				continue
			captured_vehicles[vehicle] = TRUE
			entries += list(entry)
	return entries

/proc/cyberpunk_persistent_restore_movable(list/entry, atom/location, area/target_area, turf/center, obj/machinery/active_terminal, equipment_only = FALSE)
	if(!islist(entry) || !location || (equipment_only && (entry["contents"] || entry["reagents"])))
		return null
	var/movable_path = text2path("[entry["type"]]")
	if(!ispath(movable_path, /atom/movable) || ispath(movable_path, /obj/structure/cyberpunk_nomad_body) || ispath(movable_path, /obj/structure/nomad_hatch))
		return null
	var/turf/target_turf = isturf(location) ? location : get_turf(location)
	if(!target_turf || (target_area && get_area(target_turf) != target_area))
		return null
	var/atom/movable/restored_atom
	if(ispath(movable_path, /obj/item/stack) && isnum(entry["stack_amount"]))
		restored_atom = new movable_path(location, max(1, round(entry["stack_amount"])), FALSE)
	else
		restored_atom = new movable_path(location)
	if(QDELETED(restored_atom) || restored_atom == active_terminal)
		return null
	var/obj/item/restored_item = restored_atom
	if(istype(restored_item) && isnum(entry["item_quality"]))
		cyberpunk_persistent_restore_item(restored_item, entry)
	if(istype(restored_item) && isnum(entry["custom_price"]) && entry["custom_price"] > 0)
		restored_item.custom_price = entry["custom_price"]
	restored_atom.name = entry["name"] || restored_atom.name
	restored_atom.desc = entry["desc"] || restored_atom.desc
	restored_atom.dir = entry["dir"] || SOUTH
	restored_atom.pixel_x = entry["pixel_x"] || 0
	restored_atom.pixel_y = entry["pixel_y"] || 0
	restored_atom.pixel_z = entry["pixel_z"] || 0
	restored_atom.anchored = !!entry["anchored"]
	restored_atom.density = !!entry["density"]
	restored_atom.opacity = !!entry["opacity"]
	restored_atom.alpha = isnum(entry["alpha"]) ? entry["alpha"] : restored_atom.alpha
	restored_atom.color = entry["color"] || restored_atom.color
	if(entry["icon_state"])
		restored_atom.icon_state = entry["icon_state"]
	cyberpunk_persistent_write_var(restored_atom, "base_icon_state", entry["base_icon_state"])
	cyberpunk_persistent_write_var(restored_atom, "atom_integrity", entry["integrity"])
	cyberpunk_persistent_write_var(restored_atom, "max_integrity", entry["max_integrity"])
	cyberpunk_persistent_write_var(restored_atom, "machine_stat", entry["machine_stat"])
	cyberpunk_persistent_write_var(restored_atom, "manufacturer", entry["manufacturer"])
	cyberpunk_persistent_write_var(restored_atom, "corp_manufacturer", entry["corp_manufacturer"])
	cyberpunk_persistent_write_var(restored_atom, "cyberpunk_business_id", entry["cyberpunk_business_id"])
	cyberpunk_persistent_write_var(restored_atom, "cyberpunk_business_warehouse_linked", entry["cyberpunk_business_warehouse_linked"])
	cyberpunk_persistent_write_var(restored_atom, "cyberpunk_business_auto_restock", entry["cyberpunk_business_auto_restock"])
	cyberpunk_persistent_write_var(restored_atom, "cyberpunk_business_markup_percent", entry["cyberpunk_business_markup_percent"])
	cyberpunk_persistent_write_var(restored_atom, "cyberpunk_business_minimum_stock", entry["cyberpunk_business_minimum_stock"])
	cyberpunk_persistent_write_var(restored_atom, "business_id", entry["cyberpunk_unload_business_id"])
	cyberpunk_persistent_write_var(restored_atom, "business_name", entry["cyberpunk_unload_business_name"])
	var/list/req_access = entry["req_access"]
	if(islist(req_access))
		cyberpunk_persistent_write_var(restored_atom, "req_access", req_access.Copy())
	var/list/req_one_access = entry["req_one_access"]
	if(islist(req_one_access))
		cyberpunk_persistent_write_var(restored_atom, "req_one_access", req_one_access.Copy())
	var/obj/machinery/door/door = restored_atom
	if(istype(door) && islist(entry["door_access_keys"]))
		door.cyberpunk_public_access = !!entry["door_public_access"]
		door.cyberpunk_requires_device_key = !!entry["door_requires_device_key"]
		for(var/list/key_record as anything in entry["door_access_keys"])
			if(!islist(key_record) || !istext(key_record["code"]) || !length(key_record["code"]))
				continue
			door.add_cyberpunk_crypto_key(new /datum/cyberpunk_crypto_key(key_record["name"], key_record["owner"], key_record["code"]))
	if(restored_atom.reagents && islist(entry["reagents"]))
		restored_atom.reagents.clear_reagents()
		for(var/list/reagent_entry as anything in entry["reagents"])
			var/reagent_path = text2path("[reagent_entry["type"]]")
			var/volume = max(0, reagent_entry["volume"] || 0)
			if(ispath(reagent_path, /datum/reagent) && volume)
				restored_atom.reagents.add_reagent(reagent_path, volume)
	var/obj/item/gun/restored_gun = restored_atom
	if(istype(restored_gun) && istext(entry["cyberpunk_weapon_serial"]))
		restored_gun.cyberpunk_weapon_serial = entry["cyberpunk_weapon_serial"]
	var/obj/item/clothing/clothing = restored_atom
	if(istype(clothing) && islist(entry["clothing_design"]))
		clothing.cyberpunk_apply_design(entry["clothing_design"])
	var/obj/vehicle/sealed/car/cyberpunk/vehicle = restored_atom
	var/list/vehicle_record = entry["cyberpunk_vehicle"]
	if(istype(vehicle) && islist(vehicle_record))
		vehicle.cyberpunk_apply_persistent_record(vehicle_record)
	var/obj/machinery/restored_machine = restored_atom
	if(istype(restored_machine) && islist(entry["cyberpunk_machine_modules"]))
		QDEL_LIST(restored_machine.cyberpunk_machine_modules)
		for(var/module_entry in entry["cyberpunk_machine_modules"])
			var/list/module_record = islist(module_entry) ? module_entry : null
			var/module_type = text2path(module_record ? module_record["type"] : "[module_entry]")
			if(!ispath(module_type, /datum/cyberpunk_machine_module))
				continue
			var/datum/cyberpunk_machine_module/module = new module_type
			if(istext(module_record?["manufacturer"]))
				module.manufacturer = module_record["manufacturer"]
			if(restored_machine.can_install_cyberpunk_module(module, null))
				LAZYADD(restored_machine.cyberpunk_machine_modules, module)
				module.on_install(restored_machine, null)
			else
				qdel(module)
		if(equipment_only && length(restored_machine.cyberpunk_machine_modules) != length(entry["cyberpunk_machine_modules"]))
			qdel(restored_atom)
			return null
	if(istype(restored_machine) && islist(entry["machine_parts"]))
		var/parts_restored = cyberpunk_persistent_restore_machine_parts(restored_machine, entry["machine_parts"], target_area, center, active_terminal, equipment_only)
		if(equipment_only && !parts_restored)
			qdel(restored_atom)
			return null
		var/failure = entry["machine_failure"]
		if(failure in list("offline", "short", "jammed", "network", "unsafe", "wrong_function"))
			restored_machine.set_cyberpunk_failure_state(failure)
	var/obj/machinery/vending/restored_vendor = restored_atom
	if(istype(restored_vendor) && islist(entry["cyberpunk_vending_stock"]))
		if(isnum(entry["vending_credits"]))
			restored_vendor.credits_contained = max(0, entry["vending_credits"])
		restored_vendor.business_bus_issued = !!entry["business_bus_issued"]
		restored_vendor.cyberpunk_corporate_markup_percent = clamp(entry["cyberpunk_corporate_markup"] || 0, -100, 500)
		for(var/list/stock_entry as anything in entry["cyberpunk_vending_stock"])
			for(var/datum/data/vending_product/record as anything in restored_vendor.product_records + restored_vendor.coin_records + restored_vendor.hidden_records)
				if(stock_entry["path"] ? "[record.product_path]" != stock_entry["path"] : record.name != stock_entry["name"])
					continue
				if(isnum(stock_entry["amount"]))
					record.amount = max(0, round(stock_entry["amount"]))
					if(restored_vendor.cyberpunk_business_id && record.amount > 0)
						record.cyberpunk_sale_available = TRUE
				var/list/saved_warehouse_items = stock_entry["warehouse_items"]
				if(islist(saved_warehouse_items))
					record.cyberpunk_warehouse_items = saved_warehouse_items.Copy()
				break
	var/obj/item/surgery_tray/tray = restored_atom
	if(istype(tray))
		// Full trays spawn a kit on creation. The snapshot already contains
		// the remaining tools, including the case where every tool was removed.
		for(var/obj/item/tool in tray.contents)
			qdel(tool)
		tray.set_tray_mode(!tray.density)
	if(islist(entry["contents"]))
		var/obj/machinery/reagentgrinder/grinder = restored_atom
		var/obj/item/reagent_containers/legacy_beaker
		var/beaker_candidates = 0
		for(var/list/content_entry as anything in entry["contents"])
			var/atom/movable/restored_content = cyberpunk_persistent_restore_movable(content_entry, restored_atom, target_area, center, active_terminal)
			if(istype(restored_vendor, /obj/machinery/vending/custom) && isitem(restored_content))
				var/obj/machinery/vending/custom/shop = restored_vendor
				shop.register_stock_item(restored_content)
			if(!istype(grinder) || !istype(restored_content, /obj/item/reagent_containers))
				continue
			if(content_entry["machine_slot"] == "beaker")
				grinder.beaker = restored_content
			else if(!entry["has_machine_slots"] && restored_content.is_open_container())
				legacy_beaker = restored_content
				beaker_candidates++
		if(istype(grinder))
			if(!grinder.beaker && beaker_candidates == 1)
				grinder.beaker = legacy_beaker
			grinder.update_appearance(UPDATE_OVERLAYS)
	if(istype(tray))
		tray.update_appearance()
	if(istype(vehicle) && islist(vehicle_record))
		vehicle.cyberpunk_after_persistent_restore(vehicle_record)
	return restored_atom

/proc/cyberpunk_persistent_restore_machine_parts(obj/machinery/machine, list/records, area/target_area, turf/center, obj/machinery/active_terminal, equipment_only = FALSE)
	var/list/restored_parts = list()
	var/list/restored_wear = list()
	for(var/list/record as anything in records)
		var/datum/part
		if(record["stock_part"])
			var/stock_part_type = text2path(record["stock_part"])
			part = GLOB.stock_part_datums[stock_part_type]
		else if(ispath(text2path(record["type"]), /obj/item))
			part = cyberpunk_persistent_restore_movable(record, machine, target_area, center, active_terminal, equipment_only)
		if(!part)
			for(var/obj/item/temporary_part in restored_parts)
				qdel(temporary_part)
			return FALSE
		restored_parts += part
		if(isnum(record["wear"]) && record["wear"] > 0)
			restored_wear[part] = min(record["wear"], machine.cyberpunk_machine_wear_limit)

	var/list/initial_parts = machine.component_parts
	machine.component_parts = restored_parts
	var/obj/item/circuitboard/restored_board = locate() in restored_parts
	if(restored_board || (machine.circuit in initial_parts))
		machine.circuit = restored_board
	for(var/obj/item/initial_part in initial_parts)
		qdel(initial_part)
	machine.RefreshParts()
	machine.cyberpunk_component_wear = length(restored_wear) ? restored_wear : null
	machine.recalculate_cyberpunk_machine_wear()
	return TRUE

/proc/cyberpunk_persistent_restore_item(obj/item/item, list/entry)
	item.cyberpunk_quality = clamp(round(entry["item_quality"]), 1, 200)
	item.set_cyberpunk_manufacturer(entry["item_manufacturer"])
	item.set_resource_quality(entry["resource_quality"])
	item.cyberpunk_recovered_scrap = !!entry["recovered_scrap"]
	item.cyberpunk_scrap_analyzed = !!entry["scrap_analyzed"]
	var/list/materials = list()
	for(var/material_text in entry["item_materials"])
		var/material_path = text2path(material_text)
		var/quantity = entry["item_materials"][material_text]
		if(ispath(material_path, /datum/material) && isnum(quantity) && quantity > 0)
			materials[material_path] = quantity
	var/obj/item/stack/stack = item
	item.set_custom_materials(materials, istype(stack) ? stack.get_amount() : 1)
	var/obj/item/cyberpunk_item_module/module_item = item
	if(istype(module_item))
		module_item.module_tier = entry["module_tier"] || module_item.module_tier
		if(cyberpunk_reorganized_corporations() && module_item.module_tier > 3)
			module_item.module_tier = 3
			if(module_item.name == replacetext(initial(module_item.name), "T3", "T4"))
				module_item.name = initial(module_item.name)
		module_item.module_variant = entry["module_variant"] || module_item.module_variant
	var/obj/item/seeds/seed = item
	if(istype(seed) && islist(entry["plant_genetics"]))
		seed.cyberpunk_restore_genetics(entry["plant_genetics"])
	if(!islist(entry["item_modules"]))
		return
	for(var/datum/cyberpunk_item_module/installed as anything in item.cyberpunk_modules?.Copy())
		item.remove_cyberpunk_module(installed)
	item.cyberpunk_weapon_assembled = FALSE
	// Material affects the number of sockets available for restoring modules.
	if(item.cyberpunk_equipment_form && entry["equipment_material"])
		item.cyberpunk_equipment_material = entry["equipment_material"]
		item.recalculate_cyberpunk_equipment_stats()
	if(item.cyberpunk_weapon_form && entry["weapon_material"])
		item.cyberpunk_weapon_material = entry["weapon_material"]
	for(var/list/module_entry as anything in entry["item_modules"])
		var/module_path = text2path(module_entry["type"])
		if(!ispath(module_path, /datum/cyberpunk_item_module))
			continue
		var/datum/cyberpunk_item_module/module = new module_path
		module.quality = module_entry["quality"]
		module.manufacturer = module_entry["manufacturer"]
		module.module_tier = cyberpunk_reorganized_corporations() ? min(3, module_entry["tier"]) : module_entry["tier"]
		module.module_variant = module_entry["variant"]
		module.apply_cyberpunk_module_variant()
		if(!item.install_cyberpunk_module(module, null))
			qdel(module)
	item.cyberpunk_weapon_assembled = !!entry["weapon_assembled"]
	if(item.cyberpunk_weapon_form)
		item.recalculate_cyberpunk_weapon_stats()
	else if(item.cyberpunk_equipment_form)
		item.recalculate_cyberpunk_equipment_stats()

/proc/cyberpunk_persistent_area_capture(area/target_area, obj/machinery/active_terminal)
	var/list/snapshot = list(
		"turfs" = list(),
		"movables" = list(),
	)
	var/turf/center = get_turf(active_terminal)
	if(!target_area || !center)
		return snapshot
	var/list/captured_vehicles = list()
	var/capture_business_vehicles = !cyberpunk_is_apartment_area(target_area)
	for(var/turf/area_turf as anything in cyberpunk_area_turfs(target_area))
		snapshot["turfs"] += list(list(
			"type" = "[area_turf.type]",
			"x" = area_turf.x - center.x,
			"y" = area_turf.y - center.y,
			"z" = area_turf.z - center.z,
		))
		for(var/atom/movable/thing as anything in area_turf.contents)
			var/list/entry = cyberpunk_persistent_capture_movable(thing, area_turf, center, active_terminal)
			if(entry)
				snapshot["movables"] += list(entry)
			var/obj/structure/cyberpunk_vehicle_parking/parking = thing
			if(capture_business_vehicles && istype(parking))
				for(var/list/parked_entry as anything in cyberpunk_persistent_capture_parked_vehicles(parking, target_area, center, active_terminal, captured_vehicles))
					snapshot["movables"] += list(parked_entry)
	return snapshot

/proc/cyberpunk_persistent_area_restore(area/target_area, obj/machinery/active_terminal, list/snapshot, mob/living/user)
	if(!target_area || !active_terminal || !islist(snapshot))
		return 0
	var/turf/center = get_turf(active_terminal)
	if(!center)
		return 0
	for(var/turf/area_turf as anything in cyberpunk_area_turfs(target_area))
		for(var/atom/movable/thing as anything in area_turf.contents)
			if(thing == active_terminal || ismob(thing) || istype(thing, /obj/machinery/cyberpunk_garage_terminal))
				continue
			var/obj/vehicle/sealed/car/cyberpunk/vehicle = thing
			if(istype(thing, /obj/structure/cyberpunk_nomad_body) || (istype(vehicle) && (vehicle.registered_owner || vehicle.towed_body)))
				continue
			qdel(thing)
	var/list/turf_entries = snapshot["turfs"]
	if(islist(turf_entries))
		for(var/list/entry as anything in turf_entries)
			var/turf_path = text2path("[entry["type"]]")
			if(!ispath(turf_path, /turf))
				continue
			var/turf/target = locate(clamp(center.x + (entry["x"] || 0), 1, world.maxx), clamp(center.y + (entry["y"] || 0), 1, world.maxy), clamp(center.z + (entry["z"] || 0), 1, world.maxz))
			if(!target || get_area(target) != target_area)
				continue
			target.ChangeTurf(turf_path, null, CHANGETURF_INHERIT_AIR)
	var/restored = 0
	var/list/restored_cables = list()
	var/list/movable_entries = snapshot["movables"]
	if(islist(movable_entries))
		for(var/list/entry as anything in movable_entries)
			var/movable_path = text2path("[entry["type"]]")
			if(!ispath(movable_path, /atom/movable) || ispath(movable_path, /obj/machinery/cyberpunk_garage_terminal))
				continue
			var/list/vehicle_record = entry["cyberpunk_vehicle"]
			if(ispath(movable_path, /obj/vehicle/sealed/car/cyberpunk) && (cyberpunk_is_apartment_area(target_area) || vehicle_record?["registered_owner"]))
				continue
			var/turf/target = locate(clamp(center.x + (entry["x"] || 0), 1, world.maxx), clamp(center.y + (entry["y"] || 0), 1, world.maxy), clamp(center.z + (entry["z"] || 0), 1, world.maxz))
			if(!target || get_area(target) != target_area)
				continue
			var/atom/movable/restored_object = cyberpunk_persistent_restore_movable(entry, target, target_area, center, active_terminal)
			if(!restored_object)
				continue
			restored++
			if(istype(restored_object, /obj/structure/cable))
				cyberpunk_restore_cable(restored_object, entry, restored_cables)
			else if(istype(restored_object, /obj/machinery/power/cyberpunk_generator/corporate_collector))
				var/obj/machinery/power/cyberpunk_generator/corporate_collector/collector = restored_object
				collector.restore_billing(entry["collector"], user, active_terminal)
	cyberpunk_connect_restored_cables(restored_cables)
	return restored

/proc/cyberpunk_restore_cable(obj/structure/cable/cable, list/entry, list/restored_cables)
	cable.disconnect_cable()
	cable.linked_dirs = NONE
	if(isnum(entry["cable_layer"]))
		cable.cable_layer = entry["cable_layer"]
	if(isnum(entry["banned_links"]))
		cable.banned_links = entry["banned_links"]
	restored_cables += cable

/proc/cyberpunk_connect_restored_cables(list/restored_cables)
	// Machines may precede or follow their cables in the saved room.
	for(var/obj/structure/cable/cable as anything in restored_cables)
		cable.connect_cable(TRUE)
		for(var/dir_check in GLOB.cardinals)
			if(cable.linked_dirs & dir_check)
				cable.mergeConnectedNetworks(dir_check)
		cable.mergeConnectedNetworksOnTurf()

/datum/preferences/proc/cyberpunk_write_persistent_area_records(preference_type, list/records)
	if(!write_preference(GLOB.preference_entries[preference_type], records))
		return FALSE
	recently_updated_keys |= preference_type
	return save_character() && save_preferences()

/datum/preferences/proc/cyberpunk_store_persistent_area_record(preference_type, list/record, slot = default_slot)
	if(!islist(record) || !record["id"])
		return FALSE
	var/datum/preference/preference = GLOB.preference_entries[preference_type]
	var/list/slot_data
	var/list/records
	if(slot == default_slot)
		records = read_preference(preference_type)
	else
		// The player may have selected a different character after disconnecting.
		slot_data = savefile?.get_entry("character[slot]")
		if(!islist(slot_data) || path == DEV_PREFS_PATH)
			return FALSE
		records = preference.read(slot_data, src)
	var/list/result = list()
	for(var/list/existing as anything in records || list())
		if(existing["id"] == record["id"] || (existing["owner_key"] == record["owner_key"] && existing["area_type"] == record["area_type"]))
			continue
		result += list(existing)
	var/datum/cp13_passport/profile = cp13_registry().player_documents[record["owner_key"]]
	if(length(result) == length(records) && length(result) >= (profile ? cp13_catalog_capacity(profile.donor_tier) : cp13_capacity()))
		return FALSE
	result = list(record) + result
	if(slot != default_slot)
		if(!preference.write(slot_data, preference.deserialize(result, src), src))
			return FALSE
		savefile.save()
		return TRUE
	return cyberpunk_write_persistent_area_records(preference_type, result)

/mob/living/proc/cyberpunk_read_persistent_area_records(preference_type)
	var/datum/preferences/preferences = cyberpunk_prefs()
	if(!preferences)
		return list()
	return preferences.read_preference(preference_type) || list()

/mob/living/proc/cyberpunk_write_persistent_area_records(preference_type, list/records)
	var/datum/preferences/preferences = cyberpunk_prefs()
	if(!preferences)
		return FALSE
	return preferences.cyberpunk_write_persistent_area_records(preference_type, records)

/mob/living/proc/cyberpunk_store_persistent_area_record(preference_type, list/record)
	var/datum/preferences/preferences = cyberpunk_prefs()
	if(!preferences)
		return FALSE
	return preferences.cyberpunk_store_persistent_area_record(preference_type, record)

/mob/living/proc/cyberpunk_find_persistent_area_record(preference_type, record_id)
	if(!record_id)
		return null
	for(var/list/record as anything in cyberpunk_read_persistent_area_records(preference_type))
		if(record["id"] == record_id || record_id == "[record["owner_key"]]:[record["area_type"]]")
			return record
	return null

/// A transfer uses the existing record format, with the same offsets around the receiving terminal.
/proc/cyberpunk_property_snapshot_fits(area/premises, turf/anchor, list/snapshot)
	if(!islist(snapshot))
		return FALSE
	var/list/tiles = cyberpunk_area_turfs(premises)
	var/list/entries = snapshot["turfs"]
	if(!anchor || !length(tiles) || !islist(entries) || length(entries) != length(tiles))
		return FALSE
	var/list/offsets = list()
	for(var/turf/tile as anything in tiles)
		offsets["[tile.x - anchor.x],[tile.y - anchor.y],[tile.z - anchor.z]"] = TRUE
	var/list/seen = list()
	for(var/list/entry as anything in entries)
		if(!islist(entry))
			return FALSE
		var/offset_key = "[entry["x"]],[entry["y"]],[entry["z"]]"
		if(!offsets[offset_key] || seen[offset_key] || !ispath(text2path(entry["type"]), /turf))
			return FALSE
		seen[offset_key] = TRUE
	for(var/list/entry as anything in snapshot["movables"])
		if(!islist(entry) || !offsets["[entry["x"]],[entry["y"]],[entry["z"]]"])
			return FALSE
	return TRUE

/datum/controller/subsystem/cyberpunk_property/proc/is_property_address_in_use(area/premises)
	for(var/record_id in cyberpunk_businesses)
		var/datum/cyberpunk_business/business = cyberpunk_businesses[record_id]
		if(business?.get_business_area() == premises)
			return TRUE
	for(var/record_id in cyberpunk_apartments)
		var/datum/cyberpunk_apartment/apartment = cyberpunk_apartments[record_id]
		if(apartment?.get_apartment_area() == premises)
			return TRUE
	return FALSE

/datum/controller/subsystem/cyberpunk_property/proc/can_receive_property_record(mob/living/user, obj/machinery/terminal, area/premises)
	if(!user?.has_neural_implant() || QDELETED(terminal) || !terminal.is_operational || !terminal.anchored || !terminal.Adjacent(user) || get_area(terminal) != premises)
		return FALSE
	if(istype(terminal, /obj/machinery/computer/apartment_terminal))
		var/obj/machinery/computer/apartment_terminal/home = terminal
		var/datum/cyberpunk_apartment/apartment = get_cyberpunk_apartment(home.apartment_id)
		return cyberpunk_is_apartment_area(premises) && apartment?.can_import(user, home)
	return istype(terminal, /obj/machinery/computer/business_terminal) && cyberpunk_is_business_area(premises) && !is_property_address_in_use(premises)

/datum/controller/subsystem/cyberpunk_property/proc/get_transferable_property_records(mob/living/user, obj/machinery/terminal, area/destination, preference_type, owner_key)
	var/list/available = list()
	for(var/list/record as anything in user.cyberpunk_read_persistent_area_records(preference_type))
		if(record["owner_key"] != owner_key || record["area_type"] == "[destination.type]")
			continue
		var/origin_type = text2path(record["area_type"])
		if(!ispath(origin_type, /area))
			continue
		var/area/origin = GLOB.areas_by_type[origin_type]
		if((origin && is_property_address_in_use(origin)) || !cyberpunk_property_snapshot_fits(destination, get_turf(terminal), record["snapshot"]))
			continue
		available["[record["name"]] · [origin?.name || "Городской архив"]"] = record
	return available

/datum/controller/subsystem/cyberpunk_property/proc/transfer_property_record(mob/living/user, obj/machinery/terminal)
	var/area/destination = get_area(terminal)
	var/is_business = istype(terminal, /obj/machinery/computer/business_terminal)
	if(!destination || !can_receive_property_record(user, terminal, destination))
		return FALSE
	var/preference_type = is_business ? /datum/preference/cyberpunk_business_records : /datum/preference/cyberpunk_apartment_records
	var/owner_key = get_cyberpunk_business_key(user, user.get_bank_account())
	var/new_id = "[owner_key]:[destination.type]"
	if(!owner_key || user.cyberpunk_find_persistent_area_record(preference_type, new_id))
		to_chat(user, span_warning("У этого адреса уже есть своя опись."))
		return FALSE
	var/list/options = get_transferable_property_records(user, terminal, destination, preference_type, owner_key)
	if(!length(options))
		to_chat(user, span_warning("В городском архиве нет подходящих описей для этого помещения."))
		return FALSE
	var/prompt = is_business ? "Какое предприятие открыть здесь? Его имущество заменит обстановку помещения." : "По какой описи восстановить квартиру? Нынешняя обстановка будет заменена."
	var/choice = tgui_input_list(user, prompt, "Восстановление", options, timeout = 30 SECONDS)
	if(!choice)
		return FALSE
	var/list/chosen_record = options[choice]
	if(!chosen_record)
		return FALSE
	if(!can_receive_property_record(user, terminal, destination) || owner_key != get_cyberpunk_business_key(user, user.get_bank_account()) || user.cyberpunk_find_persistent_area_record(preference_type, new_id))
		return FALSE
	var/list/current_options = get_transferable_property_records(user, terminal, destination, preference_type, owner_key)
	var/list/source = current_options[choice]
	if(!source || source["id"] != chosen_record["id"] || source["saved_at"] != chosen_record["saved_at"])
		to_chat(user, span_warning("Опись изменилась. Выбери её заново."))
		return FALSE
	var/list/moved_record = source.Copy()
	var/list/source_meta = source["meta"]
	var/list/meta = source_meta?.Copy() || list()
	if(!meta["access_id"])
		meta["access_id"] = cyberpunk_persistent_access_id(is_business ? "business" : "apartment", owner_key, source["area_type"])
	if(is_business && !meta["warehouse_trade_id"])
		meta["warehouse_trade_id"] = "[owner_key]:[source["area_type"]]"
	moved_record["meta"] = meta
	moved_record["id"] = new_id
	moved_record["area_type"] = "[destination.type]"
	var/datum/cyberpunk_apartment/apartment
	if(!is_business)
		var/obj/machinery/computer/apartment_terminal/home = terminal
		apartment = get_cyberpunk_apartment(home.apartment_id)
		moved_record["name"] = apartment.name
	var/list/remaining = list(moved_record)
	for(var/list/record as anything in user.cyberpunk_read_persistent_area_records(preference_type))
		if(record["id"] != source["id"])
			remaining += list(record)
	if(!user.cyberpunk_write_persistent_area_records(preference_type, remaining))
		return FALSE
	if(is_business)
		var/datum/cyberpunk_business/business = create_cyberpunk_business(user, terminal, list(), moved_record)
		if(!business || (business.restore_snapshot && !business.load_business(user)))
			to_chat(user, span_warning("Опись перенесена. Заверши восстановление в бизнес-терминале по новому адресу."))
			return FALSE
		to_chat(user, span_notice("Предприятие «[business.name]» восстановлено по адресу «[destination.name]»."))
	else
		if(!apartment.hydrate_from_persistent(user) || !apartment.load_apartment(user))
			return FALSE
		to_chat(user, span_notice("Обстановка квартиры восстановлена."))
	return TRUE

/proc/cyberpunk_persistent_access_id(kind, owner_character_key, area_type)
	return "persistent:[kind]:[owner_character_key]:[area_type]"

/datum/controller/subsystem/cyberpunk_property/proc/get_online_owner_preferences(owner_ckey)
	if(!owner_ckey)
		return null
	for(var/client/player_client as anything in GLOB.clients)
		if(player_client.ckey == owner_ckey)
			return player_client.prefs
	return null

/datum/controller/subsystem/cyberpunk_property/proc/autosave_persistent_properties()
	cyberpunk_autosave_garages()
	for(var/delivery_id in cyberpunk_business_deliveries)
		var/datum/cyberpunk_business_delivery/delivery = cyberpunk_business_deliveries[delivery_id]
		if(delivery?.status == "enroute" && delivery.arrival_time <= world.time)
			if(delivery.source_business_id)
				delivery.expire_warehouse_delivery()
			else
				delivery.complete_delivery()
	var/saved = 0
	for(var/business_id in cyberpunk_businesses)
		var/datum/cyberpunk_business/business = cyberpunk_businesses[business_id]
		if(!business?.terminal || business.restoring || business.restore_snapshot)
			continue
		var/area/business_area = business.get_business_area()
		if(!business_area)
			continue
		var/datum/preferences/business_preferences = get_online_owner_preferences(business.owner_ckey)
		var/owner_online = !!business_preferences
		if(!owner_online && business.owner_ckey)
			business_preferences = GLOB.preferences_datums[business.owner_ckey]
		if(!business_preferences || cp13_slot_passport(business.owner_ckey, business.owner_slot)?.frozen)
			continue
		business.saved_snapshot = cyberpunk_persistent_area_capture(business_area, business.terminal)
		business.saved_at = world.time
		if(business_preferences.cyberpunk_store_persistent_area_record(/datum/preference/cyberpunk_business_records, business.to_persistent_record(clear_bank_debt = owner_online), business.owner_slot || business_preferences.default_slot))
			business.add_history("round-end autosave captured [length(business.saved_snapshot["movables"])] object(s) and [length(business.saved_snapshot["turfs"])] turf(s)")
			saved++

	for(var/apartment_id in cyberpunk_apartments)
		var/datum/cyberpunk_apartment/apartment = cyberpunk_apartments[apartment_id]
		if(!apartment?.terminal || apartment.restoring || apartment.restore_pending)
			continue
		var/area/apartment_area = apartment.get_apartment_area()
		if(!apartment_area)
			continue
		var/datum/preferences/apartment_preferences = get_online_owner_preferences(apartment.owner_ckey)
		if(!apartment_preferences && apartment.owner_ckey)
			apartment_preferences = GLOB.preferences_datums[apartment.owner_ckey]
		if(!apartment_preferences || cp13_slot_passport(apartment.owner_ckey, apartment.owner_slot)?.frozen)
			continue
		apartment.saved_snapshot = cyberpunk_persistent_area_capture(apartment_area, apartment.terminal)
		apartment.saved_at = world.time
		if(apartment_preferences.cyberpunk_store_persistent_area_record(/datum/preference/cyberpunk_apartment_records, apartment.to_persistent_record(), apartment.owner_slot || apartment_preferences.default_slot))
			apartment.add_history("round-end autosave captured [length(apartment.saved_snapshot["movables"])] object(s) and [length(apartment.saved_snapshot["turfs"])] turf(s)")
			saved++
	return saved

#define CYBERPUNK_GARAGE_CAPACITY 3
#define CYBERPUNK_GARAGE_REGISTRATION_TIME (10 SECONDS)

GLOBAL_LIST_EMPTY(cyberpunk_registered_vehicles)
GLOBAL_LIST_EMPTY(cyberpunk_garage_terminals)

/proc/cyberpunk_vehicle_owner_key(mob/living/user)
	if(user?.mind?.city_passport?.character_id)
		return "[user.mind.city_passport.account.owner_key]:[user.mind.city_passport.character_id]"
	if(ishuman(user) && user.ckey && user.real_name)
		return "[user.ckey]:[lowertext(trim(user.real_name))]"

/proc/cyberpunk_registered_vehicle(owner_key)
	var/datum/weakref/registration = GLOB.cyberpunk_registered_vehicles[owner_key]
	return registration?.resolve()

/obj/vehicle/sealed/car/cyberpunk/proc/set_garage_owner(mob/living/user)
	registered_owner = registration_key(user)
	garage_owner_ckey = user.ckey
	garage_character_key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
	garage_owner_body = WEAKREF(user)
	GLOB.cyberpunk_registered_vehicles[registered_owner] = WEAKREF(src)
	user.remember_cyberpunk_crypto_key(activate_vehicle_ignition())

/proc/cyberpunk_has_free_garage_slot(mob/living/user, owner_key)
	var/datum/preferences/preferences = user.client?.prefs
	if(!preferences)
		return FALSE
	var/character_key = SScyberpunk_property.get_cyberpunk_business_key(user, user.get_bank_account())
	return cyberpunk_garage_car_count(preferences.cyberpunk_garage_slots(owner_key, character_key)) < preferences.cp13_capacity()

/// The body occupies one dedicated bay per character in addition to the car quota.
/proc/cyberpunk_garage_body_record(list/slots)
	for(var/list/record as anything in slots)
		if(record["type"] == "[/obj/structure/cyberpunk_nomad_body]")
			return record

/proc/cyberpunk_garage_car_count(list/slots)
	return length(slots) - !!cyberpunk_garage_body_record(slots)

/proc/cyberpunk_nomad_fitting(path)
	if(ispath(path, /obj/machinery))
		return !ispath(path, /obj/machinery/cyberpunk_garage_terminal)
	return ispath(path, /obj/structure/closet) || ispath(path, /obj/structure/table) || ispath(path, /obj/structure/rack) || ispath(path, /obj/structure/bed) || ispath(path, /obj/structure/chair) || ispath(path, /obj/structure/cable)

/obj/structure/cyberpunk_nomad_body/proc/storage_problem(owner_key, list/slots, final_save = FALSE)
	if(!cabin || preparing || disposing || garage_saved_at_round_end || !isturf(loc))
		return "Кузов недоступен."
	if(registered_owner && registered_owner != owner_key)
		return "Кузов зарегистрирован на другого владельца."
	if(cyberpunk_garage_body_record(slots))
		return "Слот кузова уже занят."
	if(!final_save)
		for(var/turf/tile as anything in cabin.reserved_turfs)
			for(var/atom/movable/thing in tile)
				if(isliving(thing) || (length(thing.contents) && length(thing.get_all_contents_type(/mob/living))))
					return "Освободите кузов от пассажиров."
	return null

/// Only furniture and equipment on the floor are persistent. Components and installed
/// modules are part of the machine. Storage contents and consumables are not.
/obj/structure/cyberpunk_nomad_body/proc/garage_record(owner_key)
	if(!cabin || !threshold)
		return
	var/list/fittings = list()
	for(var/turf/tile as anything in cabin.reserved_turfs)
		for(var/obj/fixture in tile)
			if(!cyberpunk_nomad_fitting(fixture.type))
				continue
			if(tile.density && !istype(fixture, /obj/machinery))
				return
			var/list/entry = cyberpunk_persistent_capture_movable(fixture, tile, threshold, null, equipment_only = TRUE)
			if(!entry)
				return
			fittings += list(entry)
	return list(
		"type" = "[/obj/structure/cyberpunk_nomad_body]",
		"name" = name,
		"cyberpunk_vehicle" = list("registered_owner" = owner_key, "integrity" = atom_integrity, "max_integrity" = max_integrity),
		"hatch_dir" = get_dir(threshold, hatch),
		"fittings" = fittings,
	)

/obj/structure/cyberpunk_nomad_body/proc/restore_fittings(list/fittings, saved_hatch_dir)
	var/list/restored_cables = list()
	for(var/list/entry as anything in fittings)
		if(!islist(entry))
			return FALSE
		var/path = text2path(entry["type"])
		var/dx = entry["x"]
		var/dy = entry["y"]
		if(!cyberpunk_nomad_fitting(path) || !isnum(dx) || !isnum(dy) || dx != round(dx) || dy != round(dy))
			return FALSE
		// Original cabins had a south hatch. Rotate a copy, so a failed dispatch can be retried.
		if(saved_hatch_dir == SOUTH)
			entry = entry.Copy()
			entry["x"] = dy
			entry["y"] = -dx
			entry["dir"] = turn(entry["dir"] || SOUTH, -90)
			var/old_pixel_x = entry["pixel_x"] || 0
			entry["pixel_x"] = entry["pixel_y"] || 0
			entry["pixel_y"] = -old_pixel_x
			if(isnum(entry["banned_links"]))
				var/blocked = NONE
				for(var/side in GLOB.cardinals)
					if(entry["banned_links"] & side)
						blocked |= turn(side, -90)
				entry["banned_links"] = blocked
		// Wall-mounted machines can use the enclosing ring. Never cross into another room.
		var/turf/destination = locate(threshold.x + entry["x"], threshold.y + entry["y"], threshold.z)
		if(!destination || SSmapping.used_turfs[destination] != cabin || (destination.density && !ispath(path, /obj/machinery)))
			return FALSE
		var/obj/fixture = cyberpunk_persistent_restore_movable(entry, destination, get_area(threshold), threshold, null, equipment_only = TRUE)
		if(!fixture)
			return FALSE
		if(istype(fixture, /obj/structure/cable))
			cyberpunk_restore_cable(fixture, entry, restored_cables)
		var/obj/structure/closet/locker = fixture
		if(istype(locker))
			locker.contents_initialized = TRUE
			for(var/obj/stray in locker.contents)
				if(!istype(stray, /obj/effect))
					qdel(stray)
			locker.density = initial(locker.density)
			locker.update_appearance()
		var/obj/machinery/machine = fixture
		if(istype(machine))
			for(var/obj/item/item in machine.contents)
				if(!(item in machine.component_parts) && item != machine.circuit)
					qdel(item)
			if(machine.reagents)
				machine.reagents.clear_reagents()
	cyberpunk_connect_restored_cables(restored_cables)
	return TRUE

/// Commit first, then leave loose cargo with the driver. Never eject a board or
/// a fitted part, since it is already present in the machinery snapshot.
/obj/structure/cyberpunk_nomad_body/proc/finish_storage(turf/unload)
	disposing = TRUE
	uncouple()
	if(unload && cabin)
		for(var/turf/tile as anything in cabin.reserved_turfs)
			for(var/obj/fixture in tile)
				if(fixture == hatch || istype(fixture, /obj/effect))
					continue
				if(!cyberpunk_nomad_fitting(fixture.type))
					fixture.forceMove(unload)
					continue
				var/obj/structure/closet/locker = fixture
				if(istype(locker))
					locker.contents_initialized = TRUE
					for(var/obj/packed in locker.contents)
						if(!istype(packed, /obj/effect))
							packed.forceMove(unload)
					continue
				var/obj/machinery/machine = fixture
				for(var/obj/item/cargo in fixture.contents)
					if(istype(machine) && ((cargo in machine.component_parts) || cargo == machine.circuit))
						continue
					cargo.forceMove(unload)
	qdel(src)

/obj/structure/cyberpunk_nomad_body/proc/store_separately(datum/preferences/prefs, owner_key, character_key)
	if(!prefs || tractor || !owner_key)
		return FALSE
	var/list/slots = prefs.cyberpunk_garage_slots(owner_key, character_key)
	if(storage_problem(owner_key, slots))
		return FALSE
	var/list/record = garage_record(owner_key)
	if(!record)
		return FALSE
	slots += list(record)
	return prefs.cyberpunk_write_garage_slots(owner_key, slots)

/// Store slots by character under the account, so a disconnected owner's savefile remains usable.
/datum/preferences/proc/cyberpunk_garage_slots(owner_key, character_key)
	var/list/garages = read_preference(/datum/preference/cyberpunk_garage_records)
	var/list/previous_slots = garages?[owner_key]
	if(islist(previous_slots))
		return previous_slots.Copy(1, min(length(previous_slots), CYBERPUNK_GARAGE_CAPACITY + 1) + 1)

	var/list/slots = list()
	if(!character_key)
		return slots
	// Import earlier parked cars once. Apartment loads can no longer spawn these snapshots directly.
	for(var/list/apartment as anything in read_preference(/datum/preference/cyberpunk_apartment_records))
		if(apartment["owner_key"] != character_key)
			continue
		var/list/snapshot = apartment["snapshot"]
		for(var/list/record as anything in snapshot?["movables"])
			var/list/vehicle = record["cyberpunk_vehicle"]
			if(!cyberpunk_garage_vehicle_type(record) || (vehicle["registered_owner"] && vehicle["registered_owner"] != owner_key))
				continue
			slots += list(record)
			if(length(slots) >= CYBERPUNK_GARAGE_CAPACITY)
				return slots
	return slots

/datum/preferences/proc/cyberpunk_write_garage_slots(owner_key, list/slots)
	if(!owner_key || !savefile || length(slots) > CYBERPUNK_GARAGE_CAPACITY + 1)
		return FALSE
	var/bodies = 0
	for(var/list/record as anything in slots)
		if(record["type"] == "[/obj/structure/cyberpunk_nomad_body]")
			bodies++
	if(bodies > 1 || length(slots) - bodies > CYBERPUNK_GARAGE_CAPACITY)
		return FALSE
	var/list/garages = read_preference(/datum/preference/cyberpunk_garage_records)
	var/list/original_garages = garages
	garages = garages.Copy()
	garages[owner_key] = slots
	if(!write_preference(GLOB.preference_entries[/datum/preference/cyberpunk_garage_records], garages))
		return FALSE
	if(save_preferences())
		return TRUE
	write_preference(GLOB.preference_entries[/datum/preference/cyberpunk_garage_records], original_garages)
	return FALSE

/proc/cyberpunk_garage_vehicle_type(list/record)
	var/obj/vehicle/sealed/car/cyberpunk/vehicle_type = text2path(record?["type"])
	if(ispath(vehicle_type, /obj/vehicle/sealed/car/cyberpunk) && !initial(vehicle_type.anchored) && islist(record["cyberpunk_vehicle"]))
		return vehicle_type

/obj/vehicle/sealed/car/cyberpunk/proc/garage_owner_disconnected()
	var/mob/living/owner = garage_owner_body?.resolve()
	return owner && owner.stat != DEAD && !owner.client && !owner.player_logged && !GLOB.directory[garage_owner_ckey]

/obj/vehicle/sealed/car/cyberpunk/proc/garage_is_grounded()
	var/turf/location = get_turf(src)
	return isturf(loc) && location && !is_space_or_openspace(location)

/obj/vehicle/sealed/car/cyberpunk/avi/garage_is_grounded()
	return !avi_airborne && !avi_falling && ..()

/obj/vehicle/sealed/car/cyberpunk/proc/store_in_garage(datum/preferences/preferences, final_save = FALSE)
	if(!preferences || !registered_owner || garage_saved_at_round_end)
		return FALSE
	var/list/slots = preferences.cyberpunk_garage_slots(registered_owner, garage_character_key)
	var/mob/living/owner = garage_owner_body?.resolve()
	var/datum/cp13_passport/profile = owner?.mind?.city_passport
	if(cyberpunk_garage_car_count(slots) >= (profile ? cp13_catalog_capacity(profile.donor_tier) : preferences.cp13_capacity()))
		return FALSE
	var/turf/location = get_turf(src)
	var/list/record = cyberpunk_persistent_capture_movable(src, location, location, null, allow_vehicle = TRUE)
	if(!record)
		return FALSE
	record["needs_buyback"] = !cp13_paid
	slots += list(record)
	var/list/body_record
	if(towed_body)
		if(!towed_body.storage_problem(registered_owner, slots, final_save))
			body_record = towed_body.garage_record(registered_owner)
		if(body_record)
			slots += list(body_record)
		else if(!final_save)
			// Manual returns are atomic. At round end a borrowed or extra trailer
			// must never cost the driver their own eligible tractor.
			return FALSE
	// Both slots belong to a single preference write, including its rollback.
	if(!preferences.cyberpunk_write_garage_slots(registered_owner, slots))
		return FALSE
	if(final_save && body_record && towed_body)
		towed_body.garage_saved_at_round_end = TRUE
	return TRUE

/proc/cyberpunk_autosave_garages()
	GLOB.cp13_dealer_deadlines.Cut()
	for(var/owner_key in GLOB.cyberpunk_registered_vehicles)
		var/obj/vehicle/sealed/car/cyberpunk/car = cyberpunk_registered_vehicle(owner_key)
		if(!car || car.garage_saved_at_round_end)
			continue
		if(!car.cp13_in_garage())
			continue
		if(car.store_in_garage(GLOB.preferences_datums[car.garage_owner_ckey], final_save = TRUE))
			car.garage_saved_at_round_end = TRUE

/obj/machinery/cyberpunk_garage_terminal
	name = "терминал гаража"
	desc = "Выдаёт и принимает личный транспорт. Разметка гаража занимает три на три клетки перед терминалом."
	icon = 'icons/obj/machines/wallmounts.dmi'
	icon_state = "airlock_control_standby"
	anchored = TRUE
	density = FALSE
	// The public parking terminal uses its own low-power supply.
	use_power = NO_POWER_USE
	dir = SOUTH
	var/tmp/garage_registration_running = FALSE

/obj/machinery/cyberpunk_garage_terminal/Initialize(mapload)
	. = ..()
	GLOB.cyberpunk_garage_terminals += src

/obj/machinery/cyberpunk_garage_terminal/Destroy()
	GLOB.cyberpunk_garage_terminals -= src
	return ..()

/obj/machinery/cyberpunk_garage_terminal/examine(mob/user)
	. = ..()
	. += span_notice("Поставьте машину целиком в размеченную зону и выйдите из салона. Свободную машину можно зарегистрировать, свою — сохранить.")

/obj/machinery/cyberpunk_garage_terminal/proc/bay_center()
	var/turf/front = get_step(src, dir)
	return front && get_step(front, dir)

/obj/machinery/cyberpunk_garage_terminal/proc/car_in_bay(obj/vehicle/sealed/car/cyberpunk/car)
	var/turf/center = bay_center()
	if(!center || !car.garage_is_grounded() || center.z != car.z || get_dist(car, center) > 1)
		return FALSE
	var/rotation_cos = abs(cos(car.cy_visual_current_rotation))
	var/rotation_sin = abs(sin(car.cy_visual_current_rotation))
	var/extent_x = rotation_cos * car.cy_collision_half_width + rotation_sin * car.cy_collision_half_height
	var/extent_y = rotation_sin * car.cy_collision_half_width + rotation_cos * car.cy_collision_half_height
	return abs(car.cy_world_px - (center.x - 1) * ICON_SIZE_X) + extent_x <= 1.5 * ICON_SIZE_X 		&& abs(car.cy_world_py - (center.y - 1) * ICON_SIZE_Y) + extent_y <= 1.5 * ICON_SIZE_Y

/obj/machinery/cyberpunk_garage_terminal/proc/body_in_bay()
	var/turf/center = bay_center()
	if(!center)
		return
	for(var/obj/structure/cyberpunk_nomad_body/body in range(1, center))
		var/turf/ground = get_turf(body)
		if(!body.tractor && !is_space_or_openspace(ground))
			return body

/obj/machinery/cyberpunk_garage_terminal/proc/available_bay()
	var/turf/center = bay_center()
	if(!center || center.x <= 1 || center.x >= world.maxx || center.y <= 1 || center.y >= world.maxy)
		return null
	for(var/turf/tile as anything in RANGE_TURFS(1, center))
		if(is_space_or_openspace(tile) || tile.is_blocked_turf(exclude_mobs = FALSE))
			return null
	return center

/obj/machinery/cyberpunk_garage_terminal/proc/can_use_garage(mob/living/user)
	return !(machine_stat & BROKEN) && cyberpunk_vehicle_owner_key(user) && user.client?.prefs 		&& user.can_perform_action(src, NEED_HANDS | FORBID_TELEKINESIS_REACH | SILENT_ADJACENCY)

/obj/machinery/cyberpunk_garage_terminal/proc/car_ready_for_registration(obj/vehicle/sealed/car/cyberpunk/car, mob/living/user)
	return !QDELETED(src) && !QDELETED(car) && !car.registered_owner && !car.anchored && !car.occupant_amount() && car.cy_get_speed() < 1 && car_in_bay(car) && can_use_garage(user)

/obj/machinery/cyberpunk_garage_terminal/proc/can_register_car(obj/vehicle/sealed/car/cyberpunk/car, mob/living/user)
	if(!car_ready_for_registration(car, user))
		return FALSE
	var/owner_key = cyberpunk_vehicle_owner_key(user)
	return !cyberpunk_registered_vehicle(owner_key) && cyberpunk_has_free_garage_slot(user, owner_key)

/obj/machinery/cyberpunk_garage_terminal/proc/unregistered_car_in_bay()
	var/turf/center = bay_center()
	if(!center)
		return null
	for(var/obj/vehicle/sealed/car/cyberpunk/car in range(1, center))
		if(!car.registered_owner && !car.anchored && car_in_bay(car))
			return car

/obj/machinery/cyberpunk_garage_terminal/proc/register_parked_car(obj/vehicle/sealed/car/cyberpunk/car, mob/living/user)
	if(garage_registration_running || !can_register_car(car, user))
		balloon_alert(user, "нужна свободная машина в зоне и место в гараже")
		return
	garage_registration_running = TRUE
	balloon_alert(user, "регистрация началась")
	var/finished = do_after(user, CYBERPUNK_GARAGE_REGISTRATION_TIME, target = car, timed_action_flags = IGNORE_SLOWDOWNS | IGNORE_HELD_ITEM | DO_AFTER_DEFER_STAMINA_COST, extra_checks = CALLBACK(src, PROC_REF(car_ready_for_registration), car, user), interaction_key = "cyberpunk_garage_registration")
	if(QDELETED(src))
		return
	garage_registration_running = FALSE
	if(!finished || !can_register_car(car, user))
		balloon_alert(user, "регистрация прервана")
		return
	car.set_garage_owner(user)
	balloon_alert(user, "транспорт зарегистрирован")

/obj/machinery/cyberpunk_garage_terminal/attack_hand(mob/user, list/modifiers)
	if(!can_use_garage(user))
		return ..()
	ui_interact(user)
	return TRUE

/obj/machinery/cyberpunk_garage_terminal/ui_state(mob/user)
	return GLOB.physical_state

/obj/machinery/cyberpunk_garage_terminal/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use_garage(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberpunkGarage", name)
		ui.open()

/obj/machinery/cyberpunk_garage_terminal/ui_data(mob/user)
	var/owner_key = cyberpunk_vehicle_owner_key(user)
	var/list/data = list("capacity" = cp13_catalog_capacity(user.client?.get_donator_level() || 0), "slots" = list(), "registrationSeconds" = CYBERPUNK_GARAGE_REGISTRATION_TIME / (1 SECONDS))
	if(!can_use_garage(user))
		return data
	var/mob/living/driver = user
	var/character_key = SScyberpunk_property.get_cyberpunk_business_key(driver, driver.get_bank_account())
	var/obj/vehicle/sealed/car/cyberpunk/active = cyberpunk_registered_vehicle(owner_key)
	var/list/slots = driver.client.prefs.cyberpunk_garage_slots(owner_key, character_key)
	for(var/index in 1 to length(slots))
		var/list/record = slots[index]
		var/list/vehicle_record = record["cyberpunk_vehicle"]
		data["slots"] += list(list(
			"index" = index,
			"name" = record["name"],
			"body" = record["type"] == "[/obj/structure/cyberpunk_nomad_body]",
			"eta" = cp13_dealer_eta(record),
			"integrity" = round(100 * (vehicle_record["integrity"] || 0) / max(1, vehicle_record["max_integrity"] || 1)),
		))
	data["active"] = active?.name
	data["parked"] = active && car_in_bay(active)
	var/free_car_slot = cyberpunk_garage_car_count(slots) < data["capacity"]
	data["towing"] = !!active?.towed_body
	if(active?.towed_body)
		data["storeReason"] = active.towed_body.storage_problem(owner_key, slots)
	if(!free_car_slot)
		data["storeReason"] = "Все места для машин заняты."
	data["canStore"] = data["parked"] && !active.occupant_amount() && active.cy_get_speed() < 1 && !active.garage_saved_at_round_end && !data["storeReason"]
	var/obj/structure/cyberpunk_nomad_body/body = body_in_bay()
	if(body)
		data["bodyInBay"] = body.name
		data["bodyRef"] = REF(body)
		data["bodyReason"] = body.storage_problem(owner_key, slots)
		data["canStoreBody"] = !data["bodyReason"]
	data["bayClear"] = !!available_bay()
	data["canDispatch"] = !active && data["bayClear"]
	var/obj/vehicle/sealed/car/cyberpunk/candidate = unregistered_car_in_bay()
	data["unregistered"] = candidate?.name
	data["unregisteredRef"] = candidate ? REF(candidate) : null
	data["canRegister"] = !garage_registration_running && candidate && can_register_car(candidate, driver)
	data["registering"] = garage_registration_running
	return data

/obj/machinery/cyberpunk_garage_terminal/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !can_use_garage(ui.user) || cp13_registry().finished)
		return
	var/mob/living/driver = ui.user
	var/owner_key = cyberpunk_vehicle_owner_key(driver)
	var/datum/preferences/preferences = driver.client.prefs
	var/obj/vehicle/sealed/car/cyberpunk/active = cyberpunk_registered_vehicle(owner_key)
	switch(action)
		if("register")
			var/obj/vehicle/sealed/car/cyberpunk/candidate = unregistered_car_in_bay()
			if(!candidate || params["car"] != REF(candidate))
				balloon_alert(driver, "машина в зоне изменилась")
				return TRUE
			INVOKE_ASYNC(src, PROC_REF(register_parked_car), candidate, driver)
			return TRUE
		if("storeBody")
			var/obj/structure/cyberpunk_nomad_body/body = body_in_bay()
			if(!body || params["body"] != REF(body))
				return TRUE
			var/character_key = SScyberpunk_property.get_cyberpunk_business_key(driver, driver.get_bank_account())
			if(!body.store_separately(preferences, owner_key, character_key))
				balloon_alert(driver, "кузов не сохранён")
				return TRUE
			body.finish_storage(get_turf(src))
			balloon_alert(driver, "кузов сохранён")
			return TRUE
		if("store")
			if(!active || !car_in_bay(active) || active.occupant_amount() || active.cy_get_speed() >= 1)
				balloon_alert(driver, "припаркуйте машину и освободите салон")
				return TRUE
			if(!active.store_in_garage(preferences))
				balloon_alert(driver, "гараж заполнен или сохранение недоступно")
				return TRUE
			active.towed_body?.finish_storage(get_turf(src))
			qdel(active)
			balloon_alert(driver, "транспорт сохранён")
			return TRUE
		if("dispatch")
			var/turf/landing = available_bay()
			if(!landing)
				balloon_alert(driver, "освободите зону выдачи")
				return TRUE
			var/index = params["index"]
			var/character_key = SScyberpunk_property.get_cyberpunk_business_key(driver, driver.get_bank_account())
			var/list/slots = preferences.cyberpunk_garage_slots(owner_key, character_key)
			if(!isnum(index) || index != round(index) || index < 1 || index > length(slots))
				return TRUE
			var/list/record = slots[index]
			if(record["type"] == "[/obj/structure/cyberpunk_nomad_body]")
				var/list/shell = record["cyberpunk_vehicle"]
				if(!islist(shell) || shell["registered_owner"] != owner_key || !islist(record["fittings"]) || record["dealer_order"])
					return TRUE
				var/obj/structure/cyberpunk_nomad_body/body = new(landing, TRUE)
				body.registered_owner = owner_key
				body.atom_integrity = clamp(shell["integrity"], 1, body.max_integrity)
				if(!body.prepare_cabin(record["fittings"], record["hatch_dir"] || SOUTH) || !can_use_garage(driver) || cp13_registry().finished || cyberpunk_vehicle_owner_key(driver) != owner_key)
					body.finish_storage()
					return TRUE
				// Reservation can sleep. Re-read the slots and reject a stale request.
				var/list/current = preferences.cyberpunk_garage_slots(owner_key, character_key)
				if(length(current) < index || current[index] != record)
					body.finish_storage()
					return TRUE
				current.Cut(index, index + 1)
				if(!preferences.cyberpunk_write_garage_slots(owner_key, current))
					body.finish_storage()
					return TRUE
				balloon_alert(driver, "кузов подан")
				return TRUE
			return cy_dispatch_owned_car(driver, landing, slots, index)

/// Shared by the garage and Starlight. Remove the paid record before creating its physical vehicle.
/obj/machinery/proc/cy_dispatch_owned_car(mob/living/driver, turf/landing, list/slots, index)
	var/datum/preferences/preferences = driver.client?.prefs
	var/owner_key = cyberpunk_vehicle_owner_key(driver)
	if(!preferences || !owner_key || cp13_registry().finished)
		return FALSE
	var/list/record = slots[index]
	var/model = cyberpunk_garage_vehicle_type(record)
	if(cyberpunk_registered_vehicle(owner_key) || !model || cp13_dealer_eta(record) || (record["dealer_order"] && !(model in cp13_dealer_catalog())))
		return TRUE
	var/list/remaining = slots.Copy()
	remaining.Cut(index, index + 1)
	if(!preferences.cyberpunk_write_garage_slots(owner_key, remaining))
		return TRUE
	// Restore at the marked center rather than the vehicle's old sub-tile position.
	var/list/spawn_record = record.Copy()
	spawn_record["pixel_x"] = 0
	spawn_record["pixel_y"] = 0
	var/obj/vehicle/sealed/car/cyberpunk/car
	if(record["dealer_order"])
		car = new model(landing)
		car.cy_restore_trade_parts(record["starlight_parts"])
	else
		car = cyberpunk_persistent_restore_movable(spawn_record, landing, get_area(landing), landing, src)
	if(!car)
		preferences.cyberpunk_write_garage_slots(owner_key, slots)
		balloon_alert(driver, "не удалось выдать машину")
		return TRUE
	car.cp13_paid = !record["needs_buyback"]
	car.set_garage_owner(driver)
	balloon_alert(driver, "машина подана")
	return TRUE

/// Paid orders reserve an existing garage slot. Only the wait is round-local.
GLOBAL_LIST_EMPTY(cp13_dealer_deadlines)

/proc/cp13_dealer_catalog()
	var/static/list/models = list(
		/obj/vehicle/sealed/car/cyberpunk/bike = 6000,
		/obj/vehicle/sealed/car/cyberpunk/standard_car = 12000,
		/obj/vehicle/sealed/car/cyberpunk/coupe = 18000,
		/obj/vehicle/sealed/car/cyberpunk/cargo_minivan = 22000,
		/obj/vehicle/sealed/car/cyberpunk/grav_car = 30000,
	)
	return models

/proc/cp13_dealer_eta(list/record)
	var/token = record?["dealer_order"]
	if(!istext(token))
		return 0
	return max(0, CEILING((GLOB.cp13_dealer_deadlines[token] - world.time) / (1 MINUTES), 1))

/datum/cyberpunk_npc_service/city/proc/order_vehicle(mob/living/user, mob/living/vendor)
	var/list/models = cp13_dealer_catalog()
	var/list/options = list()
	for(var/obj/vehicle/sealed/car/cyberpunk/model as anything in models)
		if(cp13_market_can_supply(model))
			options["[initial(model.name)] · [models[model]] кр."] = model
	if(!length(options))
		return "Нет доступных машин для заказа."
	var/obj/vehicle/sealed/car/cyberpunk/selected = options[tgui_input_list(user, "Доставка в гараж через игровые сутки", name, options)]
	if(!selected)
		return
	var/owner_key = cyberpunk_vehicle_owner_key(user)
	var/datum/cyberpunk_corporation/starlight = SScyberpunk_corporations.get_cyberpunk_corporation(CYBERPUNK_CORP_STARLIGHT)
	var/obj/vehicle/sealed/car/cyberpunk/previous = owner_key ? cyberpunk_registered_vehicle(owner_key) : null
	var/value = 0
	var/transfer = FALSE
	if(starlight?.has_edict("starlight_exchange") && previous?.cy_available_exchange(user, vendor))
		var/quote = min(models[selected], previous.cy_trade_value(starlight.is_subscribed(user)))
		if(quote > 0)
			var/choice = tgui_alert(user, "Зачесть [previous.name] за [quote] кр.? Старое шасси будет сдано. Совместимые детали можно перенести или забрать.", name, list("Перенести", "Забрать", "Без обмена"))
			if(!choice)
				return
			if(choice != "Без обмена")
				value = quote
				transfer = choice == "Перенести"
	var/price = models[selected] - value
	if(tgui_alert(user, "Заказать [initial(selected.name)] за [price] кр.?[value ? " Зачёт [value] кр." : ""]", name, list("Заказать", "Отмена")) != "Заказать")
		return
	if(!cp13_market_can_supply(selected))
		return "Поставка этой модели недоступна."
	if(owner_key != cyberpunk_vehicle_owner_key(user) || (value && (QDELETED(previous) || !previous.cy_available_exchange(user, vendor) || !starlight.has_edict("starlight_exchange") || previous != cyberpunk_registered_vehicle(owner_key) || value != min(models[selected], previous.cy_trade_value(starlight.is_subscribed(user))))))
		return "Условия обмена изменились."
	var/datum/preferences/prefs = user.client?.prefs
	if(!prefs || !owner_key || cp13_registry().finished || !vendor.cyberpunk_can_talk_to_npc(user) || !vendor.cyberpunk_vendor_is_open())
		return
	var/datum/bank_account/account = user.get_bank_account()
	var/list/slots = prefs.cyberpunk_garage_slots(owner_key, SScyberpunk_property.get_cyberpunk_business_key(user, account))
	if(cyberpunk_garage_car_count(slots) >= prefs.cp13_capacity())
		return "В гараже нет места."
	if(!account || (price && !account.adjust_money(-price, "Автосалон")))
		return "Не удалось оплатить машину."
	var/token = generate_cyberpunk_crypto_code()
	var/list/record = list("type" = "[selected]", "name" = initial(selected.name), "dealer_order" = token, "needs_buyback" = TRUE, "cyberpunk_vehicle" = list("integrity" = 100, "max_integrity" = 100))
	if(transfer)
		record["starlight_parts"] = previous.cy_trade_parts(selected)
	var/list/updated = slots.Copy()
	updated += list(record)
	GLOB.cp13_dealer_deadlines[token] = world.time + SScyberpunk_round.cyberpunk_round_real_day
	if(!prefs.cyberpunk_write_garage_slots(owner_key, updated))
		GLOB.cp13_dealer_deadlines -= token
		account.adjust_money(price, "Возврат авто заказа")
		return "Гараж не принял заказ. Средства возвращены."
	if(value)
		previous.cy_commit_exchange(user, record)
	return "Место в гараже зарезервировано. Ключ получите при выдаче."

/obj/vehicle/sealed/car/cyberpunk/proc/cp13_needs_service()
	var/datum/cyberpunk_vehicle_part/worst = get_most_damaged_part()
	return worst && worst.health < worst.max_health

/datum/cyberpunk_npc_service/city/proc/garage_service(mob/living/user, mob/living/vendor)
	if(id == "dealer")
		return order_vehicle(user, vendor)
	var/obj/vehicle/sealed/car/cyberpunk/car = cyberpunk_registered_vehicle(cyberpunk_vehicle_owner_key(user))
	var/obj/machinery/cyberpunk_garage_terminal/garage = locate() in range(2, vendor)
	if(!car || !garage || !garage.car_in_bay(car) || car.occupant_amount() || car.cy_get_speed() >= 1 || car.taxi_trip)
		return "Оставьте зарегистрированную машину на свободном пит-стопе и выйдите из неё."
	var/datum/bank_account/account = user.get_bank_account()
	if(!account?.has_money(base_price))
		return "Недостаточно средств."
	if(id == "tune")
		var/obj/item/cyberpunk_vehicle_part/part = user.get_active_held_item()
		if(!istype(part) || (part.part_category == "taximeter" && (car.max_drivers < 1 || car.max_occupants < 2)))
			return "Возьмите совместимую деталь в активную руку."
		if(!user.transferItemToLoc(part, car))
			return "Не удалось передать деталь."
		var/datum/cyberpunk_vehicle_part/replacement = part.build_part_datum()
		if(!replacement || !account.adjust_money(-base_price, name))
			qdel(replacement)
			user.put_in_hands(part)
			return "Замена отменена."
		car.install_vehicle_part(replacement, user)
		qdel(part)
		return "Деталь установлена."
	if(!car.cp13_needs_service())
		return "Все детали исправны."
	if(!do_after(user, 10 SECONDS, target = car))
		return "Ремонт прерван."
	if(QDELETED(car) || QDELETED(garage) || !garage.car_in_bay(car) || car.occupant_amount() || car.cy_get_speed() >= 1 || car != cyberpunk_registered_vehicle(cyberpunk_vehicle_owner_key(user)) || !vendor.cyberpunk_can_talk_to_npc(user) || !vendor.cyberpunk_vendor_is_open() || !car.cp13_needs_service())
		return "Ремонт отменён."
	if(!account.adjust_money(-base_price, name))
		return "Оплата не прошла."
	for(var/datum/cyberpunk_vehicle_part/part as anything in car.vehicle_parts)
		part.repair(part.max_health)
	car.recalculate_vehicle_body()
	return "Все установленные детали отремонтированы за [base_price] кр."

#undef CYBERPUNK_GARAGE_CAPACITY
#undef CYBERPUNK_GARAGE_REGISTRATION_TIME

/area
	/// A single mapped area can span multiple floors. Admission is local to one floor.
	var/list/cyb_zones
	var/datum/weakref/cyb_zone_owner
	var/cyb_visit_policy

/area/cyberpunk/city/corporate/benn/ward
	name = "Бэнь · приём и хирургия"
	cyb_visit_policy = "guest"

/area/cyberpunk/city/corporate/benn/lab
	name = "Бэнь · лаборатория"
	cyb_visit_policy = "secure"

/area/cyberpunk/city/corporate/field_medical/ward
	name = "Кримсон Тим · приём и хирургия"
	cyb_visit_policy = "guest"

/area/cyberpunk/city/corporate/field_medical/lab
	name = "Кримсон Тим · лаборатория"
	cyb_visit_policy = "secure"

/mob/proc/can_rezone_room(list/tiles, choice)
	if(!isturf(loc) || !(loc in tiles) || incapacitated)
		return FALSE
	var/list/checked = list()
	if(isarea(choice))
		checked += choice
	for(var/turf/site as anything in tiles)
		checked |= get_area(site)
	for(var/area/room as anything in checked)
		if(get_cyberpunk_corporate_zone_company(room) || cyberpunk_is_apartment_area(room) || cyberpunk_is_business_area(room) || (room.cyb_zone_owner && room.cyb_zone_owner.resolve() != (mind || src)))
			to_chat(src, span_warning("Границы чужого или зарегистрированного помещения менять нельзя."))
			return FALSE
	return TRUE

/area/proc/cyb_zone_at(level)
	var/datum/cyb_zone/zone = cyb_zones?["[level]"]
	if(!zone)
		zone = new(src, level)
		LAZYSET(cyb_zones, "[level]", zone)
	return zone

/datum/cyb_zone
	var/area/room
	var/level
	var/policy
	var/list/passes = list()
	var/datum/weakref/business_ref

/datum/cyb_zone/New(area/location, floor_number)
	room = location
	level = floor_number
	policy = room.cyb_visit_policy
	var/area/cyberpunk/territory = location
	if(!policy && !istype(territory))
		policy = "staff"
	if(!policy)
		if(territory.cyberpunk_corporate_public || territory.cyberpunk_corporate_clearance == CYBERPUNK_CORP_VISIT)
			policy = "public"
		else if(territory.cyberpunk_corporate_clearance == CYBERPUNK_CORP_GUEST)
			policy = "guest"
		else if(territory.cyberpunk_corporate_clearance == CYBERPUNK_CORP_MANAGEMENT)
			policy = "secure"
		else
			policy = "staff"

/datum/cyb_zone/proc/business()
	if(!cyberpunk_is_business_area(room))
		return null
	var/datum/cyberpunk_business/current = business_ref?.resolve()
	if(current && current.get_business_area() == room && SScyberpunk_property.get_cyberpunk_business(current.id) == current)
		return current
	for(var/id in SScyberpunk_property.cyberpunk_businesses)
		var/datum/cyberpunk_business/candidate = SScyberpunk_property.get_cyberpunk_business(id)
		if(candidate?.get_business_area() == room)
			business_ref = WEAKREF(candidate)
			return candidate
	return null

/datum/cyb_zone/proc/can_manage(mob/living/person, visitors_only = FALSE)
	if(!istype(person) || person.stat != CONSCIOUS || person.incapacitated || person.z != level || get_area(person) != room)
		return FALSE
	if(get_cyberpunk_corporate_zone_company(room))
		var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.cyberpunk_corporations[get_cyberpunk_corporate_zone_company(room)]
		return company && (company.can_represent(person) || company.has_employee_access(person, CYBERPUNK_CORP_MANAGEMENT) || (visitors_only && company.has_employee_access(person, CYBERPUNK_CORP_TECHNICAL)))
	var/datum/cyberpunk_business/shop = business()
	if(shop)
		return shop.is_owner(person) || shop.has_access(person, CYBERPUNK_BUSINESS_ACCESS_STAFF) || (visitors_only && shop.has_access(person, CYBERPUNK_BUSINESS_ACCESS_TERMINAL))
	return room.cyb_zone_owner?.resolve() == (person.mind || person)

/datum/cyb_zone/proc/admits(mob/living/person)
	if(!person || policy == "secure")
		return FALSE
	if(policy == "public" || policy == "guest")
		return TRUE
	var/list/pass = passes[REF(person)]
	if(!pass || pass["until"] <= world.time)
		return FALSE
	var/datum/weakref/holder = pass["holder"]
	return holder.resolve() == person

/datum/cyb_zone/proc/issue(mob/living/issuer, mob/living/carbon/human/guest, minutes)
	if(!can_manage(issuer, TRUE) || policy == "secure" || !(minutes in list(5, 15, 30)) || !istype(guest) || guest == issuer || guest.stat == DEAD || !(guest in view(5, issuer)))
		return FALSE
	var/id = REF(guest)
	var/until = world.time + minutes * (1 MINUTES)
	passes[id] = list("holder" = WEAKREF(guest), "until" = until, "issuer" = issuer.real_name)
	addtimer(CALLBACK(src, PROC_REF(expire), id, until), minutes * (1 MINUTES))
	to_chat(guest, span_notice("[issuer.real_name] выдаёт вам пропуск в [room.name] на [minutes] мин."))
	issuer.log_message("выдан гостевой пропуск в [room.name] для [key_name(guest)] на [minutes] мин.", LOG_GAME)
	return TRUE

/datum/cyb_zone/proc/expire(id, until)
	var/list/pass = passes[id]
	if(pass && pass["until"] == until && world.time >= until)
		passes -= id

/datum/cyb_zone/proc/revoke(mob/living/issuer, id)
	if(!istext(id) || !can_manage(issuer, TRUE) || !passes[id])
		return FALSE
	passes -= id
	issuer.log_message("Отозван пропуск [id] в [room.name].", LOG_GAME)
	return TRUE

/// Only ordinary entrances controlled by this property honour visits.
/obj/machinery/door/proc/cyb_zone_allows_entry(mob/living/person)
	var/area/room = get_area(src)
	if(!room)
		return null
	var/obj/machinery/door/airlock/cyberpunk_corporate/gate = src
	if(istype(gate))
		if(!istype(person) || !get_cyberpunk_corporate_zone_company(room) || gate.clearance == CYBERPUNK_CORP_MANAGEMENT)
			return FALSE
		var/datum/cyb_zone/corporate_zone = room.cyb_zone_at(z)
		return corporate_zone.admits(person)
	// A null result delegates to the door's existing access controls.
	if(!istype(src, /obj/machinery/door/airlock) || length(req_access) || length(req_one_access) || cyberpunk_requires_device_key)
		return null
	if(!room.cyb_zone_owner && !cyberpunk_is_business_area(room))
		return null
	var/datum/cyb_zone/zone = room.cyb_zone_at(z)
	var/datum/cyberpunk_business/shop = zone.business()
	if(!shop && !room.cyb_zone_owner)
		return null
	if(!istype(person))
		return FALSE
	// Even when a pass has expired, the occupant must still be able to leave.
	if(get_area(person) == room || zone.admits(person))
		return TRUE
	if(shop)
		return shop.is_owner(person) || shop.has_terminal_key(person) || !!shop.employees[SSeconomy.get_cyberpunk_contract_participant_key(person, person.get_bank_account())]
	return room.cyb_zone_owner?.resolve() == (person.mind || person)

/datum/cyb_zone/ui_state(mob/user)
	return GLOB.always_state

/datum/cyb_zone/ui_status(mob/user, datum/ui_state/state)
	return isliving(user) && !user.incapacitated && user.z == level && get_area(user) == room ? UI_INTERACTIVE : UI_CLOSE

/datum/cyb_zone/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CyberZone", "Управление текущей зоной")
		ui.open()

/datum/cyb_zone/ui_data(mob/user)
	var/datum/cyberpunk_business/shop = business()
	var/datum/cyberpunk_corporation/company = SScyberpunk_corporations.cyberpunk_corporations[get_cyberpunk_corporate_zone_company(room)]
	var/manage = can_manage(user)
	var/visitors = can_manage(user, TRUE)
	var/list/nearby = list()
	var/list/active = list()
	if(visitors)
		for(var/mob/living/carbon/human/guest in view(5, user))
			if(guest != user && guest.stat != DEAD)
				nearby += list(list("ref" = REF(guest), "name" = guest.name))
		for(var/id in passes)
			var/list/pass = passes[id]
			var/datum/weakref/holder = pass["holder"]
			var/mob/living/person = holder.resolve()
			if(person && pass["until"] > world.time)
				active += list(list("ref" = id, "name" = person.name, "issuer" = pass["issuer"], "left" = DisplayTimeText(pass["until"] - world.time)))
	return list("room" = room.name, "level" = level, "owner" = company?.name || shop?.name || (room.cyb_zone_owner ? "Частная зона" : "Город"), "policy" = policy, "manage" = manage, "visitors" = visitors, "nearby" = nearby, "active" = active, "create" = room.outdoors && !get_cyberpunk_corporate_zone_company(room) && !shop && !cyberpunk_is_apartment_area(room))

/datum/cyb_zone/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui_status(usr, state) != UI_INTERACTIVE)
		return
	var/mob/living/person = usr
	if(action == "create" && room.outdoors)
		ui.close()
		create_area(person)
		return TRUE
	if(!can_manage(person, TRUE))
		return FALSE
	var/id = params["ref"]
	switch(action)
		if("policy")
			var/choice = params["value"]
			if(!can_manage(person) || !(choice in list("public", "guest", "staff", "secure")))
				return FALSE
			policy = choice
			if(policy == "secure")
				passes.Cut()
			person.log_message("Режим зоны [room.name] изменён на [policy].", LOG_GAME)
			return TRUE
		if("issue")
			if(!istext(id) || !issue(person, locate(id) in view(5, person), params["minutes"]))
				to_chat(person, span_warning("Пропуск не выдан. Проверьте права, режим и расстояние до посетителя."))
			return TRUE
		if("revoke")
			return revoke(person, id)
	return FALSE

/datum/cp13_passport
	var/owner_slot
	var/datum/weakref/owner_prefs
	var/list/original_choices
	var/original_hair_backup
	var/list/original_garage
	var/garage_key

/datum/cp13_passport/proc/remember_personal_saves(mob/living/carbon/human/person, datum/preferences/prefs)
	if(owner_slot)
		return
	owner_slot = prefs.default_slot
	owner_prefs = WEAKREF(prefs)
	garage_key = cyberpunk_vehicle_owner_key(person)
	var/list/garages = prefs.read_preference(/datum/preference/cyberpunk_garage_records)
	var/old_key = "[account.owner_key]:[lowertext(trim(person.real_name))]"
	if(isnull(garages[garage_key]) && islist(garages[old_key]))
		// Move legacy vehicles once. A second character sharing this name cannot claim them again.
		garages = garages.Copy()
		garages[garage_key] = garages[old_key]
		garages -= old_key
		prefs.write_preference(GLOB.preference_entries[/datum/preference/cyberpunk_garage_records], garages)
		prefs.save_preferences()
	original_garage = deep_copy_list(garages[garage_key] || list())
	// These two preference trees are character-local. Keep the old access tokens on migration.
	for(var/kind in list(/datum/preference/cyberpunk_apartment_records, /datum/preference/cyberpunk_business_records))
		var/list/archive = prefs.read_preference(kind)
		var/list/migrated
		for(var/list/record as anything in archive)
			if(record["owner_key"] == number)
				continue
			if(!migrated)
				migrated = archive.Copy()
			var/list/updated = record.Copy()
			var/list/meta = record["meta"]?.Copy() || list()
			var/business = kind == /datum/preference/cyberpunk_business_records
			meta["access_id"] ||= cyberpunk_persistent_access_id(business ? "business" : "apartment", record["owner_key"], record["area_type"])
			if(business)
				meta["warehouse_trade_id"] ||= record["id"]
			updated["meta"] = meta
			updated["owner_key"] = number
			updated["id"] = "[number]:[record["area_type"]]"
			migrated[migrated.Find(record)] = updated
		if(migrated)
			prefs.cyberpunk_write_persistent_area_records(kind, migrated)
	original_choices = list()
	var/list/slot_data = prefs.savefile?.get_entry("character[owner_slot]")
	original_hair_backup = slot_data?["cyberpunk_custom_hair_designs_raw"]
	var/list/keys = list("human_tattoo_color", "hairstyle_name", "hair_color", "cyberpunk_custom_hair_designs", "cyberpunk_tattoo_designs", "cyberpunk_business_records", "cyberpunk_apartment_records", "cyberpunk_wardrobe_designs")
	for(var/zone in cp13_tattoo_zones())
		for(var/index in 1 to 2)
			keys += "feature_human_tattoo_[zone]_[index]"
	for(var/key in keys)
		var/datum/preference/entry = GLOB.preference_entries_by_key[key]
		if(entry)
			var/list/value = prefs.read_preference(entry.type)
			// Property snapshots are replaced as a unit. Avoid copying all map contents at spawn.
			original_choices[key] = islist(value) ? value.Copy() : value

/datum/cp13_passport/proc/finish_personal_saves(mob/living/carbon/human/person)
	var/datum/preferences/prefs = owner_prefs?.resolve()
	if(!prefs || !owner_slot)
		return
	var/obj/vehicle/sealed/car/cyberpunk/car = cyberpunk_registered_vehicle(garage_key)
	if(car && !car.garage_saved_at_round_end)
		if(!frozen && (person.loc == car || car.cp13_in_garage()))
			car.garage_saved_at_round_end = car.store_in_garage(prefs, final_save = TRUE)
		else
			car.garage_saved_at_round_end = TRUE
	if(!frozen)
		var/list/slots = prefs.cyberpunk_garage_slots(garage_key)
		var/list/remaining = list()
		var/list/pending = list()
		for(var/list/record as anything in slots)
			if(!record["needs_buyback"])
				remaining += list(record)
				continue
			var/list/models = cp13_dealer_catalog()
			var/price = models[text2path(record["type"])] || 12000
			pending[GUID()] = list("record" = record, "price" = price, "vehicle" = TRUE)
		if(length(pending) && prefs.cyberpunk_write_garage_slots(garage_key, remaining))
			offers += pending
		return
	prefs.cyberpunk_write_garage_slots(garage_key, original_garage)
	var/list/slot_data = prefs.savefile?.get_entry("character[owner_slot]")
	if(slot_data?["city_passport_id"] != character_id)
		return
	slot_data["cyberpunk_custom_hair_designs_raw"] = original_hair_backup
	for(var/key in original_choices)
		var/datum/preference/entry = GLOB.preference_entries_by_key[key]
		if(prefs.default_slot == owner_slot)
			prefs.write_preference(entry, original_choices[key])
		else
			entry.write(slot_data, original_choices[key], prefs)
	prefs.savefile.save()

/datum/cp13_passport/proc/store_purchased_vehicle(list/record)
	var/datum/preferences/prefs = owner_prefs?.resolve()
	if(!prefs)
		return FALSE
	var/list/slots = prefs.cyberpunk_garage_slots(garage_key)
	if(cyberpunk_garage_car_count(slots) >= cp13_catalog_capacity(donor_tier))
		return FALSE
	var/list/paid = record.Copy()
	paid -= "needs_buyback"
	slots += list(paid)
	return prefs.cyberpunk_write_garage_slots(garage_key, slots)

/obj/vehicle/sealed/car/cyberpunk
	var/cp13_paid = FALSE

/obj/vehicle/sealed/car/cyberpunk/proc/cp13_in_garage()
	for(var/obj/machinery/cyberpunk_garage_terminal/terminal as anything in GLOB.cyberpunk_garage_terminals)
		if(terminal.car_in_bay(src))
			return TRUE
	return FALSE

/proc/cp13_slot_passport(owner, slot)
	var/datum/cp13_rep_account/account = cp13_registry().accounts[owner]
	if(!account || !slot)
		return
	for(var/id in account.characters)
		var/datum/cp13_passport/profile = account.characters[id]
		if(profile.owner_slot == slot)
			return profile

/datum/preferences/proc/cp13_capacity()
	return cp13_catalog_capacity(parent?.get_donator_level() || 0)
