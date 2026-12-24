import { expect, it } from 'bun:test';
import { cleanup, render } from '@testing-library/react';

import { gameDataAtom, store } from '../events/store';
import { Biogenics } from './Biogenics';

it('keeps the cartridge controls and growth actions in the correct station state', () => {
  const previous = store.get(gameDataAtom);
  try {
    const reagents = { flesh: 0, biomass: 0, mutagen: 0 };
    store.set(gameDataAtom, reagents);
    const view = render(<Biogenics />);
    expect(view.getByText('Выдать картридж')).toBeDefined();
    expect(view.queryByText('Запустить клонирование')).toBeNull();

    const loaded = {
      ...reagents,
      sample: { name: 'Проба кошки', ref: '[0x1]', genotype: 'G+ / G+' },
      tissues: [{ name: 'Лёгкие', effects: 'G+ дыхание' }],
    };
    store.set(gameDataAtom, loaded);
    view.rerender(<Biogenics />);
    expect(view.getByText('G+ / G+')).toBeDefined();
    expect(
      view.getByText('Пополните резервуар для выращивания ткани.'),
    ).toBeDefined();
    expect(view.getByText('Запустить клонирование')).toBeDefined();

    store.set(gameDataAtom, {
      ...loaded,
      sample: { ...loaded.sample, tissueOnly: true },
    });
    view.rerender(<Biogenics />);
    expect(view.getByText('Органы и кожа')).toBeDefined();
    expect(view.queryByText('Запустить клонирование')).toBeNull();
    expect(view.queryByText('Обработка пробы')).toBeNull();

    store.set(gameDataAtom, {
      ...loaded,
      growth: { remaining: 95, duration: 120 },
    });
    view.rerender(<Biogenics />);
    expect(view.getByText('Осталось 1:35')).toBeDefined();
    expect(view.queryByText('Вырастить')).toBeNull();
    expect(view.queryByText('Запустить клонирование')).toBeNull();
  } finally {
    cleanup();
    store.set(gameDataAtom, previous);
  }
});
