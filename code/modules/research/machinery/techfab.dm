/obj/machinery/rnd/production/techfab
	name = "technology fabricator"
	desc = "Produces researched prototypes with raw materials and energy."
	icon_state = "protolathe"
	base_icon_state = "protolathe"
	circuit = /obj/item/circuitboard/machine/techfab
	production_animation = "protolathe_n"
	allowed_buildtypes = PROTOLATHE | IMPRINTER

// Single-purpose autolathe recipes move to the linked techfab once their node is researched.
/obj/machinery/rnd/production/techfab/Initialize(mapload)
	if(cyberpunk_reorganized_corporations() && corp_manufacturer && allowed_department_flags == ALL)
		allowed_buildtypes |= AUTOLATHE
	return ..()

/obj/machinery/rnd/production/techfab/benn
	name = "Benn technology fabricator"
	corp_manufacturer = "Benn"
	stripe_color = "#52B4E9"

/obj/machinery/rnd/production/techfab/ryaznov
	name = "Ryaznov technology fabricator"
	corp_manufacturer = "Ryaznov"
	stripe_color = "#EFB341"

/obj/machinery/rnd/production/techfab/starlight
	name = "Starlight technology fabricator"
	corp_manufacturer = "Starlight"
	stripe_color = "#83ca41"

/obj/machinery/rnd/production/techfab/field_medical
	name = "Техфаб · Кримсон Тим"
	corp_manufacturer = CYBERPUNK_CORP_MEDICAL

/obj/machinery/rnd/production/techfab/ho_shi
	name = "Техфаб · Ho Shi"
	corp_manufacturer = CYBERPUNK_CORP_HO_SHI

/obj/machinery/rnd/production/techfab/blackrock
	name = "Техфаб · Blackrock"
	corp_manufacturer = CYBERPUNK_CORP_BLACKROCK

/obj/machinery/rnd/production/techfab/trans_travel
	name = "Техфаб · Старлайт"
	corp_manufacturer = "trans_travel"
