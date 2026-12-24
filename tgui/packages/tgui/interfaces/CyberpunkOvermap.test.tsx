import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { CyberpunkOvermap } from './CyberpunkOvermap';

const original = store.get(gameDataAtom);
const map = {
  cells: [
    {
      x: 0,
      y: 1,
      name: 'Съезд к Хабу',
      biome: 'coast',
      height: 20,
      hub: true,
      roads: 2,
      trails: 4,
    },
    {
      x: 1,
      y: 1,
      name: 'Шахта',
      biome: 'high',
      height: 1200,
      mine: true,
      roads: 0,
      trails: 10,
    },
    {
      x: 0,
      y: 0,
      name: 'Брайт-Сити',
      biome: 'low',
      height: 115,
      city: true,
      roads: 5,
      trails: 0,
    },
    {
      x: 1,
      y: 0,
      name: 'Плато',
      biome: 'plateau',
      height: 800,
      roads: 8,
      trails: 1,
    },
  ],
  side: 2,
  span: 5,
  transport: 'Пешком',
  position: { x: 0, y: 0, dx: 4, dy: 0 },
  marks: { '1,0': [{ name: 'Свалка', symbol: 'scrap', dx: 0, dy: 0 }] },
  heights: Array.from({ length: 100 }, (_, i) => (i === 94 ? 950 : 20)),
  tiers: Array.from({ length: 100 }, (_, i) => (i === 94 ? 2 : 0)),
  cliffs: [[94, 1]],
  ramps: [[95, 1], [96, 1]],
  symbols: { city: 'Y2l0eQ==', mine: 'bWluZQ==', hub: 'aHVi', scrap: 'c2NyYXA=' },
};

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('places the live pin on the physical tile, with north at the top', () => {
  store.set(gameDataAtom, map);
  const view = render(<CyberpunkOvermap />);
  const pin = view.container.querySelector<HTMLElement>('.Overmap__pin');
  expect(pin?.style.left).toBe('90%');
  expect(pin?.style.top).toBe('90%');
  expect(view.getByText('Тайл 5, 1 · 5×5')).toBeDefined();
  expect(view.getByText('Ступень 2 · 950 м')).toBeDefined();
  expect(
    view.getByLabelText('Брайт-Сити (0,0)').getAttribute('aria-current'),
  ).toBe('location');
});

it('inspects landmarks locally without requesting travel or moving the GPS pin', () => {
  const dispatch = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, map);
    const view = render(<CyberpunkOvermap />);
    for (const [label, symbol] of [
      ['Брайт-Сити (0,0)', map.symbols.city],
      ['Шахта (1,1)', map.symbols.mine],
      ['Съезд к Хабу (0,1)', map.symbols.hub],
      ['Плато (1,0) · Свалка', map.symbols.scrap],
    ]) {
      const icon = view.getByLabelText(label).querySelector('img');
      expect(icon?.getAttribute('src')).toBe(`data:image/png;base64,${symbol}`);
      expect(
        view.container.querySelector(`aside img[src="data:image/png;base64,${symbol}"]`),
      ).toBeTruthy();
    }
    fireEvent.click(view.getByText('Свалка (1,0)'));
    expect(view.getByText('Координаты (1,0)')).toBeDefined();
    expect(view.getByText('Сектор (0,0)')).toBeDefined();
    fireEvent.click(view.getByText('Моя позиция'));
    expect(view.getByText('Местность')).toBeDefined();
    expect(view.queryByText('Координаты (1,0)')).toBeNull();
    expect(dispatch.mock.calls.some(([action]) => action === 'travel')).toBe(
      false,
    );
  } finally {
    dispatch.mockRestore();
  }
});

it('lists every beacon with its own tile and promotes the next active marker', () => {
  const [scrap] = map.marks['1,0'];
  const relay = { name: 'Ретранслятор', symbol: 'relay', dx: 4, dy: 3 };
  const data = {
    ...map,
    symbols: { ...map.symbols, relay: 'cmVsYXk=' },
    marks: { '1,0': [scrap, relay] },
  };
  store.set(gameDataAtom, data);
  const view = render(<CyberpunkOvermap />);
  const sector = view.getByLabelText('Плато (1,0) · Свалка · Ретранслятор');
  expect(sector.querySelector('.Overmap__count')?.textContent).toBe('2');
  expect(sector.querySelector('img')?.getAttribute('src')).toBe(
    `data:image/png;base64,${map.symbols.scrap}`,
  );
  expect(view.getByText('Тайл 1, 1')).toBeDefined();
  fireEvent.click(view.getByText('Ретранслятор (1,0)'));
  expect(view.getByText('Координаты (1,0)')).toBeDefined();
  expect(view.getAllByText('Тайл 1, 1')).toHaveLength(2);
  expect(view.getAllByText('Тайл 5, 4')).toHaveLength(2);
  store.set(gameDataAtom, { ...data, marks: { '1,0': [relay] } });
  view.rerender(<CyberpunkOvermap />);
  expect(view.queryByText(/Свалка/)).toBeNull();
  expect(view.queryByText('Тайл 1, 1')).toBeNull();
  expect(view.getAllByText('Тайл 5, 4')).toHaveLength(2);
  const remaining = view.getByLabelText('Плато (1,0) · Ретранслятор');
  expect(remaining.querySelector('.Overmap__count')).toBeNull();
  expect(remaining.querySelector('img')?.getAttribute('src')).toBe(
    `data:image/png;base64,${data.symbols.relay}`,
  );
});

it('plots local beacons on the correct squares without hiding the player', () => {
  const [scrap] = map.marks['1,0'];
  store.set(gameDataAtom, {
    ...map,
    position: { x: 1, y: 0, dx: 4, dy: 4 },
    marks: {
      '1,0': [scrap, { name: 'Гараж', symbol: 'garage', dx: 4, dy: 4 }],
    },
  });
  const view = render(<CyberpunkOvermap />);
  const tiles = view.container.querySelectorAll('.Overmap__tiles i');
  expect(tiles).toHaveLength(25);
  expect(tiles[4].getAttribute('title')).toBe('Гараж');
  expect(tiles[4].classList.contains('is-here')).toBe(true);
  expect(tiles[20].getAttribute('title')).toBe('Свалка');
  expect(view.container.querySelectorAll('.Overmap__tiles i[title]')).toHaveLength(2);
});

it('keeps same-name sites distinct in the same sector', () => {
  const [scrap] = map.marks['1,0'];
  store.set(gameDataAtom, {
    ...map,
    marks: { '1,0': [scrap, { ...scrap, dx: 4, dy: 4 }] },
  });
  const view = render(<CyberpunkOvermap />);
  const entries = view.getAllByText('Свалка (1,0)');
  expect(entries).toHaveLength(2);
  expect(entries[0].textContent).toContain('Тайл 1, 1');
  expect(entries[1].textContent).toContain('Тайл 5, 5');
});

it('distinguishes highway and dirt exits without disclosing unmarked sites', () => {
  store.set(gameDataAtom, { ...map, marks: {} });
  const view = render(<CyberpunkOvermap />);
  const sector = view.getByLabelText('Плато (1,0)');
  expect(sector.querySelector('img')).toBeNull();
  expect(view.queryByText(/Свалка/)).toBeNull();
  expect(sector.querySelector('.Overmap__roads path')?.getAttribute('d')).toBe(
    'M20 20H0',
  );
  expect(sector.querySelector('.Overmap__trails path')?.getAttribute('d')).toBe(
    'M20 20V0',
  );
  const legend = view.container.querySelector('.Overmap__legend');
  expect(legend?.textContent).toContain('Трасса');
  expect(legend?.textContent).toContain('Грунтовка');
  fireEvent.click(view.getByText('Съезд к Хабу (0,1)'));
  expect(view.getByText('Координаты (0,1)')).toBeDefined();
  const exits = Array.from(view.container.querySelectorAll('.Overmap__route'));
  expect(exits.map((exit) => exit.textContent)).toEqual(['ГрунтовкаВ', 'ТрассаЮ']);
  fireEvent.click(view.getByLabelText('Шахта (1,1)'));
  expect(view.queryByText('Бездорожье')).toBeNull();
  expect(view.getByText('Ю · З')).toBeDefined();
});
