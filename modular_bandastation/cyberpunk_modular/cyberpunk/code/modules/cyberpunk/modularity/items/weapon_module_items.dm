// CYBERPUNK MODULARITY - moved out of code/game/objects/items.dm for architecture clarity.

// Separate component types keep Crimson blueprints and licenses intact after disassembly.
/datum/cyberpunk_item_module/reflex_sight/smart
	name = "Биометрический прицел"

/obj/item/cyberpunk_item_module/reflex_sight/smart
	name = /datum/cyberpunk_item_module/reflex_sight/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/reflex_sight/smart

/datum/cyberpunk_item_module/firearm_core/smart
	name = "Ядро SMART"

/obj/item/cyberpunk_item_module/firearm_core/smart
	name = /datum/cyberpunk_item_module/firearm_core/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/firearm_core/smart

/datum/cyberpunk_item_module/pistol_barrel/smart
	name = "Ствол Pulse"

/obj/item/cyberpunk_item_module/pistol_barrel/smart
	name = /datum/cyberpunk_item_module/pistol_barrel/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/pistol_barrel/smart

/datum/cyberpunk_item_module/pistol_magwell_9mm/smart
	name = "Шахта Pulse, 9 мм"

/obj/item/cyberpunk_item_module/pistol_magwell_9mm/smart
	name = /datum/cyberpunk_item_module/pistol_magwell_9mm/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/pistol_magwell_9mm/smart

/datum/cyberpunk_item_module/pistol_barrel/smart/injector
	name = "Ствол инъектора Panacea"
	allowed_weapon_forms = list("injector")
	weapon_form_override = "injector"

/obj/item/cyberpunk_item_module/pistol_barrel/smart/injector
	name = /datum/cyberpunk_item_module/pistol_barrel/smart/injector::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/pistol_barrel/smart/injector

/datum/cyberpunk_item_module/precision_receiver/smart
	name = "Точный ресивер SMART"

/obj/item/cyberpunk_item_module/precision_receiver/smart
	name = /datum/cyberpunk_item_module/precision_receiver/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/precision_receiver/smart

/datum/cyberpunk_item_module/speed_trigger/smart
	name = "Спусковой механизм SMART"

/obj/item/cyberpunk_item_module/speed_trigger/smart
	name = /datum/cyberpunk_item_module/speed_trigger/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/speed_trigger/smart

/datum/cyberpunk_item_module/assault_barrel/smart
	name = "Ствол Systole"

/obj/item/cyberpunk_item_module/assault_barrel/smart
	name = /datum/cyberpunk_item_module/assault_barrel/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/assault_barrel/smart

/datum/cyberpunk_item_module/assault_magwell_223/smart
	name = "Шахта Systole, .223"

/obj/item/cyberpunk_item_module/assault_magwell_223/smart
	name = /datum/cyberpunk_item_module/assault_magwell_223/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/assault_magwell_223/smart

/datum/cyberpunk_item_module/smg_barrel/smart
	name = "Ствол Abielle"

/obj/item/cyberpunk_item_module/smg_barrel/smart
	name = /datum/cyberpunk_item_module/smg_barrel/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/smg_barrel/smart

/datum/cyberpunk_item_module/smg_magwell_9mm/smart
	name = "Шахта Abielle, .160 SMART"
	gun_magazine_type = /obj/item/ammo_box/magazine/smartgun
	gun_ammo_type = /obj/item/ammo_casing/c160smart
	gun_caliber = CALIBER_160SMART

/obj/item/cyberpunk_item_module/smg_magwell_9mm/smart
	name = /datum/cyberpunk_item_module/smg_magwell_9mm/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/smg_magwell_9mm/smart

/datum/cyberpunk_item_module/shotgun_barrel/smart
	name = "Ствол Embolus"

/obj/item/cyberpunk_item_module/shotgun_barrel/smart
	name = /datum/cyberpunk_item_module/shotgun_barrel/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/shotgun_barrel/smart

/datum/cyberpunk_item_module/shotgun_tube/smart
	name = "Трубчатый магазин Embolus"
	gun_magazine_type = /obj/item/ammo_box/magazine/internal/shot/tube/slug

/obj/item/cyberpunk_item_module/shotgun_tube/smart
	name = /datum/cyberpunk_item_module/shotgun_tube/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/shotgun_tube/smart

/datum/cyberpunk_item_module/sniper_barrel/smart
	name = "Ствол Asystole"

/obj/item/cyberpunk_item_module/sniper_barrel/smart
	name = /datum/cyberpunk_item_module/sniper_barrel/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/sniper_barrel/smart

/datum/cyberpunk_item_module/sniper_chamber/smart
	name = "Патронник Asystole, .223"

/obj/item/cyberpunk_item_module/sniper_chamber/smart
	name = /datum/cyberpunk_item_module/sniper_chamber/smart::name
	cyberpunk_manufacturer = "field_medical"
	cyberpunk_fixed_print_brand = TRUE
	module_datum_type = /datum/cyberpunk_item_module/sniper_chamber/smart

/obj/item/cyberpunk_item_module/melee_core
	name = "melee core"
	desc = "A Cyberpunk 13 melee weapon core. Melee frames require a core and attacking element; guard, balancer and coating modules are optional."
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/melee_core

/obj/item/cyberpunk_item_module/melee_core/examine(mob/user)
	. = ..()
	. += span_notice("Melee frame slots: core, element, guard, balance, coating.")
	. += span_notice("Required: core and element.")
	. += span_notice("Optional: guard, balance and coating.")
	. += span_notice("Accepted element modules define the weapon form: knife, club, two-handed sword, two-handed hammer, axe, two-handed axe, rapier, spear or staff.")

/obj/item/cyberpunk_item_module/melee_core/t2
	name = "melee core T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_core/t3
	name = "melee core T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_blade
	name = "blade element"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/melee_blade

/obj/item/cyberpunk_item_module/melee_blade/t2
	name = "blade element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_blade/t3
	name = "blade element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_knife_element
	name = "knife attacking element"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/melee_knife_element

/obj/item/cyberpunk_item_module/melee_knife_element/t2
	name = "knife attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_knife_element/t3
	name = "knife attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_club_element
	name = "club attacking element"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/melee_club_element

/obj/item/cyberpunk_item_module/melee_club_element/t2
	name = "club attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_club_element/t3
	name = "club attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_twohand_sword_element
	name = "two-handed sword attacking element"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/melee_twohand_sword_element

/obj/item/cyberpunk_item_module/melee_twohand_sword_element/t2
	name = "two-handed sword attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_twohand_sword_element/t3
	name = "two-handed sword attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_twohand_hammer_element
	name = "two-handed hammer attacking element"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/melee_twohand_hammer_element

/obj/item/cyberpunk_item_module/melee_twohand_hammer_element/t2
	name = "two-handed hammer attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_twohand_hammer_element/t3
	name = "two-handed hammer attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_axe_element
	name = "axe attacking element"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/melee_axe_element

/obj/item/cyberpunk_item_module/melee_axe_element/t2
	name = "axe attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_axe_element/t3
	name = "axe attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_twohand_axe_element
	name = "two-handed axe attacking element"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/melee_twohand_axe_element

/obj/item/cyberpunk_item_module/melee_twohand_axe_element/t2
	name = "two-handed axe attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_twohand_axe_element/t3
	name = "two-handed axe attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_rapier_element
	name = "rapier attacking element"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/melee_rapier_element

/obj/item/cyberpunk_item_module/melee_rapier_element/t2
	name = "rapier attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_rapier_element/t3
	name = "rapier attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_spear_element
	name = "spear attacking element"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/melee_spear_element

/obj/item/cyberpunk_item_module/melee_spear_element/t2
	name = "spear attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_spear_element/t3
	name = "spear attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_staff_element
	name = "staff attacking element"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/melee_staff_element

/obj/item/cyberpunk_item_module/melee_staff_element/t2
	name = "staff attacking element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_staff_element/t3
	name = "staff attacking element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_spike
	name = "spike element"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/melee_spike

/obj/item/cyberpunk_item_module/melee_spike/t2
	name = "spike element T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_spike/t3
	name = "spike element T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/melee_head
	name = "weighted head"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/melee_head

/obj/item/cyberpunk_item_module/melee_head/t2
	name = "weighted head T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/melee_head/t3
	name = "weighted head T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/guard
	name = "weapon guard"
	icon_state = "circuit_board"
	module_datum_type = /datum/cyberpunk_item_module/guard

/obj/item/cyberpunk_item_module/guard/t2
	name = "weapon guard T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/guard/t3
	name = "weapon guard T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/balancer
	name = "weapon balancer"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/balancer

/obj/item/cyberpunk_item_module/balancer/t2
	name = "weapon balancer T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/balancer/t3
	name = "weapon balancer T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/shock_coating
	name = "shock weapon coating"
	icon = 'icons/obj/devices/stock_parts.dmi'
	icon_state = "capacitor"
	module_datum_type = /datum/cyberpunk_item_module/shock_coating

/obj/item/cyberpunk_item_module/shock_coating/t2
	name = "shock weapon coating T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/shock_coating/t3
	name = "shock weapon coating T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/thermal_coating
	name = "thermal weapon coating"
	icon = 'icons/obj/devices/stock_parts.dmi'
	icon_state = "capacitor"
	module_datum_type = /datum/cyberpunk_item_module/thermal_coating

/obj/item/cyberpunk_item_module/thermal_coating/t2
	name = "thermal weapon coating T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/thermal_coating/t3
	name = "thermal weapon coating T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/serrated_coating
	name = "serrated weapon coating"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/serrated_coating

/obj/item/cyberpunk_item_module/serrated_coating/t2
	name = "serrated weapon coating T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/serrated_coating/t3
	name = "serrated weapon coating T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/firearm_core
	name = "firearm core"
	desc = "A Cyberpunk 13 firearm core. Firearm frames require core, barrel, receiver and trigger modules; ballistic frames also require an action module. Sight and underbarrel modules are optional when the frame supports them."
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/firearm_core

/obj/item/cyberpunk_item_module/firearm_core/examine(mob/user)
	. = ..()
	. += span_notice("Ballistic frame slots: core, barrel, action, receiver, trigger, sight, underbarrel.")
	. += span_notice("Ballistic required: core, barrel, action, receiver and trigger.")
	. += span_notice("Energy frame slots: core, barrel/emitter, receiver, trigger, sight, underbarrel.")
	. += span_notice("Energy required: core, barrel/emitter, receiver and trigger.")
	. += span_notice("Optional: sight and underbarrel, when the frame has those slots. Launcher frames do not have an underbarrel slot.")
	. += span_notice("Accepted firearm modules include barrels/emitters, action modules, receivers, triggers, sights and underbarrel tools.")

/obj/item/cyberpunk_item_module/firearm_core/t2
	name = "firearm core T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/firearm_core/t3
	name = "firearm core T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/heavy_barrel
	name = "heavy barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/heavy_barrel

/obj/item/cyberpunk_item_module/heavy_barrel/t2
	name = "heavy barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/heavy_barrel/t3
	name = "heavy barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/long_barrel
	name = "long barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/long_barrel

/obj/item/cyberpunk_item_module/long_barrel/t2
	name = "long barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/long_barrel/t3
	name = "long barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/revolver_barrel
	name = "revolver barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/revolver_barrel

/obj/item/cyberpunk_item_module/revolver_barrel/t2
	name = "revolver barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/revolver_barrel/t3
	name = "revolver barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/pistol_barrel
	name = "pistol barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/pistol_barrel

/obj/item/cyberpunk_item_module/pistol_barrel/t2
	name = "pistol barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/pistol_barrel/t3
	name = "pistol barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/smg_barrel
	name = "SMG barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/smg_barrel

/obj/item/cyberpunk_item_module/smg_barrel/t2
	name = "SMG barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/smg_barrel/t3
	name = "SMG barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/rifle_barrel
	name = "rifle barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/rifle_barrel

/obj/item/cyberpunk_item_module/rifle_barrel/t2
	name = "rifle barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/rifle_barrel/t3
	name = "rifle barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/shotgun_barrel
	name = "shotgun barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/shotgun_barrel

/obj/item/cyberpunk_item_module/shotgun_barrel/t2
	name = "shotgun barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/shotgun_barrel/t3
	name = "shotgun barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/sniper_barrel
	name = "sniper barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/sniper_barrel

/obj/item/cyberpunk_item_module/sniper_barrel/t2
	name = "sniper barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/sniper_barrel/t3
	name = "sniper barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/assault_barrel
	name = "assault barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/assault_barrel

/obj/item/cyberpunk_item_module/assault_barrel/t2
	name = "assault barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/assault_barrel/t3
	name = "assault barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/lmg_barrel
	name = "machine gun barrel"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/lmg_barrel

/obj/item/cyberpunk_item_module/lmg_barrel/t2
	name = "machine gun barrel T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/lmg_barrel/t3
	name = "machine gun barrel T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/rocket_barrel
	name = "launcher tube"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/rocket_barrel

/obj/item/cyberpunk_item_module/rocket_barrel/t2
	name = "launcher tube T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/rocket_barrel/t3
	name = "launcher tube T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/cylinder_50
	name = ".50 revolver cylinder"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/cylinder_50

/obj/item/cyberpunk_item_module/cylinder_50/t2
	name = ".50 revolver cylinder T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/cylinder_50/t3
	name = ".50 revolver cylinder T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/cylinder_357
	name = ".357 revolver cylinder"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/cylinder_357

/obj/item/cyberpunk_item_module/cylinder_357/t2
	name = ".357 revolver cylinder T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/cylinder_357/t3
	name = ".357 revolver cylinder T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/pistol_magwell_9mm
	name = "9mm pistol magwell"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/pistol_magwell_9mm

/obj/item/cyberpunk_item_module/pistol_magwell_9mm/t2
	name = "9mm pistol magwell T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/pistol_magwell_9mm/t3
	name = "9mm pistol magwell T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/pistol_magwell_10mm
	name = "10mm pistol magwell"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/pistol_magwell_10mm

/obj/item/cyberpunk_item_module/pistol_magwell_10mm/t2
	name = "10mm pistol magwell T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/pistol_magwell_10mm/t3
	name = "10mm pistol magwell T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/smg_magwell_9mm
	name = "9mm SMG magwell"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/smg_magwell_9mm

/obj/item/cyberpunk_item_module/smg_magwell_9mm/t2
	name = "9mm SMG magwell T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/smg_magwell_9mm/t3
	name = "9mm SMG magwell T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/rifle_magwell_223
	name = ".223 rifle magwell"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/rifle_magwell_223

/obj/item/cyberpunk_item_module/rifle_magwell_223/t2
	name = ".223 rifle magwell T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/rifle_magwell_223/t3
	name = ".223 rifle magwell T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/shotgun_tube
	name = "shotgun tube"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/shotgun_tube

/obj/item/cyberpunk_item_module/shotgun_tube/t2
	name = "shotgun tube T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/shotgun_tube/t3
	name = "shotgun tube T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/sniper_chamber
	name = "sniper chamber"
	icon_state = "component"
	module_datum_type = /datum/cyberpunk_item_module/sniper_chamber

/obj/item/cyberpunk_item_module/sniper_chamber/t2
	name = "sniper chamber T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/sniper_chamber/t3
	name = "sniper chamber T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/assault_magwell_223
	name = ".223 assault magwell"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/assault_magwell_223

/obj/item/cyberpunk_item_module/assault_magwell_223/t2
	name = ".223 assault magwell T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/assault_magwell_223/t3
	name = ".223 assault magwell T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/lmg_feed_223
	name = ".223 belt feed"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/lmg_feed_223

/obj/item/cyberpunk_item_module/lmg_feed_223/t2
	name = ".223 belt feed T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/lmg_feed_223/t3
	name = ".223 belt feed T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/rocket_tube
	name = "rocket launch tube"
	icon_state = "cell_con"
	module_datum_type = /datum/cyberpunk_item_module/rocket_tube

/obj/item/cyberpunk_item_module/rocket_tube/t2
	name = "rocket launch tube T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/rocket_tube/t3
	name = "rocket launch tube T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/laser_emitter
	name = "laser emitter"
	icon_state = "power_mod"
	module_datum_type = /datum/cyberpunk_item_module/laser_emitter

/obj/item/cyberpunk_item_module/laser_emitter/t2
	name = "laser emitter T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/laser_emitter/t3
	name = "laser emitter T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/plasma_emitter
	name = "plasma emitter"
	icon_state = "power_mod"
	module_datum_type = /datum/cyberpunk_item_module/plasma_emitter

/obj/item/cyberpunk_item_module/plasma_emitter/t2
	name = "plasma emitter T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/plasma_emitter/t3
	name = "plasma emitter T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/precision_receiver
	name = "precision receiver"
	icon_state = "circuit_board"
	module_datum_type = /datum/cyberpunk_item_module/precision_receiver

/obj/item/cyberpunk_item_module/precision_receiver/t2
	name = "precision receiver T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/precision_receiver/t3
	name = "precision receiver T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/damage_trigger
	name = "overpressure trigger"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/damage_trigger

/obj/item/cyberpunk_item_module/damage_trigger/t2
	name = "overpressure trigger T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/damage_trigger/t3
	name = "overpressure trigger T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/speed_trigger
	name = "short-reset trigger"
	icon_state = "integrated_circuit"
	module_datum_type = /datum/cyberpunk_item_module/speed_trigger

/obj/item/cyberpunk_item_module/speed_trigger/t2
	name = "short-reset trigger T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/speed_trigger/t3
	name = "short-reset trigger T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/reflex_sight
	name = "reflex sight"
	icon_state = "circuit_board"
	module_datum_type = /datum/cyberpunk_item_module/reflex_sight

/obj/item/cyberpunk_item_module/reflex_sight/t2
	name = "reflex sight T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/reflex_sight/t3
	name = "reflex sight T3"
	module_tier = 3

/obj/item/cyberpunk_item_module/tactical_light
	name = "tactical light"
	icon_state = "power_mod"
	module_datum_type = /datum/cyberpunk_item_module/tactical_light

/obj/item/cyberpunk_item_module/tactical_light/t2
	name = "tactical light T2"
	module_tier = 2

/obj/item/cyberpunk_item_module/tactical_light/t3
	name = "tactical light T3"
	module_tier = 3
