import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { CyberpunkGarage } from './CyberpunkGarage';

const original = store.get(gameDataAtom);
const car = { index: 1, name: 'Старлайт', eta: 0, integrity: 78 };
const body = { index: 2, name: 'Платформа', eta: 0, integrity: 57, body: 1 };
const garage = { capacity: 1, registrationSeconds: 30, slots: [] };

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('keeps standalone car return and registration available', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      ...garage,
      active: car.name,
      canStore: true,
      unregistered: 'Купе',
      unregisteredRef: 'car-ref',
      canRegister: true,
    });
    const view = render(<CyberpunkGarage />);
    expect(view.getByText('Машины 0/1')).toBeDefined();
    expect(view.getByText('Кузов 0/1')).toBeDefined();
    expect(view.queryByText('Сдать кузов')).toBeNull();
    fireEvent.click(view.getByText('Вернуть в гараж'));
    expect(act).toHaveBeenCalledWith('store');
    fireEvent.click(view.getByText('Оформить · 30 с'));
    expect(act).toHaveBeenCalledWith('register', { car: 'car-ref' });
  } finally {
    act.mockRestore();
  }
});

it('returns a coupled pair in one action and warns about unloading', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      ...garage,
      active: car.name,
      towing: 1,
      canStore: 1,
    });
    const view = render(<CyberpunkGarage />);
    expect(view.getByText(/по отдельности/)).toBeDefined();
    expect(view.getByText(/Оборудование с деталями/)).toBeDefined();
    expect(view.getByText(/пустые ящики/)).toBeDefined();
    fireEvent.click(view.getByText('Сдать со сцепкой'));
    expect(act).toHaveBeenCalledTimes(1);
    expect(act).toHaveBeenCalledWith('store');
  } finally {
    act.mockRestore();
  }
});

it('stores a detached body by reference even when all car slots are used', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      ...garage,
      slots: [car],
      bodyInBay: body.name,
      bodyRef: 'body-ref',
      canStoreBody: 1,
    });
    const view = render(<CyberpunkGarage />);
    expect(view.getByText('Машины 1/1')).toBeDefined();
    expect(view.getByText('Кузов 0/1')).toBeDefined();
    expect(view.getByText(/отдельное бесплатное место/)).toBeDefined();
    expect(view.getByText(/выгрузят у терминала/)).toBeDefined();
    fireEvent.click(view.getByText('Сдать кузов'));
    expect(act).toHaveBeenCalledWith('storeBody', { body: 'body-ref' });
  } finally {
    act.mockRestore();
  }
});

it('shows each blocked return reason and rejects a missing body reference', () => {
  const busy = {
    ...garage,
    active: car.name,
    towing: 1,
    canStore: 0,
    storeReason: 'Освободите кузов от пассажиров.',
    bodyInBay: body.name,
    bodyRef: 'body-ref',
    canStoreBody: 0,
    bodyReason: 'Место для кузова занято.',
  };
  store.set(gameDataAtom, busy);
  const view = render(<CyberpunkGarage />);
  expect(view.getByText(busy.storeReason)).toBeDefined();
  expect(view.getByText(busy.bodyReason)).toBeDefined();
  for (const label of ['Сдать со сцепкой', 'Сдать кузов']) {
    expect(view.getByText(label).closest('button')?.disabled).toBe(true);
  }
  store.set(gameDataAtom, { ...busy, canStoreBody: 1, bodyRef: null });
  view.rerender(<CyberpunkGarage />);
  expect(view.getByText('Сдать кузов').closest('button')?.disabled).toBe(true);
});

it('counts and dispatches cars and bodies independently with server indices', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    const saved = {
      ...garage,
      slots: [body, car],
      canDispatch: true,
      bayClear: true,
    };
    store.set(gameDataAtom, saved);
    const view = render(<CyberpunkGarage />);
    expect(view.getByText('Машины 1/1')).toBeDefined();
    expect(view.getByText('Кузов 1/1')).toBeDefined();
    fireEvent.click(view.getByText('Вызвать'));
    expect(act).toHaveBeenCalledWith('dispatch', { index: car.index });
    store.set(gameDataAtom, { ...saved, active: 'Купе', canDispatch: false });
    view.rerender(<CyberpunkGarage />);
    expect(view.getByText('Вызвать').closest('button')?.disabled).toBe(true);
    fireEvent.click(view.getByText('Вызвать кузов'));
    expect(act).toHaveBeenCalledWith('dispatch', { index: body.index });
  } finally {
    act.mockRestore();
  }
});

it('blocks trailer delivery into a busy bay and keeps car delivery timers', () => {
  store.set(gameDataAtom, {
    ...garage,
    active: 'Купе',
    slots: [{ ...car, eta: 5 }, body],
    bayClear: false,
  });
  const view = render(<CyberpunkGarage />);
  expect(view.getByText('Освободите зону выдачи.')).toBeDefined();
  expect(view.getByText('Вызвать кузов').closest('button')?.disabled).toBe(true);
  expect(view.getByText('Доставка · 5 мин').closest('button')?.disabled).toBe(true);
});
