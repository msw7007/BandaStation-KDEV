// CYBERPUNK MACHINERY MODULARITY - moved out of code/game/machinery/_machinery.dm for architecture clarity.

/datum/cyberpunk_machine_module
	var/name = "generic machinery module"
	var/id = "generic"
	var/description = "A generic machinery module."
	var/manufacturer = "Ryaznov"
	var/corp_manufacturer = "Ryaznov"
	var/obj/item/module_item_type = /obj/item/cyberpunk_machine_module
	var/power_usage_multiplier = 1
	var/wear_multiplier = 1
	var/tool_time_multiplier = 1
	var/repair_multiplier = 1
	var/salvage_multiplier = 1
	var/integrity_bonus = 0
	var/chem_speed_multiplier = 1
	var/chem_cost_multiplier = 1
	var/vending_stock_multiplier = 1
	var/apc_efficiency_multiplier = 1
	var/production_time_multiplier = 1
	var/production_material_multiplier = 1
	var/failure_shock_multiplier = 1
	var/charge_rate_multiplier = 1
	var/generator_output_multiplier = 1
	var/manufacturer_profile_applied = FALSE

/datum/cyberpunk_machine_module/proc/can_install(obj/machinery/machine, mob/living/user)
	return TRUE

/datum/cyberpunk_machine_module/proc/on_install(obj/machinery/machine, mob/living/user)
	apply_manufacturer_profile()
	if(integrity_bonus > 0 && machine.uses_integrity)
		machine.max_integrity += integrity_bonus
		machine.update_integrity(min(machine.max_integrity, machine.get_integrity() + integrity_bonus))
	machine.RefreshParts()
	return

/datum/cyberpunk_machine_module/proc/apply_manufacturer_profile()
	if(manufacturer_profile_applied || !cyberpunk_reorganized_corporations())
		return
	manufacturer_profile_applied = TRUE
	switch(cyberpunk_normalize_manufacturer_id(manufacturer))
		if("kowalski")
			wear_multiplier *= 0.95
		if("tesla_science")
			power_usage_multiplier *= 0.95
		if("ho_shi")
			production_time_multiplier *= 0.95
		if("trans_travel")
			vending_stock_multiplier *= 1.05

/datum/cyberpunk_machine_module/proc/on_remove(obj/machinery/machine, mob/living/user)
	if(integrity_bonus > 0 && machine.uses_integrity)
		machine.max_integrity = max(1, machine.max_integrity - integrity_bonus)
		machine.update_integrity(min(machine.get_integrity(), machine.max_integrity))
	machine.RefreshParts()
	return

/datum/cyberpunk_machine_module/proc/get_diagnostic_line(obj/machinery/machine)
	return "[name] ([manufacturer]): [description]"

/datum/cyberpunk_machine_module/power_governor
	name = "reserve power governor"
	id = "power_governor"
	description = "Lowers passive and active machine power draw."
	module_item_type = /obj/item/cyberpunk_machine_module/power_governor
	power_usage_multiplier = 0.8

/datum/cyberpunk_machine_module/wear_buffer
	name = "wear buffer"
	id = "wear_buffer"
	description = "Reduces component wear from machine use."
	module_item_type = /obj/item/cyberpunk_machine_module/wear_buffer
	wear_multiplier = 0.75

/datum/cyberpunk_machine_module/reinforced_frame
	name = "reinforced machine frame"
	id = "reinforced_frame"
	description = "Adds structural integrity to the machine housing."
	module_item_type = /obj/item/cyberpunk_machine_module/reinforced_frame
	integrity_bonus = 25

/datum/cyberpunk_machine_module/service_bus
	name = "service bus"
	id = "service_bus"
	description = "Improves maintenance and repair efficiency."
	module_item_type = /obj/item/cyberpunk_machine_module/service_bus
	tool_time_multiplier = 0.9
	repair_multiplier = 1.25

/datum/cyberpunk_machine_module/salvage_router
	name = "salvage routing matrix"
	id = "salvage_router"
	description = "Improves recoverable component stack drops during clean deconstruction."
	module_item_type = /obj/item/cyberpunk_machine_module/salvage_router
	salvage_multiplier = 1.25

/datum/cyberpunk_machine_module/chem_reaction_accelerator
	name = "chem reaction accelerator"
	id = "chem_reaction_accelerator"
	description = "A general chemistry module that slightly improves reaction and handling speed."
	module_item_type = /obj/item/cyberpunk_machine_module/chem_reaction_accelerator
	tool_time_multiplier = 0.85
	chem_speed_multiplier = 0.85

/datum/cyberpunk_machine_module/chem_yield_regulator
	name = "chem yield regulator"
	id = "chem_yield_regulator"
	description = "A general chemistry module that trims reagent and energy waste."
	module_item_type = /obj/item/cyberpunk_machine_module/chem_yield_regulator
	power_usage_multiplier = 0.9
	wear_multiplier = 0.9
	chem_cost_multiplier = 0.9

/datum/cyberpunk_machine_module/corporate_vending_bus
	name = "corporate vending bus"
	id = "corporate_vending_bus"
	description = "A vending module for corporate stock routing and slightly cleaner service cycles."
	module_item_type = /obj/item/cyberpunk_machine_module/corporate_vending_bus
	manufacturer = "Starlight"
	corp_manufacturer = "Starlight"
	power_usage_multiplier = 0.95
	wear_multiplier = 0.9
	vending_stock_multiplier = 1.1

/datum/cyberpunk_machine_module/corporate_vending_bus/on_install(obj/machinery/machine, mob/living/user)
	. = ..()
	var/obj/machinery/vending/vendor = machine
	if(!istype(vendor))
		return
	if(cyberpunk_reorganized_corporations() && !istype(vendor, /obj/machinery/vending/cyberpunk_corporate))
		vendor.update_static_data_for_all_viewers()
		return
	vendor.set_cyberpunk_corporate_vendor(corp_manufacturer, user)

/datum/cyberpunk_machine_module/corporate_vending_bus/on_remove(obj/machinery/machine, mob/living/user)
	. = ..()
	var/obj/machinery/vending/vendor = machine
	if(istype(vendor) && cyberpunk_reorganized_corporations())
		vendor.clear_cyberpunk_corporate_vendor()

/datum/cyberpunk_machine_module/corporate_vending_bus/benn
	name = "Benn corporate vending bus"
	id = "benn_corporate_vending_bus"
	description = "Links a vending machine to Benn subscription, service and medical stock tracking."
	module_item_type = /obj/item/cyberpunk_machine_module/corporate_vending_bus/benn
	manufacturer = "Benn"
	corp_manufacturer = "Benn"

/datum/cyberpunk_machine_module/corporate_vending_bus/ryaznov
	name = "Ryaznov corporate vending bus"
	id = "ryaznov_corporate_vending_bus"
	description = "Links a vending machine to Ryaznov industrial subscription and service tracking."
	module_item_type = /obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov
	manufacturer = "Ryaznov"
	corp_manufacturer = "Ryaznov"

/datum/cyberpunk_machine_module/corporate_vending_bus/starlight
	name = "Starlight corporate vending bus"
	id = "starlight_corporate_vending_bus"
	description = "Links a vending machine to Starlight logistics subscription and service tracking."
	module_item_type = /obj/item/cyberpunk_machine_module/corporate_vending_bus/starlight
	manufacturer = "Starlight"
	corp_manufacturer = "Starlight"

/datum/cyberpunk_machine_module/business_vending_bus
	name = "модуль связи торгового автомата"
	id = "business_vending_bus"
	description = "Подключает торговый автомат к складу, ценам и счёту предприятия."
	module_item_type = /obj/item/cyberpunk_machine_module/business_vending_bus
	power_usage_multiplier = 0.97
	wear_multiplier = 0.92
	vending_stock_multiplier = 1.05

/datum/cyberpunk_machine_module/apc_efficiency_core
	name = "APC efficiency core"
	id = "apc_efficiency_core"
	description = "An APC-focused module that reduces local control losses and passive draw."
	module_item_type = /obj/item/cyberpunk_machine_module/apc_efficiency_core
	power_usage_multiplier = 0.75
	wear_multiplier = 0.9
	apc_efficiency_multiplier = 0.85

/datum/cyberpunk_machine_module/emergency_battery
	name = "emergency buffer battery"
	id = "emergency_battery"
	description = "Stabilizes power draw and lets the machine tolerate short local power dips."
	module_item_type = /obj/item/cyberpunk_machine_module/emergency_battery
	power_usage_multiplier = 0.88
	wear_multiplier = 0.95
	failure_shock_multiplier = 0.85

/datum/cyberpunk_machine_module/arc_suppressor
	name = "arc suppressor"
	id = "arc_suppressor"
	description = "Reduces dangerous electrical shorts when worn machinery starts failing."
	module_item_type = /obj/item/cyberpunk_machine_module/arc_suppressor
	power_usage_multiplier = 0.95
	failure_shock_multiplier = 0.45

/datum/cyberpunk_machine_module/production_overclocker
	name = "production overclocker"
	id = "production_overclocker"
	description = "Speeds fabricators at the cost of higher power draw and component wear."
	module_item_type = /obj/item/cyberpunk_machine_module/production_overclocker
	power_usage_multiplier = 1.12
	wear_multiplier = 1.15
	production_time_multiplier = 0.82

/datum/cyberpunk_machine_module/material_optimizer
	name = "material optimizer"
	id = "material_optimizer"
	description = "Reduces fabricator material waste with slower machine staging."
	module_item_type = /obj/item/cyberpunk_machine_module/material_optimizer
	power_usage_multiplier = 0.95
	wear_multiplier = 0.95
	production_time_multiplier = 1.08
	production_material_multiplier = 0.88

/datum/cyberpunk_machine_module/vendor_stock_router
	name = "vendor stock router"
	id = "vendor_stock_router"
	description = "Improves vending restock routing and service throughput."
	module_item_type = /obj/item/cyberpunk_machine_module/vendor_stock_router
	power_usage_multiplier = 0.95
	wear_multiplier = 0.9
	tool_time_multiplier = 0.9
	vending_stock_multiplier = 1.25

/datum/cyberpunk_machine_module/vendor_security_cage
	name = "vendor security cage"
	id = "vendor_security_cage"
	description = "Reinforces vending internals against tilts, shocks and rough servicing."
	module_item_type = /obj/item/cyberpunk_machine_module/vendor_security_cage
	wear_multiplier = 0.85
	integrity_bonus = 35
	failure_shock_multiplier = 0.75

/datum/cyberpunk_machine_module/medical_sterile_bus
	name = "medical sterile bus"
	id = "medical_sterile_bus"
	description = "Improves medical machine servicing, repair response and safe power flow."
	module_item_type = /obj/item/cyberpunk_machine_module/medical_sterile_bus
	power_usage_multiplier = 0.92
	wear_multiplier = 0.88
	tool_time_multiplier = 0.88
	repair_multiplier = 1.15
	failure_shock_multiplier = 0.8

/datum/cyberpunk_machine_module/security_response_core
	name = "security response core"
	id = "security_response_core"
	description = "Reinforces camera, turret and alarm equipment for longer operation under stress."
	module_item_type = /obj/item/cyberpunk_machine_module/security_response_core
	power_usage_multiplier = 0.95
	wear_multiplier = 0.82
	integrity_bonus = 20

/datum/cyberpunk_machine_module/network_filter
	name = "network filter"
	id = "network_filter"
	description = "Reduces wear and power instability in computers, servers and telecom equipment."
	module_item_type = /obj/item/cyberpunk_machine_module/network_filter
	power_usage_multiplier = 0.86
	wear_multiplier = 0.88
	tool_time_multiplier = 0.92

/datum/cyberpunk_machine_module/vending_cyberspace_relay
	name = "vending cyberspace relay"
	id = "vending_cyberspace_relay"
	description = "Adds a hardline cyberspace access relay to a vending machine. Right-click the vendor to enter or leave the network."
	module_item_type = /obj/item/cyberpunk_machine_module/vending_cyberspace_relay
	power_usage_multiplier = 1.08
	wear_multiplier = 1.05

/datum/cyberpunk_machine_module/vending_contract_terminal
	name = "vending contract terminal"
	id = "vending_contract_terminal"
	description = "Adds contract cargo turn-in and private mail routing to a vending machine. Right-click the vendor to access the terminal."
	module_item_type = /obj/item/cyberpunk_machine_module/vending_contract_terminal
	power_usage_multiplier = 1.04
	wear_multiplier = 1.03

/datum/cyberpunk_machine_module/door_servo_matrix
	name = "door servo matrix"
	id = "door_servo_matrix"
	description = "A door-focused module that reduces actuator wear and access-loop faults."
	module_item_type = /obj/item/cyberpunk_machine_module/door_servo_matrix
	power_usage_multiplier = 0.95
	wear_multiplier = 0.84
	tool_time_multiplier = 0.9

/datum/cyberpunk_machine_module/charger_regulator
	name = "charger regulator"
	id = "charger_regulator"
	description = "A charger-focused module that improves charge throughput and dampens reverse-charge faults."
	module_item_type = /obj/item/cyberpunk_machine_module/charger_regulator
	power_usage_multiplier = 0.92
	wear_multiplier = 0.9
	charge_rate_multiplier = 1.25
	failure_shock_multiplier = 0.8

/datum/cyberpunk_machine_module/generator_fuel_controller
	name = "generator fuel controller"
	id = "generator_fuel_controller"
	description = "A generator-focused module that improves fuel metering and output stability."
	module_item_type = /obj/item/cyberpunk_machine_module/generator_fuel_controller
	wear_multiplier = 0.9
	generator_output_multiplier = 1.15
	failure_shock_multiplier = 0.8

/datum/cyberpunk_machine_module/camera_signal_booster
	name = "camera signal booster"
	id = "camera_signal_booster"
	description = "A camera-focused module that reduces network drift and improves service tolerance."
	module_item_type = /obj/item/cyberpunk_machine_module/camera_signal_booster
	power_usage_multiplier = 0.93
	wear_multiplier = 0.82
	tool_time_multiplier = 0.9

/datum/cyberpunk_machine_module/turret_targeting_limiter
	name = "turret targeting limiter"
	id = "turret_targeting_limiter"
	description = "A turret-focused module that reduces targeting faults and unsafe firing-state wear."
	module_item_type = /obj/item/cyberpunk_machine_module/turret_targeting_limiter
	power_usage_multiplier = 0.96
	wear_multiplier = 0.8
	failure_shock_multiplier = 0.75

/datum/cyberpunk_machine_module/chem_reaction_accelerator/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/chem_master) || istype(machine, /obj/machinery/chem_dispenser)

/datum/cyberpunk_machine_module/chem_yield_regulator/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/chem_master) || istype(machine, /obj/machinery/chem_dispenser)

/datum/cyberpunk_machine_module/corporate_vending_bus/can_install(obj/machinery/machine, mob/living/user)
	var/obj/machinery/vending/vendor = machine
	if(!istype(vendor))
		return FALSE
	if(!cyberpunk_reorganized_corporations())
		return TRUE
	if(vendor.has_corporate_vending_module())
		return FALSE
	if(!user)
		return TRUE
	var/corporation_id = SScyberpunk_corporations.cyberpunk_corporation_id_from_manufacturer(corp_manufacturer)
	var/datum/cyberpunk_corporation/corporation = SScyberpunk_corporations.get_cyberpunk_corporation(corporation_id)
	if(istype(vendor, /obj/machinery/vending/cyberpunk_corporate))
		return corporation?.can_represent(user) && (!corporation.is_small_corporation() || cyberpunk_corporate_area_id(vendor) == corporation_id)
	var/datum/cyberpunk_business/business = SScyberpunk_property.get_cyberpunk_business(vendor.cyberpunk_business_id)
	return business?.has_access(user, CYBERPUNK_BUSINESS_ACCESS_STOCK) || (vendor.has_business_vending_module() && vendor.can_configure_cyberpunk_assortment(user))

/datum/cyberpunk_machine_module/business_vending_bus/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/vending)

/datum/cyberpunk_machine_module/business_vending_bus/on_remove(obj/machinery/machine, mob/living/user)
	. = ..()
	var/obj/machinery/vending/vendor = machine
	if(istype(vendor))
		vendor.cyberpunk_business_id = null
		vendor.cyberpunk_business_auto_restock = FALSE
		vendor.cyberpunk_business_markup_percent = 0

/datum/cyberpunk_machine_module/apc_efficiency_core/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/power/apc)

/datum/cyberpunk_machine_module/production_overclocker/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/rnd/production) || istype(machine, /obj/machinery/autolathe) || istype(machine, /obj/machinery/mecha_part_fabricator) || istype(machine, /obj/machinery/component_printer)

/datum/cyberpunk_machine_module/material_optimizer/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/rnd/production) || istype(machine, /obj/machinery/autolathe) || istype(machine, /obj/machinery/mecha_part_fabricator) || istype(machine, /obj/machinery/component_printer)

/datum/cyberpunk_machine_module/vendor_stock_router/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/vending) || istype(machine, /obj/machinery/smartfridge)

/datum/cyberpunk_machine_module/vendor_security_cage/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/vending)

/datum/cyberpunk_machine_module/medical_sterile_bus/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/sleeper) || istype(machine, /obj/machinery/cryo_cell) || istype(machine, /obj/machinery/stasis) || istype(machine, /obj/machinery/dna_scannernew) || istype(machine, /obj/machinery/chem_master) || istype(machine, /obj/machinery/chem_dispenser)

/datum/cyberpunk_machine_module/security_response_core/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/camera) || istype(machine, /obj/machinery/porta_turret) || istype(machine, /obj/machinery/deployable_turret) || istype(machine, /obj/machinery/flasher) || istype(machine, /obj/machinery/firealarm) || istype(machine, /obj/machinery/turretid)

/datum/cyberpunk_machine_module/network_filter/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/computer) || istype(machine, /obj/machinery/modular_computer) || istype(machine, /obj/machinery/telecomms) || istype(machine, /obj/machinery/ntnet_relay) || istype(machine, /obj/machinery/quantum_server)

/datum/cyberpunk_machine_module/vending_cyberspace_relay/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/vending)

/datum/cyberpunk_machine_module/vending_contract_terminal/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/vending)

/datum/cyberpunk_machine_module/door_servo_matrix/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/door)

/datum/cyberpunk_machine_module/charger_regulator/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/cell_charger) || istype(machine, /obj/machinery/recharger)

/datum/cyberpunk_machine_module/generator_fuel_controller/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/power/cyberpunk_generator)

/datum/cyberpunk_machine_module/camera_signal_booster/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/camera)

/datum/cyberpunk_machine_module/turret_targeting_limiter/can_install(obj/machinery/machine, mob/living/user)
	return istype(machine, /obj/machinery/porta_turret) || istype(machine, /obj/machinery/deployable_turret) || istype(machine, /obj/machinery/turretid)

/proc/cyberpunk_machine_module_catalog()
	return list(
		/datum/cyberpunk_machine_module/power_governor,
		/datum/cyberpunk_machine_module/wear_buffer,
		/datum/cyberpunk_machine_module/reinforced_frame,
		/datum/cyberpunk_machine_module/service_bus,
		/datum/cyberpunk_machine_module/salvage_router,
		/datum/cyberpunk_machine_module/emergency_battery,
		/datum/cyberpunk_machine_module/arc_suppressor,
		/datum/cyberpunk_machine_module/production_overclocker,
		/datum/cyberpunk_machine_module/material_optimizer,
		/datum/cyberpunk_machine_module/chem_reaction_accelerator,
		/datum/cyberpunk_machine_module/chem_yield_regulator,
		/datum/cyberpunk_machine_module/corporate_vending_bus/benn,
		/datum/cyberpunk_machine_module/corporate_vending_bus/ryaznov,
		/datum/cyberpunk_machine_module/corporate_vending_bus/starlight,
		/datum/cyberpunk_machine_module/business_vending_bus,
		/datum/cyberpunk_machine_module/vendor_stock_router,
		/datum/cyberpunk_machine_module/vendor_security_cage,
		/datum/cyberpunk_machine_module/apc_efficiency_core,
		/datum/cyberpunk_machine_module/medical_sterile_bus,
		/datum/cyberpunk_machine_module/security_response_core,
		/datum/cyberpunk_machine_module/network_filter,
		/datum/cyberpunk_machine_module/vending_cyberspace_relay,
		/datum/cyberpunk_machine_module/vending_contract_terminal,
		/datum/cyberpunk_machine_module/door_servo_matrix,
		/datum/cyberpunk_machine_module/charger_regulator,
		/datum/cyberpunk_machine_module/generator_fuel_controller,
		/datum/cyberpunk_machine_module/camera_signal_booster,
		/datum/cyberpunk_machine_module/turret_targeting_limiter,
	)

/obj/item/cyberpunk_machine_module
	name = "machine module"
	desc = "A Ryaznov-produced Cyberpunk 13 machinery module shell."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "integrated_circuit"
	w_class = WEIGHT_CLASS_SMALL
	var/manufacturer = "Ryaznov"
	var/corp_manufacturer = "Ryaznov"
	var/module_datum_type = /datum/cyberpunk_machine_module

/obj/item/cyberpunk_machine_module/proc/create_module_datum()
	var/datum/cyberpunk_machine_module/module = new module_datum_type
	if(cyberpunk_reorganized_corporations() && !istype(module, /datum/cyberpunk_machine_module/corporate_vending_bus))
		module.manufacturer = get_cyberpunk_manufacturer()
	return module

/obj/item/cyberpunk_machine_module/examine(mob/user)
	. = ..()
	. += span_notice("Manufacturer: [manufacturer].")

/obj/item/cyberpunk_machine_module/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	var/obj/machinery/machine = interacting_with
	if(!istype(machine))
		return NONE
	if(!machine.panel_open)
		to_chat(user, span_warning("Open the maintenance panel before installing a machine module."))
		return ITEM_INTERACT_BLOCKING
	var/datum/cyberpunk_machine_module/module = create_module_datum()
	if(machine.install_cyberpunk_module(module, user, src))
		to_chat(user, span_notice("You install [module.name] into [machine]."))
		qdel(src)
		return ITEM_INTERACT_SUCCESS
	qdel(module)
	to_chat(user, span_warning("This machine cannot accept that module."))
	return ITEM_INTERACT_BLOCKING

/obj/item/cyberpunk_machine_module/power_governor
	name = "reserve power governor"
	icon_state = "circuit_board"
	module_datum_type = /datum/cyberpunk_machine_module/power_governor

/obj/item/cyberpunk_machine_module/wear_buffer
	name = "wear buffer"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_machine_module/wear_buffer

/obj/item/cyberpunk_machine_module/reinforced_frame
	name = "reinforced machine frame"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_machine_module/reinforced_frame

/obj/item/cyberpunk_machine_module/service_bus
	name = "service bus"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_machine_module/service_bus

/obj/item/cyberpunk_machine_module/salvage_router
	name = "salvage routing matrix"
	icon_state = "harddisk"
	module_datum_type = /datum/cyberpunk_machine_module/salvage_router

/obj/item/cyberpunk_machine_module/chem_reaction_accelerator
	name = "chem reaction accelerator"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_machine_module/chem_reaction_accelerator

/obj/item/cyberpunk_machine_module/chem_yield_regulator
	name = "chem yield regulator"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_machine_module/chem_yield_regulator

/obj/item/cyberpunk_machine_module/corporate_vending_bus
	name = "corporate vending bus"
	icon_state = "harddisk"
	module_datum_type = /datum/cyberpunk_machine_module/corporate_vending_bus

/obj/item/cyberpunk_machine_module/corporate_vending_bus/benn
	name = "Benn corporate vending bus"
	manufacturer = "Benn"
	corp_manufacturer = "Benn"
	module_datum_type = /datum/cyberpunk_machine_module/corporate_vending_bus/benn

/obj/item/cyberpunk_machine_module/corporate_vending_bus/ryaznov
	name = "Ryaznov corporate vending bus"
	manufacturer = "Ryaznov"
	corp_manufacturer = "Ryaznov"
	module_datum_type = /datum/cyberpunk_machine_module/corporate_vending_bus/ryaznov

/obj/item/cyberpunk_machine_module/corporate_vending_bus/starlight
	name = "Starlight corporate vending bus"
	manufacturer = "Starlight"
	corp_manufacturer = "Starlight"
	module_datum_type = /datum/cyberpunk_machine_module/corporate_vending_bus/starlight

/obj/item/cyberpunk_machine_module/business_vending_bus
	name = "модуль связи торгового автомата"
	desc = "Установи модуль под открытую сервисную панель автомата и привяжи автомат через бизнес-терминал."
	icon_state = "harddisk"
	module_datum_type = /datum/cyberpunk_machine_module/business_vending_bus

/obj/item/cyberpunk_machine_module/apc_efficiency_core
	name = "APC efficiency core"
	icon_state = "circuit_board"
	module_datum_type = /datum/cyberpunk_machine_module/apc_efficiency_core

/obj/item/cyberpunk_machine_module/emergency_battery
	name = "emergency buffer battery"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_machine_module/emergency_battery

/obj/item/cyberpunk_machine_module/arc_suppressor
	name = "arc suppressor"
	icon_state = "circuit_board"
	module_datum_type = /datum/cyberpunk_machine_module/arc_suppressor

/obj/item/cyberpunk_machine_module/production_overclocker
	name = "production overclocker"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_machine_module/production_overclocker

/obj/item/cyberpunk_machine_module/material_optimizer
	name = "material optimizer"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_machine_module/material_optimizer

/obj/item/cyberpunk_machine_module/vendor_stock_router
	name = "vendor stock router"
	icon_state = "harddisk"
	module_datum_type = /datum/cyberpunk_machine_module/vendor_stock_router

/obj/item/cyberpunk_machine_module/vendor_security_cage
	name = "vendor security cage"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_machine_module/vendor_security_cage

/obj/item/cyberpunk_machine_module/medical_sterile_bus
	name = "medical sterile bus"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_machine_module/medical_sterile_bus

/obj/item/cyberpunk_machine_module/security_response_core
	name = "security response core"
	icon_state = "circuit_board"
	module_datum_type = /datum/cyberpunk_machine_module/security_response_core

/obj/item/cyberpunk_machine_module/network_filter
	name = "network filter"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_machine_module/network_filter

/obj/item/cyberpunk_machine_module/vending_cyberspace_relay
	name = "vending cyberspace relay"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_machine_module/vending_cyberspace_relay

/obj/item/cyberpunk_machine_module/vending_contract_terminal
	name = "vending contract terminal"
	icon_state = "harddisk"
	module_datum_type = /datum/cyberpunk_machine_module/vending_contract_terminal

/obj/item/cyberpunk_machine_module/door_servo_matrix
	name = "door servo matrix"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_machine_module/door_servo_matrix

/obj/item/cyberpunk_machine_module/charger_regulator
	name = "charger regulator"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_machine_module/charger_regulator

/obj/item/cyberpunk_machine_module/generator_fuel_controller
	name = "generator fuel controller"
	icon_state = "circuit_board"
	module_datum_type = /datum/cyberpunk_machine_module/generator_fuel_controller

/obj/item/cyberpunk_machine_module/camera_signal_booster
	name = "camera signal booster"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_machine_module/camera_signal_booster

/obj/item/cyberpunk_machine_module/turret_targeting_limiter
	name = "turret targeting limiter"
	icon_state = "harddisk"
	module_datum_type = /datum/cyberpunk_machine_module/turret_targeting_limiter

/datum/cyberpunk_machine_module/corporate_vending_bus/field_medical
	name = "Чип поставщика · Полевая медицина"
	module_item_type = /obj/item/cyberpunk_machine_module/corporate_vending_bus/field_medical
	manufacturer = "field_medical"
	corp_manufacturer = "field_medical"

/obj/item/cyberpunk_machine_module/corporate_vending_bus/field_medical
	name = "чип поставщика · Полевая медицина"
	manufacturer = "field_medical"
	corp_manufacturer = "field_medical"
	module_datum_type = /datum/cyberpunk_machine_module/corporate_vending_bus/field_medical

/datum/cyberpunk_machine_module/corporate_vending_bus/ho_shi
	name = "Чип поставщика · Ho Shi"
	module_item_type = /obj/item/cyberpunk_machine_module/corporate_vending_bus/ho_shi
	manufacturer = "ho_shi"
	corp_manufacturer = "ho_shi"

/obj/item/cyberpunk_machine_module/corporate_vending_bus/ho_shi
	name = "чип поставщика · Ho Shi"
	manufacturer = "ho_shi"
	corp_manufacturer = "ho_shi"
	module_datum_type = /datum/cyberpunk_machine_module/corporate_vending_bus/ho_shi

/datum/cyberpunk_machine_module/corporate_vending_bus/blackrock
	name = "Чип поставщика · Blackrock"
	module_item_type = /obj/item/cyberpunk_machine_module/corporate_vending_bus/blackrock
	manufacturer = "blackrock_investigate"
	corp_manufacturer = "blackrock_investigate"

/obj/item/cyberpunk_machine_module/corporate_vending_bus/blackrock
	name = "чип поставщика · Blackrock"
	manufacturer = "blackrock_investigate"
	corp_manufacturer = "blackrock_investigate"
	module_datum_type = /datum/cyberpunk_machine_module/corporate_vending_bus/blackrock

/datum/cyberpunk_machine_module/corporate_vending_bus/trans_travel
	name = "Чип поставщика · Trans Travel"
	module_item_type = /obj/item/cyberpunk_machine_module/corporate_vending_bus/trans_travel
	manufacturer = "starlight"
	corp_manufacturer = "starlight"

/obj/item/cyberpunk_machine_module/corporate_vending_bus/trans_travel
	name = "чип поставщика · Trans Travel"
	manufacturer = "starlight"
	corp_manufacturer = "starlight"
	module_datum_type = /datum/cyberpunk_machine_module/corporate_vending_bus/trans_travel

/datum/cyberpunk_machine_module/research_link
	name = "Модуль R&D"
	id = "research_link"
	description = "Подключает техфаб к корпоративному исследовательскому серверу."
	module_item_type = /obj/item/cyberpunk_machine_module/research_link
	var/datum/weakref/server_ref
	var/datum/weakref/fabricator_ref
	var/allow_factory_link = FALSE

/datum/cyberpunk_machine_module/research_link/can_install(obj/machinery/machine, mob/living/user)
	var/obj/machinery/rnd/production/fabricator = machine
	return istype(fabricator) && fabricator.requires_cyberpunk_rd_module()

/datum/cyberpunk_machine_module/research_link/on_install(obj/machinery/machine, mob/living/user)
	. = ..()
	fabricator_ref = WEAKREF(machine)
	var/obj/machinery/rnd/production/fabricator = machine
	fabricator.refresh_cyberpunk_rd_connection()

/datum/cyberpunk_machine_module/research_link/on_remove(obj/machinery/machine, mob/living/user)
	set_linked_server(null)
	fabricator_ref = null
	return ..()

/datum/cyberpunk_machine_module/research_link/Destroy()
	set_linked_server(null)
	fabricator_ref = null
	return ..()

/datum/cyberpunk_machine_module/research_link/proc/set_linked_server(obj/machinery/rnd/server/server)
	var/obj/machinery/rnd/server/previous = server_ref?.resolve()
	if(previous)
		UnregisterSignal(previous, list("cyberpunk_rd_state_changed", COMSIG_QDELETING))
	server_ref = null
	if(!QDELETED(server))
		server_ref = WEAKREF(server)
		RegisterSignals(server, list("cyberpunk_rd_state_changed", COMSIG_QDELETING), PROC_REF(on_server_state_changed))

/datum/cyberpunk_machine_module/research_link/proc/get_linked_server(obj/machinery/rnd/production/fabricator)
	var/obj/machinery/rnd/server/server = server_ref?.resolve()
	if(!QDELETED(server) || !allow_factory_link)
		return server
	for(var/obj/machinery/rnd/server/candidate as anything in fabricator.stored_research?.techweb_servers)
		if(!QDELETED(candidate))
			set_linked_server(candidate)
			return candidate
	return null

/datum/cyberpunk_machine_module/research_link/proc/on_server_state_changed(datum/source)
	SIGNAL_HANDLER
	var/obj/machinery/rnd/production/fabricator = fabricator_ref?.resolve()
	if(fabricator)
		INVOKE_ASYNC(fabricator, TYPE_PROC_REF(/obj/machinery/rnd/production, refresh_cyberpunk_rd_connection))

/obj/item/cyberpunk_machine_module/research_link
	name = "модуль R&D"
	module_datum_type = /datum/cyberpunk_machine_module/research_link
