import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { ResearchSession } from './CyberpunkCorporateMinigame';

const original = store.get(gameDataAtom);
const base = {
  title: 'Финансовый след',
  game: 'finance',
  difficulty: 2,
  progress: 0,
  goal: 4,
  errors: 0,
  completed: false,
  rewards: [36, 54, 72],
  directions: ['Защита информации', 'Разведка и маскировка'],
  finance: {
    funds: { 'A-115': 800 },
    payments: [
      { sender: 'A-115', recipient: 'B-207', amount: 800, marked: true },
    ],
    trail: [],
  },
};

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('shows both branches and sends choices, never a self-reported reward', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, base);
    const view = render(<ResearchSession />);
    expect(view.getByText(/Защита информации \/ Разведка и маскировка/)).toBeDefined();
    fireEvent.click(view.getByText('+72 RP'));
    expect(act).toHaveBeenCalledWith('set_difficulty', { difficulty: 3 });
    fireEvent.click(view.getByText('B-207'));
    expect(act).toHaveBeenCalledWith('finance_toggle', { round: 0, index: 1 });
    fireEvent.click(view.getByText('Сверить переводы'));
    expect(act).toHaveBeenCalledWith('finance_confirm', { round: 0 });
  } finally {
    act.mockRestore();
  }
});

it('renders biometric traces and sends a single step per adjustment', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      ...base,
      game: 'sync',
      title: 'Синхронизация',
      sync: {
        channels: [{
          settings: { frequency: 3, amplitude: 5, phase: 1 },
          reference: [0, 3, -1],
          signal: [2, 1, 0],
          matched: false,
        }],
        held: 0,
        duration: 40,
      },
    });
    const view = render(<ResearchSession />);
    expect(view.getByText('Пульс')).toBeDefined();
    expect(view.container.querySelectorAll('polyline')).toHaveLength(2);
    fireEvent.click(view.container.querySelectorAll('.Button')[0]);
    expect(act).toHaveBeenCalledWith('sync_tune', {
      channel: 1,
      knob: 'frequency',
      delta: -1,
    });
  } finally {
    act.mockRestore();
  }
});

it('keeps processing independent from difficulty and profile cooldowns', () => {
  store.set(gameDataAtom, {
    game: 'research',
    title: 'Обработка исследований',
    activeCell: 2,
    progress: 4,
  });
  const view = render(<ResearchSession />);
  expect(view.queryByText('Сложно')).toBeNull();
  expect(view.getByText(/Без перерыва/)).toBeDefined();
  expect(view.container.querySelectorAll('img')).toHaveLength(9);
});

it('shows the remaining cooldown and allows a new session after completion', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      ...base,
      completed: true,
      result: 'Передано',
      awarded: 54,
      cooldown: 123,
    });
    const view = render(<ResearchSession />);
    expect(view.getByText('Передано')).toBeDefined();
    expect(view.getByText(/2:03/)).toBeDefined();
    expect(view.queryByText('Сверить переводы')).toBeNull();
    fireEvent.click(view.getByText('Новая партия'));
    expect(act).toHaveBeenCalledWith('restart_game');
  } finally {
    act.mockRestore();
  }
});
