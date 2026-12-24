import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { CyberpunkPassport } from './CyberpunkPassport';

const original = store.get(gameDataAtom);
const profile = {
  name: 'Валерия Ли',
  id: 'BC-123456789',
  job: 'Житель',
  rep: -2,
  ex: 3,
  counts: [1, 0, 0],
  reviews: [{ author: 'Алекс', rating: 0, text: '', date: '12.12.2570' }],
  results: [{ label: 'Доставка', done: 3, failed: 1 }],
};

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('shows character REP, protects the photo and counts both EX outcomes', () => {
  store.set(gameDataAtom, { card: true, profile });
  const view = render(<CyberpunkPassport />);
  expect(view.getByText('-2')).toBeDefined();
  expect(view.getByText('Фото скрыто')).toBeDefined();
  expect(view.getByText('Алекс')).toBeDefined();
  expect(view.queryByText('Выдать REP')).toBeNull();
  expect(view.queryByText('Изменить должность')).toBeNull();
  fireEvent.click(view.getByText('Статистика EX'));
  expect(view.getByText('Доставка')).toBeDefined();
  expect(view.getByText('75% успеха')).toBeDefined();
});

it('offers the IC step independently of an account award', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, { final: true, step: 'ask_rep', seconds: 120, transferPercent: 10.25 });
    const view = render(<CyberpunkPassport />);
    expect(view.getByText('Хотите повысить репутацию игрока?')).toBeDefined();
    expect(view.getByText(/10,25%/)).toBeDefined();
    fireEvent.click(view.getByText('Да'));
    expect(act).toHaveBeenCalledWith('step', { step: 'rep' });
    fireEvent.click(view.getByText('Нет'));
    expect(act).toHaveBeenCalledWith('step', { step: 'ask_review' });
    store.set(gameDataAtom, { final: true, step: 'ask_review', seconds: 99 });
    view.rerender(<CyberpunkPassport />);
    expect(view.getByText('Хотите оставить IC-отзыв?')).toBeDefined();
    fireEvent.click(view.getByText('Да'));
    expect(act).toHaveBeenCalledWith('step', { step: 'review' });
    fireEvent.click(view.getByText('Нет'));
    expect(act).toHaveBeenCalledWith('step', { step: 'done' });
  } finally {
    act.mockRestore();
  }
});

it('opens the signed form directly, including zero stars without text', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, { profile, final: true, step: 'review', canReview: true });
    const view = render(<CyberpunkPassport />);
    expect(view.queryByText('Выдать REP')).toBeNull();
    fireEvent.click(view.getByText('Плохо'));
    fireEvent.click(view.getByText('Отправить'));
    fireEvent.click(view.getByText('Опубликовать'));
    expect(act).toHaveBeenCalledWith('review', {
      id: profile.id,
      rating: 0,
      text: '',
    });
  } finally {
    act.mockRestore();
  }
});

it('shows cooldowns and confirms awards using only the selected document', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      final: true, step: 'rep',
      entries: [profile, { ...profile, id: 'BC-2', waitDays: 29 }],
    });
    const view = render(<CyberpunkPassport />);
    expect(view.getByText('REP через 29 дн.').closest('button')?.disabled).toBe(true);
    fireEvent.click(view.getByText('Выдать REP'));
    expect(act).not.toHaveBeenCalled();
    fireEvent.click(view.getByText('Подтвердить выдачу REP'));
    expect(act).toHaveBeenCalledWith('commend', { id: profile.id });
  } finally {
    act.mockRestore();
  }
});

it('prevents a second review and allows choosing another participant', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      final: true, step: 'review',
      entries: [profile, { ...profile, id: 'BC-2', reviewed: true }],
    });
    const view = render(<CyberpunkPassport />);
    expect(view.getByText('Отзыв уже оставлен').closest('button')?.disabled).toBe(true);
    fireEvent.click(view.getByText('Написать отзыв'));
    expect(act).toHaveBeenCalledWith('inspect', { id: profile.id });
  } finally {
    act.mockRestore();
  }
});

it('limits the city directory to IC reviews without account controls', () => {
  store.set(gameDataAtom, { profile, pda: true, canReview: true });
  const view = render(<CyberpunkPassport />);
  expect(view.getByText('Городской реестр')).toBeDefined();
  expect(view.queryByText('Выдать REP')).toBeNull();
  fireEvent.click(view.getByText('Оставить отзыв'));
  expect(view.getByText('Подписанный отзыв')).toBeDefined();
});

it('distinguishes people with identical names by document number', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    const id = 'BC-987654321';
    store.set(gameDataAtom, {
      entries: [{ id: profile.id, name: profile.name }, { id, name: profile.name }],
    });
    const view = render(<CyberpunkPassport />);
    fireEvent.click(view.getAllByText(profile.name)[1]);
    expect(act).toHaveBeenCalledWith('inspect', { id });
  } finally {
    act.mockRestore();
  }
});

it('only lets residents edit their job on the PDA, even when the photo is public', () => {
  store.set(gameDataAtom, {
    pda: true,
    edit: true,
    own: profile.id,
    profile: { ...profile, visible: true, photo: 'example' },
  });
  const view = render(<CyberpunkPassport />);
  expect(view.queryByText('Выдать REP')).toBeNull();
  expect(view.queryByText('Оставить отзыв')).toBeNull();
  expect(view.getByAltText('Фото')).toBeDefined();
  expect(view.queryByText('Показывать фото')).toBeNull();
  expect(view.queryByText('Обновить фото')).toBeNull();
  fireEvent.click(view.getByText('Изменить должность'));
  expect(view.getByText('Должность')).toBeDefined();
  expect(view.queryByText('Показывать фото')).toBeNull();
  expect(view.queryByText('Обновить фото')).toBeNull();
});

it('keeps a corporate job read-only', () => {
  store.set(gameDataAtom, {
    pda: true,
    edit: false,
    own: profile.id,
    profile: { ...profile, job: 'Агент Бэнь' },
  });
  const view = render(<CyberpunkPassport />);
  expect(view.queryByText('Изменить должность')).toBeNull();
  expect(view.getByText('Агент Бэнь')).toBeDefined();
});

it('shows saved reviews and EX without opening the registry in character setup', () => {
  store.set(gameDataAtom, { preview: true, profile });
  const view = render(<CyberpunkPassport />);
  expect(view.getByText('Мой паспорт')).toBeDefined();
  expect(view.getByText('Алекс')).toBeDefined();
  expect(view.queryByText('К поиску')).toBeNull();
  expect(view.queryByText('Изменить должность')).toBeNull();
  expect(view.queryByText('Оставить отзыв')).toBeNull();
  fireEvent.click(view.getByText('Статистика EX'));
  expect(view.getByText('Доставка')).toBeDefined();
});

it('can preview a new character without a document number', () => {
  store.set(gameDataAtom, {
    preview: true,
    profile: { ...profile, id: null, counts: [0, 0, 0], reviews: [], ex: 0, results: [] },
  });
  const view = render(<CyberpunkPassport />);
  expect(view.getByText('Номер ещё не выдан')).toBeDefined();
  expect(view.getByText('Пока нет отзывов.')).toBeDefined();
});

it('can change photo visibility in setup before and after passport issue', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      preview: true,
      profile: { ...profile, id: null, visible: false },
    });
    const view = render(<CyberpunkPassport />);
    const toggle = () => view.getByRole('switch', { name: 'Показывать фото' });
    expect(toggle().getAttribute('aria-checked')).toBe('false');
    fireEvent.click(toggle());
    expect(act).toHaveBeenCalledWith('visibility', { id: null });

    store.set(gameDataAtom, {
      preview: true,
      profile: { ...profile, visible: true, photo: 'example' },
    });
    view.rerender(<CyberpunkPassport />);
    expect(toggle().getAttribute('aria-checked')).toBe('true');
    expect(view.getByAltText('Фото')).toBeDefined();
    fireEvent.click(view.getByText('Обновить фото'));
    expect(act).toHaveBeenCalledWith('portrait', { id: profile.id });
    fireEvent.click(toggle());
    expect(act).toHaveBeenCalledWith('visibility', { id: profile.id });
  } finally {
    act.mockRestore();
  }
});

it('does not expose the photo switch when inspecting a card', () => {
  store.set(gameDataAtom, { card: true, profile });
  const view = render(<CyberpunkPassport />);
  expect(view.queryByText('Показывать фото')).toBeNull();
});

it('keeps buyback on the played document and sends no client price', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      final: true, step: 'ask_rep', seconds: 100,
      reports: [{
        document: profile.id, name: profile.name, level: 2, xp: 100, next: 200,
        xpGain: 100, funds: 150, gain: 50, items: [],
        offers: [{ id: 'one', name: 'Пальто', price: 90 }],
      }],
    });
    const view = render(<CyberpunkPassport />);
    fireEvent.click(view.getByText('Выкуп и опыт'));
    expect(view.getByText('Уровень 2 / 20')).toBeDefined();
    fireEvent.click(view.getByText('Выкупить · 90'));
    expect(act).toHaveBeenCalledWith('buy_asset', { document: profile.id, asset: 'one' });
    fireEvent.click(view.getByText('Назад'));
    expect(view.getByText('Хотите повысить репутацию игрока?')).toBeDefined();
  } finally {
    act.mockRestore();
  }
});

it('shows only owned starting items in the private preview', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      preview: true, profile, reports: [{
        document: profile.id, name: profile.name, level: 20, xp: 9550,
        funds: 0, items: [{ id: 'chip', name: 'Ирис', implant: true, preset: false }],
        offers: [],
      }],
    });
    const view = render(<CyberpunkPassport />);
    fireEvent.click(view.getByText('Прогресс и вещи'));
    expect(view.getByText('0 метасредств')).toBeDefined();
    fireEvent.click(view.getByRole('switch', { name: 'Установить на старте' }));
    expect(act).toHaveBeenCalledWith('preset', { id: profile.id, asset: 'chip' });
  } finally {
    act.mockRestore();
  }
});

it('does not expose the private catalog in the city registry', () => {
  store.set(gameDataAtom, { pda: true, profile });
  const view = render(<CyberpunkPassport />);
  expect(view.queryByText('Прогресс и вещи')).toBeNull();
  expect(view.queryByText('Выкуп и опыт')).toBeNull();
});
