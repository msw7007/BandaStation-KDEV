import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { JobSelection } from './JobSelection';

const original = store.get(gameDataAtom);
const menu = {
  round_duration: '9 секунд',
  departments_static: {
    Бэнь: {
      color: '#e65a53',
      jobs: {
        'Benn Agent': { description: 'Работа в Бэнь' },
        'Benn Representative': { command: true, description: 'Управление' },
      },
    },
    Свободные: { color: '#fff', jobs: { 'City Worker': {} } },
  },
  departments: {
    Бэнь: {
      open_slots: 3,
      jobs: {
        'Benn Agent': { used_slots: 2, open_slots: 5, prioritized: true },
        'Benn Representative': {
          used_slots: 1,
          open_slots: 1,
          unavailable_reason: 'Нет мест',
        },
      },
    },
    Свободные: {
      open_slots: '∞',
      jobs: { 'City Worker': { used_slots: 7, open_slots: '∞' } },
    },
  },
};

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('shows the round, free places and counts and sends original job IDs', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, menu);
    const view = render(<JobSelection />);
    expect(view.getByText('Раунд идёт 9 секунд')).toBeDefined();
    expect(view.getByText('3')).toBeDefined();
    expect(view.getByText('2 / 5')).toBeDefined();
    expect(view.getByText('7 / ∞')).toBeDefined();
    expect(view.getByText('Приоритет')).toBeDefined();
    fireEvent.click(view.getByText('Представитель Бэнь'));
    expect(act).not.toHaveBeenCalled();
    fireEvent.click(view.getByText('Агент Бэнь'));
    expect(act).toHaveBeenCalledWith('select_job', { job: 'Benn Agent' });
    fireEvent.click(view.getByText('Случайная профессия'));
    expect(act).toHaveBeenCalledWith('select_job', { job: 'Random' });
  } finally {
    act.mockRestore();
  }
});

it('keeps notices and drops jobs removed from live availability', () => {
  store.set(gameDataAtom, {
    ...menu,
    shuttle_status: 'Эвакуация',
    departments: {
      Бэнь: { open_slots: 0, jobs: [] },
      Свободные: menu.departments.Свободные,
    },
  });
  const view = render(<JobSelection />);
  expect(view.getByText('Эвакуация')).toBeDefined();
  expect(view.queryByText('Агент Бэнь')).toBeNull();
  expect(view.getByText('Житель')).toBeDefined();
});

function withTitles(worker: string, mercenary: string) {
  const slots = { used_slots: 0, open_slots: '∞' };
  return {
    ...menu,
    departments: {
      Свободные: {
        open_slots: '∞',
        jobs: {
          'City Worker': { ...slots, custom_title: worker },
          Mercenary: { ...slots, custom_title: mercenary },
        },
      },
    },
  };
}

it('shows saved titles in parentheses but selects the original jobs', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, withTitles('Бармен', 'Телохранитель'));
    const view = render(<JobSelection />);
    fireEvent.click(view.getByText('Житель (Бармен)'));
    expect(act).toHaveBeenCalledWith('select_job', { job: 'City Worker' });
    fireEvent.click(view.getByText('Наёмник (Телохранитель)'));
    expect(act).toHaveBeenCalledWith('select_job', { job: 'Mercenary' });
  } finally {
    act.mockRestore();
  }
});

it('omits titles matching the translated name or the job ID', () => {
  store.set(gameDataAtom, withTitles(' житель ', 'Mercenary'));
  const view = render(<JobSelection />);
  expect(view.getByText('Житель')).toBeDefined();
  expect(view.getByText('Наёмник')).toBeDefined();
});
