import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { Fabricator } from './Fabricator';

const original = store.get(gameDataAtom);
const data = {
  fabName: 'Рязнов',
  corporateRd: true,
  corporateRdOnline: true,
  partBrands: { ryaznov: 'Рязнов', tyazhmarsh: 'ТяжМарш', kowalski: 'Ковальски' },
  neuralManufacturer: 'kowalski',
  materials: [],
  SHEET_MATERIAL_AMOUNT: 100,
  designs: {
    barrel: {
      id: 'barrel',
      name: 'Пистолетный ствол',
      original_name: 'Pistol barrel',
      categories: ['/Оружие'],
      icon: 'barrel',
      desc: 'Ствол',
      cost: {},
      partPreviews: { tyazhmarsh: 'урон +20%, разброс +12%' },
    },
  },
};

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('prints the selected part brand and temporarily overrides it for neural printing', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, data);
    const view = render(<Fabricator />);
    const print = (partBrand: string, neural: number) => {
      fireEvent.click(view.getByText('Пистолетный ствол'));
      expect(act).toHaveBeenLastCalledWith('build', {
        ref: 'barrel',
        amount: 1,
        partBrand,
        neural,
      });
    };
    print('ryaznov', 0);
    fireEvent.click(view.getByText('ТяжМарш'));
    print('tyazhmarsh', 0);
    fireEvent.click(view.getByText(/Через нейроинтерфейс/));
    print('kowalski', 1);
    fireEvent.click(view.getByText(/Через нейроинтерфейс/));
    print('tyazhmarsh', 0);
  } finally {
    act.mockRestore();
  }
});

it('hides corporate designs when the research server is offline', () => {
  store.set(gameDataAtom, { ...data, corporateRdOnline: false });
  const view = render(<Fabricator />);
  expect(view.queryByText('Пистолетный ствол')).toBeNull();
  expect(view.getByText('Сервер R&D недоступен')).toBeTruthy();
});
