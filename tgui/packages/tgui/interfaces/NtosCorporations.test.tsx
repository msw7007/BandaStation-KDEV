import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { type CorporateInterfaceData, NtosCorporationsContent } from './NtosCorporations';

afterEach(cleanup);

function renderCompany(
  maxTier: number,
  canManage = true,
  project?: CorporateInterfaceData['corporations'][number]['project'],
) {
  const branches = ['Финансы', 'Сеть', 'Нейрофизиология', 'Охрана'];
  const company: CorporateInterfaceData['corporations'][number] = {
    group: '',
    direction: '',
    combatDoctrine: '',
    hidden: false,
    canCouncilVote: false,
    subsidiaries: [],
    experience: 0,
    researchPoints: 0,
    influence: 0,
    accountId: 1,
    debt: 0,
    taxDebt: 0,
    taxPaid: 0,
    serviceAutoEnabled: false,
    serviceChip: false,
    agentPool: 0,
    agentsAvailable: 0,
    defaultWage: 0,
    maxWage: 0,
    payrollMinutes: 0,
    employees: [],
    researchData: [],
    technologies: [],
    subscribers: 0,
    serviceMedical: false,
    serviceTechnical: false,
    serviceDelivery: false,
    services: [],
    serviceRequests: [],
    cargoTracking: [],
    contracts: [],
    vendors: [],
    foreignTechBonus: 0,
    stolenTechnologies: [],
    stolenProgress: [],
    id: 'benn',
    name: 'Бэнь',
    maxTier,
    project,
    level: 1,
    canManage,
    paidLevels: true,
    nextLevelCost: 90000,
    balance: 90000,
    subscriptionCost: 125,
    canSubscribe: true,
    history: [],
    profitRecords: [],
    edicts: [
      {
        id: 'corporate_subscription', level: 0, description: 'Условия подписки',
        name: 'Подписка', price: 0, active: true, locked: false,
      },
      ...Array.from({ length: maxTier }, (_, i) =>
        branches.map((branch, j) => ({
          id: 'id-' + i + '-' + j,
          name: branch + ' ' + (i + 1),
          description: 'Описание ' + branch,
          level: i + 1,
          branch,
          active: i === 0 && j === 0,
          locked: i > 0,
          price: 20000,
        })),
      ).flat(),
    ],
  };
  const data = { corporations: [company], programSection: 'management', accountBalance: 0 };
  return render(<NtosCorporationsContent data={data} act={() => {}} />);
}

it('opens the four-column management grid, quotes paid picks and previews locked tiers', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    const view = renderCompany(4);
    fireEvent.click(view.getByText('Эдикты'));
    expect(view.getByText('Условия подписки')).toBeDefined();
    expect(view.container.querySelectorAll('.CorporateInterface__edictSwitch')).toHaveLength(16);
    fireEvent.click(view.getByText('Финансы 1'));
    expect(view.getByText('Эдикт действует до конца раунда.')).toBeDefined();
    fireEvent.click(view.getByText('Охрана 4'));
    expect(view.getByText('Нужно открыть T4.')).toBeDefined();
    expect(view.queryByText(/^Принять/)).toBeNull();
    fireEvent.click(view.getByText('Сеть 1'));
    fireEvent.click(view.getByText(/^Принять за/));
    expect(act.mock.calls.at(-1)?.[0]).toBe('choose_edict');
    expect(act.mock.calls.at(-1)?.[1]).toEqual({
      corporation_id: 'benn', edict_id: 'id-0-1', price: 20000, confirmed: 1,
    });
    fireEvent.click(view.getByText(/^Открыть T2/));
    expect(act.mock.calls.at(-1)?.[0]).toBe('buy_level_upgrade');
    expect(act.mock.calls.at(-1)?.[1]).toEqual({ corporation_id: 'benn', target_level: 2 });
  } finally {
    act.mockRestore();
  }
});

it('limits smaller companies to T3 and leaves a read-only preview for ordinary employees', () => {
  const view = renderCompany(3, false);
  fireEvent.click(view.getByText('Эдикты'));
  expect(view.container.querySelectorAll('.CorporateInterface__edictSwitch')).toHaveLength(12);
  expect(view.queryByText('Сеть 4')).toBeNull();
  expect(view.getByText('Эдикты принимает представитель корпорации.')).toBeDefined();
  expect(view.queryByText(/^Принять/)).toBeNull();
});

it('sends the displayed customer tariff with a subscription request', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    const view = renderCompany(3, false);
    fireEvent.click(view.getByText('Услуги'));
    fireEvent.click(view.getByText('Оформить подписку'));
    expect(act.mock.calls.at(-1)?.[0]).toBe('subscribe');
    expect(act.mock.calls.at(-1)?.[1]).toEqual({ corporation_id: 'benn', price: 125 });
  } finally {
    act.mockRestore();
  }
});

it('shows construction controls only when the server permits placement', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    const view = renderCompany(4, true, {
      name: 'Гнездо Дракона', service: 'Гнездо', description: 'Капсулы',
      active: false, researched: true, subscribed: false, canPlace: true,
    });
    fireEvent.click(view.getByText('Эдикты'));
    fireEvent.click(view.getByText('Выбрать площадку'));
    expect(act.mock.calls.at(-1)?.[0]).toBe('project_place');
    expect(act.mock.calls.at(-1)?.[1]).toEqual({ corporation_id: 'benn' });
    fireEvent.click(view.getByText('Услуги'));
    expect(view.queryByText('Выбрать площадку')).toBeNull();
  } finally {
    act.mockRestore();
  }
});

it('allows subscribers to invoke a completed project without management clearance', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    const view = renderCompany(4, false, {
      name: 'Гнездо Дракона', service: 'Найти капсулу', description: 'Капсулы',
      active: true, subscribed: true,
    });
    fireEvent.click(view.getByText('Услуги'));
    fireEvent.click(view.getByText('Найти капсулу'));
    expect(act.mock.calls.at(-1)?.[0]).toBe('project_use');
    expect(view.queryByText('Поставить или снять маяк')).toBeNull();
  } finally {
    act.mockRestore();
  }
});

it('sends only an action for a saved form and blocks empty slots', () => {
  const sent: string[] = [];
  const view = render(<NtosCorporationsContent data={{
    programSection: 'nanites', corporations: [], accountBalance: 0,
    nanites: { name: 'Тест', hair: 'Боб', height: 100, width: 100, first: true, second: false },
  }} act={(id, payload) => sent.push(id + '/' + payload?.command)} />);
  fireEvent.click(view.getByText('Облик 2'));
  fireEvent.click(view.getByText('Облик 1'));
  expect(sent).toEqual(['morph/use1']);
});
