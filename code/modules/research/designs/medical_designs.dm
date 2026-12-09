/////////////////////////////////////////
////////////Medical Tools////////////////
/////////////////////////////////////////

/datum/design/healthanalyzer
	name = "Health Analyzer"
	id = "healthanalyzer"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*0.5)
	build_path = /obj/item/healthanalyzer
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/autopsy_scanner
	name = "Autopsy Scanner"
	id = "autopsyscanner"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT*5, /datum/material/glass = SMALL_MATERIAL_AMOUNT)
	build_path = /obj/item/autopsy_scanner
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/bluespacebeaker
	name = "Bluespace Beaker"
	desc = "A bluespace beaker, powered by experimental bluespace technology and Element Cuban combined with the Compound Pete. Can hold up to 300 units."
	id = "bluespacebeaker"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass =SHEET_MATERIAL_AMOUNT * 2.5, /datum/material/plastic =SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/diamond =HALF_SHEET_MATERIAL_AMOUNT, /datum/material/bluespace =HALF_SHEET_MATERIAL_AMOUNT)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	build_path = /obj/item/reagent_containers/cup/beaker/bluespace
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/noreactbeaker
	name = "Cryostasis Beaker"
	desc = "A cryostasis beaker that allows for chemical storage without reactions. Can hold up to 50 units."
	id = "splitbeaker"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SHEET_MATERIAL_AMOUNT * 1.5)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	build_path = /obj/item/reagent_containers/cup/beaker/noreact
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/xlarge_beaker
	name = "X-large Beaker"
	id = "xlarge_beaker"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT*2.5, /datum/material/plastic =SHEET_MATERIAL_AMOUNT * 1.5)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	build_path = /obj/item/reagent_containers/cup/beaker/plastic
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/organ_jar
	name = "Organ Jar"
	id = "organ_jar"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT*2.5, /datum/material/plastic =SHEET_MATERIAL_AMOUNT * 1.5)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	build_path = /obj/item/reagent_containers/cup/beaker/organ_jar
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/meta_beaker
	name = "Metamaterial Beaker"
	id = "meta_beaker"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT*2.5, /datum/material/plastic =SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/gold =HALF_SHEET_MATERIAL_AMOUNT, /datum/material/titanium =HALF_SHEET_MATERIAL_AMOUNT)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	build_path = /obj/item/reagent_containers/cup/beaker/meta
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/ph_meter
	name = "Chemical Analyzer"
	id = "ph_meter"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT*2.5, /datum/material/gold =HALF_SHEET_MATERIAL_AMOUNT, /datum/material/titanium =HALF_SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/ph_meter
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/bluespacesyringe
	name = "Bluespace Syringe"
	desc = "An advanced syringe that can hold 60 units of chemicals"
	id = "bluespacesyringe"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass =SHEET_MATERIAL_AMOUNT, /datum/material/plasma =HALF_SHEET_MATERIAL_AMOUNT, /datum/material/diamond =HALF_SHEET_MATERIAL_AMOUNT, /datum/material/bluespace =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/reagent_containers/syringe/bluespace
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/dna_disk
	name = "Genetic Data Disk"
	desc = "Produce additional disks for storing genetic data."
	id = "dna_disk"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT * 3, /datum/material/glass =SMALL_MATERIAL_AMOUNT, /datum/material/silver =SMALL_MATERIAL_AMOUNT*0.5)
	build_path = /obj/item/disk/data
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_GENETICS
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/piercesyringe
	name = "Piercing Syringe"
	desc = "A diamond-tipped syringe that pierces armor when launched at high velocity. It can hold up to 10 units."
	id = "piercesyringe"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass =SHEET_MATERIAL_AMOUNT, /datum/material/diamond =HALF_SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/reagent_containers/syringe/piercing
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/inhaler
	name = "Inhaler"
	desc = "A small device capable of administering short bursts of aerosolized chemicals. Requires a canister to function."
	id = "inhaler"
	build_path = /obj/item/inhaler/medical
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/plastic = SHEET_MATERIAL_AMOUNT * 0.1)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/inhaler_canister
	name = "Inhaler Canister"
	desc = "A small canister filled with aerosolized reagents for use in a inhaler."
	id = "inhaler_canister"
	build_path = /obj/item/reagent_containers/inhaler_canister
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.2)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/bluespacebodybag
	name = "Bluespace Body Bag"
	desc = "A bluespace body bag, powered by experimental bluespace technology. It can hold loads of bodies and the largest of creatures."
	id = "bluespacebodybag"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/plasma =SHEET_MATERIAL_AMOUNT, /datum/material/diamond =SMALL_MATERIAL_AMOUNT*5, /datum/material/bluespace =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/bodybag/bluespace
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_TOOLS_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/stasis_bag
	name = "Stasis Body Bag"
	desc = "A disposal bodybag designed to stabilize patients in the field in critical condition. \
		The bag itself cannot maintain stasis for long, and will eventually fall apart."
	id = "stasis_bodybag"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(
		/datum/material/plastic = 10 * SHEET_MATERIAL_AMOUNT, // Very plastic expensive (but only because cloth cannot be put in the lathe)
		/datum/material/silver = HALF_SHEET_MATERIAL_AMOUNT,
	)
	build_path = /obj/item/bodybag/stasis
	category = list(RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/plasmarefiller
	name = "Plasmaman Jumpsuit Refill"
	desc = "A refill pack for the auto-extinguisher on Plasma-man suits."
	id = "plasmarefiller" //Why did this have no plasmatech
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT*2, /datum/material/plasma =HALF_SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/extinguisher_refill
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_GAS_TANKS_EQUIPMENT
	)
	departmental_flags = ALL

/datum/design/crewpinpointer
	name = "Crew Pinpointer"
	desc = "Allows tracking of someone's location if their suit sensors are turned to tracking beacon."
	id = "crewpinpointer"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron =SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/glass =HALF_SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/gold =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/pinpointer/crew
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/defibrillator_mount
	name = "Defibrillator Wall Mount"
	desc = "A mounted frame for holding defibrillators, providing easy security."
	id = "defibmountdefault"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SHEET_MATERIAL_AMOUNT, /datum/material/glass =HALF_SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/wallframe/defib_mount
	category = list(
		RND_CATEGORY_CONSTRUCTION + RND_SUBCATEGORY_CONSTRUCTION_MOUNTS
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/defibrillator_mount_charging
	name = "PENLITE Defibrillator Wall Mount"
	desc = "An all-in-one mounted frame for holding defibrillators, complete with ID-locked clamps and recharging cables. The PENLITE version also allows for slow recharging of the defib's battery."
	id = "defibmount"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SHEET_MATERIAL_AMOUNT, /datum/material/glass =HALF_SHEET_MATERIAL_AMOUNT, /datum/material/silver =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/wallframe/defib_mount/charging
	category = list(
		RND_CATEGORY_CONSTRUCTION + RND_SUBCATEGORY_CONSTRUCTION_MOUNTS
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/genescanner
	name = "Genetic Sequence Analyzer"
	desc = "A handy hand-held analyzers for quickly determining mutations and collecting the full sequence."
	id = "genescanner"
	build_path = /obj/item/sequence_scanner
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =HALF_SHEET_MATERIAL_AMOUNT, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_GENETICS
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/healthanalyzer_advanced
	name = "Advanced Health Analyzer"
	desc = "A hand-held body scanner able to distinguish vital signs of the subject with high accuracy."
	id = "healthanalyzer_advanced"
	build_path = /obj/item/healthanalyzer/advanced
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SHEET_MATERIAL_AMOUNT * 2.5, /datum/material/glass = SHEET_MATERIAL_AMOUNT*1.25, /datum/material/silver =SHEET_MATERIAL_AMOUNT, /datum/material/gold =HALF_SHEET_MATERIAL_AMOUNT * 1.5)
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL_ADVANCED
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/medigel
	name = "Medical Gel"
	desc = "A medical gel applicator bottle, designed for precision application, with an unscrewable cap."
	id = "medigel"
	build_path = /obj/item/reagent_containers/medigel
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT*1.25, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/surgical_drapes
	name = "Surgical Drapes"
	id = "surgical_drapes"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/plastic =SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/surgical_drapes
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/laserscalpel
	name = "Laser Scalpel"
	desc = "A laser scalpel used for precise cutting."
	id = "laserscalpel"
	build_path = /obj/item/scalpel/advanced
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT*3, /datum/material/glass =HALF_SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/silver =SHEET_MATERIAL_AMOUNT, /datum/material/gold =HALF_SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/diamond =SMALL_MATERIAL_AMOUNT * 2, /datum/material/titanium = SHEET_MATERIAL_AMOUNT*2)
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL_ADVANCED
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/mechanicalpinches
	name = "Mechanical Pinches"
	desc = "These pinches can be either used as retractor or hemostat."
	id = "mechanicalpinches"
	build_path = /obj/item/retractor/advanced
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT*6, /datum/material/glass = SHEET_MATERIAL_AMOUNT*2, /datum/material/silver = SHEET_MATERIAL_AMOUNT*2, /datum/material/titanium =SHEET_MATERIAL_AMOUNT * 2.5)
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL_ADVANCED
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/searingtool
	name = "Searing Tool"
	desc = "Used to mend tissue together. Or drill tissue away."
	id = "searingtool"
	build_path = /obj/item/cautery/advanced
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT*2, /datum/material/glass =SHEET_MATERIAL_AMOUNT, /datum/material/plasma =SHEET_MATERIAL_AMOUNT, /datum/material/uranium =SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/titanium =SHEET_MATERIAL_AMOUNT * 1.5)
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL_ADVANCED
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/medical_spray_bottle
	name = "Medical Spray Bottle"
	desc = "A traditional spray bottle used to generate a fine mist. Not to be confused with a medspray."
	id = "med_spray_bottle"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/plastic =SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/reagent_containers/spray/medical
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/chem_pack
	name = "Intravenous Medicine Bag"
	desc = "A plastic pressure bag for IV administration of drugs."
	id = "chem_pack"
	build_type = PROTOLATHE | AWAY_LATHE
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	materials = list(/datum/material/plastic =SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/reagent_containers/chem_pack
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/blood_pack
	name = "Blood Pack"
	desc = "Is used to contain blood used for transfusion. Must be attached to an IV drip."
	id = "blood_pack"
	build_type = PROTOLATHE | AWAY_LATHE
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	materials = list(/datum/material/plastic =HALF_SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/reagent_containers/blood
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/portable_chem_mixer
	name = "Portable Chemical Mixer"
	desc = "A portable device that dispenses and mixes chemicals. Reagents have to be supplied with beakers."
	id = "portable_chem_mixer"
	build_type = PROTOLATHE | AWAY_LATHE
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL
	materials = list(/datum/material/plastic =SHEET_MATERIAL_AMOUNT * 2.5, /datum/material/iron = SHEET_MATERIAL_AMOUNT*5, /datum/material/glass =SHEET_MATERIAL_AMOUNT * 1.5)
	build_path = /obj/item/storage/portable_chem_mixer
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_CHEMISTRY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/medical_bed
	name = "Medical Bed"
	desc = "A bed made of sterile materials ideal for use in the medical field. Patient assistance or joyriding, it'll do it all!"
	id = "medicalbed"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2.7, /datum/material/plastic = SHEET_MATERIAL_AMOUNT * 1.7)
	build_path = /obj/structure/bed/medical
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/emergency_bed
	name = "Medical Bed (Emergency)"
	desc = "A portable, foldable version of the medical bed. Perfect for paramedics or whenever you have mass casualties!"
	id = "medicalbed_emergency"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2.7, /datum/material/plastic = SHEET_MATERIAL_AMOUNT * 1.7)
	build_path = /obj/item/emergency_bed
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/penlight
	name = "Penlight"
	id = "penlight"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*0.5)
	build_path = /obj/item/flashlight/pen
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/penlight_paramedic
	name = "Paramedic Penlight"
	id = "penlight_paramedic"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*1)
	build_path = /obj/item/flashlight/pen/paramedic
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/flesh_reshapers
	name = "Flesh Reshaper"
	desc = "Reshape those external features!"
	id = "fleshreshaper"
	build_path = /obj/item/flesh_shears
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 1, /datum/material/silver =SHEET_MATERIAL_AMOUNT * 1)
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_MEDICAL_ADVANCED
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/flesh_reshapers/medical // slight variant with different color palette
	name = "Medical Flesh Reshaper"
	id = "fleshreshapermed"
	build_path = /obj/item/flesh_shears/medical
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/////////////////////////////////////////
//////////Cybernetic Implants////////////
/////////////////////////////////////////

/datum/design/cyberimp_breather
	name = "Breathing Tube Implant"
	desc = "This simple implant adds an internals connector to your back, allowing you to use internals without a mask and protecting you from being choked."
	id = "ci-breather"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 3.5 SECONDS
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT*6, /datum/material/glass = SMALL_MATERIAL_AMOUNT*2.5)
	build_path = /obj/item/organ/cyberimp/mouth/breathing_tube
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_HEALTH
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_breather/cp13_fangs
	name = "Киберклыки"
	desc = /obj/item/organ/cyberimp/mouth/fangs::desc
	id = "ci-fangs"
	build_path = /obj/item/organ/cyberimp/mouth/fangs
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.25, /datum/material/plasma = SHEET_MATERIAL_AMOUNT * 0.5, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 0.5)

/datum/design/cyberimp_breather/cp13_fangs/feline
	name = "Кошачьи киберклыки"
	desc = /obj/item/organ/cyberimp/mouth/fangs/feline::desc
	id = "ci-fangs-feline"
	build_path = /obj/item/organ/cyberimp/mouth/fangs/feline

/datum/design/cyberimp_breather/cp13_ipc_magnetic
	name = "Магнитные суставы"
	desc = /obj/item/organ/cyberimp/chest/ipc_upgrade/magnetic::desc
	id = "ci-chassis-magnetic"
	build_path = /obj/item/organ/cyberimp/chest/ipc_upgrade/magnetic
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6.25, /datum/material/silver = SHEET_MATERIAL_AMOUNT * 6, /datum/material/gold = SHEET_MATERIAL_AMOUNT * 1.25, /datum/material/plasma = SHEET_MATERIAL_AMOUNT * 2.5)
	construction_time = 6 SECONDS

/datum/design/cyberimp_breather/cp13_ipc_magnetic/sealed
	name = "Герметичные суставы"
	desc = /obj/item/organ/cyberimp/chest/ipc_upgrade/sealed::desc
	id = "ci-chassis-sealed"
	build_path = /obj/item/organ/cyberimp/chest/ipc_upgrade/sealed

/datum/design/cyberimp_breather/cp13_ipc_magnetic/shield
	name = "Электромагнитный экран шасси"
	desc = /obj/item/organ/cyberimp/chest/ipc_upgrade/shield::desc
	id = "ci-chassis-shield"
	build_path = /obj/item/organ/cyberimp/chest/ipc_upgrade/shield

/datum/design/cyberimp_breather/cp13_ipc_magnetic/repair
	name = "Ремонтный модуль КПБ"
	desc = /obj/item/organ/cyberimp/chest/ipc_upgrade/repair::desc
	id = "ci-ipc-repair"
	build_path = /obj/item/organ/cyberimp/chest/ipc_upgrade/repair

/datum/design/cyberimp_breather/cp13_ipc_culinary
	name = "Вкусовой процессор КПБ"
	desc = /obj/item/organ/stomach/cybernetic/ipc_culinary::desc
	id = "ci-ipc-culinary"
	build_path = /obj/item/organ/stomach/cybernetic/ipc_culinary
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.25, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 0.25, /datum/material/gold = SHEET_MATERIAL_AMOUNT * 0.25)

/datum/design/cyberimp_surgical
	name = "Surgical Arm Implant"
	desc = "A set of surgical tools hidden behind a concealed panel on the user's arm."
	id = "ci-surgery"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	materials = list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 1.25,
		/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT * 1.5,
		/datum/material/silver = HALF_SHEET_MATERIAL_AMOUNT * 1.5,
	)
	construction_time = 2 SECONDS
	build_path = /obj/item/organ/cyberimp/arm/toolkit/surgery
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_UTILITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_toolset
	name = "Toolset Arm Implant"
	desc = "A stripped-down version of engineering cyborg toolset, designed to be installed on subject's arm."
	id = "ci-toolset"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	materials = list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 1.25,
		/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT * 1.5,
		/datum/material/silver = HALF_SHEET_MATERIAL_AMOUNT * 1.5,
	)
	construction_time = 2 SECONDS
	build_path = /obj/item/organ/cyberimp/arm/toolkit/toolset
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_UTILITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL


/datum/design/cp13_cyberimplant
	abstract_type = /datum/design/cp13_cyberimplant
	id = DESIGN_ID_IGNORE
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 3.5 SECONDS
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 6, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 2.5)
	category = list(RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_UTILITY)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cp13_cyberimplant_combat
	parent_type = /datum/design/cp13_cyberimplant
	abstract_type = /datum/design/cp13_cyberimplant_combat
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 0.5, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 0.5)
	category = list(RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_COMBAT)

/datum/design/cp13_cyberimplant/grip_foot
	name = /obj/item/organ/cyberimp/leg/grip_foot::name
	desc = /obj/item/organ/cyberimp/leg/grip_foot::desc
	id = "ci-grip-foot"
	build_path = /obj/item/organ/cyberimp/leg/grip_foot

/datum/design/cp13_cyberimplant/vertical_booster
	name = /obj/item/organ/cyberimp/leg/vertical_booster::name
	desc = /obj/item/organ/cyberimp/leg/vertical_booster::desc
	id = "ci-vertical-booster"
	build_path = /obj/item/organ/cyberimp/leg/vertical_booster

/datum/design/cp13_cyberimplant_combat/vertical_booster_reinforced
	name = /obj/item/organ/cyberimp/leg/vertical_booster/reinforced::name
	desc = /obj/item/organ/cyberimp/leg/vertical_booster/reinforced::desc
	id = "ci-vertical-booster-reinforced"
	build_path = /obj/item/organ/cyberimp/leg/vertical_booster/reinforced

/datum/design/cp13_cyberimplant/lynx_paws
	name = /obj/item/organ/cyberimp/leg/lynx_paws::name
	desc = /obj/item/organ/cyberimp/leg/lynx_paws::desc
	id = "ci-lynx-paws"
	build_path = /obj/item/organ/cyberimp/leg/lynx_paws

/datum/design/cp13_cyberimplant/skate_foot
	name = /obj/item/organ/cyberimp/leg/skate_foot::name
	desc = /obj/item/organ/cyberimp/leg/skate_foot::desc
	id = "ci-skate-foot"
	build_path = /obj/item/organ/cyberimp/leg/skate_foot

/datum/design/cp13_cyberimplant/sentry_optics
	name = /obj/item/organ/cyberimp/eyes/sentry::name
	desc = /obj/item/organ/cyberimp/eyes/sentry::desc
	id = "ci-sentry-optics"
	build_path = /obj/item/organ/cyberimp/eyes/sentry

/datum/design/cp13_cyberimplant_combat/stalker_optics
	name = /obj/item/organ/cyberimp/eyes/sentry/stalker::name
	desc = /obj/item/organ/cyberimp/eyes/sentry/stalker::desc
	id = "ci-stalker-optics"
	build_path = /obj/item/organ/cyberimp/eyes/sentry/stalker

/datum/design/cp13_cyberimplant_combat/smart_link
	name = /obj/item/organ/cyberimp/arm/smart_link::name
	desc = /obj/item/organ/cyberimp/arm/smart_link::desc
	id = "ci-smart-link"
	build_path = /obj/item/organ/cyberimp/arm/smart_link

/datum/design/cp13_cyberimplant_combat/shock_absorber
	name = /obj/item/organ/cyberimp/arm/shock_absorber::name
	desc = /obj/item/organ/cyberimp/arm/shock_absorber::desc
	id = "ci-shock-absorber"
	build_path = /obj/item/organ/cyberimp/arm/shock_absorber

/datum/design/cyberimp_toolset/cp13_grapple_hand
	name = /obj/item/organ/cyberimp/arm/toolkit/grapple_hand::name
	desc = /obj/item/organ/cyberimp/arm/toolkit/grapple_hand::desc
	id = "ci-grapple-hand"
	build_path = /obj/item/organ/cyberimp/arm/toolkit/grapple_hand

/datum/design/cp13_cyberimplant_combat/popup_shield
	name = /obj/item/organ/cyberimp/arm/toolkit/popup_shield::name
	desc = /obj/item/organ/cyberimp/arm/toolkit/popup_shield::desc
	id = "ci-popup-shield"
	build_path = /obj/item/organ/cyberimp/arm/toolkit/popup_shield

/datum/design/cyberimp_toolset/cp13_modular_hand
	name = /obj/item/organ/cyberimp/arm/toolkit/modular_hand::name
	desc = /obj/item/organ/cyberimp/arm/toolkit/modular_hand::desc
	id = "ci-modular-hand"
	build_path = /obj/item/organ/cyberimp/arm/toolkit/modular_hand

/datum/design/cyberimp_toolset/cp13_quick_change
	name = /obj/item/organ/cyberimp/arm/toolkit/quick_change::name
	desc = /obj/item/organ/cyberimp/arm/toolkit/quick_change::desc
	id = "ci-quick-change"
	build_path = /obj/item/organ/cyberimp/arm/toolkit/quick_change

/datum/design/cp13_cyberimplant/tactile_boost
	name = /obj/item/organ/cyberimp/arm/tactile_boost::name
	desc = /obj/item/organ/cyberimp/arm/tactile_boost::desc
	id = "ci-tactile-boost"
	build_path = /obj/item/organ/cyberimp/arm/tactile_boost

/datum/design/cp13_cyberimplant/biomonitor
	name = /obj/item/organ/cyberimp/chest/biomonitor::name
	desc = /obj/item/organ/cyberimp/chest/biomonitor::desc
	id = "ci-biomonitor"
	build_path = /obj/item/organ/cyberimp/chest/biomonitor

/datum/design/cp13_cyberimplant/radio_scanner
	name = /obj/item/organ/cyberimp/ears/radio_scanner::name
	desc = /obj/item/organ/cyberimp/ears/radio_scanner::desc
	id = "ci-radio-scanner"
	build_path = /obj/item/organ/cyberimp/ears/radio_scanner

/datum/design/cp13_cyberimplant/stress_analyzer
	name = /obj/item/organ/cyberimp/ears/stress_analyzer::name
	desc = /obj/item/organ/cyberimp/ears/stress_analyzer::desc
	id = "ci-stress-analyzer"
	build_path = /obj/item/organ/cyberimp/ears/stress_analyzer

/datum/design/cp13_cyberimplant/ear_recorder
	name = /obj/item/organ/cyberimp/ears/recorder::name
	desc = /obj/item/organ/cyberimp/ears/recorder::desc
	id = "ci-ear-recorder"
	build_path = /obj/item/organ/cyberimp/ears/recorder

/datum/design/cp13_cyberimplant_combat/self_ice
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice::desc
	id = "ci-self-ice"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/self_ice

/datum/design/cp13_cyberimplant_combat/ex_disk
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk::desc
	id = "ci-ex-disk"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/ex_disk

/datum/design/cp13_cyberimplant_combat/kerenzikov
	name = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov::name
	desc = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov::desc
	id = "ci-kerenzikov"
	build_path = /obj/item/organ/cyberimp/brain/cp13_coprocessor/kerenzikov

/datum/design/cp13_cyberimplant_combat/powerjaw
	name = /obj/item/organ/cyberimp/mouth/fangs/powerjaw::name
	desc = /obj/item/organ/cyberimp/mouth/fangs/powerjaw::desc
	id = "ci-powerjaw"
	build_path = /obj/item/organ/cyberimp/mouth/fangs/powerjaw

/datum/design/cp13_cyberimplant/newteeth
	name = /obj/item/organ/cyberimp/mouth/fangs/ceramic::name
	desc = /obj/item/organ/cyberimp/mouth/fangs/ceramic::desc
	id = "ci-newteeth"
	build_path = /obj/item/organ/cyberimp/mouth/fangs/ceramic

/datum/design/cp13_cyberimplant_combat/cybersnake
	name = /obj/item/organ/cyberimp/mouth/cybersnake::name
	desc = /obj/item/organ/cyberimp/mouth/cybersnake::desc
	id = "ci-cybersnake"
	build_path = /obj/item/organ/cyberimp/mouth/cybersnake

/datum/design/cp13_cyberimplant/nasal_filter
	name = /obj/item/organ/cyberimp/mouth/nasal_filter::name
	desc = /obj/item/organ/cyberimp/mouth/nasal_filter::desc
	id = "ci-nasal-filter"
	build_path = /obj/item/organ/cyberimp/mouth/nasal_filter

/datum/design/cp13_cyberimplant/air_reserve
	name = /obj/item/organ/cyberimp/mouth/air_reserve::name
	desc = /obj/item/organ/cyberimp/mouth/air_reserve::desc
	id = "ci-air-reserve"
	build_path = /obj/item/organ/cyberimp/mouth/air_reserve

/datum/design/cp13_cyberimplant/subdermal_pocket
	name = /obj/item/organ/cyberimp/chest/subdermal_pocket::name
	desc = /obj/item/organ/cyberimp/chest/subdermal_pocket::desc
	id = "ci-subdermal-pocket"
	build_path = /obj/item/organ/cyberimp/chest/subdermal_pocket

/datum/design/cp13_cyberimplant_combat/opticamo
	name = /obj/item/organ/cyberimp/utility/skull/opticamo_surface::name
	desc = /obj/item/organ/cyberimp/utility/skull/opticamo_surface::desc
	id = "ci-opticamo"
	build_path = /obj/item/organ/cyberimp/utility/skull/opticamo_surface

/datum/design/cp13_cyberimplant_combat/chitin
	name = /obj/item/organ/cyberimp/utility/skull/chitin::name
	desc = /obj/item/organ/cyberimp/utility/skull/chitin::desc
	id = "ci-chitin"
	build_path = /obj/item/organ/cyberimp/utility/skull/chitin

/datum/design/cp13_cyberimplant_combat/sandevistan
	name = /obj/item/organ/cyberimp/brain/operating_system/sandevistan::name
	desc = /obj/item/organ/cyberimp/brain/operating_system/sandevistan::desc
	id = "ci-sandevistan"
	build_path = /obj/item/organ/cyberimp/brain/operating_system/sandevistan

/datum/design/cyberimp_medical_hud
	name = "Medical HUD Implant"
	desc = "These cybernetic eyes will display a medical HUD over everything you see. Wiggle eyes to control."
	id = "ci-medhud"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 5 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/silver =SMALL_MATERIAL_AMOUNT*5,
		/datum/material/gold =SMALL_MATERIAL_AMOUNT*5,
	)
	build_path = /obj/item/organ/cyberimp/eyes/hud/medical
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_UTILITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_security_hud
	name = "Security HUD Implant"
	desc = "These cybernetic eyes will display a security HUD over everything you see. Wiggle eyes to control."
	id = "ci-sechud"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 5 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT*7.5,
		/datum/material/gold = SMALL_MATERIAL_AMOUNT*7.5,
	)
	build_path = /obj/item/organ/cyberimp/eyes/hud/security
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_UTILITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_diagnostic_hud
	name = "Diagnostic HUD Implant"
	desc = "These cybernetic eyes will display a diagnostic HUD over everything you see. Wiggle eyes to control."
	id = "ci-diaghud"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 5 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/gold = SMALL_MATERIAL_AMOUNT*6,
	)
	build_path = /obj/item/organ/cyberimp/eyes/hud/diagnostic
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_UTILITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_xray
	name = "X-ray Eyes"
	desc = "These cybernetic eyes will give you X-ray vision. Blinking is futile."
	id = "ci-xray"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 6 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/gold = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/plasma = HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/uranium = HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/diamond = HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/bluespace = HALF_SHEET_MATERIAL_AMOUNT,
	)
	build_path = /obj/item/organ/eyes/robotic/xray
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_COMBAT
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_xray/moth
	name = "Moth X-ray Eyes"
	id = "ci-xray-moth"
	build_path = /obj/item/organ/eyes/robotic/xray/moth

/datum/design/cyberimp_thermals
	name = "Thermal Eyes"
	desc = "These cybernetic eyes will give you Thermal vision. Vertical slit pupil included."
	id = "ci-thermals"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 6 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/gold = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/plasma =HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/diamond =SHEET_MATERIAL_AMOUNT,
	)
	build_path = /obj/item/organ/eyes/robotic/thermals
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_COMBAT
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_thermals/moth
	name = "Moth Thermal Eyes"
	id = "ci-thermals-moth"
	build_path = /obj/item/organ/eyes/robotic/thermals/moth

/datum/design/cyberimp_tacvisor
	name = "Tactical IFF Visor"
	desc = "A sick IFF visor with an inbuilt LED display. May critically overload the user's prefrontal cortex."
	id = "ci-tacvisor"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 6 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT * 4,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT * 4,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT * 4,
		/datum/material/gold = SMALL_MATERIAL_AMOUNT * 6,
		/datum/material/plasma = HALF_SHEET_MATERIAL_AMOUNT,
	)
	build_path = /obj/item/organ/eyes/robotic/tacvisor
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_COMBAT
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_antidrop
	name = "Anti-Drop Implant"
	desc = "This cybernetic brain implant will allow you to force your hand muscles to contract, preventing item dropping. Twitch ear to toggle."
	id = "ci-antidrop"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 6 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT*4,
		/datum/material/gold = SMALL_MATERIAL_AMOUNT*4,
	)
	build_path = /obj/item/organ/cyberimp/brain/anti_drop
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_COMBAT
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_antistun
	name = "CNS Rebooter Implant"
	desc = "This implant will automatically give you back control over your central nervous system, reducing downtime when stunned."
	id = "ci-antistun"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 6 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/silver =SMALL_MATERIAL_AMOUNT*5,
		/datum/material/gold =HALF_SHEET_MATERIAL_AMOUNT,
	)
	build_path = /obj/item/organ/cyberimp/brain/anti_stun
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_COMBAT
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_herculean
	name = "Herculean Gravitronic Spinal Implant"
	desc = "This gravitronic spinal interface allows the user to reduce the impact of gravity on their body, effectively improving athletic performance."
	id = "ci-herculean"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(
		/datum/material/iron =SMALL_MATERIAL_AMOUNT*5,
		/datum/material/titanium=SMALL_MATERIAL_AMOUNT*3,
		/datum/material/gold=SMALL_MATERIAL_AMOUNT*3,
		/datum/material/diamond =SMALL_MATERIAL_AMOUNT*5,
	)
	build_path = /obj/item/organ/cyberimp/chest/spine
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_HEALTH
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_nutriment
	name = "Nutriment Pump Implant"
	desc = "This implant will synthesize and pump into your bloodstream a small amount of nutriment when you are starving."
	id = "ci-nutriment"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(
		/datum/material/iron =SMALL_MATERIAL_AMOUNT*5,
		/datum/material/glass =SMALL_MATERIAL_AMOUNT*5,
		/datum/material/gold =SMALL_MATERIAL_AMOUNT*5,
	)
	build_path = /obj/item/organ/cyberimp/chest/nutriment
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_HEALTH
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_nutriment_plus
	name = "Nutriment Pump Implant PLUS"
	desc = "This implant will synthesize and pump into your bloodstream a small amount of nutriment when you are hungry."
	id = "ci-nutrimentplus"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 5 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*6,
		/datum/material/gold =SMALL_MATERIAL_AMOUNT*5,
		/datum/material/uranium = SMALL_MATERIAL_AMOUNT*7.5,
	)
	build_path = /obj/item/organ/cyberimp/chest/nutriment/plus
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_HEALTH
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_reviver
	name = "Reviver Implant"
	desc = "This implant will attempt to revive you if you lose consciousness. For the faint of heart!"
	id = "ci-reviver"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 6 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*8,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*8,
		/datum/material/gold =SMALL_MATERIAL_AMOUNT * 3,
		/datum/material/uranium =SMALL_MATERIAL_AMOUNT*5,
	)
	build_path = /obj/item/organ/cyberimp/chest/reviver
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_HEALTH
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_thrusters
	name = "Thrusters Set Implant"
	desc = "This implant will allow you to use gas from environment or your internals for propulsion in zero-gravity areas."
	id = "ci-thrusters"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 8 SECONDS
	materials = list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT*2,
		/datum/material/glass =SHEET_MATERIAL_AMOUNT,
		/datum/material/silver =HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/diamond =HALF_SHEET_MATERIAL_AMOUNT,
	)
	build_path = /obj/item/organ/cyberimp/chest/thrusters
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_UTILITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_surgery_brain
	name = "Surgical Processor Implant"
	desc = "A cybernetic brain implant that provides access to advanced surgeries."
	id = "ci-surgery-brain"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(
		/datum/material/titanium = SHEET_MATERIAL_AMOUNT * 0.25,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 0.5,
		/datum/material/silver = SHEET_MATERIAL_AMOUNT * 0.75,
	)
	build_path = /obj/item/organ/cyberimp/brain/surgical_processor
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_UTILITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/////////////////////////////////////////
////////////Regular Implants/////////////
/////////////////////////////////////////

/datum/design/implanter
	name = "Implanter"
	desc = "A sterile automatic implant injector."
	id = "implanter"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT*6, /datum/material/glass =SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/implanter
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_TOOLS
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_MEDICAL

/datum/design/implantcase
	name = "Implant Case"
	desc = "A glass case for containing an implant."
	id = "implantcase"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/implantcase
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_TOOLS
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_MEDICAL

/datum/design/implant_sadtrombone
	name = "Sad Trombone Implant Case"
	desc = "Makes death amusing."
	id = "implant_trombone"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass =SMALL_MATERIAL_AMOUNT*5, /datum/material/bananium =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/implantcase/sad_trombone
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_HEALTH
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/implant_chem
	name = "Chemical Implant Case"
	desc = "A glass case containing a chemical implant."
	id = "implant_chem"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/glass = SMALL_MATERIAL_AMOUNT * 7)
	build_path = /obj/item/implantcase/chem
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_SECURITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_MEDICAL

/datum/design/implant_tracking
	name = "Tracking Implant Case"
	desc = "A glass case containing a tracking implant."
	id = "implant_tracking"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/implantcase/tracking
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_SECURITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_MEDICAL

/datum/design/implant_tracking/cp13_tacmap
	name = "Имплант тактической карты"
	desc = "Футляр с имплантом персональной карты."
	id = "implant_tacmap"
	build_path = /obj/item/implantcase/tacmap

/datum/design/implant_tracking/cp13_deathrattle
	name = "Имплант групповой тревоги"
	desc = "Футляр с имплантом для оповещения группы о гибели носителя."
	id = "implant_deathrattle"
	build_path = /obj/item/implantcase/deathrattle

/datum/design/implant_beacon
	name = "Beacon Implant Case"
	desc = "A glass case containing a beacon implant."
	id = "implant_beacon"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5, /datum/material/bluespace = SMALL_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/implantcase/beacon
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_SECURITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

/datum/design/implant_bluespace
	name = "Bluespace Grounding Implant Case"
	desc = "A glass case containing a teleport blocker implant."
	id = "implant_bluespace"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5, /datum/material/bluespace = SMALL_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/implantcase/teleport_blocker
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_SECURITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

/datum/design/implant_exile
	name = "Exile Implant Case"
	desc = "A glass case containing an exile implant."
	id = "implant_exile"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5, /datum/material/titanium = SMALL_MATERIAL_AMOUNT * 3)
	build_path = /obj/item/implantcase/exile
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_IMPLANTS_SECURITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

//Cybernetic organs

/datum/design/cybernetic_liver
	name = "Basic Cybernetic Liver"
	desc = "A basic cybernetic liver."
	id = "cybernetic_liver"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/liver/cybernetic
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_1
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_liver/tier2
	name = "Cybernetic Liver"
	desc = "A cybernetic liver."
	id = "cybernetic_liver_tier2"
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/liver/cybernetic/tier2
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_2
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_liver/tier3
	name = "Upgraded Cybernetic Liver"
	desc = "An upgraded cybernetic liver."
	id = "cybernetic_liver_tier3"
	construction_time = 5 SECONDS
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5, /datum/material/silver=SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/liver/cybernetic/tier3
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_heart
	name = "Basic Cybernetic Heart"
	desc = "A basic cybernetic heart."
	id = "cybernetic_heart"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/heart/cybernetic
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_1
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_heart/tier2
	name = "Cybernetic Heart"
	desc = "A cybernetic heart."
	id = "cybernetic_heart_tier2"
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/heart/cybernetic/tier2
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_2
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_heart/tier3
	name = "Upgraded Cybernetic Heart"
	desc = "An upgraded cybernetic heart."
	id = "cybernetic_heart_tier3"
	construction_time = 5 SECONDS
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5, /datum/material/silver=SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/heart/cybernetic/tier3
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_heart/anomalock
	name = "Voltaic combat cyberheart"
	desc = /obj/item/organ/heart/cybernetic/anomalock::desc
	id = "cybernetic_heart_anomalock"
	construction_time = 5 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT * 5,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT * 5,
		/datum/material/titanium = SHEET_MATERIAL_AMOUNT * 5,
		/datum/material/diamond = SHEET_MATERIAL_AMOUNT,
	)
	build_path = /obj/item/organ/heart/cybernetic/anomalock
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_SCIENCE
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/cybernetic_lungs
	name = "Basic Cybernetic Lungs"
	desc = "A basic pair of cybernetic lungs."
	id = "cybernetic_lungs"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/lungs/cybernetic
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_1
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_lungs/tier2
	name = "Cybernetic Lungs"
	desc = "A pair of cybernetic lungs."
	id = "cybernetic_lungs_tier2"
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/lungs/cybernetic/tier2
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_2
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_lungs/tier3
	name = "Upgraded Cybernetic Lungs"
	desc = "A pair of upgraded cybernetic lungs."
	id = "cybernetic_lungs_tier3"
	construction_time = 5 SECONDS
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5, /datum/material/silver =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/lungs/cybernetic/tier3
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_stomach
	name = "Basic Cybernetic Stomach"
	desc = "A basic cybernetic stomach."
	id = "cybernetic_stomach"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/stomach/cybernetic
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_1
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_stomach/tier2
	name = "Cybernetic Stomach"
	desc = "A cybernetic stomach."
	id = "cybernetic_stomach_tier2"
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/stomach/cybernetic/tier2
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_2
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_stomach/tier3
	name = "Upgraded Cybernetic Stomach"
	desc = "An upgraded cybernetic stomach."
	id = "cybernetic_stomach_tier3"
	construction_time = 5 SECONDS
	materials = list(/datum/material/iron =SMALL_MATERIAL_AMOUNT*5, /datum/material/glass =SMALL_MATERIAL_AMOUNT*5, /datum/material/silver =SMALL_MATERIAL_AMOUNT*5)
	build_path = /obj/item/organ/stomach/cybernetic/tier3
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_ears
	name = "Basic Cybernetic Ears"
	desc = "A Basic pair of cybernetic ears."
	id = "cybernetic_ears"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 3 SECONDS
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT*2.5, /datum/material/glass = SMALL_MATERIAL_AMOUNT*4)
	build_path = /obj/item/organ/ears/cybernetic
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_1
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_ears_u
	name = "Cybernetic Ears"
	desc = "A pair of cybernetic ears."
	id = "cybernetic_ears_u"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*5,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*5,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT*5,
	)
	build_path = /obj/item/organ/ears/cybernetic/upgraded
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_2
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_ears_whisper
	name = "Whisper-sensitive Cybernetic Ears"
	desc = "A pair of whisper-sensitive cybernetic ears."
	id = "cybernetic_ears_whisper"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*5,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*5,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT*5,
	)
	build_path = /obj/item/organ/ears/cybernetic/whisper
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_ears_volume
	name = "Volume-adjusting Cybernetic Ears"
	desc = "A pair of volume-adjusting cybernetic ears"
	id = "cybernetic_ears_volume"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(
			/datum/material/iron = SMALL_MATERIAL_AMOUNT*5,
			/datum/material/glass = SMALL_MATERIAL_AMOUNT*5,
			/datum/material/silver = SMALL_MATERIAL_AMOUNT*5,
	)
	build_path = /obj/item/organ/ears/cybernetic/volume
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_ears_xray
	name = "Wall-penetrating Cybernetic Ears"
	desc = "A pair of wall-penetrating cybernetic ears."
	id = "cybernetic_ears_xray"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT*5,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT*5,
		/datum/material/silver = SMALL_MATERIAL_AMOUNT*5,
	)
	build_path = /obj/item/organ/ears/cybernetic/xray
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_ears/cat
	name = "Basic Cybernetic Cat Ears"
	desc = "A basic pair of cybernetic cat ears"
	id = "cybernetic_ears_cat"
	build_path = /obj/item/organ/ears/cat/cybernetic

/datum/design/cybernetic_ears_u/cat
	name = "Cybernetic Cat Ears"
	desc = "A pair of cybernetic cat ears"
	id = "cybernetic_ears_u_cat"
	build_path = /obj/item/organ/ears/cat/cybernetic/upgraded

/datum/design/cybernetic_ears_whisper/cat
	name = "Whisper-sensitive Cybernetic Cat Ears"
	desc = "A pair of whisper-sensitive cybernetic cat ears"
	id = "cybernetic_ears_whisper_cat"
	build_path = /obj/item/organ/ears/cat/cybernetic/whisper

/datum/design/cybernetic_ears_volume/cat
	name = "Volume-adjusting Cybernetic Cat Ears"
	desc = "A pair of volume-adjusting cybernetic cat ears"
	id = "cybernetic_ears_volume_cat"
	build_path = /obj/item/organ/ears/cat/cybernetic/volume

/datum/design/cybernetic_ears_xray/cat
	name = "Wall-penetrating Cybernetic Cat Ears"
	desc = "A pair of wall-penetrating cybernetic cat ears"
	id = "cybernetic_ears_xray_cat"
	build_path = /obj/item/organ/ears/cat/cybernetic/xray

/datum/design/cybernetic_eyes
	name = "Basic Cybernetic Eyes"
	desc = "A basic pair of cybernetic eyes."
	id = "cybernetic_eyes"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 3 SECONDS
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT*2.5, /datum/material/glass = SMALL_MATERIAL_AMOUNT*4)
	build_path = /obj/item/organ/eyes/robotic/basic
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_1
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_eyes/moth
	name = "Basic Cybernetic Moth Eyes"
	id = "cybernetic_eyes_moth"
	build_path = /obj/item/organ/eyes/robotic/basic/moth

/datum/design/cybernetic_eyes/improved
	name = "Cybernetic Eyes"
	desc = "A pair of cybernetic eyes."
	id = "cybernetic_eyes_improved"
	build_path = /obj/item/organ/eyes/robotic
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_2
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cybernetic_eyes/improved/moth
	name = "Cybernetic Moth Eyes"
	id = "cybernetic_eyes_improved_moth"
	build_path = /obj/item/organ/eyes/robotic/moth

/datum/design/cyberimp_welding
	name = "Welding Shield Eyes"
	desc = "These reactive micro-shields will protect you from welders and flashes without obscuring your vision."
	id = "ci-welding"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT*6, /datum/material/glass = SMALL_MATERIAL_AMOUNT*4)
	build_path = /obj/item/organ/eyes/robotic/shield
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_welding/moth
	name = "Welding Shield Moth Eyes"
	id = "ci-welding-moth"
	build_path = /obj/item/organ/eyes/robotic/shield/moth

/datum/design/cyberimp_gloweyes
	name = "Luminescent Eyes"
	desc = "A pair of cybernetic eyes that can emit multicolored light"
	id = "ci-gloweyes"
	build_type = PROTOLATHE | AWAY_LATHE | MECHFAB
	construction_time = 4 SECONDS
	materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT*6, /datum/material/glass =HALF_SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/organ/eyes/robotic/glow
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ORGANS_3
	)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/cyberimp_gloweyes/moth
	name = "Luminescent Moth Eyes"
	id = "ci-gloweyes-moth"
	build_path = /obj/item/organ/eyes/robotic/glow/moth

/datum/design/medibot_upgrade
	name = "Medibot Upgrade"
	desc = "Automatically upgrades the effectiveness of all medibots linked to the research network."
	id = "medibot_upgrade"
	research_icon = 'icons/mob/silicon/aibots.dmi'
	research_icon_state = "medbot_generic_idle"
	/// Medibot healing starts at a 1x multiplier. For every tech researched, it goes up by this amount additively.
	var/additive_multiplier = 1

/datum/design/medibot_upgrade/tier_two
	id = "medibot_upgrade_two"
	research_icon_state = "medbot_adv_idle"

/datum/design/medibot_upgrade/tier_three
	id = "medibot_upgrade_three"
	research_icon_state = "medbot_adv_idle"

/datum/design/medibot_upgrade/tier_four
	id = "medibot_upgrade_four"
	research_icon_state = "medbot_bezerk_idle" // alien tech

/////////////////////
///Surgery Designs///
/////////////////////

/datum/design/surgery
	abstract_type = /datum/design/surgery
	id = DESIGN_ID_IGNORE
	name = null
	desc = null
	research_icon = 'icons/obj/medical/surgery_ui.dmi'
	research_icon_state = "surgery_any"
	/// Typepath of what operation this design unlocks
	var/datum/surgery_operation/surgery

/datum/design/surgery/New()
	. = ..()
	if(isnull(name))
		name = surgery::rnd_name || capitalize(surgery::name)
	if(isnull(desc))
		desc = surgery::rnd_desc || surgery::desc

/datum/design/surgery/lobotomy
	id = "surgery_lobotomy"
	surgery = /datum/surgery_operation/organ/lobotomy
	research_icon_state = "surgery_head"

/datum/design/surgery/lobotomy/mechanic
	id = "surgery_lobotomy_mechanic"
	surgery = /datum/surgery_operation/organ/lobotomy/mechanic

/datum/design/surgery/pacify
	id = "surgery_pacify"
	surgery = /datum/surgery_operation/organ/pacify
	research_icon_state = "surgery_head"

/datum/design/surgery/pacify/mechanic
	id = "surgery_pacify_mechanic"
	surgery = /datum/surgery_operation/organ/pacify/mechanic

/datum/design/surgery/viral_bonding
	id = "surgery_viral_bond"
	surgery = /datum/surgery_operation/basic/viral_bonding
	research_icon_state = "surgery_chest"

/datum/design/surgery/tend_wounds_upgrade
	name = "Tend Wounds Upgrade"
	desc = "Upgrade the efficiency of the individual tend wound operations."
	id = "surgery_heal_upgrade"
	surgery = /datum/surgery_operation/basic/tend_wounds/upgraded
	research_icon_state = "surgery_chest"

/datum/design/surgery/tend_wounds_upgrade/femto
	name = "Tend Wounds Upgrade"
	surgery = /datum/surgery_operation/basic/tend_wounds/upgraded/master
	id = "surgery_heal_upgrade_femto"

/datum/design/surgery/tend_wounds_combo
	name = "Tend Wounds Combo"
	desc = "An alternative wound treatment operation that treats both bruises and burns at the same time, albeit less effectively than their individual counterparts."
	surgery = /datum/surgery_operation/basic/tend_wounds/combo
	id = "surgery_heal_combo"
	research_icon_state = "surgery_chest"

/datum/design/surgery/tend_wounds_combo/upgrade
	name = "Tend Wounds Combo Upgrade"
	surgery = /datum/surgery_operation/basic/tend_wounds/combo/upgraded
	id = "surgery_heal_combo_upgrade"

/datum/design/surgery/tend_wounds_combo/upgrade/femto
	name = "Tend Wounds Combo Upgrade"
	desc = "The ultimate in wound treatment operations, treating both bruises and burns simultaneous and faster than their individual counterparts."
	surgery = /datum/surgery_operation/basic/tend_wounds/combo/upgraded/master
	id = "surgery_heal_combo_upgrade_femto"

/datum/design/surgery/brainwashing
	id = "surgery_brainwashing"
	surgery = /datum/surgery_operation/organ/brainwash
	research_icon_state = "surgery_head"

/datum/design/surgery/brainwashing/mechanic
	id = "surgery_brainwashing_mechanic"
	surgery = /datum/surgery_operation/organ/brainwash/mechanic

/datum/design/surgery/nerve_splicing
	desc = "A surgical procedure which splices the patient's nerves, making them more resistant to stuns."
	id = "surgery_nerve_splice"
	surgery = /datum/surgery_operation/limb/bioware/nerve_splicing
	research_icon_state = "surgery_chest"

/datum/design/surgery/nerve_splicing/mechanic
	desc = "A robotic upgrade which upgrades a robotic patient's automatic systems, making them more resistant to stuns."
	id = "surgery_nerve_splice_mechanic"
	surgery = /datum/surgery_operation/limb/bioware/nerve_splicing/mechanic

/datum/design/surgery/nerve_grounding
	desc = "A surgical procedure which makes the patient's nerves act as grounding rods, protecting them from electrical shocks."
	id = "surgery_nerve_ground"
	surgery = /datum/surgery_operation/limb/bioware/nerve_grounding
	research_icon_state = "surgery_chest"

/datum/design/surgery/nerve_grounding/mechanic
	desc = "A robotic upgrade which installs grounding rods into the robotic patient's system, protecting them from electrical shocks."
	id = "surgery_nerve_ground_mechanic"
	surgery = /datum/surgery_operation/limb/bioware/nerve_grounding/mechanic

/datum/design/surgery/vein_threading
	desc = "A surgical procedure which severely reduces the amount of blood lost in case of injury."
	id = "surgery_vein_thread"
	surgery = /datum/surgery_operation/limb/bioware/vein_threading
	research_icon_state = "surgery_chest"

/datum/design/surgery/vein_threading/mechanic
	desc = "A robotic upgrade which severely reduces the amount of hydraulic fluid lost in case of injury."
	id = "surgery_vein_thread_mechanic"
	surgery = /datum/surgery_operation/limb/bioware/vein_threading/mechanic

/datum/design/surgery/muscled_veins
	desc = "A surgical procedure which adds a muscled membrane to blood vessels, allowing a patient to pump blood without a heart."
	id = "surgery_muscled_veins"
	surgery = /datum/surgery_operation/limb/bioware/muscled_veins
	research_icon_state = "surgery_chest"

/datum/design/surgery/muscled_veins/mechanic
	desc = "A robotic upgrade which adds sophisticated hydraulics redundancies, allowing a patient to pump hydraulic fluid without an engine."
	id = "surgery_muscled_veins_mechanic"
	surgery = /datum/surgery_operation/limb/bioware/muscled_veins/mechanic

/datum/design/surgery/ligament_hook
	desc = "A surgical procedure which reshapes the connections between torso and limbs, making it so limbs can be attached manually if severed. \
		However, this weakens the connection, making them easier to detach as well."
	id = "surgery_ligament_hook"
	surgery = /datum/surgery_operation/limb/bioware/ligament_hook
	research_icon_state = "surgery_chest"

/datum/design/surgery/ligament_hook/mechanic
	desc = "A robotic upgrade which installs rapid detachment anchor points, making it so limbs can be attached manually if detached. \
		However, this weakens the connection, making them easier to detach as well."
	id = "surgery_ligament_hook_mechanic"
	surgery = /datum/surgery_operation/limb/bioware/ligament_hook/mechanic

/datum/design/surgery/ligament_reinforcement
	desc = "A surgical procedure which adds a protective tissue and bone cage around the connections between the torso and limbs, preventing dismemberment. \
		However, the nerve connections as a result are more easily interrupted, making it easier to disable limbs with damage."
	id = "surgery_ligament_reinforcement"
	surgery = /datum/surgery_operation/limb/bioware/ligament_reinforcement
	research_icon_state = "surgery_chest"

/datum/design/surgery/ligament_reinforcement/mechanic
	desc = "A surgical procedure which adds reinforced limb anchor points to the patient's chassis, preventing dismemberment. \
		However, the nerve connections as a result are more easily interrupted, making it easier to disable limbs with damage."
	id = "surgery_ligament_reinforcement_mechanic"
	surgery = /datum/surgery_operation/limb/bioware/ligament_reinforcement/mechanic

/datum/design/surgery/cortex_imprint
	desc = "A surgical procedure which modifies the cerebral cortex into a redundant neural pattern, making the brain able to bypass damage caused by minor brain traumas."
	id = "surgery_cortex_imprint"
	surgery = /datum/surgery_operation/limb/bioware/cortex_imprint
	research_icon_state = "surgery_head"

/datum/design/surgery/cortex_imprint/mechanic
	desc = "A surgical procedure which updates the patient's operating system to the 'latest version', whatever that means, making the brain able to bypass damage caused by minor brain traumas."
	id = "surgery_cortex_imprint_mechanic"
	surgery = /datum/surgery_operation/limb/bioware/cortex_imprint/mechanic

/datum/design/surgery/cortex_folding
	desc = "A surgical procedure which modifies the cerebral cortex into a complex fold, giving space to non-standard neural patterns."
	id = "surgery_cortex_folding"
	surgery = /datum/surgery_operation/limb/bioware/cortex_folding
	research_icon_state = "surgery_head"

/datum/design/surgery/cortex_folding/mechanic
	desc = "A robotic upgrade which reprograms the patient's neural network in a downright eldritch programming language, giving space to non-standard neural patterns."
	id = "surgery_cortex_folding_mechanic"
	surgery = /datum/surgery_operation/limb/bioware/cortex_folding/mechanic

/datum/design/surgery/necrotic_revival
	id = "surgery_zombie"
	surgery = /datum/surgery_operation/limb/bionecrosis
	research_icon_state = "surgery_head"

/datum/design/surgery/wing_reconstruction
	id = "surgery_wing_reconstruction"
	surgery = /datum/surgery_operation/organ/fix_wings
	research_icon_state = "surgery_chest"

/datum/design/surgery/experimental_dissection
	id = "surgery_oldstation_dissection"
	surgery = /datum/surgery_operation/basic/dissection
	research_icon_state = "surgery_chest"

/datum/design/vitals_monitor
	name = "Vitals Monitor"
	desc = "A wall mounted computer that displays the vitals of a patient nearby. \
		Links to stasis beds, operating tables, and other machines that can hold patients \
		such as cryo cells, sleepers, and more."
	id = "vitals_monitor"
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 2,
		/datum/material/gold = HALF_SHEET_MATERIAL_AMOUNT * 0.5,
	)
	build_path = /obj/item/wallframe/status_display/vitals
	category = list(RND_CATEGORY_COMPUTER + RND_SUBCATEGORY_COMPUTER_MEDICAL)
	departmental_flags = DEPARTMENT_BITFLAG_MEDICAL

/datum/design/vitals_monitor/advanced
	name = "Advanced Vitals Monitor"
	desc = "An updated vitals display which performs a more detailed scan of the patient than the basic display."
	id = "vitals_monitor_advanced"
	materials = list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 2,
		/datum/material/gold = HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/silver = HALF_SHEET_MATERIAL_AMOUNT * 0.5,
	)
	build_path = /obj/item/wallframe/status_display/vitals/advanced

/datum/design/cybernetic_lungs/cp13_endurance
	name = /obj/item/organ/lungs/cybernetic/endurance::name
	desc = /obj/item/organ/lungs/cybernetic/endurance::desc
	id = "cp13-lungs-endurance"
	build_path = /obj/item/organ/lungs/cybernetic/endurance

/datum/design/cybernetic_lungs/cp13_critical_oxygenation
	name = /obj/item/organ/lungs/cybernetic/critical_oxygenation::name
	desc = /obj/item/organ/lungs/cybernetic/critical_oxygenation::desc
	id = "cp13-lungs-critical-oxygenation"
	build_path = /obj/item/organ/lungs/cybernetic/critical_oxygenation

/datum/design/cybernetic_liver/cp13_selective
	name = /obj/item/organ/liver/cybernetic/selective::name
	desc = /obj/item/organ/liver/cybernetic/selective::desc
	id = "cp13-liver-selective"
	build_path = /obj/item/organ/liver/cybernetic/selective

/datum/design/cybernetic_liver/cp13_overdose_buffer
	name = /obj/item/organ/liver/cybernetic/overdose_buffer::name
	desc = /obj/item/organ/liver/cybernetic/overdose_buffer::desc
	id = "cp13-liver-overdose-buffer"
	build_path = /obj/item/organ/liver/cybernetic/overdose_buffer

/datum/design/cybernetic_liver/cp13_emergency_purge
	name = /obj/item/organ/liver/cybernetic/emergency_purge::name
	desc = /obj/item/organ/liver/cybernetic/emergency_purge::desc
	id = "cp13-liver-emergency-purge"
	build_path = /obj/item/organ/liver/cybernetic/emergency_purge

/datum/design/cybernetic_stomach/cp13_recycler
	name = /obj/item/organ/stomach/cybernetic/recycler::name
	desc = /obj/item/organ/stomach/cybernetic/recycler::desc
	id = "cp13-stomach-recycler"
	build_path = /obj/item/organ/stomach/cybernetic/recycler

/datum/design/cybernetic_stomach/cp13_nutrition_reserve
	name = /obj/item/organ/stomach/cybernetic/nutrition_reserve::name
	desc = /obj/item/organ/stomach/cybernetic/nutrition_reserve::desc
	id = "cp13-stomach-nutrition-reserve"
	build_path = /obj/item/organ/stomach/cybernetic/nutrition_reserve

/datum/design/cp13_cyberimplant_combat/cp13_ai_uplink
	name = /obj/item/organ/brain/cybernetic/ai::name
	desc = /obj/item/organ/brain/cybernetic/ai::desc
	id = "cp13-ai-uplink"
	build_path = /obj/item/organ/brain/cybernetic/ai

/datum/design/cp13_cyberimplant/cp13_garrote
	name = /obj/item/cp13_garrote::name
	desc = /obj/item/cp13_garrote::desc
	id = "cp13-garrote"
	build_path = /obj/item/cp13_garrote

/datum/design/cp13_cyberimplant_combat/cp13_monowire
	name = /obj/item/organ/cyberimp/arm/toolkit/monowire::name
	desc = /obj/item/organ/cyberimp/arm/toolkit/monowire::desc
	id = "cp13-monowire"
	build_path = /obj/item/organ/cyberimp/arm/toolkit/monowire

/datum/design/cp13_cyberimplant_combat/cp13_monowire_t2
	name = /obj/item/organ/cyberimp/arm/toolkit/monowire/t2::name
	desc = /obj/item/organ/cyberimp/arm/toolkit/monowire/t2::desc
	id = "cp13-monowire-t2"
	build_path = /obj/item/organ/cyberimp/arm/toolkit/monowire/t2

/datum/design/cp13_cyberimplant_combat/cp13_monowire_t3
	name = /obj/item/organ/cyberimp/arm/toolkit/monowire/t3::name
	desc = /obj/item/organ/cyberimp/arm/toolkit/monowire/t3::desc
	id = "cp13-monowire-t3"
	build_path = /obj/item/organ/cyberimp/arm/toolkit/monowire/t3

/datum/design/cp13_cyberimplant_combat/cp13_skull
	name = /obj/item/organ/cyberimp/utility/skull::name
	desc = /obj/item/organ/cyberimp/utility/skull::desc
	id = "cp13-skull"
	build_path = /obj/item/organ/cyberimp/utility/skull

/datum/design/cp13_cyberimplant_combat/cp13_skull_t2
	name = /obj/item/organ/cyberimp/utility/skull/t2::name
	desc = /obj/item/organ/cyberimp/utility/skull/t2::desc
	id = "cp13-skull-t2"
	build_path = /obj/item/organ/cyberimp/utility/skull/t2

/datum/design/cp13_cyberimplant_combat/cp13_skull_t3
	name = /obj/item/organ/cyberimp/utility/skull/t3::name
	desc = /obj/item/organ/cyberimp/utility/skull/t3::desc
	id = "cp13-skull-t3"
	build_path = /obj/item/organ/cyberimp/utility/skull/t3

/datum/design/cp13_cyberimplant_combat/cp13_pain_editor
	name = /obj/item/organ/cyberimp/brain/pain_editor::name
	desc = /obj/item/organ/cyberimp/brain/pain_editor::desc
	id = "cp13-pain-editor"
	build_path = /obj/item/organ/cyberimp/brain/pain_editor
