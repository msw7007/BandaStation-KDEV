import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { VehicleCabin } from './common/VehicleCabin';

const original = store.get(gameDataAtom);
const tariff = { base: 10, distance: 2, wait: 5 };

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('keeps quick controls out of the taximeter and lets drivers start a trip', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, { driver: true, editable: true, tariff });
    const view = render(<VehicleCabin />);
    expect(view.queryByText('Ремень безопасности')).toBeNull();
    expect(view.queryByText('Блокировка дверей снаружи')).toBeNull();
    fireEvent.click(view.getByText('Включить таксометр'));
    expect(act.mock.calls.at(-1)?.[0]).toBe('startTaxi');
  } finally {
    act.mockRestore();
  }
});

it('shows only the personal fare for an onboard passenger', () => {
  store.set(gameDataAtom, {
    driver: false,
    tariff,
    trip: 4,
    fares: [{ name: 'Пассажир', due: 17 }],
  });
  const view = render(<VehicleCabin />);
  expect(view.getByText('Ваш счёт')).toBeDefined();
  expect(view.getByText('17 кр.')).toBeDefined();
  expect(view.queryByText('Включить таксометр')).toBeNull();
});
