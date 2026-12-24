import { useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Button, DmIcon, Dropdown, Icon } from 'tgui-core/components';

import type {
  BodyModification,
  CharacterSetupImplantSlot,
  CharacterSetupSkill,
  PreferencesMenuData,
} from '../../types';
import { useServerPrefs } from '../../useServerPrefs';
import {
  CharacterPaperdollHub,
  type PaperdollSlot,
} from '../components/CharacterPaperdollHub';
import { CyberPointControl } from '../components/CyberInput';
import {
  CyberPanel,
  CyberSectionHeader,
  TrialCatalogNote,
} from '../components/CyberPanel';
import { ImplantMetrics } from '../components/ImplantMetrics';
import { SkillTree } from '../components/SkillTree';
import { SlotButton } from '../components/SlotButton';
import {
  attributeOrder,
  getCharacterPreviewScale,
  getChoiceOptions,
  getDisplayName,
  getPreferenceValue,
  setPreference,
} from '../helpers';

const implantBodyParts = [
  {
    id: 'head',
    label: 'Голова',
    icon: 'head-side-virus',
    slotIds: [
      'neck_device',
      'os_device',
      'network_os_device',
      'os_memory_device',
      'brain',
      'eye_sight',
      'ears',
      'tongue',
      'eyelid_device',
    ],
  },
  {
    id: 'left_arm',
    label: 'Левая рука',
    icon: 'hand',
    slotIds: ['l_arm_device'],
  },
  {
    id: 'left_leg',
    label: 'Левая нога',
    icon: 'shoe-prints',
    slotIds: ['l_leg_device'],
  },
  {
    id: 'torso',
    label: 'Торс',
    icon: 'vest',
    slotIds: [
      'spine',
      'heart',
      'lungs',
      'stomach',
      'liver',
      'belly_device',
      'chest_device',
      'biogenic_skin',
    ],
  },
  {
    id: 'right_arm',
    label: 'Правая рука',
    icon: 'hand',
    slotIds: ['r_arm_device'],
  },
  {
    id: 'right_leg',
    label: 'Правая нога',
    icon: 'shoe-prints',
    slotIds: ['r_leg_device'],
  },
];

const slotIcons: Record<string, string> = {
  neck_device: 'link',
  os_device: 'microchip',
  network_os_device: 'network-wired',
  os_memory_device: 'memory',
  brain: 'brain',
  eye_sight: 'eye',
  ears: 'ear-listen',
  tongue: 'comment',
  eyelid_device: 'glasses',
  spine: 'bone',
  heart: 'heart-pulse',
  lungs: 'lungs',
  stomach: 'capsules',
  liver: 'droplet',
  belly_device: 'microchip',
  chest_device: 'microchip',
  biogenic_skin: 'fingerprint',
};

const tattooSlotsByBodyPart: Record<string, string[]> = {
  head: [
    'feature_human_tattoo_head_1',
    'feature_human_tattoo_head_2',
  ],
  torso: [
    'feature_human_tattoo_chest_1',
    'feature_human_tattoo_chest_2',
  ],
  left_arm: [
    'feature_human_tattoo_l_arm_1',
    'feature_human_tattoo_l_arm_2',
  ],
  right_arm: [
    'feature_human_tattoo_r_arm_1',
    'feature_human_tattoo_r_arm_2',
  ],
  left_leg: [
    'feature_human_tattoo_l_leg_1',
    'feature_human_tattoo_l_leg_2',
  ],
  right_leg: [
    'feature_human_tattoo_r_leg_1',
    'feature_human_tattoo_r_leg_2',
  ],
};

function toImplantBodyPartSlots(
  slots: CharacterSetupImplantSlot[] = [],
): PaperdollSlot[] {
  const slotsById = new Map(slots.map((slot) => [slot.id, slot]));

  return implantBodyParts.map((bodyPart) => {
    const bodyPartSlots = bodyPart.slotIds
      .map((slotId) => slotsById.get(slotId))
      .filter((slot): slot is CharacterSetupImplantSlot => !!slot);
    const occupiedSlots = bodyPartSlots.reduce(
      (sum, slot) =>
        sum + (slot.default_state !== 'empty' ? 1 : 0),
      0,
    );
    const totalSlots = bodyPartSlots.reduce(
      (sum, slot) => sum + (slot.capacity || 1),
      0,
    );
    const slotNames = bodyPartSlots.map((slot) => slot.name).join(', ');

    return {
      id: bodyPart.id,
      icon: bodyPart.icon,
      label: bodyPart.label,
      state: `${occupiedSlots}/${totalSlots}`,
      warning: slotNames
        ? `Внутренние слоты: ${slotNames}. Операции установки/извлечения здесь не запускаются.`
        : 'Нет доступных внутренних слотов.',
    };
  });
}

function skillsForAttribute(skills: CharacterSetupSkill[], attributeId: string) {
  return skills.filter((skill) => skill.attribute_id === attributeId);
}

const bodyModificationKindLabels: Record<string, string> = {
  amputation: 'Ампутации',
  feature: 'Особенности',
  implant: 'Импланты',
  organ: 'Органы',
  prosthesis: 'Протезы',
};

type ModificationSlotOption = {
  id: string;
  label: string;
  icon: string;
  kind: 'slot' | 'limb' | 'tattoo';
  slotId?: string;
  state?: string;
};

function getBodyPartModificationSlots(
  bodyPartId: string,
  slots: CharacterSetupImplantSlot[] = [],
): ModificationSlotOption[] {
  const bodyPart = implantBodyParts.find((part) => part.id === bodyPartId);
  const slotsById = new Map(slots.map((slot) => [slot.id, slot]));
  const options: ModificationSlotOption[] = [];

  if (tattooSlotsByBodyPart[bodyPartId]?.length) {
    options.push({
      id: `${bodyPartId}:tattoos`,
      label: 'Татуировки',
      icon: 'stamp',
      kind: 'tattoo',
    });
  }

  if (bodyPart) {
    options.push({
      id: `${bodyPartId}:limb`,
      label: 'Роботизация',
      icon: bodyPart.icon,
      kind: 'limb',
    });
  }

  for (const slotId of bodyPart?.slotIds || []) {
    const slot = slotsById.get(slotId);
    if (!slot) continue;
    options.push({
      id: `slot:${slotId}`,
      label: slot.name,
      icon: slotIcons[slotId] || bodyPart?.icon || 'microchip',
      kind: 'slot',
      slotId,
      state:
        slot?.default_state === 'empty'
          ? `0/${slot?.capacity || 1}`
          : `1/${slot?.capacity || 1}`,
    });
  }

  return options;
}

function groupBodyModifications(modifications: BodyModification[] = []) {
  return modifications.reduce<Record<string, BodyModification[]>>(
    (groups, modification) => {
      const kindName =
        bodyModificationKindLabels[modification.kind || ''] ||
        modification.category ||
        'Прочее';
      const groupName = modification.grade
        ? `${kindName}: ${modification.grade}`
        : kindName;
      groups[groupName] ||= [];
      groups[groupName].push(modification);
      return groups;
    },
    {},
  );
}

function preferenceValue(data: PreferencesMenuData, preference: string) {
  return getPreferenceValue(data, preference);
}

function isNoTattoo(value: unknown) {
  const text = String(value ?? '').toLowerCase();
  return !text || text === 'none';
}

function getTattooChoices(
  serverData: ReturnType<typeof useServerPrefs>,
  slotKey: string,
) {
  return getChoiceOptions(serverData, slotKey).filter(
    (option) => option.value !== 'Custom Tattoo',
  );
}

function getFilledTattooSlots(
  data: PreferencesMenuData,
  tattooSlots: string[],
) {
  return tattooSlots.filter((slotKey) => !isNoTattoo(preferenceValue(data, slotKey)));
}

function getEmptyTattooValue(
  serverData: ReturnType<typeof useServerPrefs>,
  slotKey: string,
) {
  return (
    getTattooChoices(serverData, slotKey).find((option) =>
      isNoTattoo(option.value),
    )?.value || 'None'
  );
}

function getFirstTattooValue(
  serverData: ReturnType<typeof useServerPrefs>,
  slotKey: string,
) {
  return getTattooChoices(serverData, slotKey).find(
    (option) => !isNoTattoo(option.value),
  )?.value;
}

function getNextTattooValue(
  serverData: ReturnType<typeof useServerPrefs>,
  slotKey: string,
  currentValue: unknown,
  direction: -1 | 1,
) {
  const choices = getTattooChoices(serverData, slotKey)
    .map((option) => option.value)
    .filter((option) => !isNoTattoo(option));

  if (!choices.length) {
    return null;
  }

  const currentIndex = choices.indexOf(String(currentValue ?? ''));
  const nextIndex =
    currentIndex < 0
      ? 0
      : (currentIndex + direction + choices.length) % choices.length;
  return choices[nextIndex];
}

type BodyModificationListProps = {
  selectedBodyPart?: string | null;
  selectedSlot?: ModificationSlotOption | null;
  slots?: CharacterSetupImplantSlot[];
};

function BodyModificationList(props: BodyModificationListProps) {
  const { act, data } = useBackend<PreferencesMenuData>();
  const serverData = useServerPrefs();
  const { selectedBodyPart, selectedSlot, slots = [] } = props;
  const [search, setSearch] = useState('');
  const slotNames = new Map(slots.map((slot) => [slot.id, slot.name]));
  const applied = new Set(data.applied_body_modifications || []);
  const incompatible = new Set(data.incompatible_body_modifications || []);
  const manufacturers = data.manufacturers || {};
  const selectedManufacturer = data.selected_manufacturer || {};
  const searchLower = search.trim().toLowerCase();

  const available = (serverData?.body_modifications || [])
    .filter((modification) => {
      if (!selectedSlot || !selectedBodyPart) {
        return false;
      }

      if (
        modification.listed_in_biometrics !== undefined &&
        !modification.listed_in_biometrics &&
        !applied.has(modification.key)
      ) {
        return false;
      }

      if (selectedSlot.kind === 'limb') {
        return (
          modification.body_part === selectedBodyPart &&
          ['amputation', 'prosthesis'].includes(modification.kind || '')
        );
      }

      return modification.slot_id === selectedSlot.slotId;
    });
  const zoneModifications = searchLower
    ? available.filter(
        (modification) =>
          modification.name.toLowerCase().includes(searchLower) ||
          modification.description.toLowerCase().includes(searchLower),
      )
    : available;
  const groupedModifications = groupBodyModifications(zoneModifications);

  const filterControls = available.length > 0 && (
    <div className="CharacterSetup__bodyModFilters">
      <input
        placeholder="Поиск модификации"
        value={search}
        onChange={(event) => setSearch(event.currentTarget.value)}
      />
    </div>
  );

  if (!selectedSlot) {
    return (
      <div className="CharacterSetup__localNote">
        <Icon name="hand-pointer" /> Выберите слот, чтобы посмотреть доступные изменения.
      </div>
    );
  }

  if (!zoneModifications.length) {
    return (
      <div className="CharacterSetup__bodyMods">
        {filterControls}
        <div className="CharacterSetup__localNote">
          {available.length
            ? 'По вашему запросу ничего не найдено.'
            : 'Доступных модификаций нет. Выкупленные импланты можно выбрать в разделе «Снаряжение».'}
        </div>
      </div>
    );
  }

  return (
    <div className="CharacterSetup__bodyMods">
      {filterControls}
      {Object.entries(groupedModifications).map(([category, modifications]) => (
        <div className="CharacterSetup__bodyModGroup" key={category}>
          <b>{category}</b>
          {modifications.map((modification) => {
            const isApplied = applied.has(modification.key);
            const price = modification.buyback?.[data.donator_level || 0];
            const hasMatchingLimb =
              !!modification.pair_type &&
              serverData?.body_modifications?.some(
                (other) =>
                  other.pair_type === modification.pair_type &&
                  other.body_part !== modification.body_part &&
                  applied.has(other.key),
              );
            const isBlocked = incompatible.has(modification.key) && !isApplied;
            const manufacturerOptions = manufacturers[modification.key] || [];

            return (
              <div
                className={
                  isApplied
                    ? 'CharacterSetup__bodyModRow selected'
                    : 'CharacterSetup__bodyModRow'
                }
                key={modification.key}
              >
                <div className="CharacterSetup__bodyModInfo">
                  <div className="CharacterSetup__bodyModIcon">
                    {modification.icon && modification.icon_state ? (
                      <DmIcon
                        height="32px"
                        icon={modification.icon}
                        icon_state={modification.icon_state}
                        width="32px"
                      />
                    ) : (
                      <Icon
                        name={
                          modification.kind === 'amputation'
                            ? 'scissors'
                            : modification.kind === 'prosthesis'
                              ? 'hand'
                              : modification.kind === 'organ'
                                ? 'heart-pulse'
                                : 'microchip'
                        }
                      />
                    )}
                  </div>
                  <div className="CharacterSetup__bodyModText">
                    <strong>{modification.name}</strong>
                    {!!data.cp13_test_catalog && price != null && (
                      <small>Базовый выкуп · {price} МС</small>
                    )}
                    {hasMatchingLimb && (
                      <small>{isApplied ? 'Пара −50% энергии' : 'Соберёт пару −50% энергии'}</small>
                    )}
                    <span>{modification.description}</span>
                    {!!modification.grade && (
                      <small>
                        Градация: {modification.grade}
                        {!!modification.tier && ` / T${modification.tier}`}
                      </small>
                    )}
                    {!!modification.locked_reason && (
                      <small>{modification.locked_reason}</small>
                    )}
                    {!!modification.cost && (
                      <small>Стоимость: {modification.cost}</small>
                    )}
                    {!!modification.chromity_cost && (
                      <small>Хром: {modification.chromity_cost}</small>
                    )}
                    {!!modification.slot_id && (
                      <small>
                        Слот:{' '}
                        {slotNames.get(modification.slot_id) ||
                          modification.slot_id}
                      </small>
                    )}
                    {isBlocked && (
                      <em>Несовместимо с выбранными модификациями</em>
                    )}
                  </div>
                </div>
                <div className="CharacterSetup__bodyModActions">
                  {isApplied && !!manufacturerOptions.length && (
                    <Dropdown
                      buttons
                      selected={selectedManufacturer[modification.key]}
                      displayText={
                        selectedManufacturer[modification.key] ||
                        manufacturerOptions[0]
                      }
                      options={manufacturerOptions}
                      width="10rem"
                      onSelected={(manufacturer) =>
                        act('set_body_modification_manufacturer', {
                          body_modification_key: modification.key,
                          manufacturer,
                        })
                      }
                    />
                  )}
                  <Button
                    icon={isApplied ? 'minus' : 'plus'}
                    color={isApplied ? 'red' : 'green'}
                    disabled={isBlocked}
                    onClick={() =>
                      act(
                        isApplied
                          ? 'remove_body_modification'
                          : 'apply_body_modification',
                        {
                          body_modification_key: modification.key,
                        },
                      )
                    }
                  >
                    {isApplied ? 'Снять' : 'Выбрать'}
                  </Button>
                </div>
              </div>
            );
          })}
        </div>
      ))}
    </div>
  );
}

type TattooPreferenceListProps = {
  selectedBodyPart?: string | null;
};

function TattooPreferenceList(props: TattooPreferenceListProps) {
  const { act, data } = useBackend<PreferencesMenuData>();
  const serverData = useServerPrefs();
  const tattooSlots = props.selectedBodyPart
    ? tattooSlotsByBodyPart[props.selectedBodyPart] || []
    : [];
  const availableTattooSlots = tattooSlots.filter(
    (slotKey) => preferenceValue(data, slotKey) !== undefined,
  );
  const filledTattooSlots = getFilledTattooSlots(data, availableTattooSlots);
  const canAddLayer = filledTattooSlots.length < availableTattooSlots.length;
  const tattooColor = String(preferenceValue(data, 'human_tattoo_color') || 'c8c8c8');
  const swatchColor = tattooColor.startsWith('#') ? tattooColor : `#${tattooColor}`;

  const addLayer = () => {
    const nextSlot = availableTattooSlots.find((slotKey) =>
      isNoTattoo(preferenceValue(data, slotKey)),
    );
    if (!nextSlot) {
      return;
    }

    const nextValue = getFirstTattooValue(serverData, nextSlot);
    if (nextValue) {
      setPreference(act, nextSlot, nextValue);
    }
  };

  const removeLayer = () => {
    const lastSlot = filledTattooSlots[filledTattooSlots.length - 1];
    if (!lastSlot) {
      return;
    }

    setPreference(act, lastSlot, getEmptyTattooValue(serverData, lastSlot));
  };

  if (!props.selectedBodyPart) {
    return null;
  }

  if (data.basic_hair && availableTattooSlots.length) {
    return (
      <div className="CharacterSetup__localNote">
        {filledTattooSlots.length} / 2 · Нанести или удалить татуировку можно в салоне.
        {filledTattooSlots.map((key) => <div key={key}>{String(preferenceValue(data, key))}</div>)}
      </div>
    );
  }

  if (!availableTattooSlots.length) {
    return (
      <div className="CharacterSetup__localNote">
        Татуировки для этой зоны недоступны текущему виду.
      </div>
    );
  }

  return (
    <div className="CharacterSetup__bodyMods">
      <div className="CharacterSetup__bodyModActions">
        <Button
          disabled={!canAddLayer}
          icon="plus"
          onClick={addLayer}
        >
          Слой
        </Button>
        <Button
          disabled={!filledTattooSlots.length}
          icon="minus"
          onClick={removeLayer}
        >
          Слой
        </Button>
      </div>
      {!filledTattooSlots.length && (
        <div className="CharacterSetup__localNote">
          Слоев татуировки нет. Нажмите +, чтобы добавить первый слой.
        </div>
      )}
      {filledTattooSlots.map((slotKey) => {
        const currentValue = preferenceValue(data, slotKey);
        const currentName = getDisplayName(serverData, slotKey, currentValue);

        return (
          <div className="CharacterSetup__bodyModRow selected" key={slotKey}>
            <div className="CharacterSetup__bodyModText">
              <strong>Слой {availableTattooSlots.indexOf(slotKey) + 1}</strong>
              <span>{currentName}</span>
            </div>
            <div className="CharacterSetup__bodyModActions">
              <Button
                icon="chevron-left"
                onClick={() => {
                  const nextValue = getNextTattooValue(
                    serverData,
                    slotKey,
                    currentValue,
                    -1,
                  );
                  if (nextValue) {
                    setPreference(act, slotKey, nextValue);
                  }
                }}
              />
              {currentValue !== 'Custom Tattoo' && (
                <button
                  className="CyberColorButton"
                  type="button"
                  onClick={() =>
                    act('set_color_preference', {
                      preference: 'human_tattoo_color',
                    })
                  }
                >
                  <i
                    className="CyberColorButton__swatch"
                    style={{ backgroundColor: swatchColor }}
                  />
                  <span>Цвет</span>
                </button>
              )}
              <Button
                icon="chevron-right"
                onClick={() => {
                  const nextValue = getNextTattooValue(
                    serverData,
                    slotKey,
                    currentValue,
                    1,
                  );
                  if (nextValue) {
                    setPreference(act, slotKey, nextValue);
                  }
                }}
              />
            </div>
          </div>
        );
      })}
    </div>
  );
}

export function CharacterTab() {
  const { act, data } = useBackend<PreferencesMenuData>();
  const serverData = useServerPrefs();
  const setup = serverData?.character_setup;
  const runtime = data.character_setup;
  const [selectedAttribute, setSelectedAttribute] = useState('strength');
  const [selectedBodyPart, setSelectedBodyPart] = useState('head');
  const [selectedModificationSlotId, setSelectedModificationSlotId] =
    useState<string | null>(null);

  const attributeDefs = setup?.attributes || {};
  const runtimeAttributes = runtime?.attributes || {};
  const runtimeSkills = runtime?.skills || {};
  const metrics = runtime?.implant_metrics;
  const levelPoints = runtime?.level_points || 0;
  const professionalSkillPoints = runtime?.professional_skill_points || 0;
  const weaponSkillPoints = runtime?.weapon_skill_points || 0;
  const selectedImplantBodyPart = implantBodyParts.find(
    (part) => part.id === selectedBodyPart,
  );
  const modificationSlots = getBodyPartModificationSlots(
    selectedBodyPart,
    setup?.implant_slots,
  );
  const selectedModificationSlot =
    modificationSlots.find((slot) => slot.id === selectedModificationSlotId) ||
    null;
  const selectedTattooSlots = tattooSlotsByBodyPart[selectedBodyPart] || [];
  const selectedSkills = skillsForAttribute(
    setup?.physical_skills || [],
    selectedAttribute,
  );
  const pointsSpent = selectedSkills.reduce(
    (sum, skill) => sum + (runtimeSkills[skill.id]?.spent_points || 0),
    0,
  );
  const filledTattooCount = getFilledTattooSlots(
    data,
    selectedTattooSlots.filter(
      (slotKey) => preferenceValue(data, slotKey) !== undefined,
    ),
  ).length;

  const selectBodyPart = (bodyPartId: string) => {
    setSelectedBodyPart(bodyPartId);
    setSelectedModificationSlotId(null);
  };

  const adjustAttribute = (attributeId: string, delta: number) => {
    setSelectedAttribute(attributeId);
    act('adjust_character_attribute', {
      attribute_id: attributeId,
      delta,
    });
  };

  const adjustPerk = (skillId: string, perkIndex: number, delta: number) =>
    act('adjust_character_perk', {
      skill: skillId,
      perk_index: perkIndex,
      delta,
    });

  const adjustSkillLevel = (skillId: string, delta: number) =>
    act('adjust_character_skill_level', {
      skill: skillId,
      delta,
    });

  return (
    <div className="CharacterSetup__layout CharacterSetup__layout--biometrics">
      <CyberPanel title="01. Атрибуты и развитие" scrollable>
        <CyberSectionHeader>
          Характеристики
          <span>Очки <b>{levelPoints}</b></span>
        </CyberSectionHeader>
        {attributeOrder.map((attributeId) => {
          const attribute = attributeDefs[attributeId];
          const runtimeAttribute = runtimeAttributes[attributeId];
          const attributeValue = runtimeAttribute?.value || 5;
          const spentPhysicalPoints = skillsForAttribute(
            setup?.physical_skills || [],
            attributeId,
          ).reduce(
            (sum, skill) => sum + (runtimeSkills[skill.id]?.spent_points || 0),
            0,
          );
          return (
            <div
              key={attributeId}
              className={
                selectedAttribute === attributeId
                  ? 'CharacterSetup__attribute active'
                  : 'CharacterSetup__attribute'
              }
            >
              <CyberPointControl
                showScale
                selected={selectedAttribute === attributeId}
                onSelect={() => setSelectedAttribute(attributeId)}
                disabled={!runtimeAttribute?.editable}
                label={attribute?.name || attributeId}
                max={runtimeAttribute?.max}
                min={runtimeAttribute?.min}
                minusDisabled={spentPhysicalPoints >= attributeValue}
                plusDisabled={levelPoints <= 0}
                reason={runtimeAttribute?.disabled_reason}
                value={attributeValue}
                onMinus={() => adjustAttribute(attributeId, -1)}
                onPlus={() => adjustAttribute(attributeId, 1)}
              />
            </div>
          );
        })}

        <CyberSectionHeader>
          {attributeDefs[selectedAttribute]?.name || selectedAttribute}
          <span>
            Вложено <b>{pointsSpent} / {runtimeAttributes[selectedAttribute]?.value || 5}</b>
          </span>
        </CyberSectionHeader>
        <SkillTree
          className="SkillTree--physical"
          compact
          runtimeSkills={runtimeSkills}
          skills={selectedSkills}
          onAdjustPerk={adjustPerk}
        />
        <div className="CharacterSetup__perkHint">
          <span><b>ЛКМ</b> повысить</span>
          <span><b>ПКМ</b> вернуть очко</span>
        </div>
      </CyberPanel>

      <CyberPanel
        className="CharacterSetup__centerPanel CharacterSetup__biometricsPanel"
        title="02. Аугментации и импланты"
      >
        <div className="CharacterSetup__implantFixed">
          {!!data.cp13_test_catalog && <TrialCatalogNote />}
          <ImplantMetrics metrics={metrics} gauges />
          <CharacterPaperdollHub
            compact
            previewImage={data.character_preview_icon}
            previewId={data.character_preview_view}
            {...getCharacterPreviewScale(data, serverData)}
            selectedSlot={selectedBodyPart}
            slots={toImplantBodyPartSlots(setup?.implant_slots)}
            onSelectSlot={selectBodyPart}
          />
        </div>
        <div className="CharacterSetup__implantScroll">
          <CyberSectionHeader>
            {selectedImplantBodyPart?.label}
            <span>{selectedModificationSlot?.label || 'Выбор слота'}</span>
          </CyberSectionHeader>
          <div className="CharacterSetup__implantSlotGrid">
            {modificationSlots.map((slot) => (
              <SlotButton
                key={slot.id}
                icon={slot.icon}
                label={slot.label}
                selected={selectedModificationSlotId === slot.id}
                state={
                  slot.kind === 'tattoo' ? `${filledTattooCount}/2` : slot.state
                }
                onClick={() => setSelectedModificationSlotId(slot.id)}
              />
            ))}
          </div>
          {selectedModificationSlot?.kind === 'tattoo' ? (
            <TattooPreferenceList selectedBodyPart={selectedBodyPart} />
          ) : (
            <BodyModificationList
              key={selectedModificationSlotId}
              selectedBodyPart={selectedBodyPart}
              selectedSlot={selectedModificationSlot}
              slots={setup?.implant_slots}
            />
          )}
        </div>
      </CyberPanel>

      <CyberPanel title="03. Навыки и профессии" scrollable>
        <CyberSectionHeader>
          Профессиональные навыки
          <span>Очки <b>{professionalSkillPoints}</b></span>
        </CyberSectionHeader>
        <SkillTree
          className="SkillTree--professional"
          compact
          runtimeSkills={runtimeSkills}
          skills={setup?.professional_skills || []}
          onAdjustPerk={adjustPerk}
        />
        <CyberSectionHeader>
          Боевые навыки
          <span>Очки <b>{weaponSkillPoints}</b></span>
        </CyberSectionHeader>
        <SkillTree
          className="SkillTree--combat"
          compact
          runtimeSkills={runtimeSkills}
          skills={setup?.weapon_skills || []}
          onAdjustSkillLevel={adjustSkillLevel}
        />
      </CyberPanel>
    </div>
  );
}
