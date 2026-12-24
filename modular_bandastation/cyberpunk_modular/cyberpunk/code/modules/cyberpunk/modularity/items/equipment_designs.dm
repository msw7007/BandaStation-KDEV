// CYBERPUNK MODULARITY - moved out of code/game/objects/items.dm for architecture clarity.

/datum/design/cyberpunk_item_module/armor_plate
	name = "Керамическая бронепластина"
	id = "starlight_armor_plate"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/armor_plate

/datum/design/cyberpunk_item_module/armor_lining
	name = "Starlight Protective Lining"
	id = "starlight_protective_lining"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/armor_lining

/datum/design/cyberpunk_item_module/armor_plate/t2
	name = "Starlight Armor Plate T2"
	id = "starlight_armor_plate_t2"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5, /datum/material/titanium = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/armor_plate/t2

/datum/design/cyberpunk_item_module/armor_plate/t3
	name = "Starlight Armor Plate T3"
	id = "starlight_armor_plate_t3"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 6, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/armor_plate/t3

/datum/design/cyberpunk_item_module/armor_lining/t2
	name = "Starlight Protective Lining T2"
	id = "starlight_protective_lining_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/armor_lining/t2

/datum/design/cyberpunk_item_module/armor_lining/t3
	name = "Starlight Protective Lining T3"
	id = "starlight_protective_lining_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/armor_lining/t3

/datum/design/cyberpunk_item_module/weight_reducer
	name = "Starlight Lightweight Frame"
	id = "starlight_lightweight_frame"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/weight_reducer

/datum/design/cyberpunk_item_module/weight_reducer/t2
	name = "Starlight Lightweight Frame T2"
	id = "starlight_lightweight_frame_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_item_module/weight_reducer/t2

/datum/design/cyberpunk_item_module/weight_reducer/t3
	name = "Starlight Lightweight Frame T3"
	id = "starlight_lightweight_frame_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 3, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/weight_reducer/t3

/datum/design/cyberpunk_item_module/mobility_servo
	name = "Starlight Mobility Servo"
	id = "starlight_mobility_servo"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/mobility_servo

/datum/design/cyberpunk_item_module/mobility_servo/t2
	name = "Starlight Mobility Servo T2"
	id = "starlight_mobility_servo_t2"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/mobility_servo/t2

/datum/design/cyberpunk_item_module/mobility_servo/t3
	name = "Starlight Mobility Servo T3"
	id = "starlight_mobility_servo_t3"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/mobility_servo/t3

/datum/design/cyberpunk_item_module/reactive_hardener
	name = "Starlight Reactive Hardener"
	id = "starlight_reactive_hardener"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/reactive_hardener

/datum/design/cyberpunk_item_module/reactive_hardener/t2
	name = "Starlight Reactive Hardener T2"
	id = "starlight_reactive_hardener_t2"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 3, /datum/material/titanium = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_item_module/reactive_hardener/t2

/datum/design/cyberpunk_item_module/reactive_hardener/t3
	name = "Starlight Reactive Hardener T3"
	id = "starlight_reactive_hardener_t3"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 4, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/reactive_hardener/t3

/datum/design/cyberpunk_item_module/impact_gel
	name = "Starlight Impact Gel"
	id = "starlight_impact_gel"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/impact_gel

/datum/design/cyberpunk_item_module/impact_gel/t2
	name = "Starlight Impact Gel T2"
	id = "starlight_impact_gel_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_item_module/impact_gel/t2

/datum/design/cyberpunk_item_module/impact_gel/t3
	name = "Starlight Impact Gel T3"
	id = "starlight_impact_gel_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/impact_gel/t3

/datum/design/cyberpunk_item_module/ballistic_weave
	name = "Starlight Ballistic Weave"
	id = "starlight_ballistic_weave"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/ballistic_weave

/datum/design/cyberpunk_item_module/ballistic_weave/t2
	name = "Starlight Ballistic Weave T2"
	id = "starlight_ballistic_weave_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_item_module/ballistic_weave/t2

/datum/design/cyberpunk_item_module/ballistic_weave/t3
	name = "Starlight Ballistic Weave T3"
	id = "starlight_ballistic_weave_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/ballistic_weave/t3

/datum/design/cyberpunk_item_module/ablative_mesh
	name = "Starlight Ablative Mesh"
	id = "starlight_ablative_mesh"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/ablative_mesh

/datum/design/cyberpunk_item_module/ablative_mesh/t2
	name = "Starlight Ablative Mesh T2"
	id = "starlight_ablative_mesh_t2"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_item_module/ablative_mesh/t2

/datum/design/cyberpunk_item_module/ablative_mesh/t3
	name = "Starlight Ablative Mesh T3"
	id = "starlight_ablative_mesh_t3"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/ablative_mesh/t3

/datum/design/cyberpunk_item_module/insulation_lining
	name = "Starlight Insulation Lining"
	id = "starlight_insulation_lining"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/insulation_lining

/datum/design/cyberpunk_item_module/insulation_lining/t2
	name = "Starlight Insulation Lining T2"
	id = "starlight_insulation_lining_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_item_module/insulation_lining/t2

/datum/design/cyberpunk_item_module/insulation_lining/t3
	name = "Starlight Insulation Lining T3"
	id = "starlight_insulation_lining_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/insulation_lining/t3

/datum/design/cyberpunk_item_module/chemseal_lining
	name = "Starlight Chemseal Lining"
	id = "starlight_chemseal_lining"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/chemseal_lining

/datum/design/cyberpunk_item_module/chemseal_lining/t2
	name = "Starlight Chemseal Lining T2"
	id = "starlight_chemseal_lining_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_item_module/chemseal_lining/t2

/datum/design/cyberpunk_item_module/chemseal_lining/t3
	name = "Starlight Chemseal Lining T3"
	id = "starlight_chemseal_lining_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/chemseal_lining/t3

/datum/design/cyberpunk_item_module/sensor_bus
	name = "Starlight Sensor Bus"
	id = "starlight_sensor_bus"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/sensor_bus

/datum/design/cyberpunk_item_module/sensor_bus/t2
	name = "Starlight Sensor Bus T2"
	id = "starlight_sensor_bus_t2"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/cyberpunk_item_module/sensor_bus/t2

/datum/design/cyberpunk_item_module/sensor_bus/t3
	name = "Starlight Sensor Bus T3"
	id = "starlight_sensor_bus_t3"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/sensor_bus/t3

/datum/design/cyberpunk_item_module/blast_padding
	name = "Starlight Blast Padding"
	id = "starlight_blast_padding"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/blast_padding

/datum/design/cyberpunk_item_module/blast_padding/t2
	name = "Starlight Blast Padding T2"
	id = "starlight_blast_padding_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/blast_padding/t2

/datum/design/cyberpunk_item_module/blast_padding/t3
	name = "Starlight Blast Padding T3"
	id = "starlight_blast_padding_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/blast_padding/t3

/datum/design/cyberpunk_item_module/trauma_mesh
	name = "Starlight Trauma Mesh"
	id = "starlight_trauma_mesh"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/trauma_mesh

/datum/design/cyberpunk_item_module/trauma_mesh/t2
	name = "Starlight Trauma Mesh T2"
	id = "starlight_trauma_mesh_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/trauma_mesh/t2

/datum/design/cyberpunk_item_module/trauma_mesh/t3
	name = "Starlight Trauma Mesh T3"
	id = "starlight_trauma_mesh_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/trauma_mesh/t3

/datum/design/cyberpunk_item_module/deflection_laminate
	name = "Starlight Deflection Laminate"
	id = "starlight_deflection_laminate"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/deflection_laminate

/datum/design/cyberpunk_item_module/deflection_laminate/t2
	name = "Starlight Deflection Laminate T2"
	id = "starlight_deflection_laminate_t2"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/deflection_laminate/t2

/datum/design/cyberpunk_item_module/deflection_laminate/t3
	name = "Starlight Deflection Laminate T3"
	id = "starlight_deflection_laminate_t3"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/deflection_laminate/t3

/datum/design/cyberpunk_item_module/grounding_bus
	name = "Starlight Grounding Bus"
	id = "starlight_grounding_bus"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/grounding_bus

/datum/design/cyberpunk_item_module/grounding_bus/t2
	name = "Starlight Grounding Bus T2"
	id = "starlight_grounding_bus_t2"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/grounding_bus/t2

/datum/design/cyberpunk_item_module/grounding_bus/t3
	name = "Starlight Grounding Bus T3"
	id = "starlight_grounding_bus_t3"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/grounding_bus/t3

/datum/design/cyberpunk_item_module/medfoam_injector
	name = "Starlight Medfoam Injector"
	id = "starlight_medfoam_injector"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/medfoam_injector

/datum/design/cyberpunk_item_module/medfoam_injector/t2
	name = "Starlight Medfoam Injector T2"
	id = "starlight_medfoam_injector_t2"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/medfoam_injector/t2

/datum/design/cyberpunk_item_module/medfoam_injector/t3
	name = "Starlight Medfoam Injector T3"
	id = "starlight_medfoam_injector_t3"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/gold = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/cyberpunk_item_module/medfoam_injector/t3

/datum/design/cyberpunk_modular_equipment
	name = "Cyberpunk Modular Equipment"
	desc = "A modular equipment shell. The fabricator asks for a material before printing; protection is rebuilt from form, material, manufacturer and installed module tiers."
	id = "cyberpunk_modular_equipment"
	build_type = PROTOLATHE | AUTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk
	category = list(RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_SECURITY)
//CYBERPUNK BUILD - rebuild and delete before release
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_ENGINEERING | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/cyberpunk_modular_equipment/vest
	name = "Modular Vest Shell"
	id = "cyberpunk_vest_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk
	cyberpunk_material_options = list("fabric", "wood", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/helmet
	name = "Modular Helmet Shell"
	id = "cyberpunk_helmet_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/head/helmet/cyberpunk
	cyberpunk_material_options = list("fabric", "wood", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/bracers
	name = "Modular Bracers Shell"
	id = "cyberpunk_bracers_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/accessory/gloves_accessory/bracer
	cyberpunk_material_options = list("fabric", "wood", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/boots
	name = "Modular Boots Shell"
	id = "cyberpunk_boots_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/shoes/cyberpunk
	cyberpunk_material_options = list("fabric", "wood", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/suit
	name = "Modular Armor Suit Shell"
	id = "cyberpunk_suit_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 6, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/cyberpunk
	cyberpunk_material_options = list("fabric", "wood", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/gloves
	name = "Modular Gloves Shell"
	id = "cyberpunk_gloves_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/gloves/cyberpunk
	cyberpunk_material_options = list("fabric", "wood", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/mask
	name = "Modular Mask Shell"
	id = "cyberpunk_mask_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/mask/cyberpunk
	cyberpunk_material_options = list("fabric", "wood", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/visor
	name = "Modular Visor Shell"
	id = "cyberpunk_visor_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/glasses/cyberpunk
	cyberpunk_material_options = list("fabric", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/collar
	name = "Modular Collar Shell"
	id = "cyberpunk_collar_shell"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/neck/cyberpunk
	cyberpunk_material_options = list("fabric", "ceramic", "plasteel", "composite")

/datum/design/cyberpunk_modular_equipment/vest_fabric
	name = "Modular Vest - Ballistic Fabric"
	id = "cyberpunk_vest_fabric"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk

/datum/design/cyberpunk_modular_equipment/vest_wood
	name = "Modular Vest - Laminated Wood"
	id = "cyberpunk_vest_wood"
	materials = list(/datum/material/wood = SMALL_MATERIAL_AMOUNT * 5, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/wood

/datum/design/cyberpunk_modular_equipment/vest_ceramic
	name = "Modular Vest - Ceramic"
	id = "cyberpunk_vest_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/ceramic

/datum/design/cyberpunk_modular_equipment/vest_plasteel
	name = "Modular Vest - Plasteel"
	id = "cyberpunk_vest_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/plasteel

/datum/design/cyberpunk_modular_equipment/vest_composite
	name = "Modular Vest - Smart Composite"
	id = "cyberpunk_vest_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/composite

/datum/design/cyberpunk_modular_equipment/helmet_fabric
	name = "Modular Helmet - Ballistic Fabric"
	id = "cyberpunk_helmet_fabric"
	build_path = /obj/item/clothing/head/helmet/cyberpunk

/datum/design/cyberpunk_modular_equipment/helmet_wood
	name = "Modular Helmet - Laminated Wood"
	id = "cyberpunk_helmet_wood"
	materials = list(/datum/material/wood = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/head/helmet/cyberpunk/wood

/datum/design/cyberpunk_modular_equipment/helmet_ceramic
	name = "Modular Helmet - Ceramic"
	id = "cyberpunk_helmet_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/head/helmet/cyberpunk/ceramic

/datum/design/cyberpunk_modular_equipment/helmet_plasteel
	name = "Modular Helmet - Plasteel"
	id = "cyberpunk_helmet_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 4, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/head/helmet/cyberpunk/plasteel

/datum/design/cyberpunk_modular_equipment/helmet_composite
	name = "Modular Helmet - Smart Composite"
	id = "cyberpunk_helmet_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/head/helmet/cyberpunk/composite

/datum/design/cyberpunk_modular_equipment/bracers_fabric
	name = "Modular Bracers - Ballistic Fabric"
	id = "cyberpunk_bracers_fabric"
	build_path = /obj/item/clothing/accessory/gloves_accessory/bracer

/datum/design/cyberpunk_modular_equipment/bracers_wood
	name = "Modular Bracers - Laminated Wood"
	id = "cyberpunk_bracers_wood"
	materials = list(/datum/material/wood = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/accessory/gloves_accessory/bracer/wood

/datum/design/cyberpunk_modular_equipment/bracers_ceramic
	name = "Modular Bracers - Ceramic"
	id = "cyberpunk_bracers_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/accessory/gloves_accessory/bracer/ceramic

/datum/design/cyberpunk_modular_equipment/bracers_plasteel
	name = "Modular Bracers - Plasteel"
	id = "cyberpunk_bracers_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 4, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/accessory/gloves_accessory/bracer/plasteel

/datum/design/cyberpunk_modular_equipment/bracers_composite
	name = "Modular Bracers - Smart Composite"
	id = "cyberpunk_bracers_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/accessory/gloves_accessory/bracer/composite

/datum/design/cyberpunk_modular_equipment/boots_fabric
	name = "Modular Boots - Ballistic Fabric"
	id = "cyberpunk_boots_fabric"
	build_path = /obj/item/clothing/shoes/cyberpunk

/datum/design/cyberpunk_modular_equipment/boots_wood
	name = "Modular Boots - Laminated Wood"
	id = "cyberpunk_boots_wood"
	materials = list(/datum/material/wood = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/shoes/cyberpunk/wood

/datum/design/cyberpunk_modular_equipment/boots_ceramic
	name = "Modular Boots - Ceramic"
	id = "cyberpunk_boots_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/shoes/cyberpunk/ceramic

/datum/design/cyberpunk_modular_equipment/boots_plasteel
	name = "Modular Boots - Plasteel"
	id = "cyberpunk_boots_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 4, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/shoes/cyberpunk/plasteel

/datum/design/cyberpunk_modular_equipment/boots_composite
	name = "Modular Boots - Smart Composite"
	id = "cyberpunk_boots_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/shoes/cyberpunk/composite

/datum/design/cyberpunk_modular_equipment/suit_fabric
	name = "Modular Armor Suit - Ballistic Fabric"
	id = "cyberpunk_suit_fabric"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 6, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/cyberpunk

/datum/design/cyberpunk_modular_equipment/suit_wood
	name = "Modular Armor Suit - Laminated Wood"
	id = "cyberpunk_suit_wood"
	materials = list(/datum/material/wood = SMALL_MATERIAL_AMOUNT * 8, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/wood

/datum/design/cyberpunk_modular_equipment/suit_ceramic
	name = "Modular Armor Suit - Ceramic"
	id = "cyberpunk_suit_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 7, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/ceramic

/datum/design/cyberpunk_modular_equipment/suit_plasteel
	name = "Modular Armor Suit - Plasteel"
	id = "cyberpunk_suit_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 8, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/plasteel

/datum/design/cyberpunk_modular_equipment/suit_composite
	name = "Modular Armor Suit - Smart Composite"
	id = "cyberpunk_suit_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/composite

/datum/design/cyberpunk_modular_equipment/gloves_fabric
	name = "Modular Gloves - Ballistic Fabric"
	id = "cyberpunk_gloves_fabric"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/gloves/cyberpunk

/datum/design/cyberpunk_modular_equipment/gloves_wood
	name = "Modular Gloves - Laminated Wood"
	id = "cyberpunk_gloves_wood"
	materials = list(/datum/material/wood = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/gloves/cyberpunk/wood

/datum/design/cyberpunk_modular_equipment/gloves_ceramic
	name = "Modular Gloves - Ceramic"
	id = "cyberpunk_gloves_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/gloves/cyberpunk/ceramic

/datum/design/cyberpunk_modular_equipment/gloves_plasteel
	name = "Modular Gloves - Plasteel"
	id = "cyberpunk_gloves_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 3, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/gloves/cyberpunk/plasteel

/datum/design/cyberpunk_modular_equipment/gloves_composite
	name = "Modular Gloves - Smart Composite"
	id = "cyberpunk_gloves_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/gloves/cyberpunk/composite

/datum/design/cyberpunk_modular_equipment/mask_fabric
	name = "Modular Mask - Ballistic Fabric"
	id = "cyberpunk_mask_fabric"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/mask/cyberpunk

/datum/design/cyberpunk_modular_equipment/mask_wood
	name = "Modular Mask - Laminated Wood"
	id = "cyberpunk_mask_wood"
	materials = list(/datum/material/wood = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/mask/cyberpunk/wood

/datum/design/cyberpunk_modular_equipment/mask_ceramic
	name = "Modular Mask - Ceramic"
	id = "cyberpunk_mask_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/mask/cyberpunk/ceramic

/datum/design/cyberpunk_modular_equipment/mask_plasteel
	name = "Modular Mask - Plasteel"
	id = "cyberpunk_mask_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 3, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/mask/cyberpunk/plasteel

/datum/design/cyberpunk_modular_equipment/mask_composite
	name = "Modular Mask - Smart Composite"
	id = "cyberpunk_mask_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/mask/cyberpunk/composite

/datum/design/cyberpunk_modular_equipment/visor_fabric
	name = "Modular Visor - Ballistic Fabric"
	id = "cyberpunk_visor_fabric"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/glasses/cyberpunk

/datum/design/cyberpunk_modular_equipment/visor_ceramic
	name = "Modular Visor - Ceramic"
	id = "cyberpunk_visor_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/glasses/cyberpunk/ceramic

/datum/design/cyberpunk_modular_equipment/visor_plasteel
	name = "Modular Visor - Plasteel"
	id = "cyberpunk_visor_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/glasses/cyberpunk/plasteel

/datum/design/cyberpunk_modular_equipment/visor_composite
	name = "Modular Visor - Smart Composite"
	id = "cyberpunk_visor_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/glasses/cyberpunk/composite

/datum/design/cyberpunk_modular_equipment/collar_fabric
	name = "Modular Collar - Ballistic Fabric"
	id = "cyberpunk_collar_fabric"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/neck/cyberpunk

/datum/design/cyberpunk_modular_equipment/collar_ceramic
	name = "Modular Collar - Ceramic"
	id = "cyberpunk_collar_ceramic"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/neck/cyberpunk/ceramic

/datum/design/cyberpunk_modular_equipment/collar_plasteel
	name = "Modular Collar - Plasteel"
	id = "cyberpunk_collar_plasteel"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 3, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/neck/cyberpunk/plasteel

/datum/design/cyberpunk_modular_equipment/collar_composite
	name = "Modular Collar - Smart Composite"
	id = "cyberpunk_collar_composite"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT, /datum/material/titanium = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/neck/cyberpunk/composite

/datum/design/cyberpunk_modular_equipment/preset_benn_light_vest
	name = "Preset - Benn Stealth Vest"
	id = "cyberpunk_preset_benn_light_vest"
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/benn_light

/datum/design/cyberpunk_modular_equipment/preset_ryaznov_assault_vest
	name = "Preset - Ryaznov Assault Vest"
	id = "cyberpunk_preset_ryaznov_assault_vest"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 7, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/ryaznov_heavy

/datum/design/cyberpunk_modular_equipment/preset_starlight_skirmisher_vest
	name = "Preset - Starlight Skirmisher Vest"
	id = "cyberpunk_preset_starlight_skirmisher_vest"
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/starlight_skirmisher

/datum/design/cyberpunk_modular_equipment/preset_ryaznov_bulwark
	name = "Preset - Ryaznov Bulwark Suit"
	id = "cyberpunk_preset_ryaznov_bulwark"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 10, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/ryaznov_bulwark

/datum/design/cyberpunk_modular_equipment/preset_benn_mirage
	name = "Preset - Benn Mirage Suit"
	id = "cyberpunk_preset_benn_mirage"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 6, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/benn_mirage

/datum/design/cyberpunk_modular_equipment/preset_starlight_response
	name = "Preset - Starlight Response Suit"
	id = "cyberpunk_preset_starlight_response"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 6, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/starlight_response

/datum/design/cyberpunk_modular_equipment/preset_benn_optic
	name = "Preset - Benn Optic Visor"
	id = "cyberpunk_preset_benn_optic"
	build_path = /obj/item/clothing/glasses/cyberpunk/benn_optic

/datum/design/cyberpunk_modular_equipment/preset_starlight_filter_mask
	name = "Preset - Starlight Filter Mask"
	id = "cyberpunk_preset_starlight_filter_mask"
	build_path = /obj/item/clothing/mask/cyberpunk/starlight_filter

/datum/design/cyberpunk_modular_equipment/preset_ryaznov_guard_collar
	name = "Preset - Ryaznov Guard Collar"
	id = "cyberpunk_preset_ryaznov_guard_collar"
	build_path = /obj/item/clothing/neck/cyberpunk/ryaznov_guard

/datum/design/cyberpunk_modular_equipment/preset_benn_grip_gloves
	name = "Preset - Benn Grip Gloves"
	id = "cyberpunk_preset_benn_grip_gloves"
	build_path = /obj/item/clothing/gloves/cyberpunk/benn_grip

/datum/design/cyberpunk_modular_equipment/preset_ryaznov_knuckle_gloves
	name = "Preset - Ryaznov Knuckle Gloves"
	id = "cyberpunk_preset_ryaznov_knuckle_gloves"
	build_path = /obj/item/clothing/gloves/cyberpunk/ryaznov_knuckle

/datum/design/cyberpunk_modular_equipment/preset_street_guard_vest
	name = "Preset - Street Guard Vest"
	id = "cyberpunk_preset_street_guard_vest"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 5, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 3, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/street_guard

/datum/design/cyberpunk_modular_equipment/preset_runner_vest
	name = "Preset - Runner Vest"
	id = "cyberpunk_preset_runner_vest"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 6, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/runner

/datum/design/cyberpunk_modular_equipment/preset_blast_vest
	name = "Preset - Blast Vest"
	id = "cyberpunk_preset_blast_vest"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 7, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/blast

/datum/design/cyberpunk_modular_equipment/preset_anti_energy_vest
	name = "Preset - Anti-Energy Vest"
	id = "cyberpunk_preset_anti_energy_vest"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/vest/cyberpunk/anti_energy

/datum/design/cyberpunk_modular_equipment/preset_breacher_suit
	name = "Preset - Breacher Suit"
	id = "cyberpunk_preset_breacher_suit"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 11, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 4, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/breacher

/datum/design/cyberpunk_modular_equipment/preset_firebreak_suit
	name = "Preset - Firebreak Suit"
	id = "cyberpunk_preset_firebreak_suit"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 8, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5, /datum/material/silver = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/firebreak

/datum/design/cyberpunk_modular_equipment/preset_patrol_suit
	name = "Preset - Patrol Suit"
	id = "cyberpunk_preset_patrol_suit"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 8, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 4, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/clothing/suit/armor/cyberpunk/patrol

/datum/design/cyberpunk_modular_equipment/preset_patrol_helmet
	name = "Preset - Patrol Helmet"
	id = "cyberpunk_preset_patrol_helmet"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/head/helmet/cyberpunk/patrol

/datum/design/cyberpunk_modular_equipment/preset_breacher_helmet
	name = "Preset - Breacher Helmet"
	id = "cyberpunk_preset_breacher_helmet"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/head/helmet/cyberpunk/breacher

/datum/design/cyberpunk_modular_equipment/preset_anti_energy_helmet
	name = "Preset - Anti-Energy Helmet"
	id = "cyberpunk_preset_anti_energy_helmet"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/head/helmet/cyberpunk/anti_energy

/datum/design/cyberpunk_modular_equipment/preset_runner_boots
	name = "Preset - Runner Boots"
	id = "cyberpunk_preset_runner_boots"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/shoes/cyberpunk/runner

/datum/design/cyberpunk_modular_equipment/preset_patrol_boots
	name = "Preset - Patrol Boots"
	id = "cyberpunk_preset_patrol_boots"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/shoes/cyberpunk/patrol

/datum/design/cyberpunk_modular_equipment/preset_sealed_boots
	name = "Preset - Sealed Boots"
	id = "cyberpunk_preset_sealed_boots"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/shoes/cyberpunk/sealed

/datum/design/cyberpunk_modular_equipment/preset_tech_gloves
	name = "Preset - Tech Gloves"
	id = "cyberpunk_preset_tech_gloves"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/gloves/cyberpunk/tech

/datum/design/cyberpunk_modular_equipment/preset_patrol_gloves
	name = "Preset - Patrol Gloves"
	id = "cyberpunk_preset_patrol_gloves"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/gloves/cyberpunk/patrol

/datum/design/cyberpunk_modular_equipment/preset_guard_bracers
	name = "Preset - Guard Bracers"
	id = "cyberpunk_preset_guard_bracers"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/accessory/gloves_accessory/bracer/guard

/datum/design/cyberpunk_modular_equipment/preset_bulwark_bracers
	name = "Preset - Bulwark Bracers"
	id = "cyberpunk_preset_bulwark_bracers"
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/accessory/gloves_accessory/bracer/bulwark

/datum/design/cyberpunk_modular_equipment/preset_sealed_mask
	name = "Preset - Sealed Mask"
	id = "cyberpunk_preset_sealed_mask"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/mask/cyberpunk/sealed

/datum/design/cyberpunk_modular_equipment/preset_street_mask
	name = "Preset - Street Mask"
	id = "cyberpunk_preset_street_mask"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/clothing/mask/cyberpunk/street

/datum/design/cyberpunk_modular_equipment/preset_threat_visor
	name = "Preset - Threat-Scan Visor"
	id = "cyberpunk_preset_threat_visor"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/glasses/cyberpunk/threat

/datum/design/cyberpunk_modular_equipment/preset_industrial_visor
	name = "Preset - Industrial Visor"
	id = "cyberpunk_preset_industrial_visor"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/glasses/cyberpunk/industrial

/datum/design/cyberpunk_modular_equipment/preset_sealed_collar
	name = "Preset - Sealed Collar"
	id = "cyberpunk_preset_sealed_collar"
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 4, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 3, /datum/material/silver = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/neck/cyberpunk/sealed

/datum/design/cyberpunk_modular_equipment/preset_patrol_collar
	name = "Preset - Patrol Collar"
	id = "cyberpunk_preset_patrol_collar"
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2, /datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2, /datum/material/iron = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/clothing/neck/cyberpunk/patrol
