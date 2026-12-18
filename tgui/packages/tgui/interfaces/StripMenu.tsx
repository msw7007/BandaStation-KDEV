import { useState } from 'react';
import { Icon, Image } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { resolveAsset } from '../assets';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type AlternateAction = {
  icon: string;
  text: string;
};

const ALTERNATE_ACTIONS: Record<string, AlternateAction> = {
  knot: {
    icon: 'shoe-prints',
    text: 'Завязать узлом',
  },

  untie: {
    icon: 'shoe-prints',
    text: 'Развязать',
  },

  unknot: {
    icon: 'shoe-prints',
    text: 'Распустить узел',
  },

  remove_item_cuffs: {
    icon: 'handcuffs',
    text: 'Снять наручники',
  },

  enable_internals: {
    icon: 'tg-air-tank',
    text: 'Открыть баллон',
  },

  disable_internals: {
    icon: 'tg-air-tank-slash',
    text: 'Закрыть баллон',
  },

  adjust_jumpsuit: {
    icon: 'tshirt',
    text: 'Поправить одежду',
  },

  adjust_sensor: {
    icon: 'microchip',
    text: 'Датчики костюма',
  },

  strip_accessory: {
    icon: 'ribbon',
    text: 'Снять аксессуар',
  },

  deploy: {
    icon: 'plus',
    text: 'Развернуть MOD',
  },

  undeploy: {
    icon: 'minus',
    text: 'Свернуть MOD',
  },

  activate_mod: {
    icon: 'power-off',
    text: 'Включить MOD',
  },
  deactivate_mod: {
    icon: 'power-off',
    text: 'Отключить MOD',
  },
};

const SLOTS: Record<string, [string, string?]> = {
  eyes: ['Глаза', 'glasses'],
  head: ['Голова', 'head'],
  ears: ['Уши', 'ears'],
  mask: ['Маска', 'mask'],
  back: ['Спина', 'back'],
  neck: ['Шея', 'neck'],
  shoulder_right: ['Пр. плечо', 'back'],
  suit: ['Жилет', 'suit'],
  shoulder_left: ['Лев. плечо', 'back'],
  gloves: ['Руки', 'gloves'],
  jumpsuit: ['Грудь', 'uniform'],
  belt: ['Пояс', 'belt'],
  pants: ['Штаны', 'uniform'],
  shoes: ['Обувь', 'shoes'],
  right_hand: ['Пр. рука', 'hand_r'],
  left_hand: ['Лев. рука', 'hand_l'],
  right_pocket: ['Пр. карман', 'pocket'],
  left_pocket: ['Лев. карман', 'pocket'],
  suit_storage: ['Крепление', 'suit_storage'],
  handcuffs: ['Наручники'],
  legcuffs: ['Кандалы'],
  undershirt: ['Майка', 'uniform'],
  underwear: ['Бельё', 'uniform'],
  tights: ['Носки', 'uniform'],
  pet_collar: ['Ошейник', 'collar'],
  parrot_headset: ['Гарнитура', 'ears'],
  id: ['Карта', 'id'],
};

const equipment = [
  'eyes',
  'head',
  'ears',
  'mask',
  'back',
  'neck',
  'shoulder_right',
  'suit',
  'shoulder_left',
  'gloves',
  'jumpsuit',
  'layers',
  'belt',
  'pants',
  'shoes',
];
const layers = ['undershirt', 'underwear', 'tights'];

enum ObscuringLevel {
  Completely = 1,
  Hidden = 2,
  Inaccessible = 3,
}

type StripMenuData = {
  name: string;
  items: Record<
    string,
    {
      interacting?: BooleanLike;
      obscured?: ObscuringLevel;
      icon?: string;
      name?: string;
      alternate?: string[];
    } | null
  >;
};

export const StripMenu = () => {
  const { act, data } = useBackend<StripMenuData>();
  const [showLayers, setShowLayers] = useState(false);
  const { items } = data;
  const human = 'pants' in items;
  const other = Object.keys(SLOTS).filter(
    (key) => key in items && !equipment.includes(key) && !layers.includes(key),
  );

  const tile = (key: string) => {
    if (key === 'layers') {
      return (
        <div className="GearGrid__tile" key={key}>
          <CutButton
            tone={showLayers ? 'red-dark' : 'cyan-dark'}
            onClick={() => setShowLayers(!showLayers)}
          >
            <Icon name={showLayers ? 'chevron-up' : 'layer-group'} />
            <span>Бельё</span>
          </CutButton>
        </div>
      );
    }
    if (!(key in items)) {
      return <div key={key} />;
    }
    const [label, image] = SLOTS[key];
    const item = items[key];
    const hidden = item?.obscured === ObscuringLevel.Hidden;
    const blocked = item?.obscured === ObscuringLevel.Completely;
    const disabled = blocked || item?.obscured === ObscuringLevel.Inaccessible;
    const description = blocked ? 'Недоступно' : hidden ? 'Скрыто' : item?.name;
    const actions =
      !blocked && !hidden && item?.alternate?.length
        ? item.alternate.filter((id) => ALTERNATE_ACTIONS[id])
        : [];
    return (
      <div
        key={key}
        data-slot={key}
        className={`GearGrid__tile${actions.length ? ' withActions' : ''}`}
      >
        <CutButton
          tooltip={description || label}
          tone={
            item?.interacting
              ? 'red-light'
              : item?.icon
                ? 'cyan-light'
                : 'cyan-dark'
          }
          disabled={disabled}
          onClick={() => act('use', { key })}
        >
          {blocked || hidden || (!item?.icon && !image) ? (
            <Icon name={blocked ? 'ban' : hidden ? 'eye-slash' : 'link'} />
          ) : (
            <Image
              src={
                item?.icon
                  ? `data:image/png;base64,${item.icon}`
                  : resolveAsset(`inventory-${image}.png`)
              }
              opacity={item?.icon ? 1 : 0.65}
              width="32px"
              height="32px"
            />
          )}
          <span>{label}</span>
        </CutButton>
        {actions.length > 0 && (
          <div className="GearGrid__actions">
            {actions.map((id) => (
              <CutButton
                key={id}
                tooltip={ALTERNATE_ACTIONS[id].text}
                disabled={disabled}
                onClick={() => act('alt', { key, alternate_action: id })}
              >
                <Icon name={ALTERNATE_ACTIONS[id].icon} />
              </CutButton>
            ))}
          </div>
        )}
      </div>
    );
  };

  return (
    <Window
      title={data.name}
      width={human ? 570 : 364}
      height={human ? 578 : 448}
    >
      <Window.Content scrollable>
        <main className="CharacterSetup StyleGuide GearMenu">
          <header className="StyleGuide__compactHeader">
            <div>
              <span className="StyleGuide__eyebrow">Экипировка</span>
              <h1>{data.name}</h1>
            </div>
          </header>
          <div className={`GearMenu__body${human ? ' human' : ''}`}>
            <CyberPanel title="Снаряжение">
              <div className="GearGrid">
                {(human
                  ? equipment
                  : Object.keys(items).filter((k) => SLOTS[k])
                ).map(tile)}
              </div>
            </CyberPanel>
            {human && (
              <CyberPanel
                title={showLayers ? 'Нижнее бельё' : 'Предметы'}
                buttons={
                  showLayers && (
                    <CutButton
                      icon="arrow-left"
                      onClick={() => setShowLayers(false)}
                    >
                      Назад
                    </CutButton>
                  )
                }
              >
                <div className="GearGrid GearGrid--side">
                  {(showLayers ? layers : other).map(tile)}
                </div>
              </CyberPanel>
            )}
          </div>
        </main>
      </Window.Content>
    </Window>
  );
};
