import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { CyberpunkCorporateResearch } from './CyberpunkCorporateResearch';
import { type CorporateResearch, ForeignTechnologyPanel } from './NtosCorporations';

const original = store.get(gameDataAtom);
const sample = {
  experiment: 'Разобрать два блока',
  experiment_hint: 'Подойдёт ручная модель.',
  experiment_progress: 1,
  experiment_required: 2,
  experiment_done: false,
};
const node = {
  id: 'memory',
  name: 'Память',
  tier: 2,
  cost: 50,
  baseCost: 50,
  discount: 0,
  prereqIds: ['base'],
  unlockIds: [],
  dataType: 'data',
  direction: 'Сеть',
  description: 'Расширение памяти',
  outputs: ['Шифровальный модуль'],
  unlocked: false,
  canUnlock: true,
  ...sample,
};
const base = {
  ...node,
  id: 'base',
  tier: 1,
  name: 'Базовые технологии',
  direction: 'Общее',
  outputs: ['Контроллер'],
  prereqIds: [],
  unlocked: true,
  exportable: true,
  experiment: null,
};
const company: CorporateResearch = {
  id: 'benn',
  name: 'Бэнь',
  canManage: true,
  researchPoints: 100,
  technologies: [base, node],
  foreignTechBonus: 0,
  stolenProgress: [],
  stolenTechnologies: [],
};

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('allows submission after prerequisites and research only after the experiment', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, { corporation: company });
    const view = render(<CyberpunkCorporateResearch />);
    fireEvent.click(view.getByText('Эксперименты'));
    expect(view.getByText(/Эксперимент · 1\/2/)).toBeDefined();
    expect(view.getByText(sample.experiment_hint)).toBeDefined();
    expect(view.getByText(/Образец будет уничтожен/)).toBeDefined();
    expect(view.queryByText('Изучить')).toBeNull();
    const ids = { corporation_id: company.id, technology_id: node.id };
    fireEvent.click(view.getByText('Сдать образец'));
    expect(act).toHaveBeenCalledWith('submit_experiment', ids);
    const done = { ...node, experiment_progress: 2, experiment_done: true };
    store.set(gameDataAtom, { corporation: { ...company, technologies: [base, done] } });
    view.rerender(<CyberpunkCorporateResearch />);
    expect(view.queryByText('Сдать образец')).toBeNull();
    expect(view.getByText(/Эксперимент выполнен · 2\/2/)).toBeDefined();
    fireEvent.click(view.getByText('Изучить'));
    expect(act).toHaveBeenCalledWith('unlock_technology', ids);
  } finally {
    act.mockRestore();
  }
});

it('shows future requirements without a submission and directs employees to the analyzer', () => {
  const locked = { ...company, technologies: [{ ...base, unlocked: false }, node] };
  store.set(gameDataAtom, { corporation: locked });
  const view = render(<CyberpunkCorporateResearch />);
  fireEvent.click(view.getByText('Будущее'));
  expect(view.getByText(sample.experiment)).toBeDefined();
  expect(view.queryByText('Сдать образец')).toBeNull();
  expect(view.getByText('Изучить').closest('button')?.disabled).toBe(true);
  store.set(gameDataAtom, { corporation: { ...company, canManage: false } });
  view.rerender(<CyberpunkCorporateResearch />);
  fireEvent.click(view.getByText('Доступно'));
  expect(view.getByText(/Передайте образец в анализатор/)).toBeDefined();
  expect(view.queryByText('Сдать образец')).toBeNull();
  expect(view.getByText('Изучить').closest('button')?.disabled).toBe(true);
});

it('filters by item, sample and direction and preserves disk export', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      corporation: company,
      disk: { name: 'Диск', blank: true, technologyKeys: [] },
    });
    const view = render(<CyberpunkCorporateResearch />);
    fireEvent.click(view.getByText('Все'));
    const search = view.getByPlaceholderText(/Название, предмет/);
    fireEvent.change(search, { target: { value: 'шифровальный' } });
    expect(view.getByText('Память')).toBeDefined();
    expect(view.queryByText('Базовые технологии')).toBeNull();
    fireEvent.change(search, { target: { value: 'подойдет' } });
    expect(view.getByText('Память')).toBeDefined();
    fireEvent.change(search, { target: { value: '' } });
    fireEvent.click(view.getByText('Все направления'));
    fireEvent.click(view.getByRole('button', { name: 'Общее' }));
    expect(view.queryByText('Память')).toBeNull();
    fireEvent.click(view.getByText('На диск'));
    fireEvent.click(view.getByText('Скачать данные на диск'));
    expect(act).toHaveBeenCalledWith('download_corporate_disk', { technology_id: base.id });
  } finally {
    act.mockRestore();
  }
});

it('allows foreign investment up to 100% and keeps the experiment tied to its source', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    const record = {
      id: 'engine', name: 'Двигатель', source: 'starlight', sourceName: 'Старлайт', ...sample,
    };
    const panel = (progress: number) => (
      <ForeignTechnologyPanel
        corporation={{ ...company, stolenProgress: [{ ...record, progress }] }}
      />
    );
    const view = render(panel(99));
    const ids = { corporation_id: company.id, technology_id: record.id, source: record.source };
    fireEvent.click(view.getByText('+1%'));
    expect(act).toHaveBeenCalledWith('invest_foreign_tech', { ...ids, points: 20 });
    view.rerender(panel(100));
    expect(view.queryByText('+1%')).toBeNull();
    expect(view.getByText(/Завершите эксперимент для импорта/)).toBeDefined();
    fireEvent.click(view.getByText('Сдать образец'));
    expect(act).toHaveBeenCalledWith('submit_experiment', ids);
  } finally {
    act.mockRestore();
  }
});
