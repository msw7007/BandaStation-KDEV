import { expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render, within } from '@testing-library/react';

import * as actions from '../../events/act';
import { gameDataAtom, store } from '../../events/store';
import { DnaConsole } from './index';

it('opens the appearance tab with null entries in the scanner options', () => {
  const previous = store.get(gameDataAtom);
  try {
    store.set(gameDataAtom, {
      cityGenes: true,
      bennBoard: true,
      view: { consoleMode: 'city_appearance' },
      cityAppearance: {
        patient: '[0x1]',
        name: 'Пациент',
        hair: 'Bald',
        hairStyles: [null, 'Bald'],
        facialStyles: [null],
        skin: 'african2',
        skinTones: ['african2'],
      },
    });

    const view = render(<DnaConsole />);
    expect(view.getByText('Пациент')).toBeDefined();
    expect(view.getByText('Bald')).toBeDefined();
    expect(view.getByText('african2')).toBeDefined();
    expect(view.queryByText('Борода и усы')).toBeNull();
  } finally {
    cleanup();
    store.set(gameDataAtom, previous);
  }
});

it('shows discovery controls with an empty catalogue', () => {
  const previous = store.get(gameDataAtom);
  try {
    store.set(gameDataAtom, {
      cityGenes: [],
      cityControlTiers: [4],
      view: { consoleMode: 'city_genetics' },
    });

    const view = render(<DnaConsole />);
    expect(view.getByText('Открытые мутации')).toBeDefined();
    expect(view.getByText('Диагностика пациента')).toBeDefined();
    expect(view.queryByText('Shock Touch')).toBeNull();
  } finally {
    cleanup();
    store.set(gameDataAtom, previous);
  }
});

it('groups public and Benn mutations without mixing in negative entries', () => {
  const previous = store.get(gameDataAtom);
  try {
    store.set(gameDataAtom, {
      cityGenes: [
        { id: 'public', name: 'Farsight', tier: 1 },
        { id: 'benn', name: 'Telekinesis', tier: 2 },
        { id: 'negative', name: 'Near Sight', tier: 3 },
      ],
      cityControlTiers: [2],
      view: { consoleMode: 'city_genetics' },
    });

    const view = render(<DnaConsole />);
    expect(view.getByRole('button', { name: 'Положительные' })).toBeDefined();
    const entries = within(view.container.querySelector('.DnaConsole__entryList')!);
    expect(entries.getByText('Farsight')).toBeDefined();
    expect(entries.getByText('Telekinesis')).toBeDefined();
    expect(view.getByText('Распознать контрольный образец')).toBeDefined();
    expect(view.queryByText('Near Sight')).toBeNull();

    fireEvent.click(view.getByRole('button', { name: 'Отрицательные' }));
    expect(entries.getByText('Near Sight')).toBeDefined();
    expect(entries.queryByText('Telekinesis')).toBeNull();
  } finally {
    cleanup();
    store.set(gameDataAtom, previous);
  }
});

it('keeps both appearance codes in Appearance and keeps buffers in Samples', () => {
  const previous = store.get(gameDataAtom);
  const sendAct = spyOn(actions, 'sendAct');
  try {
    const data = {
      cityGenes: [],
      isScannerConnected: true,
      isViableSubject: true,
      subjectName: 'Пациент',
      subjectStatus: 0,
      subjectHealth: 100,
      subjectDamage: 0,
      subjectHumanoidity: 100,
      subjectHumanoidityRaw: 100,
      subjectHumanoidityPenalty: 0,
      pulseStrength: 1,
      pulseDuration: 2,
      stdDevStr: 1,
      subjectUF: '123ABC',
      subjectUNI: 'ABC3D8050C91725',
      cityFeatureCodeLayout: [
        { id: 'moth_antenna', start: 4, length: 3 },
      ],
      cityAppearanceCodeLayout: {
        ui: [
          { id: 'skin_tone', start: 1, length: 3 },
          { id: 'right_eye_color', start: 10, length: 6 },
          { id: 'left_eye_color', start: 4, length: 6 },
        ],
      },
      view: { consoleMode: 'features' },
    };
    store.set(gameDataAtom, data);
    const view = render(<DnaConsole />);
    expect(view.getByText('Код видовых признаков')).toBeDefined();
    expect(view.getByText(/Клик запускает импульс/)).toBeDefined();
    const antenna = view.getByRole('group', { name: 'Форма усиков' });
    expect(view.getByText('Мотыльки')).toBeDefined();
    expect(view.queryByRole('group', { name: 'Форма ушей' })).toBeNull();
    fireEvent.click(within(antenna).getByRole('button', { name: /Символ 5/ }));
    expect(sendAct).toHaveBeenLastCalledWith('makeup_pulse', {
      index: 5,
      type: 'uf',
    });
    expect(view.queryByText('Буферы ДНК')).toBeNull();

    store.set(gameDataAtom, { ...data, cityFeatureCodeLayout: [] });
    view.rerender(<DnaConsole />);
    expect(view.getByText(/нет редактируемых видовых признаков/)).toBeDefined();
    expect(view.queryByText('Мотыльки')).toBeNull();
    expect(view.queryByText('Излучатель')).toBeNull();

    store.set(gameDataAtom, data);
    view.rerender(<DnaConsole />);
    fireEvent.click(view.getByRole('button', { name: 'Код внешности' }));
    expect(view.getByText('Код внешности пациента')).toBeDefined();
    expect(view.queryByText('Код видовых признаков')).toBeNull();
    const leftEye = view.getByRole('group', { name: 'Цвет левого глаза' });
    expect(within(leftEye).getAllByRole('button')).toHaveLength(6);
    const rightEye = view.getByRole('group', { name: 'Цвет правого глаза' });
    fireEvent.click(within(rightEye).getByRole('button', { name: /Символ 10/ }));
    expect(sendAct).toHaveBeenLastCalledWith('makeup_pulse', {
      index: 10,
      type: 'ui',
    });

    store.set(gameDataAtom, { ...data, view: { consoleMode: 'enzymes' } });
    view.rerender(<DnaConsole />);
    expect(view.getByText('Буферы ДНК')).toBeDefined();
    expect(view.queryByText('Излучатель')).toBeNull();
  } finally {
    sendAct.mockRestore();
    cleanup();
    store.set(gameDataAtom, previous);
  }
});

it('previews a valid species code and sends it only on apply', () => {
  const previous = store.get(gameDataAtom);
  const sendAct = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      cityGenes: [],
      isScannerConnected: true,
      isViableSubject: true,
      subjectUF: '123',
      cityFeatureCodeLayout: [],
      citySpeciesCodes: [
        { code: '02', name: 'Обезьяна' },
        { code: '0F', name: 'Орк' },
      ],
      cityAppearance: {
        patient: '[0x1]',
        speciesId: 'monkey',
        speciesCode: '02',
        speciesName: 'Обезьяна',
        canChangeSpecies: true,
      },
      view: { consoleMode: 'features' },
    });
    const view = render(<DnaConsole />);
    const input = view.getByRole('textbox', { name: 'Код вида' });
    const apply = view.getByText('Применить код');

    fireEvent.change(input, { target: { value: '00' } });
    expect(view.getByText('Код не распознан')).toBeDefined();
    fireEvent.click(apply);
    expect(sendAct).not.toHaveBeenCalled();

    fireEvent.change(input, { target: { value: '0f' } });
    expect((input as HTMLInputElement).value).toBe('0F');
    expect(sendAct).not.toHaveBeenCalled();
    fireEvent.click(apply);
    expect(sendAct).toHaveBeenLastCalledWith('city_species_code', {
      patient: '[0x1]',
      sourceSpecies: 'monkey',
      code: '0F',
    });
  } finally {
    sendAct.mockRestore();
    cleanup();
    store.set(gameDataAtom, previous);
  }
});
