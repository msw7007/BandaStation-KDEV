import type { BooleanLike } from 'tgui-core/react';

import type { sendAct } from '../../events/act';
import type {
  LoadoutCategory,
  LoadoutList,
  typePath,
} from './CharacterPreferences/loadout/base';
import type { Gender } from './preferences/gender';

export enum Food {
  Alcohol = 'ALCOHOL',
  Breakfast = 'BREAKFAST',
  Bugs = 'BUGS',
  Cloth = 'CLOTH',
  Dairy = 'DAIRY',
  Fried = 'FRIED',
  Fruit = 'FRUIT',
  Gore = 'GORE',
  Grain = 'GRAIN',
  Gross = 'GROSS',
  Junkfood = 'JUNKFOOD',
  Meat = 'MEAT',
  Nuts = 'NUTS',
  Oranges = 'ORANGES',
  Pineapple = 'PINEAPPLE',
  Raw = 'RAW',
  Seafood = 'SEAFOOD',
  Stone = 'STONE',
  Sugar = 'SUGAR',
  Toxic = 'TOXIC',
  Vegetables = 'VEGETABLES',
  Egg = 'EGG',
}

export enum JobPriority {
  Low = 1,
  Medium = 2,
  High = 3,
}

export type Name = {
  can_randomize: BooleanLike;
  explanation: string;
  group: string;
};

export type Species = {
  name: string;
  family?: string;
  city_trait?: string;
  sprite_width?: number;
  sprite_height?: number;
  desc: string;
  lore: string[];
  icon: string;

  use_skintones: BooleanLike;
  sexes: BooleanLike;

  enabled_features: string[];

  perks: {
    positive: Perk[];
    negative: Perk[];
    neutral: Perk[];
  };

  diet?: {
    liked_food: Food[];
    disliked_food: Food[];
    toxic_food: Food[];
  };
};

export type Perk = {
  ui_icon: string;
  name: string;
  description: string;
};

export type Department = {
  color?: string;
  head?: string;
};

export type RoleOutfitItem = {
  slot: string;
  item_name: string;
  item_type: string;
  icon?: string | null;
  icon_state?: string | null;
  source: string;
  guaranteed: BooleanLike;
  warning?: string | null;
};

export type CyberpunkRole = {
  group?: 'city' | 'corporate' | 'mercenary' | 'antagonist' | string;
  role_class?: string;
  corporation?: string | null;
  accesses?: string[];
  tasks?: string[];
  bonuses?: string[];
  bonus_credits?: number;
  attribute_points?: number;
  attribute_point_limits?: Record<string, number>;
  professional_skill_points?: number;
  weapon_skill_points?: number;
  custom_title?: BooleanLike;
  standalone?: BooleanLike;
};

export type Job = {
  description: string;
  department: string;
  role_menu_group?: string;
  supervisors?: string;
  paycheck?: number;
  paycheck_department?: string;
  total_positions?: number;
  spawn_positions?: number;
  cyberpunk_role?: CyberpunkRole;
  outfit_items?: RoleOutfitItem[];
};

export type Quirk = {
  description: string;
  icon: string;
  name: string;
  value: number;
  customizable: boolean;
  customization_options?: string[];
};

export type QuirkInfo = {
  max_positive_quirks: number;
  quirk_info: Record<string, Quirk>;
  quirk_blacklist: string[][];
  points_enabled: boolean;
};

export type Personality = {
  name: string;
  description: string;
  pos_gameplay_description: string | null;
  neg_gameplay_description: string | null;
  neut_gameplay_description: string | null;
  path: typePath;
  groups: string[] | null;
};

export enum RandomSetting {
  AntagOnly = 1,
  Disabled = 2,
  Enabled = 3,
}

export enum JoblessRole {
  BeOverflow = 1,
  BeRandomJob = 2,
  ReturnToLobby = 3,
}

export enum GamePreferencesSelectedPage {
  Settings,
  Keybindings,
}

export const createSetPreference =
  (act: typeof sendAct, preference: string) => (value: unknown) => {
    act('set_preference', {
      preference,
      value,
    });
  };

export enum PrefsWindow {
  Character = 0,
  Game = 1,
  Keybindings = 2,
}

export type CharacterPreferencesData = {
  clothing: Record<string, string>;
  features: Record<string, string>;
  game_preferences: Record<string, unknown>;
  non_contextual: {
    random_body: RandomSetting;
    [otherKey: string]: unknown;
  };
  secondary_features: Record<string, unknown>;
  supplemental_features: Record<string, unknown>;
  manually_rendered_features: Record<string, string>;

  names: Record<string, string>;

  misc: {
    gender: Gender;
    joblessrole: JoblessRole;
    species: string;
    loadout_list: LoadoutList;
    job_clothes: BooleanLike;
    cyberpunk_wardrobe_designs?: CyberpunkVisualDesign[];
    cyberpunk_business_records?: CyberpunkPersistentAreaRecord[];
    cyberpunk_apartment_records?: CyberpunkPersistentAreaRecord[];
  };

  randomization: Record<string, RandomSetting>;
};

export type CyberpunkVisualDesign = {
  id: string;
  name: string;
  kind?: string;
  base?: string;
  type_path?: string;
  material_signature?: string;
  directions?: Record<string, string>;
  item_icon?: string;
};

export type CyberpunkPersistentAreaRecord = {
  id?: string;
  name?: string;
  area?: string;
  area_name?: string;
  area_type?: string;
  tile_count?: number;
  account_balance?: number;
  legal?: BooleanLike;
  direction?: string;
  saved_at?: string;
  snapshot?: unknown[];
};

export type CharacterSetupAttribute = {
  id: string;
  name: string;
  description: string;
};

export type CharacterSetupRuntimeAttribute = {
  value: number;
  min: number;
  max: number;
  super_threshold: number;
  editable: BooleanLike;
  disabled_reason?: string;
};

export type CharacterSetupPerk = {
  index: number;
  name: string;
  description: string;
  rank_descriptions?: string[];
  max_rank: number;
};

export type CharacterSetupRuntimePerk = {
  rank: number;
  can_increase: BooleanLike;
  can_decrease: BooleanLike;
};

export type CharacterSetupSkill = {
  id: typePath;
  name: string;
  title: string;
  description: string;
  attribute_id: string;
  kind: 'physical' | 'professional' | 'weapon' | string;
  point_pool: string;
  max_character_level: number;
  max_perk_rank: number;
  requires_sequential_perks: BooleanLike;
  giga_perk_name?: string;
  giga_perk_desc?: string;
  weapon_damage_bonus_per_level?: number;
  weapon_cooldown_reduction_per_level?: number;
  weapon_defense_break_bonus_per_level?: number;
  perks: CharacterSetupPerk[];
};

export type CharacterSetupRuntimeSkill = {
  reached_attribute_limit?: number | null;
  level: number;
  spent_points: number;
  bonus_points?: number;
  base_level?: number;
  perks: Record<string, CharacterSetupRuntimePerk | number>;
  can_increase: BooleanLike;
  can_decrease: BooleanLike;
  editable: BooleanLike;
  disabled_reason?: string;
  converted_experience?: number;
  pending_experience?: number;
  experience_goal?: number;
};

export type RoleNewcomer = {
  active: BooleanLike;
  state: 'required' | 'optional' | 'expired';
  minutes: number;
  title?: string;
};

export type RoleSetupRuntimeAttribute = {
  value: number;
  can_increase: BooleanLike;
  can_decrease: BooleanLike;
};

export type RoleSetupRuntimeData = {
  attributes: Record<string, RoleSetupRuntimeAttribute>;
  skills: Record<typePath, CharacterSetupRuntimeSkill>;
  attribute_points: number;
  professional_skill_points: number;
  professional_skill_points_max: number;
  weapon_skill_points: number;
  weapon_skill_points_max: number;
  custom_title?: string;
  can_rename: BooleanLike;
  has_allocation: BooleanLike;
};

export type CharacterSetupImplantSlot = {
  id: string;
  name: string;
  zone: string;
  default_state: string;
  capacity?: number;
};

export type CharacterSetupImplantMetrics = {
  chromityMax: number;
  chromityUsed: number;
  iceChromityPenalty: number;
  overheat: number;
  overheatFloor: number;
  overheatLimit: number;
  preview: BooleanLike;
};

export type CharacterSetupNeuralManufacturer = {
  id: string;
  display_name: string;
  major?: string;
  major_name?: string;
  specialization?: string;
  energy_weapons?: string;
  classic_weapons?: string;
  demons?: string;
  implants?: string;
  defense?: string;
};

export type CharacterSetupRuntimeData = {
  attributes: Record<string, CharacterSetupRuntimeAttribute>;
  skills: Record<typePath, CharacterSetupRuntimeSkill>;
  level_points: number;
  skill_points: number;
  professional_skill_points: number;
  weapon_skill_points: number;
  implant_metrics: CharacterSetupImplantMetrics;
  persistent?: {
    wardrobe?: CyberpunkVisualDesign[];
    business?: CyberpunkPersistentAreaRecord[];
    apartments?: CyberpunkPersistentAreaRecord[];
  };
};

export type PreviewEquipmentItem = {
  name: string;
  icon?: string;
  icon_state?: string;
  image?: string;
};

export type PreferencesMenuData = {
  character_preview_icon?: string;
  character_preview_equipment?: Record<string, PreviewEquipmentItem>;
  character_preview_view: string;
  character_profiles: (string | null)[];

  character_preferences: CharacterPreferencesData;
  character_setup?: CharacterSetupRuntimeData;

  content_unlocked: BooleanLike;

  job_bans?: string[];
  job_days_left?: Record<string, number>;
  job_required_experience?: Record<
    string,
    {
      experience_type: string;
      required_playtime: number;
    }
  >;
  is_admin?: BooleanLike;
  job_preferences: Record<string, JobPriority>;
  character_role_setups?: Record<string, RoleSetupRuntimeData>;
  character_role_newcomers?: Record<string, RoleNewcomer>;

  keybindings: Record<string, string[]>;
  overflow_role: string;
  default_quirk_balance: number;
  selected_quirks: string[];
  selected_personalities: typePath[] | null;
  max_personalities: number;
  mood_enabled: BooleanLike;
  species_disallowed_quirks: string[];

  antag_bans?: string[];
  antag_days_left?: Record<string, number>;
  selected_antags: string[];

  active_slot: number;
  account_rep?: number;
  character_rep?: number;
  basic_hair?: string[];
  meta_level?: number;
  owned_gear?: {
    id: string;
    name: string;
    implant: BooleanLike;
    modules: number;
    preset: BooleanLike;
    zone?: string;
    zones?: { id: string; title: string }[];
  }[];
  parked_cars?: string[];
  parked_body?: string;
  cp13_species_prices?: Record<string, number>;
  cp13_species_funds?: number;
  cp13_species_locked?: Record<string, string>;
  cp13_test_catalog?: BooleanLike;
  property_limit?: number;
  name_to_use: string;
  window: PrefsWindow;

  // BANDASTATION ADDITION START
  pref_job_slots?: Record<string, number>;
  profile_index?: Record<string, string>;
  donator_level: number;
  tts_seed: string;
  tts_enabled: BooleanLike;

  incompatible_body_modifications: string[];
  applied_body_modifications: string[];
  manufacturers: Record<string, string[]>;
  selected_manufacturer: Record<string, string>;
  // BANDASTATION ADDITION END
};

// BANDASTATION ADDITION START
export type Seed = {
  name: string;
  value: string;
  category: string;
  gender: string;
  provider: string;
  donator_level: number;
};

export type TtsProvider = {
  name: string;
  is_enabled: BooleanLike;
};

export type TtsData = {
  providers: Array<TtsProvider>;
  seeds: Array<Seed>;
  phrases: string[];
};

export type BodyModification = {
  listed_in_biometrics?: BooleanLike;
  buyback?: number[] | null;
  pair_type?: string;
  key: string;
  name: string;
  category: string;
  description: string;
  cost: number;
  body_part?: string | null;
  body_zone?: string | null;
  slot_id?: string | null;
  kind?: string | null;
  icon?: string | null;
  icon_state?: string | null;
  tier?: number;
  grade?: string | null;
  availability?: string | null;
  locked_reason?: string | null;
  chromity_cost?: number;
  manufacturers?: Record<string, string>;
  selectedManufacturer?: string;
};
// BANDASTATION ADDITION END

export type ServerData = {
  // BANDASTATION ADDITION START
  text_to_speech: TtsData;
  body_modifications: BodyModification[];
  // BANDASTATION ADDITION END
  jobs: {
    departments: Record<string, Department>;
    jobs: Record<string, Job>;
    role_menu_groups?: string[];
  };
  names: {
    types: Record<string, Name>;
  };
  quirks: QuirkInfo;
  personality: {
    personalities: Personality[];
    personality_incompatibilities: Record<string, string[]>;
  };
  random: {
    randomizable: string[];
  };
  loadout: {
    loadout_tabs: LoadoutCategory[];
  };
  character_setup?: {
    attributes: Record<string, CharacterSetupAttribute>;
    physical_skills: CharacterSetupSkill[];
    professional_skills: CharacterSetupSkill[];
    weapon_skills: CharacterSetupSkill[];
    implant_slots: CharacterSetupImplantSlot[];
    neural_interface_manufacturers?: CharacterSetupNeuralManufacturer[];
  };
  species: Record<string, Species>;
  [otherKey: string]: unknown;
};
