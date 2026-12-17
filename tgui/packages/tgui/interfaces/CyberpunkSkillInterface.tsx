import { useMemo, useState } from 'react';
import { Button, Icon, NoticeBox } from 'tgui-core/components';
import { classes, type BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CutButton } from './common/CyberpunkControls';
import { CyberPointControl } from './PreferencesMenu/CharacterSetup/components/CyberInput';
import {
  CyberPanel,
  CyberSectionHeader,
} from './PreferencesMenu/CharacterSetup/components/CyberPanel';
import { ImplantMetrics } from './PreferencesMenu/CharacterSetup/components/ImplantMetrics';
import { SkillTree } from './PreferencesMenu/CharacterSetup/components/SkillTree';
import { attributeOrder } from './PreferencesMenu/CharacterSetup/helpers';
import type {
  CharacterSetupImplantMetrics,
  CharacterSetupRuntimeSkill,
  CharacterSetupSkill,
} from './PreferencesMenu/types';

type NeuralChip = {
  name: string;
  ref: string;
  shard?: BooleanLike;
  selected?: BooleanLike;
};

type InstalledImplant = {
  ref: string;
  name: string;
  description: string;
  slot: string;
  bodyPart: string;
  tier: number;
  corp: string;
  chromity: number;
  activeOverheat: number;
  damage: number;
  maxHealth: number;
  functional: BooleanLike;
  toggleable: BooleanLike;
  canOpenDeck?: BooleanLike;
  actionLabel?: string;
  paired?: BooleanLike;
  sharedAction?: BooleanLike;
  sharedLoad?: BooleanLike;
  energyCost?: number;
  powerSwitch?: BooleanLike;
  powerOff?: BooleanLike;
  active: BooleanLike;
  isNeuralInterface: BooleanLike;
};

type SkillInterfaceData = {
  userName: string;
  hasNeuralInterface: BooleanLike;
  diagnosticAccess: BooleanLike;
  accessGranted: BooleanLike;
  accessCard?: string;
  memoryKeys: number;
  canWriteCryptoKey?: BooleanLike;
  cryptoKeyTarget?: string;
  levelPoints: number;
  demonModifiers?: {
    id: string;
    name: string;
    amount: number;
    seconds: number;
    value: number;
  }[];
  hasAllocationDraft: BooleanLike;
  canConfirmAllocation: BooleanLike;
  skillPoints: number;
  professionalSkillPoints: number;
  weaponSkillPoints: number;
  unconvertedExperience: number;
  generalExperienceMax?: number;
  attributes?: Record<
    string,
    {
      value: number;
      min: number;
      max: number;
      effective_value?: number;
      genetic_modifier?: number;
      genetic_seconds?: number;
      effective_max?: number;
      super_threshold: number;
      editable: BooleanLike;
      disabled_reason?: string;
    }
  >;
  skillCatalog?: CharacterSetupSkill[];
  runtimeSkills: Record<string, CharacterSetupRuntimeSkill>;
  neuralChips: NeuralChip[];
  chipCapacity: number;
  implants: InstalledImplant[];
  implantMetrics?: CharacterSetupImplantMetrics;
};

const networkOsSlot = 'network_os_device';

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
      'neural_implant',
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

const slotLabels: Record<string, { label: string; icon: string }> = {
  neural_implant: { label: 'Нейроинтерфейс', icon: 'brain' },
  os_device: { label: 'ОС', icon: 'microchip' },
  [networkOsSlot]: { label: 'Сетевая ОС', icon: 'network-wired' },
  os_memory_device: { label: 'Память деки', icon: 'memory' },
  brain: { label: 'Мозг', icon: 'brain' },
  eye_sight: { label: 'Глаза', icon: 'eye' },
  ears: { label: 'Уши', icon: 'ear-listen' },
  tongue: { label: 'Рот', icon: 'comment' },
  eyelid_device: { label: 'Веки / HUD', icon: 'eye' },
  neck_device: { label: 'Шея', icon: 'link' },
  spine: { label: 'Позвоночник', icon: 'staff-snake' },
  heart: { label: 'Сердце', icon: 'heart-pulse' },
  lungs: { label: 'Легкие', icon: 'lungs' },
  stomach: { label: 'Желудок', icon: 'jar' },
  liver: { label: 'Печень', icon: 'flask' },
  belly_device: { label: 'Живот', icon: 'circle-dot' },
  chest_device: { label: 'Грудь', icon: 'vest' },
  l_arm_device: { label: 'Левая рука', icon: 'hand' },
  r_arm_device: { label: 'Правая рука', icon: 'hand' },
  l_leg_device: { label: 'Левая нога', icon: 'shoe-prints' },
  r_leg_device: { label: 'Правая нога', icon: 'shoe-prints' },
};

const attributeNames: Record<string, string> = {
  strength: 'Сила',
  dexterity: 'Ловкость',
  perception: 'Восприятие',
  intelligence: 'Интеллект',
  spirit: 'Дух',
  charisma: 'Харизма',
};

function toImplantBodyPartSlots(implants: InstalledImplant[]) {
  const validImplants = (implants || []).filter(Boolean);
  return implantBodyParts.map((bodyPart) => {
    const bodyPartImplants = validImplants.filter(
      (implant) => implant.bodyPart === bodyPart.id,
    );
    const activeCount = bodyPartImplants.filter((implant) => implant.active).length;
    const toggleableCount = bodyPartImplants.filter(
      (implant) => implant.toggleable,
    ).length;

    return {
      id: bodyPart.id,
      icon: bodyPart.icon,
      label: bodyPart.label,
      state: `${bodyPartImplants.length}/${Math.max(bodyPart.slotIds.length, 1)}`,
      warning: bodyPartImplants.length
        ? `Активных: ${activeCount}. Переключаемых: ${toggleableCount}.`
        : 'В этой зоне нет установленных имплантов.',
    };
  });
}

function getBodyPartSlots(bodyPartId: string, implants: InstalledImplant[]) {
  const bodyPart = implantBodyParts.find((part) => part.id === bodyPartId);
  const validImplants = (implants || []).filter(Boolean);
  return (bodyPart?.slotIds || []).map((slotId) => {
    const slotImplants = validImplants.filter((implant) => implant.slot === slotId);
    const activeCount = slotImplants.filter((implant) => implant.active).length;
    const label = slotLabels[slotId]?.label || slotId;
    return {
      id: slotId,
      label,
      icon: slotLabels[slotId]?.icon || bodyPart?.icon || 'microchip',
      implants: slotImplants,
      state: slotImplants.length
        ? `${activeCount}/${slotImplants.length}`
        : slotId === 'neural_implant'
          ? '0/1'
          : '0/1',
    };
  });
}

function ImplantCard(props: {
  implant: InstalledImplant;
  canToggle: boolean;
  onToggle: (implant: InstalledImplant) => void;
  onSwitchPower: (implant: InstalledImplant) => void;
}) {
  const { implant } = props;
  const { act, data } = useBackend<SkillInterfaceData>();
  return (
    <div
      className={classes([
        'SkillInterface__implantCard',
        implant.active && 'active',
        implant.isNeuralInterface && 'neural',
      ])}
    >
      <div className="SkillInterface__implantInfo">
        <b>{implant.name}</b>
        <span>{implant.description}</span>
        <small>
          Слот: {slotLabels[implant.slot]?.label || implant.slot} / T
          {implant.tier || 1} / {implant.corp || 'independent'}
          {!!implant.paired &&
            (implant.sharedLoad ? ' · Пара −50% энергии' : ' · Пара без синхронизации')}
        </small>
        <small>
          Хром: {implant.chromity || 0}
          {!!implant.activeOverheat && `, активный перегрев: ${implant.activeOverheat}`}
          {` / Урон: ${implant.damage || 0}/${implant.maxHealth || 0}`}
        </small>
      </div>
      <div className="StyleGuide SkillInterface__implantActions">
        {implant.isNeuralInterface ? (
          <span className="SkillInterface__implantBadge">
            Разъёмы {data.neuralChips?.length || 0} / {data.chipCapacity}
          </span>
        ) : (
          <>
            {implant.slot === networkOsSlot && (
              <CutButton
                icon="network-wired"
                disabled={!props.canToggle || !implant.canOpenDeck}
                tooltip={
                  !props.canToggle
                    ? 'Требуется нейроинтерфейс'
                    : !implant.canOpenDeck
                      ? 'Сетевая ОС не отвечает'
                      : implant.name
                }
                onClick={() => act('open_cyberdeck', { ref: implant.ref })}
              >
                Открыть деку
              </CutButton>
            )}
            {!!implant.toggleable && implant.slot !== networkOsSlot && (
              <Button
                icon={implant.active ? 'toggle-on' : 'toggle-off'}
                color={implant.active ? 'good' : undefined}
                disabled={!props.canToggle || !implant.functional}
                onClick={() => props.onToggle(implant)}
              >
                {implant.actionLabel || (implant.active ? 'Выключить' : 'Включить')}
                {!!implant.energyCost && !implant.active && ` · ${implant.energyCost} эн.`}
              </Button>
            )}
            {!!implant.sharedAction && (
              <span className="SkillInterface__implantBadge">Общее действие</span>
            )}
            {!!implant.powerSwitch && (
              <Button
                icon="power-off"
                disabled={!props.canToggle}
                selected={!implant.powerOff}
                onClick={() => props.onSwitchPower(implant)}
              >
                {implant.powerOff ? 'Подать питание' : 'Отключить питание'}
              </Button>
            )}
          </>
        )}
      </div>
      {!!implant.isNeuralInterface && !!data.neuralChips?.length && (
        <div className="StyleGuide SkillInterface__chipList">
          {data.neuralChips.map((chip) => (
            <div
              key={chip.ref}
              className={classes([
                'SkillInterface__chipRow',
                chip.selected && 'active',
              ])}
            >
              <span title={chip.name}>{chip.name}</span>
              {!!chip.shard && (
                <CutButton
                  icon={chip.selected ? 'save' : 'plug'}
                  disabled={!props.canToggle}
                  onClick={() =>
                    act(chip.selected ? 'write_shard' : 'select_shard', {
                      ref: chip.ref,
                    })
                  }
                >
                  {chip.selected ? 'Записать данные' : 'Выбрать'}
                </CutButton>
              )}
              <CutButton
                icon="eject"
                disabled={!props.canToggle}
                onClick={() => act('remove_skillchip', { ref: chip.ref })}
              >
                Извлечь
              </CutButton>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

export const CyberpunkSkillInterface = () => {
  const { act, data } = useBackend<SkillInterfaceData>();
  const { accessGranted, diagnosticAccess, hasNeuralInterface } = data;
  const implants = Array.isArray(data.implants)
    ? data.implants.filter(Boolean)
    : [];
  const portsFull = (data.neuralChips?.length || 0) >= data.chipCapacity;
  const { skillCatalog, runtimeSkills } = data;
  const runtimeAttributes = data.attributes || {};
  const [selectedAttribute, setSelectedAttribute] = useState('strength');
  const skillsByKind = useMemo(() => {
    const catalog = Array.isArray(skillCatalog) ? skillCatalog : [];
    return {
      physical: catalog.filter((skill) => skill.kind === 'physical'),
      professional: catalog.filter((skill) => skill.kind === 'professional'),
      weapon: catalog.filter((skill) => skill.kind === 'weapon'),
    };
  }, [skillCatalog]);
  const investedByAttribute: Record<string, number> = {};
  for (const skill of skillsByKind.physical) {
    investedByAttribute[skill.attribute_id] =
      (investedByAttribute[skill.attribute_id] ?? 0) +
      (runtimeSkills?.[skill.id]?.spent_points ?? 0);
  }
  const canToggleImplants = !!hasNeuralInterface;
  const metrics = data.implantMetrics;
  const generalExperienceMax = data.generalExperienceMax || 100;
  const generalExperienceProgress = Math.min(
    100,
    Math.round(
      ((data.unconvertedExperience || 0) / Math.max(generalExperienceMax, 1)) *
        100,
    ),
  );

  const adjustPerk = (skillId: string, perkIndex: number, delta: number) =>
    act('adjust_perk', {
      skill: skillId,
      perkIndex,
      delta,
    });
  const adjustSkillLevel = (skillId: string, delta: number) =>
    act('adjust_skill_level', {
      skill: skillId,
      delta,
    });
  const adjustAttribute = (attributeId: string, delta: number) =>
    act('adjust_attribute', {
      attributeId,
      delta,
    });
  const convertLevelPoint = () => act('convert_level_points');

  return (
    <Window title="Skill Interface" width={1240} height={840}>
      <Window.Content className="CharacterSetup SkillInterface" scrollable>
        <header className="CharacterSetup__topbar">
          <div className="CharacterSetup__brand">
            <Icon name="eye" />
            <div>
              <b>ИНТЕРФЕЙС НАВЫКОВ</b>
              <span>SPACE STATION 13</span>
            </div>
          </div>
          <div className="SkillInterface__topMetrics">
            <span>Пользователь: {data.userName}</span>
            <span>
              Доступ:{' '}
              {diagnosticAccess
                ? 'диагностический анализ'
                : hasNeuralInterface
                  ? 'нейроинтерфейс'
                  : 'личное развитие'}
            </span>
            <span>Опыт: {Math.round(data.unconvertedExperience || 0)}</span>
            <span>Ключи памяти: {data.memoryKeys || 0}</span>
          </div>
          <div className="SkillInterface__topActions">
            <Button
              icon="microchip"
              disabled={!hasNeuralInterface || portsFull}
              tooltip={portsFull ? 'Все разъёмы заняты' : 'Из активной руки'}
              onClick={() => act('install_skillchip')}
            >
              Вставить чип или щепку
            </Button>
            <Button
              icon="id-card"
              disabled={!hasNeuralInterface || !data.accessCard}
              onClick={() => act('sync_card')}
            >
              Синхронизировать ID
            </Button>
          </div>
          {!!data.demonModifiers?.length && (
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.75rem' }}>
              <b>Демоны</b>
              {data.demonModifiers.map((mod) => (
                <span key={mod.id}>
                  {attributeNames[mod.name.toLowerCase()] || mod.name}{' '}
                  <b style={{ color: mod.amount > 0 ? 'var(--cy-cyan)' : 'var(--cy-red)' }}>
                    {mod.amount > 0 ? '+' : ''}
                    {mod.amount}
                  </b>
                  {' · '}{mod.seconds} с · сейчас {mod.value}
                </span>
              ))}
            </div>
          )}
          <div className="SkillInterface__generalXp">
            <div className="SkillInterface__generalXpLabel">
              <b>Общий опыт · превращается в очки при засыпании</b>
              <span>
                {Math.round(data.unconvertedExperience || 0)}/
                {generalExperienceMax}
              </span>
            </div>
            <div className="SkillInterface__generalXpTrack">
              <span style={{ width: `${generalExperienceProgress}%` }} />
            </div>
          </div>
          {!!data.hasAllocationDraft && (
            <div className="SkillInterface__allocationActions">
              <span>Черновик распределения очков</span>
              <Button icon="undo" onClick={() => act('reset_allocation')}>
                Сбросить
              </Button>
              <Button
                icon="check"
                disabled={!data.canConfirmAllocation}
                onClick={() => act('confirm_allocation')}
              >
                Подтвердить
              </Button>
            </div>
          )}
        </header>

        <main className="CharacterSetup__content">
          {!accessGranted && (
            <NoticeBox danger>
              Для управления имплантами и чипами нужен нейроинтерфейс.
            </NoticeBox>
          )}
          <div className="CharacterSetup__layout SkillInterface__layout">
            <CyberPanel title="A. Атрибуты и развитие" scrollable>
              <CyberSectionHeader>Базовые характеристики</CyberSectionHeader>
              <div className="CharacterSetup__spent">
                <span>Очки характеристик: {data.levelPoints || 0}</span>
                <Button
                  icon="exchange-alt"
                  disabled={!data.canConfirmAllocation || !data.levelPoints}
                  onClick={convertLevelPoint}
                >
                  Обменять на 2 очка профессии
                </Button>
              </div>
              {attributeOrder.map((attributeId) => {
                const runtimeAttribute = runtimeAttributes[attributeId];
                const attributeValue = runtimeAttribute?.value || 5;
                const geneticModifier = runtimeAttribute?.genetic_modifier || 0;
                return (
                  <div
                    key={attributeId}
                    className={
                      selectedAttribute === attributeId
                        ? 'CharacterSetup__attribute active'
                        : 'CharacterSetup__attribute'
                    }
                    onClick={() => setSelectedAttribute(attributeId)}
                  >
                    <CyberPointControl
                      disabled={!runtimeAttribute?.editable}
                      label={attributeNames[attributeId] || attributeId}
                      max={runtimeAttribute?.max}
                      min={runtimeAttribute?.min}
                      plusDisabled={!data.levelPoints}
                      reason={
                        runtimeAttribute?.disabled_reason ||
                        (runtimeAttribute?.effective_value !== undefined &&
                        runtimeAttribute.effective_value !== runtimeAttribute.min
                          ? `Эффективное значение: ${runtimeAttribute.effective_value}`
                          : undefined)
                      }
                      value={attributeValue}
                      onPlus={() => adjustAttribute(attributeId, 1)}
                    />
                    {!!geneticModifier && (
                      <div>
                        {`Генетическая коррекция ${geneticModifier > 0 ? '+' : ''}${geneticModifier} · ${runtimeAttribute?.genetic_seconds} с`}
                      </div>
                    )}
                  </div>
                );
              })}
              <CyberSectionHeader>
                Развитие: {attributeNames[selectedAttribute] || selectedAttribute}
              </CyberSectionHeader>
              <div className="CharacterSetup__spent">
                <span>
                  Вложено:{' '}
                  {investedByAttribute[selectedAttribute] ?? 0}
                </span>
                <span>Лимит: {runtimeAttributes[selectedAttribute]?.value || 0}</span>
              </div>
              <SkillTree
                attributeId={selectedAttribute}
                runtimeSkills={runtimeSkills || {}}
                skills={skillsByKind.physical}
                onAdjustPerk={adjustPerk}
              />
            </CyberPanel>

            <CyberPanel
              className="CharacterSetup__centerPanel CharacterSetup__biometricsPanel"
              title="C. Аугментации и импланты"
            >
              <ImplantMetrics metrics={metrics} />
              <CyberSectionHeader>Установленные импланты</CyberSectionHeader>
              <div className="StyleGuide SkillInterface__implantTools">
                <CutButton
                  icon="key"
                  disabled={!data.canWriteCryptoKey}
                  tooltip={
                    data.cryptoKeyTarget
                      ? `Записать ключ на ${data.cryptoKeyTarget}`
                      : 'Нужна нейропамять и карта/диск/чип в руке'
                  }
                  onClick={() => act('write_crypto_key')}
                >
                  Записать ключ
                </CutButton>
              </div>
              <div className="SkillInterface__implantList">
                {implants.map((implant) => (
                  <ImplantCard
                    key={implant.ref}
                    implant={implant}
                    canToggle={canToggleImplants}
                    onToggle={(target) =>
                      act('toggle_cyberimp', { ref: target.ref })
                    }
                    onSwitchPower={(target) =>
                      act('switch_cyberimp_power', { ref: target.ref })
                    }
                  />
                ))}
                {!implants.length && (
                  <div className="CharacterSetup__localNote">
                    Установленных имплантов не найдено.
                  </div>
                )}
              </div>
            </CyberPanel>

            <CyberPanel title="B. Навыки и профессиональный рост" scrollable>
              <div className="SkillTree__pool">
                <span>Очки профессии за опыт: {data.skillPoints || 0}</span>
              </div>
              <CyberSectionHeader>Профессиональные навыки</CyberSectionHeader>
              <div className="SkillTree__pool">
                <span>Очки профессий: {data.professionalSkillPoints || 0}</span>
              </div>
              <SkillTree
                compact
                runtimeSkills={runtimeSkills || {}}
                skills={skillsByKind.professional}
                onAdjustPerk={adjustPerk}
              />
              <CyberSectionHeader>Боевые / оружейные навыки</CyberSectionHeader>
              <div className="SkillTree__pool">
                <span>Остаток стартовых очков боя: {data.weaponSkillPoints || 0}</span>
              </div>
              <SkillTree
                compact
                className="SkillTree--weapon"
                allowRefund={false}
                runtimeSkills={runtimeSkills || {}}
                skills={skillsByKind.weapon}
                onAdjustPerk={adjustPerk}
                onAdjustSkillLevel={adjustSkillLevel}
              />
            </CyberPanel>
          </div>
        </main>
      </Window.Content>
    </Window>
  );
};
