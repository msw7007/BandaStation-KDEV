import { afterEach, expect, it, mock, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../../../../events/act';
import { gameDataAtom, store } from '../../../../events/store';
import type { Species } from '../../types';
import { ServerPrefs, useServerPrefs } from '../../useServerPrefs';
import { CharacterTab } from '../tabs/CharacterTab';
import { SpeciesPickerModal } from '../tabs/DataTab';
import { EquipmentTab } from '../tabs/EquipmentTab';
import { CyberInput, CyberNumberInput } from './CyberInput';
import { LoadoutSlotGrid } from './LoadoutSlotGrid';
import { RoleGearPreview } from './RoleGearPreview';
import { SkillTree } from './SkillTree';

afterEach(cleanup);

it('keeps current and locked species distinct from the local preview', () => {
  const before = store.get(gameDataAtom);
  const act = spyOn(actions, 'sendAct');
  const species = (family: string, name: string, icon: string): Species => ({
    name,
    family,
    icon,
    desc: `Описание ${name}`,
    lore: [],
    use_skintones: false,
    sexes: false,
    enabled_features: [],
    perks: { positive: [], negative: [], neutral: [] },
  });
  try {
    store.set(gameDataAtom, {
      active_slot: 3,
      cp13_species_funds: 50000,
      cp13_species_prices: { lamia: 50000 },
      cp13_species_locked: { felinid: 'Закрепите геном' },
    });
    const view = render(
      <SpeciesPickerModal
        currentSpeciesKey="human"
        species={{
          human: species('Люди', 'Человек', 'human'),
          cp13_dwarf: species('Люди', 'Дворф', 'dwarf'),
          lamia: species('Смешанная', 'Ламия', 'lamia'),
          lizard: species('Смешанная', 'Унати', 'lizard'),
          felinid: species('Закрытая', 'Фелинид', 'felinid'),
        }}
        previewImage="portrait"
        previewScaleX={1}
        previewScaleY={1}
        onClose={mock()}
      />,
    );
    const option = (name: string) =>
      view.getByText(name, { selector: 'button' });
    expect(option('Люди').dataset.status).toBe('current');
    expect(option('Смешанная').dataset.status).toBe('available');
    expect(option('Закрытая').dataset.status).toBe('locked');
    fireEvent.click(option('Дворф'));
    expect(option('Человек').dataset.status).toBe('current');
    expect(option('Человек').getAttribute('aria-pressed')).toBe('false');
    expect(option('Дворф').dataset.status).toBe('available');
    expect(option('Дворф').getAttribute('aria-pressed')).toBe('true');
    fireEvent.click(option('Закрытая'));
    expect(option('Фелинид').dataset.status).toBe('locked');
    expect(view.getByText('Закрепите геном')).toBeDefined();
    expect(view.queryByText('Применить')).toBeNull();
    fireEvent.click(option('Смешанная'));
    expect(option('Люди').dataset.status).toBe('current');
    expect(option('Смешанная').dataset.status).toBe('available');
    expect(option('Ламия').dataset.status).toBe('locked');
    expect(option('Унати').dataset.status).toBe('available');
    expect(view.getByText('Описание Ламия')).toBeDefined();
    const portrait = view.getByRole('img', { name: 'Ламия' });
    expect(portrait.classList.contains('body_lamia')).toBe(true);
    expect(portrait.closest('.ImageButton')).toBeNull();
    expect(act).not.toHaveBeenCalled();
    fireEvent.click(view.getByText(/Купить за/));
    expect(act).toHaveBeenCalledWith('buy_species', {
      slot: 3,
      species: 'lamia',
    });
    fireEvent.click(option('Унати'));
    fireEvent.click(view.getByText('Применить'));
    expect(act).toHaveBeenCalledWith('set_preference', {
      preference: 'species',
      value: 'lizard',
    });
  } finally {
    act.mockRestore();
    store.set(gameDataAtom, before);
  }
});

it('sends the full name once when the player confirms typing', () => {
  const onChange = mock();
  const { getByRole } = render(
    <CyberInput
      commitOnBlur
      label="Полное имя"
      value="Старое имя"
      onChange={onChange}
    />,
  );
  const input = getByRole('textbox');
  input.focus();
  fireEvent.change(input, { target: { value: 'К' } });
  fireEvent.change(input, { target: { value: 'Крис ' } });
  fireEvent.change(input, { target: { value: 'Крис Хейл' } });
  expect(onChange).not.toHaveBeenCalled();

  fireEvent.keyDown(input, { key: 'Enter' });
  expect(onChange).toHaveBeenCalledTimes(1);
  expect(onChange).toHaveBeenCalledWith('Крис Хейл');
});

it.each([
  { value: 1.15, bound: '+', inward: '-', outside: '1.2', expected: 1.125 },
  { value: 0.85, bound: '-', inward: '+', outside: '0.8', expected: 0.875 },
])('does not resend the current sprite size at $value', (testCase) => {
  const onChange = mock();
  const { getByRole, getByText } = render(
    <CyberNumberInput
      label="Размер спрайта"
      min={0.85}
      max={1.15}
      step={0.025}
      value={testCase.value}
      onChange={onChange}
    />,
  );
  const boundaryButton = getByText(testCase.bound, { selector: 'button' });
  expect(boundaryButton.hasAttribute('disabled')).toBe(true);
  fireEvent.click(boundaryButton);

  const input = getByRole('textbox');
  input.focus();
  fireEvent.change(input, { target: { value: testCase.outside } });
  expect(onChange).not.toHaveBeenCalled();

  fireEvent.click(getByText(testCase.inward, { selector: 'button' }));
  expect(onChange).toHaveBeenCalledTimes(1);
  expect(onChange).toHaveBeenCalledWith(testCase.expected);
});

it('shows the equipped item in a slot and still selects that slot', () => {
  const onSelect = mock();
  const { getByRole } = render(
    <LoadoutSlotGrid
      items={{ uniform: { name: 'Кимоно (Чёрное)', image: 'preview' } }}
      onSelect={onSelect}
    />,
  );
  const slot = getByRole('button', { name: 'Грудь: Кимоно (Чёрное)' });
  expect(slot.getAttribute('title')).toBe('Грудь: Кимоно (Чёрное)');
  expect(slot.querySelector('img')?.getAttribute('src')).toBe(
    'data:image/png;base64,preview',
  );
  fireEvent.click(slot);
  expect(onSelect).toHaveBeenCalledWith('uniform');
});

it('shows a role portrait as soon as the image is available', () => {
  const { container } = render(
    <RoleGearPreview
      job={{ department: 'City', description: 'City worker' }}
      previewImage="portrait"
      roleId="City Worker"
    />,
  );
  expect(
    container.querySelector('.RoleGearPreview__doll img')?.getAttribute('src'),
  ).toBe('data:image/png;base64,portrait');
});

it('shows the attribute cap that blocks further surgery points', () => {
  const { getByTitle } = render(
    <SkillTree
      attributes={{
        dexterity: { id: 'dexterity', name: 'Ловкость', description: '' },
      }}
      skills={[
        {
          id: 'surgery',
          name: 'Хирургия',
          title: 'Хирург',
          description: '',
          attribute_id: 'dexterity',
          kind: 'professional',
          point_pool: 'professional',
          max_character_level: 5,
          max_perk_rank: 4,
          requires_sequential_perks: false,
          perks: [],
        },
      ]}
      runtimeSkills={{
        surgery: {
          level: 2,
          spent_points: 0,
          bonus_points: 4,
          reached_attribute_limit: 4,
          perks: {},
          can_increase: false,
          can_decrease: true,
          editable: true,
        },
      }}
    />,
  );
  expect(getByTitle(/лимит характеристики «Ловкость» \(4\)/i)).toBeDefined();
});

it('separates wardrobe, visual designs, garage and implant presets by character', () => {
  const before = store.get(gameDataAtom);
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      active_slot: 3,
      character_preferences: { misc: { loadout_list: {} } },
      character_setup: { persistent: { wardrobe: [{ id: 'pattern', name: 'Линии' }] } },
      owned_gear: [{ id: 'asset', name: 'Пальто', preset: false }],
      parked_cars: ['Байк'],
      parked_body: 'Кузов кочевников',
      property_limit: 2,
    });
    const view = render(<EquipmentTab />);
    fireEvent.click(view.getByText('Снаряжение'));
    expect(view.getByText('Гараж · 1/2 · Кузов 1/1')).toBeDefined();
    expect(view.getByText('Кузов кочевников')).toBeDefined();
    expect(view.getByText('Байк')).toBeDefined();
    fireEvent.click(view.getByText('Линии'));
    expect(act).not.toHaveBeenCalledWith('set_gear', { slot: 3, asset: 'pattern' });
    fireEvent.click(view.getByText('Пальто'));
    expect(act).toHaveBeenCalledWith('set_gear', { slot: 3, asset: 'asset' });
  } finally {
    act.mockRestore();
    store.set(gameDataAtom, before);
  }
});

it.each([true, false])('gates loadout prices and the trial notice (open %s)', (open) => {
  const path = '/obj/item/storage/dice';
  function TrialEquipment() {
    const defaults = useServerPrefs()!;
    return (
      <ServerPrefs.Provider
        value={{
          ...defaults,
          loadout: {
            loadout_tabs: [{
              name: 'Разное',
              category_info: null,
              category_icon: null,
              contents: [{
                name: 'Кости', group: 'Игра', path, tier: 0, cost: 1,
                buttons: [], reskins: null, information: [],
                icon: null, icon_state: null,
                buyback: [600, 400, 200, 100, 100, 100],
              }],
            }],
          },
        }}
      >
        <EquipmentTab />
      </ServerPrefs.Provider>
    );
  }
  const before = store.get(gameDataAtom);
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      active_slot: 1,
      character_preferences: { misc: { loadout_list: {} } },
      cp13_test_catalog: open,
      donator_level: 2,
      loadout_maxpoints: 5,
      loadout_leftpoints: 5,
    });
    const view = render(<TrialEquipment />);
    expect(!!view.queryByText('Тестовый доступ')).toBe(open);
    expect(!!view.queryByText('200 МС')).toBe(open);
    expect(view.queryByText('600 МС')).toBeNull();
    fireEvent.click(view.getByText('Кости'));
    expect(act).toHaveBeenCalledWith('select_item', { path });
  } finally {
    act.mockRestore();
    store.set(gameDataAtom, before);
  }
});

it('opens head slots and clears the implant filter on a zone change', () => {
  function Biometrics() {
    const defaults = useServerPrefs()!;
    return (
      <ServerPrefs.Provider
        value={{
          ...defaults,
          body_modifications: [{
            key: 'deck',
            kind: 'implant',
            category: 'Импланты',
            slot_id: 'network_os_device',
            name: 'Кибердека',
            buyback: [900, 450, 450, 450, 450, 450],
            description: 'Тест',
            cost: 1,
          }],
          character_setup: {
            attributes: {},
            weapon_skills: [],
            physical_skills: [],
            professional_skills: [],
            implant_slots: [
              { id: 'network_os_device', name: 'Сетевая ОС', zone: 'head', default_state: 'empty' },
              { id: 'heart', name: 'Сердце', zone: 'chest', default_state: 'organ' },
            ],
          },
        }}
      >
        <CharacterTab />
      </ServerPrefs.Provider>
    );
  }

  const before = store.get(gameDataAtom);
  try {
    store.set(gameDataAtom, {
      character_preferences: { misc: {} },
      cp13_test_catalog: true,
      donator_level: 1,
      character_setup: {
        implant_metrics: {
          chromityUsed: 8, chromityMax: 58, iceChromityPenalty: 8,
          overheat: 50, overheatFloor: 0, overheatLimit: 50,
        },
      },
    });
    const view = render(<Biometrics />);
    expect(view.container.querySelector('.ImplantGauge.atLimit')?.textContent)
      .toContain('Перегрев');
    fireEvent.click(view.getByText('Сетевая ОС'));
    const search = view.getByPlaceholderText('Поиск модификации');
    fireEvent.change(search, { target: { value: 'линза' } });
    expect(view.queryByText('Кибердека')).toBeNull();
    fireEvent.click(view.getByText('Торс'));
    fireEvent.click(view.getByText('Сердце'));
    expect(view.queryByPlaceholderText('Поиск модификации')).toBeNull();
    fireEvent.click(view.getByText('Голова'));
    fireEvent.click(view.getByText('Сетевая ОС'));
    expect(view.getByText('Кибердека')).toBeDefined();
    expect(view.getByText('Тестовый доступ')).toBeDefined();
    expect(view.getByText('Базовый выкуп · 450 МС')).toBeDefined();
  } finally {
    store.set(gameDataAtom, before);
  }
});
