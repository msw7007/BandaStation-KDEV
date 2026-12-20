import { useState } from 'react';
import type { ReactNode } from 'react';

import { Icon } from 'tgui-core/components';

import { useBackend } from '../backend';
import { NtosWindow, Window } from '../layouts';
import { NetworkHeader, NetworkMeter } from './common/CyberNetwork';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { CyberpunkDropdown } from './common/CyberpunkDropdown';
import { CyberPanel, CyberSectionHeader } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type Plane = 'network' | 'physical';
type Mode = Plane | 'both';
const modeNames = { network: 'Сеть', physical: 'ИРЛ', both: 'Оба режима' } as const;

type Demon = {
  mode: Mode;
  physical_profile?: Demon;
  index: number;
  name: string;
  description: string;
  effect: string;
  power: number;
  cast_time: number;
  physical_range: number;
  network_range: number;
  duration: number;
  activation_delay: number;
  frequency: number;
  stamina_cost: number;
  target_attribute: string;
  target_skill: string;
  affects_attribute: boolean;
  blocking_keys: string[];
  missing_keys: number;
  specials: string[];
  memory: number;
  manufacturer: string;
  net_data_cost: number;
  psychic_damage: number;
  cooldown: number;
  prebuilt: boolean;
};

type Choice = {
  id: string;
  name: string;
};

type Special = Choice & {
  memory: number;
  percent: number;
};

type Effect = Choice & {
  physical?: Effect;
  contact?: boolean;
  dash?: boolean;
  base_memory: number;
  base_data: number;
  network_only: boolean;
  power_mode: 'stat' | 'signed' | 'positive' | 'none';
  time_mode: 'required' | 'periodic' | 'none';
  allowed: string[];
  cooldown: number;
};

type Storage = {
  ref?: string;
  protected_library?: boolean;
  present: boolean;
  name: string;
  used_memory: number;
  memory_capacity: number;
  free_memory: number;
  cooldown?: number;
  net_data?: number;
  cryptokeys?: number;
  memory_writer?: boolean;
  demons: Demon[];
};

type CyberDemonCompilerData = {
  practice?: boolean;
  commission?: number;
  balance?: number;
  last_build?: Demon;
  net_data: number;
  compile_discount?: number;
  effects: Effect[];
  specials: Special[];
  manufacturers: string[];
  attributes: Choice[];
  skills: Choice[];
  blocking_key_choices: Choice[];
  deck: Storage;
  disk: Storage;
  terminal: Storage;
  limits: {
    max_specials: number;
    max_custom_memory: number;
    disk_memory: number;
  };
};

const specialHints: Record<string, string> = {
  mass: 'До четырёх соседних целей в одной клетке от основной.',
  jump: 'Два перехода между целями в пределах трёх клеток.',
  spread: 'Один переход к случайной цели в пределах трёх клеток.',
  repeat: 'Ещё два применения по исходной цели.',
  stealth: 'Скрывает сигнал при запуске и уменьшает урон мозгу на единицу.',
  emp_light: 'Слабый импульс в радиусе двух клеток. Задевает всех в зоне.',
  emp_heavy: 'Сильный импульс в центре, слабый до трёх клеток. Задевает всех в зоне.',
};

const conflictingSpecial: Record<string, string> = {
  jump: 'spread',
  spread: 'jump',
  emp_light: 'emp_heavy',
  emp_heavy: 'emp_light',
};

const attributeLabels: Record<string, string> = {
  strength: 'Сила',
  dexterity: 'Ловкость',
  perception: 'Восприятие',
  intelligence: 'Интеллект',
  spirit: 'Дух',
  charisma: 'Харизма',
};

// One program identity, with the name of the effect that will actually fire.
const effectNames: Record<string, [string, string]> = {
  damage: ['Пробой', 'Нейроудар'],
  burn: ['Перегрев', 'Жар'],
  stamina: ['Перерасход', 'Истощение'],
  stim: ['Экономия', 'Стимуляция'],
  blind: ['Помехи', 'Ослепление'],
  deaf: ['Белый шум', 'Глухота'],
  silence: ['Радиомолчание', 'Немота'],
  block_demons: ['Блокировка демонов', 'Блокировка имплантов'],
  engram_stun: ['Душелов', 'Подавление энграммы'],
  wall: ['Стена', 'Засов'],
  movement: ['Скачок', 'Рывок'],
  vanish: ['Исчезновение', 'Сокрытие'],
  protection: ['Ремонт ЛЬДА', 'Личная защита'],
  move_speed: ['Скорость аватара', 'Скорость тела'],
  interaction_speed: ['Подготовка демонов', 'Ловкость рук'],
  scan: ['Сканирование', 'Диагностика'],
};

function effectName(choice: Choice, mode: Mode) {
  const names = effectNames[choice.id];
  if (!names) return choice.name;
  return mode === 'both' ? names.join(' / ') : names[mode === 'physical' ? 1 : 0];
}

const effectHints: Record<string, [string, string]> = {
  damage: ['Разрушает стены, истощает ЛЁД и ранит Аналогов.', 'Наносит нейроудар по мозгу.'],
  burn: ['Перегревает импланты, истощает ЛЁД узла и ранит Аналогов.', 'Жар вызывает ожоги.'],
  stamina: ['Увеличивает затраты выносливости на запуск демонов.', 'Отнимает выносливость.'],
  stim: ['Снижает расход выносливости на запуск демонов.', 'Восстанавливает выносливость.'],
  overheat_delta: ['Охлаждает импланты и снижает новый перегрев на 5 секунд.', 'Охлаждает импланты.'],
  blind: ['Сужает обзор аватара.', 'Временно ослепляет.'],
  deaf: ['Заглушает входящую речь в Сети.', 'Временно подавляет слух.'],
  silence: ['Блокирует исходящую речь в Сети.', 'Временно лишает голоса.'],
  block_demons: ['Запрещает запуск демонов.', 'Блокирует активные импланты и встроенную деку.'],
  emp: ['Отключает оборудование на 10 секунд.', 'Сильный ЭМИ по цели.'],
  engram_stun: ['Обездвиживает энграмму.', 'Подавляет энграмму в чипе и возвращает тело носителю.'],
  wall: ['Возводит сетевую стену. При 100% проход закрыт.', 'Закрывает электронную дверь и опускает засовы.'],
  movement: ['Переносит аватар в свободную точку.', 'Рывок до 4 клеток. Препятствия остановят вас.'],
  vanish: ['Скрывает проекцию. Тело остаётся видимым.', 'Делает тело полупрозрачным и создаёт помехи на камерах.'],
  protection: ['Восстанавливает резерв ЛЬДА узла или устройства.', 'Восстанавливает личный ЛЁД. Пробитый ЛЁД нужно перезапустить.'],
  attribute: ['Временно меняет характеристику сознания.', 'Временно меняет характеристику через нейроинтерфейс.'],
  skill: ['Временно меняет навык сознания.', 'Временно меняет навык через нейроинтерфейс.'],
  move_speed: ['Меняет скорость перемещения аватара.', 'Меняет скорость движения тела.'],
  interaction_speed: ['Меняет скорость подготовки демонов.', 'Меняет скорость работы с предметами.'],
  buff: ['Усиливает показатель и охлаждает импланты.', 'Усиливает показатель и восстанавливает выносливость.'],
  debuff: ['Ослабляет показатель и нагревает импланты.', 'Ослабляет показатель и расходует выносливость.'],
  scan: ['Сканирует профиль и ЛЁД за 3 секунды.', 'Диагностика имплантов и перегрева за 3 секунды.'],
  cryptokey: ['Копирует ключи пробитого узла или устройства.', 'Копирует ключ при контакте с устройством с пробитым ЛЬДОМ.'],
  plant_memory: ['Одна ложная запись через пробитый ЛЁД.', 'До 30 секунд на запись. Оставайтесь рядом. ЛЁД должен быть пробит.'],
  erase_memory: ['Удаление одной записи через пробитый ЛЁД.', 'До 30 секунд на удаление. Оставайтесь рядом. ЛЁД должен быть пробит.'],
};

function ruleFor(effect: Effect, plane: Plane): Effect {
  return plane === 'physical' && effect.physical
    ? { ...effect, ...effect.physical }
    : effect;
}

function initialProfile(rule: Effect, attribute: string, skill: string, source?: Demon) {
  const magnitude = rule.id === 'wall' ? 100 : ['attribute', 'skill'].includes(rule.id) ? 1 : 10;
  return {
    magnitude: Math.abs(source?.power ?? 0) || magnitude,
    negative: (source?.power ?? 0) < 0,
    useAttribute: !!source?.affects_attribute,
    staminaCost: source?.stamina_cost ?? 10,
    seconds: source?.duration || (rule.time_mode === 'required' ? 5 : 0),
    rate: source?.frequency || 1,
    activationDelay: source?.activation_delay ?? 0,
    castTime: source?.cast_time ?? 2,
    physicalRange: source?.physical_range || 6,
    networkRange: source?.network_range || 12,
    targetAttribute: source?.target_attribute || attribute,
    targetSkill: source?.target_skill || skill,
  };
}

type Profile = ReturnType<typeof initialProfile>;

function prepareProfile(rule: Effect, settings: Profile, modifiers: Special[]) {
  const signed = ['stat', 'signed'].includes(rule.power_mode);
  const power = rule.power_mode === 'none' ? 0
    : (signed && settings.negative ? -1 : 1) * settings.magnitude;
  const duration = rule.time_mode === 'none' ? 0 : settings.seconds;
  const periodic = rule.time_mode === 'periodic';
  const frequency = periodic && duration > 0 ? settings.rate : 1;
  const count = periodic ? Math.min(120, Math.max(1, duration * frequency)) : 1;
  const nearRange = rule.dash ? 4 : rule.network_only ? 1 : settings.physicalRange;
  const farRange = rule.dash || rule.contact ? nearRange : Math.max(nearRange, settings.networkRange);
  const quote = quoteDesign(rule, modifiers, Math.abs(power), duration, count,
    nearRange, farRange, settings.castTime + settings.activationDelay, settings.staminaCost);
  return {
    count, quote,
    params: {
      power, duration, frequency,
      physical_range: nearRange,
      network_range: farRange,
      activation_delay: settings.activationDelay,
      cast_time: settings.castTime,
      stamina_cost: settings.staminaCost,
      target_attribute: settings.targetAttribute,
      target_skill: settings.targetSkill,
      affects_attribute: rule.id === 'attribute' ||
        (['buff', 'debuff'].includes(rule.id) && settings.useAttribute),
    },
  };
}

const clampNumber = (value: string, min: number, max: number, fallback: number) => {
  const parsed = Number.parseFloat(value);
  if (Number.isNaN(parsed)) {
    return fallback;
  }
  return Math.max(min, Math.min(max, parsed));
};

const choiceNameById = (choices: Choice[] | undefined, id: string) =>
  choices?.find((choice) => choice.id === id)?.name || choices?.[0]?.name || '';

// Mirror /datum/cyberspace_demon/custom/calculate_price using the server's tariffs.
// The server calculates the actual debit independently from the normalized design.
function quoteDesign(
  rule: Effect,
  modifiers: Special[],
  strength: number,
  duration: number,
  pulses: number,
  physicalRange: number,
  networkRange: number,
  seconds: number,
  stamina: number,
) {
  let memory = rule.base_memory;
  let cost = rule.base_data;
  let points = 0;
  switch (rule.id) {
    case 'attribute':
    case 'skill':
      points = strength;
      break;
    case 'buff':
    case 'debuff':
      points = Math.max(1, Math.floor(strength / 10));
      cost += Math.floor((strength - 1) / 20);
      break;
    case 'move_speed':
    case 'interaction_speed':
      points = Math.ceil(strength / 10);
      break;
    case 'wall': {
      const sections = Math.floor(Math.max(0, strength - 1) / 25);
      memory += sections;
      cost += sections;
      break;
    }
    default: {
      if (strength) {
        const total = strength * pulses;
        memory += Math.floor((strength - 1) / 20) + Math.ceil((total - strength) / 100);
        cost += Math.ceil(Math.max(0, total - 10) / 20) + Math.floor(total / 500);
      }
    }
  }
  if (points) {
    memory += Math.floor(points / 2);
    cost += Math.floor(((points * points - 1) * 2) / 5);
  }
  if (rule.time_mode === 'required') {
    const extraTime = Math.max(0, duration - 5);
    memory += Math.ceil(extraTime / 30);
    cost += Math.ceil(extraTime / 3);
  }
  const extraRange = Math.max(0, physicalRange - 6) + Math.max(0, networkRange - 12);
  memory += Math.ceil(extraRange / 10);
  cost += Math.ceil(extraRange / 3);
  let multiplier = 1;
  for (const modifier of modifiers) {
    memory += modifier.memory;
    multiplier *= modifier.percent;
  }
  cost = Math.ceil((cost * multiplier) / 100 ** modifiers.length);
  const staminaFee = 5 * Math.max(0, 10 - stamina);
  cost = Math.ceil((cost * (100 + staminaFee)) / 100);
  const timeFee = seconds < 2 ? (2 - seconds) * 10 : Math.max(-40, (2 - seconds) * 5);
  const basePrice = Math.ceil((cost * (100 + timeFee)) / 100);
  return { memory, basePrice, staminaFee, timeFee };
}

export const CyberDemonCompiler = () => {
  const { data } = useBackend<CyberDemonCompilerData>();
  if (data.practice || data.terminal?.present) {
    return <DemonWorkshop />;
  }
  const deck = data.deck?.present;
  const title = deck ? 'Кибердека' : 'Щепка';
  return (
    <Window title={title} width={560} height={590}>
      <Window.Content fitted className="CyberpunkPanel StyleGuide CyberNet">
        <NetworkHeader
          icon={deck ? 'microchip' : 'sd-card'}
          title={deck ? data.deck.name : data.disk.name}
          subtitle="Хранилище программ"
        >
          <strong><Icon name="database" /> Сетевые данные · {data.net_data || 0}</strong>
        </NetworkHeader>
        <div className="CyberNet__workspace CyberNet__trace">
          <Library maxMemory={data.limits.max_custom_memory} />
        </div>
      </Window.Content>
    </Window>
  );
};

const DemonWorkshop = () => {
  const { act, data } = useBackend<CyberDemonCompilerData>();
  const firstEffect = data.effects?.[0]?.id || 'burn';
  const firstAttribute = data.attributes?.[0]?.id || 'strength';
  const firstSkill = data.skills?.[0]?.id || '/datum/skill/physical/intelligence/hacking';
  const [name, setName] = useState('Новый демон');
  const [effect, setEffect] = useState(firstEffect);
  const [mode, setMode] = useState<Mode>('network');
  const [plane, setPlane] = useState<Plane>('network');
  const makeProfiles = (base: Effect, source?: Demon) => ({
    network: initialProfile(base, firstAttribute, firstSkill, source?.mode === 'physical' ? undefined : source),
    physical: initialProfile(ruleFor(base, 'physical'), firstAttribute, firstSkill,
      source?.physical_profile || (source?.mode === 'network' ? undefined : source)),
  });
  const [profiles, setProfiles] = useState(() => makeProfiles(data.effects?.[0] || ({ id: firstEffect } as Effect)));
  const current = profiles[plane];
  const edit = (values: Partial<Profile>) =>
    setProfiles((prev) => ({ ...prev, [plane]: { ...prev[plane], ...values } }));
  const { magnitude, negative, useAttribute, staminaCost, activationDelay, castTime, targetAttribute, targetSkill } = current;
  const [blockingKeys, setBlockingKeys] = useState<string[]>([]);
  const [manufacturer, setManufacturer] = useState('Independent');
  const [showKeys, setShowKeys] = useState(false);
  const [specials, setSpecials] = useState<string[]>([]);

  const maxSpecials = data.limits?.max_specials || 2;
  const manufacturerOptions = data.manufacturers?.length ? data.manufacturers : ['Independent'];
  const effects = (data.effects || []).map((choice) => ({
    id: choice.id,
    name: effectName(choice, mode),
  }));
  const base = data.effects?.find((item) => item.id === effect);
  if (!base) return null;
  const physical = plane === 'physical';
  const rule = ruleFor(base, plane);
  const stat = rule?.power_mode === 'stat';
  const combined = effect === 'buff' || effect === 'debuff';
  const attribute = effect === 'attribute' || (combined && useAttribute);
  const skill = effect === 'skill' || (combined && !useAttribute);
  const signed = stat || rule?.power_mode === 'signed';
  const hasPower = rule?.power_mode !== 'none';
  const periodic = rule.time_mode === 'periodic';
  const selectEffect = (id: string) => {
    const next = data.effects.find((option) => option.id === id);
    if (!next) return;
    setEffect(id);
    setProfiles(makeProfiles(next));
    setSpecials((previous) => previous.filter((item) => next.allowed.includes(item)));
  };
  const maxMemory = data.limits?.max_custom_memory || 12;
  const discount = data.compile_discount || 0;
  const modifiers = data.specials.filter((entry) => specials.includes(entry.id));
  const network = prepareProfile(base, profiles.network, modifiers);
  const local = prepareProfile(ruleFor(base, 'physical'), profiles.physical, modifiers);
  const active = physical ? local : network;
  const { power, duration, frequency, physical_range: nearRange, network_range: farRange } = active.params;
  const { count, quote: { timeFee, staminaFee } } = active;
  const dual = mode === 'both';
  const memory = dual ? Math.max(network.quote.memory, local.quote.memory) + 1 : active.quote.memory;
  const price = dual ? Math.ceil(Math.max(network.quote.basePrice, local.quote.basePrice) * 1.25) : active.quote.basePrice;
  const netDataCost = Math.max(1, Math.floor((price * (100 - discount)) / 100));
  const overCustomLimit = memory > maxMemory;
  const insufficientData = !data.practice && netDataCost > (data.net_data || 0);
  const blocked = overCustomLimit || insufficientData || !!data.terminal?.cooldown;

  const toggleSpecial = (id: string) => {
    if (!rule?.allowed.includes(id) || specials.includes(conflictingSpecial[id])) return;
    if (specials.includes(id)) {
      setSpecials(specials.filter((special) => special !== id));
      return;
    }
    if (specials.length < maxSpecials) {
      setSpecials([...specials, id]);
    }
  };

  const canEdit = (demon: Demon) =>
    !demon.missing_keys && data.effects.some((item) => item.id === demon.effect);

  const loadTemplate = (demon: Demon) => {
    if (!canEdit(demon)) return;
    const template = data.effects.find((item) => item.id === demon.effect)!;
    setName(data.practice ? demon.name : (`${demon.name} · копия`).slice(0, 32));
    setEffect(demon.effect);
    setMode(demon.mode || 'both');
    setPlane(demon.mode === 'physical' ? 'physical' : 'network');
    setProfiles(makeProfiles(template, demon));
    setBlockingKeys(demon.blocking_keys || []);
    setManufacturer(demon.manufacturer || 'Independent');
    setSpecials(demon.specials.filter((item) => template.allowed.includes(item)));
  };

  const compileCustom = (target: 'disk' | 'terminal') =>
    act('compile_custom', {
      target,
      ...(target === 'disk' ? { disk_ref: data.disk?.ref } : {}),
      name,
      effect,
      mode,
      ...(mode === 'physical' ? local.params : network.params),
      physical_profile: dual ? local.params : undefined,
      blocking_keys: blockingKeys,
      manufacturer,
      specials,
    });

  const availableSpecials = data.specials.filter((item) => rule.allowed.includes(item.id));
  const keys = data.blocking_key_choices || [];
  const compiler = data.terminal;
  const Frame = data.practice || data.commission ? Window : NtosWindow;
  const latest = data.last_build;
  return (
    <Frame title="Компилятор демонов" width={1180} height={760}>
      <Frame.Content fitted className="CyberpunkPanel StyleGuide CyberNet">
        <NetworkHeader icon="microchip" title="Сборка демона" subtitle={compiler?.name || 'Компилятор'}>
          {!!compiler?.cooldown && <strong className="CyberNet__danger">Перезарядка · {compiler.cooldown} с</strong>}
          {!data.practice && data.disk?.present && (
            <CutButton icon="eject" onClick={() => act('PC_Eject_Disk', { name: 'Eject Disk' })}>
              Извлечь щепку
            </CutButton>
          )}
          {data.practice ? <strong>Тестовая сборка · Без списания данных</strong> : <strong><Icon name="database" /> Сетевые данные · {data.net_data || 0}</strong>}
        </NetworkHeader>
        <div className="CyberNet__workspace CyberNet__compiler">
          <CyberPanel title="Программа" scrollable>
            <div className="CyberNet__fields">
              <label className="StyleGuide__fieldSample">
                <span>Имя программы</span>
                <input className="StyleGuide__textInput StyleGuide__textInput--cyan" maxLength={32}
                  value={name} onChange={(event) => setName(event.currentTarget.value)} />
              </label>
              <div className="StyleGuide__fieldSample">
                <span>Производитель</span>
                <CyberpunkDropdown
                  inlineMenu
                  filterable
                  options={manufacturerOptions}
                  selected={manufacturer}
                  onSelected={setManufacturer}
                />
              </div>
              <div className="StyleGuide__topTabSwitch">
                {(['network', 'physical', 'both'] as const).map((id) => (
                  <button key={id} className={mode === id ? 'active' : ''} aria-pressed={mode === id}
                    onClick={() => {setMode(id); if(id !== 'both') setPlane(id);}}>
                    {modeNames[id]}
                  </button>
                ))}
              </div>
              <ChoiceField label="Эффект" choices={effects} value={effect} onChange={selectEffect} />
              {dual && <>
                <div className="StyleGuide__topTabs">
                  {([network, local] as const).map(({ quote }, index) => {
                    const id = index === 0 ? 'network' : 'physical';
                    return (
                      <button key={id} className={plane === id ? 'active' : ''} aria-pressed={plane === id}
                        onClick={() => setPlane(id)}>
                        <span>{modeNames[id]} · {effectName(base, id)}
                          <small>{quote.memory} пам. · {quote.basePrice} дан.</small>
                        </span>
                      </button>
                    );
                  })}
                </div>
                <div className="CyberNet__hint">У режимов общая перезарядка.</div>
              </>}
              {effectHints[effect] && <div className="CyberNet__note">{effectHints[effect][physical ? 1 : 0]}</div>}
              {combined && <div className="StyleGuide__topTabSwitch">
                <button className={attribute ? 'active' : ''} onClick={() => edit({useAttribute: true})}>Характеристика</button>
                <button className={skill ? 'active' : ''} onClick={() => edit({useAttribute: false})}>Навык</button>
              </div>}
              {(attribute || skill) && <ChoiceField
                label={combined ? undefined : attribute ? 'Характеристика' : 'Навык'}
                choices={attribute ? data.attributes.map((item) => ({...item, name: attributeLabels[item.id] || item.name})) : data.skills}
                value={attribute ? targetAttribute : targetSkill}
                onChange={(id) => edit(attribute ? {targetAttribute:id} : {targetSkill:id})}
              />}
              {signed && <div className="CyberNet__actions">
                <CutButton icon="plus" tone={!negative ? 'cyan-light' : 'cyan-dark'} onClick={() => edit({negative: false})}>
                  {stat ? 'Усилить' : effect === 'stamina' ? 'Утомить' : effect === 'protection' ? 'Укрепить' : 'Нагреть'}
                </CutButton>
                <CutButton icon="minus" tone={negative ? 'red-light' : 'red-dark'} onClick={() => edit({negative:true})}>
                  {stat ? 'Ослабить' : effect === 'stamina' ? 'Восстановить' : effect === 'protection' ? 'Ослабить' : 'Охладить'}
                </CutButton>
              </div>}
              <div className="CyberNet__numbers">
                                    {hasPower && <NumberField label={effect === 'wall' ? 'Готовность, %' : effect.endsWith('_speed') ? 'Скорость, %' : 'Сила'} value={magnitude} min={1} max={100} onChange={(magnitude) => edit({ magnitude })} />}
                    {rule?.time_mode !== 'none' && <NumberField label="Действие, с" value={duration} min={periodic ? 0 : 1} max={300} onChange={(seconds) => edit({ seconds })} />}
                    {periodic && duration > 0 && <NumberField label="Импульсов/с" value={frequency} min={1} max={10} onChange={(rate) => edit({ rate })} />}
                    <NumberField label="Выносливость" value={staminaCost} min={0} max={100} onChange={(staminaCost) => edit({ staminaCost })} />
                    <NumberField label="Задержка, с" value={activationDelay} min={0} max={120} onChange={(activationDelay) => edit({ activationDelay })} />
                    <NumberField label="Подготовка, с" value={castTime} min={0} max={60} onChange={(castTime) => edit({ castTime })} />
                    {!!rule.dash && <div>Рывок до 4 клеток по свободному пути</div>}
                    {!rule.dash && !rule.network_only && (
                      <NumberField label="Без задержки" value={nearRange} min={1} max={20} onChange={(physicalRange) => edit({ physicalRange })} />
                    )}
                    {!rule.dash && !rule.contact && <NumberField label="Дальность" value={farRange} min={nearRange} max={30} onChange={(networkRange) => edit({ networkRange })} />}
              </div>
              <div className="CyberNet__hint">
                                    {stat && <div>{power > 0 ? 'Усиление' : 'Ослабление'} {power > 0 ? '+' : ''}{power}{effect.endsWith('_speed') && '%'} на {duration} с</div>}
                    {combined && (
                      <div>
                        {attribute
                          ? attributeLabels[targetAttribute] || choiceNameById(data.attributes, targetAttribute)
                          : choiceNameById(data.skills, targetSkill)}{' '}
                        {effect === 'buff' ? '+' : '−'}{Math.max(1, Math.floor(magnitude / 10))} на {duration} с
                        {physical ? ' · Выносливость ' : ' · Перегрев '}{(effect === 'buff') === physical ? '+' : '−'}{magnitude * 2}
                      </div>
                    )}
                    {!!rule?.cooldown && <div>Перезарядка — {rule.cooldown} с</div>}
                    {periodic && <div>Импульсов за применение — {count}{duration * frequency > 120 && ' (предел)'}</div>}
              </div>
            </div>
          </CyberPanel>
          <div className="CyberNet__build">
            <CyberPanel title="Модификации" scrollable>
              <div className="StyleGuide__topTabs">
                <button className={!showKeys ? 'active' : ''} onClick={() => setShowKeys(false)}>
                  Моды · {specials.length}/{Math.min(maxSpecials, availableSpecials.length)}
                </button>
                <button className={showKeys ? 'active' : ''} onClick={() => setShowKeys(true)}>
                  Исключения · {blockingKeys.length}/3
                </button>
              </div>
              {showKeys ? (
                <div className="CyberNet__fields">
                  <div className="CyberNet__hint">
                    {keys.length ? 'Демон пропустит владельцев выбранных ключей.' : 'В памяти нет доступных криптоключей.'}
                  </div>
                  {keys.map((item) => {
                    const selected = blockingKeys.includes(item.id);
                    return <BinarySwitch key={item.id} label={item.name} checked={selected} disabled={!selected && blockingKeys.length >= 3}
                      onClick={() => setBlockingKeys(selected ? blockingKeys.filter((id) => id !== item.id) : [...blockingKeys,item.id])} />;
                  })}
                </div>
              ) : (
                <div className="CyberNet__fields">
                  {!availableSpecials.length && <div className="CyberNet__hint">Для этого эффекта нет модификаторов.</div>}
                  {availableSpecials.map((choice) => {
                    const selected = specials.includes(choice.id);
                    const conflict = specials.includes(conflictingSpecial[choice.id]);
                    return (
                      <div key={choice.id} className="CyberNet__mod">
                        <BinarySwitch label={choice.name} checked={selected}
                          detail={<small>+{choice.memory} пам. · ×{choice.percent / 100}</small>}
                          disabled={!selected && (specials.length >= maxSpecials || conflict)}
                          tooltip={specialHints[choice.id] || choice.name}
                          onClick={() => toggleSpecial(choice.id)} />
                      </div>
                    );
                  })}
                </div>
              )}
            </CyberPanel>
            <CyberPanel title="Компиляция" className="CyberNet__quote" scrollable>
              <NetworkMeter label="Память" value={memory} max={maxMemory} danger={overCustomLimit}/>
              <div className="CyberNet__price">
                <span>Сетевые данные</span>
                <strong className={insufficientData ? 'CyberNet__danger' : ''}>{netDataCost}</strong>
              </div>
              <div className="CyberNet__hint">
                {dual ? 'Более дорогой режим +25% · Память +1' : `Базовая цена ${rule.base_data}`}
                {timeFee !== 0 && ` · Время ${timeFee > 0 ? '+' : ''}${timeFee}%`}
                {staminaFee > 0 && ` · Экономия сил +${staminaFee}%`}
                {discount > 0 && ` · Ботаник −${discount}%`}
              </div>
              <div>Урон мозгу при запуске · {2 + Math.floor(memory / 3) - Number(specials.includes('stealth'))}</div>
              {overCustomLimit ? (
                <div className="CyberNet__danger">Программа превышает лимит памяти.</div>
              ) : !data.practice && memory > compiler.free_memory ? (
                <div className="CyberNet__danger">В библиотеке компьютера не хватает памяти.</div>
              ) : null}
              {insufficientData && <div className="CyberNet__danger">Не хватает данных · {netDataCost - (data.net_data || 0)}</div>}
              {data.commission ? (
                <div className="CyberNet__actions">
                  <CutButton icon="microchip" disabled={blocked || (data.balance || 0) < data.commission}
                    confirmContent="Оплатить и записать?"
                    onClick={() => compileCustom('terminal')}>
                    Собрать · {data.commission} кр.
                  </CutButton>
                </div>
              ) : data.practice ? (
                <div className="CyberNet__actions">
                  <CutButton icon="microchip" disabled={overCustomLimit} onClick={() => compileCustom('terminal')}>Проверить сборку</CutButton>
                  <CutButton
                    icon="save"
                    disabled={overCustomLimit || !data.disk?.present || !data.disk.ref || memory > data.disk.free_memory}
                    onClick={() => compileCustom('disk')}>
                    Записать на щепку
                  </CutButton>
                </div>
              ) : (
                <>
                  <CyberSectionHeader>Собрать и записать</CyberSectionHeader>
                  <div className="CyberNet__actions">
                    <CutButton icon="save" disabled={blocked || memory > compiler.free_memory}
                      onClick={() => compileCustom('terminal')}>На компьютер</CutButton>
                    <CutButton icon="sd-card" disabled={blocked || !data.disk?.ref || memory > data.disk.free_memory}
                      tooltip={!data.disk?.present ? 'Вставьте щепку в компьютер' : memory > data.disk.free_memory ? 'На щепке не хватает памяти' : undefined}
                      onClick={() => compileCustom('disk')}>На щепку</CutButton>
                  </div>
                </>
              )}
            </CyberPanel>
          </div>
          {data.commission ? (
            <CyberPanel title="Заказ" subtitle="Один демон на новой щепке">
              <div className="CyberNet__row">На счету · {data.balance || 0} кр.</div>
              <p>Сборка стоит {data.commission} кр. и {netDataCost} ед. ваших сетевых данных.</p>
              <p>После записи вы получите щепку. Для переделки понадобится новый заказ.</p>
              {(data.balance || 0) < data.commission && <div className="CyberNet__danger">Недостаточно средств</div>}
            </CyberPanel>
          ) : data.practice ? (
            <CyberPanel title="Тренажёр" scrollable>
              <CyberSectionHeader>{data.disk?.name || 'Щепка'}</CyberSectionHeader>
              {data.disk?.present ? (
                <>
                  <NetworkMeter label="Память" value={data.disk.used_memory} max={data.disk.memory_capacity} />
                  {memory > data.disk.free_memory && (
                    <div className="CyberNet__danger">На щепке не хватает памяти.</div>
                  )}
                  {!data.disk.demons.length && <div className="CyberNet__hint">Программ нет.</div>}
                  {data.disk.demons.map((demon) => (
                    <DemonCard key={demon.index} demon={demon}>
                      <CutButton icon="download" disabled={!canEdit(demon)} onClick={() => loadTemplate(demon)}>
                        Считать
                      </CutButton>
                    </DemonCard>
                  ))}
                </>
              ) : (
                <div className="CyberNet__hint">Вставьте щепку в деку или возьмите её в руку.</div>
              )}
              {latest && (
                <>
                  <CyberSectionHeader>Последняя проверка</CyberSectionHeader>
                  <DemonCard demon={latest}>
                    <CutButton icon="copy" disabled={!canEdit(latest)} onClick={() => loadTemplate(latest)}>Доработать</CutButton>
                  </DemonCard>
                </>
              )}
            </CyberPanel>
          ) : (
            <Library canEdit={canEdit} loadTemplate={loadTemplate} maxMemory={maxMemory} />
          )}
        </div>
      </Frame.Content>
    </Frame>
  );
};

function ChoiceField(props: {
  label?: string;
  choices: Choice[];
  value: string;
  onChange: (id: string) => void;
}) {
  return (
    <div className="StyleGuide__fieldSample">
      {props.label && <span>{props.label}</span>}
      <CyberpunkDropdown inlineMenu options={props.choices.map(({id,name}) => ({value:id, displayText:name}))}
        selected={props.value} displayText={choiceNameById(props.choices, props.value)}
        onSelected={props.onChange}/>
    </div>
  );
}

const NumberField = (props: {
  label: string;
  value: number;
  min: number;
  max: number;
  onChange: (value: number) => void;
}) => {
  const { label, value, min, max, onChange } = props;
  return (
    <div className="StyleGuide__fieldSample">
      <span>{label}</span>
      <div className="StyleGuide__stepperField">
        <button aria-label={`Уменьшить · ${label}`} disabled={value <= min} onClick={() => onChange(value - 1)}>−</button>
        <input className="StyleGuide__textInput" aria-label={label}
          type="number" min={min} max={max} value={value}
          onChange={(event) => onChange(Math.floor(clampNumber(event.currentTarget.value, min, max, value)))}
        />
        <button aria-label={`Увеличить · ${label}`} disabled={value >= max} onClick={() => onChange(value + 1)}>+</button>
      </div>
    </div>
  );
};

type StorageId = 'deck' | 'disk' | 'terminal';
const storageNames = {deck:'Дека',disk:'Щепка',terminal:'Компьютер'} as const;

function Library({canEdit, loadTemplate, maxMemory}: {
  canEdit?: (demon: Demon) => boolean;
  loadTemplate?: (demon: Demon) => void;
  maxMemory:number;
}) {
  const {act,data} = useBackend<CyberDemonCompilerData>();
  const {disk,deck,terminal} = data;
  const diskRef = { disk_ref: disk?.ref };
  const local: StorageId = terminal?.present ? 'terminal' : 'deck';
  const [selected, setSelected] = useState<StorageId>(() =>
    disk?.present ? 'disk' : local
  );
  const source = data[local]?.present ? selected : 'disk';
  const storage = data[source];
  return (
    <CyberPanel title="Библиотека" scrollable>
      {data[local]?.present && (
        <div className="StyleGuide__topTabs">
          {([local, 'disk'] as const).map((id) => (
            <button key={id} className={source === id ? 'active' : ''} aria-pressed={source === id} onClick={() => setSelected(id)}>
              {storageNames[id]}
            </button>
          ))}
        </div>
      )}
      {!storage?.present ? (
        <div className="CyberNet__hint">{terminal?.present ? 'Вставьте щепку в компьютер.' : 'Щепка не вставлена.'}</div>
      ) : (
        <div key={source === 'disk' ? disk.ref : source}>
          <NetworkMeter label={storage.name || storageNames[source]} value={storage.used_memory} max={storage.memory_capacity}/>
          {source === 'disk' && <>
            <CyberSectionHeader>Данные · {disk.net_data || 0}</CyberSectionHeader>
            <div className="CyberNet__actions">
              <CutButton icon="download" disabled={!data.net_data} onClick={() => act('download_net_data', diskRef)}>На щепку</CutButton>
              <CutButton icon="upload" disabled={!disk.net_data} onClick={() => act('upload_net_data', diskRef)}>В память</CutButton>
              {!!disk.memory_writer && <CutButton icon="save" onClick={() => act('open_memory_writer', diskRef)}>Записать данные</CutButton>}
            </div>
            <CyberSectionHeader>Криптоключи · {disk.cryptokeys || 0}</CyberSectionHeader>
            <div className="CyberNet__actions">
              <CutButton icon="unlock" disabled={!disk.cryptokeys} onClick={() => act('upload_cryptokeys', diskRef)}>Принять ключи</CutButton>
              <CutButton confirmContent="Подтвердить" icon="trash" tone="red-dark" disabled={!disk.cryptokeys} onClick={() => act('delete_disk_keys', diskRef)}>Стереть ключи</CutButton>
            </div>
          </>}
          <CyberSectionHeader>Программы · {storage.demons?.length || 0}</CyberSectionHeader>
          {!storage.demons?.length && <div className="CyberNet__hint">Нет записанных демонов.</div>}
          {storage.demons?.map((demon) => (
            <DemonCard key={`${source === 'disk' ? disk.ref : source}:${demon.index}:${demon.name}`} demon={demon}>
              {canEdit && loadTemplate && <CutButton icon="copy" disabled={!canEdit(demon)}
                tooltip={demon.missing_keys ? 'Для копии нужны все ключи исключения' : undefined}
                onClick={() => loadTemplate(demon)}>Доработать</CutButton>}
              {source !== 'disk' && <CutButton icon="save"
                disabled={!disk?.present || demon.memory > disk.free_memory}
                onClick={() => act(source === 'deck' ? 'copy_to_disk' : 'copy_terminal_disk', {...diskRef, index:demon.index})}>На щепку</CutButton>}
              {source === 'disk' && deck?.present && <CutButton icon="download"
                disabled={(!demon.prebuilt && demon.memory > maxMemory) || demon.memory > deck.free_memory}
                onClick={() => act('load_from_disk', {index:demon.index, ...diskRef})}>На деку</CutButton>}
              <CutButton confirmContent={source === 'deck' ? 'Выгрузить?' : 'Подтвердить'} icon="trash"
                tone="red-dark" disabled={source === 'disk' && demon.prebuilt && disk.protected_library}
                onClick={() => act(`delete_${source}`, {index:demon.index, ...(source === 'disk' ? diskRef : {})})}>Убрать</CutButton>
            </DemonCard>
          ))}
        </div>
      )}
    </CyberPanel>
  );
}

const DemonCard = (props: { demon: Demon; children?: ReactNode }) => {
  const { demon, children } = props;
  const { data } = useBackend<CyberDemonCompilerData>();
  const rule = data.effects?.find((item) => item.id === demon.effect);
  const summary = (profile: Demon, plane: Plane) => {
    if (!rule) return profile.description;
    const active = ruleFor(rule, plane);
    const parts = [effectName(rule, plane)];
    if (['attribute', 'skill', 'buff', 'debuff'].includes(profile.effect)) {
      parts.push(profile.effect === 'attribute' || profile.affects_attribute
        ? attributeLabels[profile.target_attribute] || choiceNameById(data.attributes, profile.target_attribute)
        : choiceNameById(data.skills, profile.target_skill));
    }
    if (active.power_mode !== 'none') {
      parts.push(`сила ${active.power_mode === 'positive' ? Math.abs(profile.power) : profile.power}`);
    }
    if (profile.duration) parts.push(`${profile.duration} с`);
    return parts.join(' · ');
  };
  return (
    <article className="CyberNet__card">
      <strong>{demon.name} {!!demon.prebuilt && <small>Прошивка</small>}</strong>
      <div className="CyberNet__hint">
        {demon.prebuilt || !rule ? demon.description : demon.physical_profile ? (
          <>
            <div>Сеть · {summary(demon, 'network')}</div>
            <div>ИРЛ · {summary(demon.physical_profile, 'physical')}</div>
          </>
        ) : summary(demon, demon.mode === 'physical' ? 'physical' : 'network')}
        {!!demon.cooldown && ` · перезарядка ${demon.cooldown} с`}
      </div>
      <div className="CyberNet__meta">
        {modeNames[demon.mode || 'both']} · Память {demon.memory}{!data.practice && ' · Копирование бесплатно'}
        {demon.specials?.map((id) => ` · ${choiceNameById(data.specials, id)}`)}
      </div>
      <div className="CyberNet__actions">{children}</div>
    </article>
  );
};

