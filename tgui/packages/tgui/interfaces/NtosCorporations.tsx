import type { MouseEvent as ReactMouseEvent, ReactNode } from 'react';
import { useState } from 'react';
import {
  Box,
  Icon,
  LabeledList,
  Table,
  Tooltip,
} from 'tgui-core/components';
import { formatMoney } from 'tgui-core/format';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { CyberpunkDispatch, type StaffDispatchData } from './common/CyberpunkDispatch';
import { CyberpunkDropdown } from './common/CyberpunkDropdown';
import { CyberpunkPicker, type PickerRow } from './common/CyberpunkPicker';
import { CyberpunkToggle } from './common/CyberpunkToggle';
import { ContractCreation } from './NtosContracts';

type CorporateData = {
  type: string;
  amount: number;
};

type CorporateTechnology = {
  id: string;
  name: string;
  tier: number;
  cost: number;
  baseCost: number;
  discount: number;
  prereq?: string;
  prereqIds: string[];
  unlockIds: string[];
  dataType: string;
  description: string;
  unlocked: BooleanLike;
  canUnlock: BooleanLike;
  standard?: BooleanLike;
  exportable?: BooleanLike;
  openResearch?: BooleanLike;
};

type CorporateSubsidiary = {
  id: string;
  name: string;
  manufacturer: string;
  focus: string;
  dataType: string;
};

type CorporateEdict = {
  id: string;
  name: string;
  level: number;
  description: string;
  rank?: number;
  active: BooleanLike;
  locked: BooleanLike;
  replacements?: { id: string; name: string }[];
  switchCost: number;
};

type CorporateService = {
  id: string;
  label: string;
  description: string;
  icon: string;
  enabled: BooleanLike;
};

type CorporateServiceRequest = {
  id: number;
  service: string;
  customer: string;
  cost: number;
  status: string;
  age: string;
};

type CorporateContract = {
  id: number;
  title: string;
  type: string;
  target: string;
  status: string;
  payment: number;
  deadline: string;
  canCancel?: BooleanLike;
  canConfirm?: BooleanLike;
  canCollectResources?: BooleanLike;
};

type CorporateVendor = {
  name: string;
  area: string;
  sales: number;
  revenue: number;
  lastProduct?: string;
};

type CorporateProfitRecord = {
  source: string;
  kind: string;
  count: number;
  gross: number;
  net: number;
  tax: number;
  lastAmount: number;
  lastNet: number;
  lastTax: number;
  lastSeen?: string;
};

type GovernmentTaxMonitor = {
  businesses: {
    id: number;
    name: string;
    owner: string;
    legal: BooleanLike;
    taxDebt: number;
    taxPaid: number;
    balance: number;
    debt: number;
    area: string;
    taxRate: number;
    overdue: BooleanLike;
  }[];
  corporations: {
    id: string;
    name: string;
    taxDebt: number;
    taxPaid: number;
    balance: number;
    debt: number;
    taxRate: number;
    overdue: BooleanLike;
  }[];
  accounts: {
    id: number;
    name: string;
    balance: number;
    debt: number;
  }[];
  housing: {
    areaKey: string;
    area: string;
    rent: number;
    apartments: number;
  }[];
  businessDefaultTaxRate: number;
  council?: {
    emergencyActive: BooleanLike;
    directive: string;
    pendingDirective?: string | null;
    directiveVotes?: number;
    requiredDirectiveVotes: number;
    yesVotes: number;
    noVotes: number;
    requiredVotes: number;
    votes: {
      name: string;
      vote: BooleanLike;
      at: string;
    }[];
  };
};

type Corporation = {
  id: string;
  name: string;
  group: string;
  direction: string;
  combatDoctrine: string;
  hidden: BooleanLike;
  canManage: BooleanLike;
  canCouncilVote: BooleanLike;
  subsidiaries: CorporateSubsidiary[];
  level: number;
  experience: number;
  nextLevelAt?: number;
  paidLevels?: BooleanLike;
  minorEdictProgression?: BooleanLike;
  nextLevelCost?: number;
  researchPoints: number;
  influence: number;
  accountId: number;
  balance: number;
  debt: number;
  taxDebt: number;
  taxPaid: number;
  serviceAutoEnabled: BooleanLike;
  serviceChip: BooleanLike;
  agentPool: number;
  agentsAvailable: number;
  personnelClearance?: number;
  ownEmployeeKey?: string;
  payrollEnabled?: BooleanLike;
  defaultWage: number;
  maxWage: number;
  payrollMinutes: number;
  supplyEnabled?: BooleanLike;
  supplyAutoEnabled?: BooleanLike;
  employees: {
    key: string;
    name: string;
    role: string;
    wage: number;
    accountId?: number;
    lastSeen: string;
    clearance: number;
    class?: string;
  }[];
  researchData: CorporateData[];
  technologies: CorporateTechnology[];
  edicts: CorporateEdict[];
  subscribers: number;
  subscriptionCost: number;
  canSubscribe?: BooleanLike;
  serviceMedical: BooleanLike;
  serviceTechnical: BooleanLike;
  serviceDelivery: BooleanLike;
  services: CorporateService[];
  serviceRequests: CorporateServiceRequest[];
  cargoTracking: {
    ref: string;
    name: string;
    status: string;
    position: string;
    canClear: BooleanLike;
  }[];
  contracts: CorporateContract[];
  vendors: CorporateVendor[];
  profitRecords: CorporateProfitRecord[];
  taxMonitor?: GovernmentTaxMonitor;
  foreignTechBonus: number;
  stolenTechnologies: {
    id: string;
    name: string;
    source: string;
    sourceName: string;
  }[];
  stolenProgress: {
    id: string;
    name: string;
    source: string;
    sourceName: string;
    progress: number;
  }[];
  history: string[];
};

const externalOrderStates = {
  scheduled: 'Готовится к вылету',
  approach: 'В пути',
  descend: 'Снижается',
  landing: 'На площадке',
  delivered: 'Груз выгружен',
  refunded: 'Отменён, оплата возвращена',
  cancelled: 'Отменён, возврат не прошёл',
} as const;

type ExternalTradeOrder = {
  id: number;
  product: string;
  quantity: number;
  landing: string;
  status: keyof typeof externalOrderStates;
  progress: number;
  etaDay?: number | null;
  etaMinutes?: number | null;
  delayReason?: string | null;
};

type ExternalTradeOffer = {
  personal?: boolean;
  hasDropSpace: BooleanLike;
  landing?: string;
  deliveryMinutes: number;
  orders?: ExternalTradeOrder[];
};

type SupplyVendor = {
  id: string;
  name: string;
  area: string;
  candidate: BooleanLike;
  pending: BooleanLike;
  canRefill: BooleanLike;
  products: { id: string; name: string; stock: number; capacity: number }[];
};

export type CorporateInterfaceData = {
  accessDenied?: BooleanLike;
  accessDeniedReason?: string;
  availableCatalogs?: { id: string; name: string; installed: BooleanLike; canInstall: BooleanLike }[];
  corporateSoftwareKey?: BooleanLike;
  programSection?: string;
  hireCandidates?: PickerRow[];
  supplyVendors?: SupplyVendor[];
  canManageSupply?: BooleanLike;
  canManageTrade?: BooleanLike;
  corporateApps?: { id: string; name: string; installed: BooleanLike }[];
  staffDispatch?: StaffDispatchData;
  miningFlight?: {
    status: string;
    stop?: string;
    seconds: number;
    canCall: BooleanLike;
  };
  accountName?: string;
  accountBalance: number;
  corporations: Corporation[];
  dungeonContracts?: boolean;
  selected?: Corporation;
  externalTrade?: ExternalTradeOffer;
};

const displayTabs = [
  ['state', 'Состояния'],
  ['services', 'Услуги'],
  ['research', 'Изучение и реверс'],
  ['edicts', 'Эдикты'],
  ['contracts', 'Контракты'],
];

const displayGovernmentTabs = [
  ['state', 'Состояния'],
  ['taxes', 'Налоги'],
  ['contracts', 'Контракты'],
];
const contractTypes = [
  ['delivery', 'Перевозка'],
  ['repair', 'Ремонт'],
  ['build', 'Стройка'],
  ['mining', 'Запрос'],
  ['sabotage', 'Саботаж'],
  ['dungeon', 'Экспедиция в подземелье'],
];

export const NtosCorporations = () => {
  const { act, data } = useBackend<CorporateInterfaceData>();
  const personalMarket = !!data.externalTrade?.personal;

  return (
    <NtosWindow width={personalMarket ? 680 : 980} height={personalMarket ? 440 : 760}>
      <NtosWindow.Content scrollable className="CyberpunkPanel StyleGuide CorporateInterface">
        <NtosCorporationsContent data={data} act={act} />
      </NtosWindow.Content>
    </NtosWindow>
  );
};

export function NtosCorporationsContent(props: {
  data: CorporateInterfaceData;
  act: (action: string, payload?: Record<string, unknown>) => void;
}) {
  const { act, data } = props;
  const { accountName, accountBalance = 0, corporations = [], selected } = data;
  const visibleCorporation = selected || corporations[0];
  const [activeTab, setActiveTab] = useState('state');
  const [dataType, setDataType] = useState('general');
  const [amount, setAmount] = useState('10');
  if (data.programSection === 'patrol' && data.staffDispatch) {
    return <CyberpunkDispatch data={data.staffDispatch} act={act} />;
  }
  if (data.externalTrade?.personal) {
    return (
      <ExternalTradeTab
        offer={data.externalTrade}
        balance={accountBalance}
        act={act}
      />
    );
  }
  const corporationTabs =
    visibleCorporation?.id === 'government'
      ? displayGovernmentTabs
      : data.externalTrade
        ? [...displayTabs, ['trade', 'Внешний рынок']]
        : displayTabs;
  const supplements = [
    ...(data.hireCandidates && visibleCorporation?.personnelClearance
      ? [['personnel', 'Сотрудники']]
      : []),
    ...(data.staffDispatch
      ? [['staff', data.staffDispatch.districts ? 'Патрули' : 'Диспетчерская']]
      : []),
    ...(data.miningFlight ? [['miningFlight', 'Шахтный АВИ']] : []),
    ...(data.supplyVendors ? [['supply', 'Снабжение']] : []),
  ];
  const sectionTabs: Record<string, string[][]> = {
    management: [['state', 'Состояние'], ['services', 'Услуги'], ['edicts', 'Эдикты'],
      ...supplements],
    personnel: [['personnel', 'Сотрудники']],
    technology: [['research', 'Технологии']],
    orders: [['trade', 'Доставка']],
    contracts: [['contracts', 'Контракты']],
    catalog: [['catalog', 'Программы']],
  };
  const availableTabs = sectionTabs[data.programSection || ''] || [...corporationTabs, ...supplements];
  const activeCorporationTab = availableTabs.some(([id]) => id === activeTab)
    ? activeTab
    : availableTabs[0][0];

  if (data.accessDenied) {
    return (
      <div className="StyleGuide__placeholder">
        {data.accessDeniedReason || 'Корпоративный допуск отозван или недоступен.'}
      </div>
    );
  }

  return (
    <>
        <div className="StyleGuide__header CorporateInterface__header">
          <div>
            <div className="CorporateInterface__eyebrow">КОРПОРАТИВНЫЙ РЕЕСТР</div>
            <h1>Корпорации</h1>
          </div>
          <div className="CorporateInterface__account">
            <span>{accountName || 'Нет ID-счета'}</span>
            <b>{formatCredits(accountBalance)}</b>
            <em>{corporations.length} сущн.</em>
          </div>
        </div>

        <div className="CorporateInterface__layout">
          <aside className="StyleGuide__blockShell CorporateInterface__side">
            <div className="StyleGuide__blockTitle">Сущности</div>
            <div className="CorporateInterface__entityList">
              {!corporations.length ? (
                <div className="StyleGuide__placeholder">Корпораций нет.</div>
              ) : (
                corporations.map((corporation) => (
                  <button
                      key={corporation.id}
                      type="button"
                      className={[
                        'StyleGuide__dataCard',
                        visibleCorporation?.id === corporation.id && 'active',
                        corporation.hidden && 'restricted',
                      ]
                      .filter(Boolean)
                      .join(' ')}
                    onClick={() =>
                      act('select', { corporation_id: corporation.id })
                    }
                  >
                    <div className="StyleGuide__dataCardContent">
                      <b>{corporation.name}</b>
                      <span>{corporation.group}</span>
                    </div>
                  </button>
                ))
              )}
            </div>
          </aside>

          <main className="CorporateInterface__main">
            {!!data.availableCatalogs?.length && (
              <div className="StyleGuide__blockShell CorporateInterface__actions">
                {data.availableCatalogs.map((catalog) => (
                  <button key={catalog.id} type="button" className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                    disabled={!!catalog.installed || !catalog.canInstall}
                    onClick={() => act('install_corporate_catalog', { corporation_id: catalog.id })}>
                    {catalog.installed ? 'Каталог установлен' : catalog.canInstall ? 'Скачать каталог' : 'Нужен ключ'} · {catalog.name}
                  </button>
                ))}
              </div>
            )}
            {!visibleCorporation ? (
              <div className="StyleGuide__blockShell">
                <div className="StyleGuide__placeholder">
                  В корпоративном реестре нет активных сущностей.
                </div>
              </div>
            ) : (
              <>
                <CorporationSummary corporation={visibleCorporation} />
                <div className="StyleGuide__topTabs CorporateInterface__tabs">
                  {availableTabs.map(([id, label]) => (
                    <button
                      key={id}
                      type="button"
                      className={activeCorporationTab === id ? 'active' : ''}
                      onClick={() => setActiveTab(id)}
                    >
                      {label}
                    </button>
                  ))}
                </div>
                {activeCorporationTab === 'staff' && data.staffDispatch ? (
                  <CyberpunkDispatch data={data.staffDispatch} act={act} />
                ) : activeCorporationTab === 'miningFlight' && data.miningFlight ? (
                  <div className="StyleGuide__blockShell">
                    <div className="StyleGuide__blockTitle">Шахтный АВИ</div>
                    <LabeledList>
                      <LabeledList.Item label="Состояние">
                        {data.miningFlight.status}
                        {data.miningFlight.seconds > 0 && ` · ${data.miningFlight.seconds} сек.`}
                      </LabeledList.Item>
                      <LabeledList.Item label="Городская площадка">
                        {data.miningFlight.stop}
                      </LabeledList.Item>
                    </LabeledList>
                    <button
                      type="button"
                      className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                      disabled={!data.miningFlight.canCall}
                      onClick={() => act('call_mining_flight')}
                    >
                      Вызвать АВИ
                    </button>
                  </div>
                ) : activeCorporationTab === 'personnel' ? (
                  <EmployeesPanel
                    key={visibleCorporation.id}
                    corporation={visibleCorporation}
                    candidates={data.hireCandidates || []}
                  />
                ) : activeCorporationTab === 'supply' ? (
                  <SupplyPanel
                    corporation={visibleCorporation}
                    vendors={data.supplyVendors || []}
                    canManage={!!data.canManageSupply}
                  />
                ) : activeCorporationTab === 'catalog' ? (
                  <CatalogPanel apps={data.corporateApps || []} canInstall={!!data.corporateSoftwareKey} />
                ) : activeCorporationTab === 'trade' ? (
                  data.externalTrade ? <ExternalTradeTab
                    offer={data.externalTrade}
                    balance={visibleCorporation.balance}
                    canTrade={data.canManageTrade === undefined || !!data.canManageTrade}
                    act={act}
                  /> : <div className="StyleGuide__placeholder">Корпоративный пункт доставки недоступен.</div>
                ) : (
                  <CorporateTab
                    activeTab={activeCorporationTab}
                    corporation={visibleCorporation}
                    dataType={dataType}
                    amount={amount}
                    setDataType={setDataType}
                    setAmount={setAmount}
                  />
                )}
              </>
            )}
          </main>
        </div>
      </>
  );
}

function ExternalTradeTab(props: {
  offer: ExternalTradeOffer;
  balance: number;
  canTrade?: boolean;
  act: (action: string, payload: Record<string, unknown>) => void;
}) {
  const { hasDropSpace, landing, deliveryMinutes, personal, orders } =
    props.offer;
  const [product, setProduct] = useState<PickerRow>();
  const [exportItem, setExportItem] = useState<PickerRow>();
  const [buyAmount, setBuyAmount] = useState(1);
  const [sellAmount, setSellAmount] = useState(1);
  const available = Math.min(100, exportItem?.amount ?? 1);
  const quantity = Math.min(sellAmount, available);
  const buyTotal = buyAmount * (product?.price ?? 0);
  const buyBlock = !product
    ? 'Выбери товар из каталога.'
    : !Number.isInteger(buyAmount) || buyAmount < 1 || buyAmount > 100
      ? 'Укажи количество от 1 до 100.'
      : buyTotal > props.balance
        ? 'На счёте недостаточно средств.'
        : !hasDropSpace
          ? 'Посадочная площадка АВИ недоступна.'
          : '';
  const history = (
    <section className="CorporateTrade__form">
      <div className="StyleGuide__blockTitle">Заказы</div>
      {orders?.length ? (
        orders.map((order) => (
          <ExternalTradeOrderCard key={order.id} order={order} />
        ))
      ) : (
        <p>Доставок пока нет.</p>
      )}
    </section>
  );

  if (props.canTrade === false) {
    return (
      <div className="CorporateTrade">
        <p>Закупки и продажи доступны представителю корпорации.</p>
        {history}
      </div>
    );
  }

  return (
    <div className="CorporateTrade">
      <div className="CorporateTrade__balance">
        <span>{personal ? 'Личный счёт' : 'Счёт корпорации'}</span>
        <strong>{formatCredits(props.balance)}</strong>
      </div>
      <div className="CorporateTrade__forms">
        <section className="CorporateTrade__form">
          <div className="StyleGuide__blockTitle">Закупка</div>
          <div className="CorporateTrade__field">
            <span>Товар</span>
            <CyberpunkPicker
              source="market-import"
              kinds={['market_import']}
              selected={product?.label}
              placeholder="Поиск по каталогу"
              onSelect={setProduct}
            />
          </div>
          <label className="CorporateTrade__field">
            <span>Количество</span>
            <input
              type="number"
              min={1}
              max={100}
              step={1}
              value={buyAmount || ''}
              onChange={(event) => setBuyAmount(Number(event.currentTarget.value))}
            />
          </label>
          {!!product && (
            <div className="CorporateTrade__field">
              <span>За единицу</span>
              <strong>{formatCredits(product.price || 0)}</strong>
            </div>
          )}
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            disabled={!!buyBlock}
            onClick={() =>
              product &&
              props.act('external_import', {
                item: product.id,
                quantity: buyAmount,
                price: product.price,
              })
            }
          >
            Заказать за {formatCredits(buyTotal)}
          </button>
          <p>
            {buyBlock ||
              `АВИ доставит ящик примерно за ${deliveryMinutes} мин. Место посадки — ${landing}.`}
          </p>
        </section>
        <section className="CorporateTrade__form">
          <div className="StyleGuide__blockTitle">Продажа</div>
          <div className="CorporateTrade__field">
            <span>Товар</span>
            <CyberpunkPicker
              source="market-export"
              kinds={['market_export']}
              selected={exportItem?.label}
              placeholder="Поиск по инвентарю"
              onSelect={(item) => {
                setExportItem(item);
                setSellAmount(1);
              }}
            />
          </div>
          {exportItem && (
            <>
              <label className="CorporateTrade__field">
                <span>Количество</span>
                <input
                  type="number"
                  min={1}
                  max={available}
                  step={1}
                  value={quantity || ''}
                  onChange={(event) => setSellAmount(Number(event.currentTarget.value))}
                />
              </label>
              <div className="CorporateTrade__field">
                <span>За единицу</span>
                <strong>{formatCredits(exportItem.price || 0)}</strong>
              </div>
              <button
                type="button"
                className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                disabled={!Number.isInteger(quantity) || quantity < 1 || !exportItem.price}
                onClick={() => {
                  props.act('external_export', {
                    item: exportItem.id,
                    quantity,
                    price: exportItem.price,
                  });
                  setExportItem(undefined);
                }}
              >
                Продать за {formatCredits(quantity * (exportItem.price || 0))}
              </button>
            </>
          )}
        </section>
      </div>
      {!!orders?.length && history}
    </div>
  );
}

function ExternalTradeOrderCard({ order }: { order: ExternalTradeOrder }) {
  const { id, product, quantity, landing, status, progress, etaDay, etaMinutes } =
    order;
  const finished =
    status === 'delivered' || status === 'refunded' || status === 'cancelled';
  const eta =
    etaMinutes == null
      ? 'Задерживается'
      : `День ${etaDay}, ${String(Math.floor(etaMinutes / 60)).padStart(2, '0')}:${String(etaMinutes % 60).padStart(2, '0')} по городскому времени`;

  return (
    <article className="CorporateTrade__order">
      <div className="CorporateTrade__orderHeader">
        <strong>№{id} · {quantity} × {product}</strong>
        <span>{externalOrderStates[status]}</span>
      </div>
      <p>
        {status === 'delivered' ? 'Груз' : 'Посадка'} · {landing}
      </p>
      {!finished && <p>Ожидаемое прибытие · {eta}</p>}
      {!!order.delayReason && <p>{order.delayReason}</p>}
      <div className="CorporateTrade__orderProgress">
        <progress max={100} value={progress} aria-label={`Ход заказа №${id}`} />
        <strong>{progress}%</strong>
      </div>
    </article>
  );
}

function CorporationSummary(props: { corporation: Corporation }) {
  const { corporation } = props;

  return (
    <div className="StyleGuide__blockShell CorporateInterface__summary">
      <div className="StyleGuide__blockTitle">{corporation.name}</div>
    </div>
  );
}

function CorporateTab(props: {
  activeTab: string;
  corporation: Corporation;
  dataType: string;
  amount: string;
  setDataType: (value: string) => void;
  setAmount: (value: string) => void;
}) {
  switch (props.activeTab) {
    case 'services':
      return <ServicesTab corporation={props.corporation} />;
    case 'research':
      return (
        <ResearchTab
          corporation={props.corporation}
          dataType={props.dataType}
          amount={props.amount}
          setDataType={props.setDataType}
          setAmount={props.setAmount}
        />
      );
    case 'edicts':
      return <EdictsTab key={props.corporation.id} corporation={props.corporation} />;
    case 'contracts':
      return <ContractsTab corporation={props.corporation} />;
    case 'taxes':
      return <GovernmentTaxesTab corporation={props.corporation} />;
    default:
      return <StateTab corporation={props.corporation} />;
  }
}

function StateTab(props: { corporation: Corporation }) {
  const { corporation } = props;
  if (corporation.id === 'government') {
    return <GovernmentStateTab corporation={corporation} />;
  }

  return (
    <div className="CorporateInterface__tabGrid">
      <MetricPanel title="Состояние">
        <LabeledList>
          <LabeledList.Item label="Уровень">{corporation.level}/5</LabeledList.Item>
          {corporation.paidLevels ? (
            <LabeledList.Item label="Повышение">
              {corporation.nextLevelCost
                ? formatCredits(corporation.nextLevelCost)
                : 'Достигнут максимум'}
            </LabeledList.Item>
          ) : (
            <LabeledList.Item label="Опыт">
              {corporation.experience}
              {corporation.nextLevelAt ? ` / ${corporation.nextLevelAt}` : ''}
            </LabeledList.Item>
          )}
          <LabeledList.Item label="Исследования">
            {corporation.researchPoints} RP
          </LabeledList.Item>
          <LabeledList.Item label="Подписчики">
            {corporation.subscribers || 0}
          </LabeledList.Item>
          <LabeledList.Item label="Agents">
            {corporation.agentsAvailable || 0} / {corporation.agentPool || 0}
          </LabeledList.Item>
          <LabeledList.Item label="Access">
            {corporation.canManage ? 'manage' : 'public'}
          </LabeledList.Item>
          <LabeledList.Item label="Чужие технологии">
            скидка {corporation.foreignTechBonus || 0}%
          </LabeledList.Item>
        </LabeledList>
      </MetricPanel>

      <MetricPanel title="Финансы">
        <LabeledList>
          <LabeledList.Item label="Счет">#{corporation.accountId}</LabeledList.Item>
          <LabeledList.Item label="Средства">
            <MoneyValue amount={corporation.balance} />
          </LabeledList.Item>
          <LabeledList.Item label="Долг">
            {formatCredits(corporation.debt)}
          </LabeledList.Item>
          <LabeledList.Item label="Долг по налогам">
            {formatCredits(corporation.taxDebt || 0)}
          </LabeledList.Item>
          <LabeledList.Item label="Налогов уплачено">
            {formatCredits(corporation.taxPaid || 0)}
          </LabeledList.Item>
        </LabeledList>
      </MetricPanel>

      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Дочерние структуры</div>
        {!corporation.subsidiaries?.length ? (
          <div className="StyleGuide__placeholder">Дочерних структур нет.</div>
        ) : (
          <Table>
            <Table.Row header>
              <Table.Cell>Название</Table.Cell>
              <Table.Cell>Фокус</Table.Cell>
              <Table.Cell collapsing>Производитель</Table.Cell>
              <Table.Cell collapsing>Данные</Table.Cell>
            </Table.Row>
            {corporation.subsidiaries.map((subsidiary) => (
              <Table.Row key={subsidiary.id}>
                <Table.Cell>{subsidiary.name}</Table.Cell>
                <Table.Cell>{subsidiary.focus}</Table.Cell>
                <Table.Cell>{subsidiary.manufacturer}</Table.Cell>
                <Table.Cell>{subsidiary.dataType}</Table.Cell>
              </Table.Row>
            ))}
          </Table>
        )}
      </div>

      <ProfitPanel corporation={corporation} />


      <HistoryPanel corporation={corporation} />
    </div>
  );
}

function GovernmentStateTab(props: { corporation: Corporation }) {
  const { act } = useBackend<CorporateInterfaceData>();
  const { corporation } = props;
  const monitor = corporation.taxMonitor;
  const transferOptions = getTransferOptions(monitor);
  const [sourceAccount, setSourceAccount] = useState('');
  const [targetAccount, setTargetAccount] = useState('');
  const [transferAmount, setTransferAmount] = useState('100');
  const council = monitor?.council;
  const [directiveText, setDirectiveText] = useState(council?.directive || '');
  const selectedSource = transferOptions.some((option) => option.value === sourceAccount)
    ? sourceAccount
    : transferOptions[0]?.value || '';
  const selectedTarget = transferOptions.some((option) => option.value === targetAccount)
    ? targetAccount
    : transferOptions[1]?.value || transferOptions[0]?.value || '';
  const sourceRef = parseTransferRef(selectedSource);
  const targetRef = parseTransferRef(selectedTarget);

  return (
    <div className="CorporateInterface__tabGrid">
      <MetricPanel title="Финансы правительства">
        <LabeledList>
          <LabeledList.Item label="Городской счет">#{corporation.accountId}</LabeledList.Item>
          <LabeledList.Item label="Средства">
            {formatCredits(corporation.balance)}
          </LabeledList.Item>
          <LabeledList.Item label="Корпораций под учетом">
            {monitor?.corporations?.length || 0}
          </LabeledList.Item>
          <LabeledList.Item label="Бизнесов под учетом">
            {monitor?.businesses?.length || 0}
          </LabeledList.Item>
          <LabeledList.Item label="Счетов под учетом">
            {monitor?.accounts?.length || 0}
          </LabeledList.Item>
        </LabeledList>
      </MetricPanel>

      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Council</div>
        <LabeledList>
          <LabeledList.Item label="Emergency">
            {council?.emergencyActive ? 'active' : 'inactive'}
          </LabeledList.Item>
          <LabeledList.Item label="Votes">
            {council?.yesVotes ?? 0} / {council?.requiredVotes ?? '—'}
          </LabeledList.Item>
          <LabeledList.Item label="Directive">
            {council?.directive || '-'}
          </LabeledList.Item>
          {council?.pendingDirective != null && (
            <LabeledList.Item label="На утверждении">
              {council.pendingDirective || 'Отмена директивы'} ·{' '}
              {council.directiveVotes} / {council.requiredDirectiveVotes}
            </LabeledList.Item>
          )}
        </LabeledList>
        <Box color="label" mt={1}>
          Голосуйте у терминала правительства с личным чипом совета в активной
          руке.
        </Box>
        <div className="CorporateInterface__actions">
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
            disabled={!corporation.canCouncilVote || !!council?.emergencyActive}
            onClick={() =>
              act('government_emergency_vote', {
                corporation_id: corporation.id,
                vote: 1,
              })
            }
          >
            <Icon name="triangle-exclamation" />
            <span>Vote emergency</span>
          </button>
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            disabled={!corporation.canCouncilVote || !!council?.emergencyActive}
            onClick={() =>
              act('government_emergency_vote', {
                corporation_id: corporation.id,
                vote: 0,
              })
            }
          >
            <Icon name="xmark" />
            <span>Vote no</span>
          </button>
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
            disabled={!corporation.canManage || !council?.emergencyActive}
            onClick={() =>
              act('government_end_emergency', {
                corporation_id: corporation.id,
              })
            }
          >
            <Icon name="shield" />
            <span>End emergency</span>
          </button>
        </div>
        <div className="CorporateInterface__transferGrid">
          <label className="CorporateInterface__field CorporateInterface__field--wide">
            <span>Directive</span>
            <input
              className="StyleGuide__textInput StyleGuide__textInput--cyan"
              value={directiveText}
              onChange={(event) => setDirectiveText(event.currentTarget.value)}
            />
          </label>
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            disabled={!corporation.canManage || council?.pendingDirective != null}
            onClick={() =>
              act('government_directive', {
                corporation_id: corporation.id,
                text: directiveText,
              })
            }
          >
            <Icon name="file-signature" />
            <span>Предложить директиву</span>
          </button>
          {council?.pendingDirective != null && (
            <button
              type="button"
              className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
              disabled={!corporation.canCouncilVote}
              onClick={() =>
                act('government_sign_directive', {
                  corporation_id: corporation.id,
                })
              }
            >
              <Icon name="microchip" />
              <span>Подписать чипом</span>
            </button>
          )}
        </div>
      </div>

      <div className="StyleGuide__blockShell">
        <div className="StyleGuide__blockTitle">Принудительный перевод</div>
        <div className="CorporateInterface__transferGrid">
          <label className="CorporateInterface__field CorporateInterface__field--wide">
            <span>От кого</span>
            <CyberpunkDropdown
              className="CorporateInterface__dropdown"
              selected={selectedSource}
              options={transferOptions}
              onSelected={setSourceAccount}
              displayText={transferLabel(transferOptions, selectedSource)}
            />
          </label>
          <label className="CorporateInterface__field CorporateInterface__field--wide">
            <span>Куда</span>
            <CyberpunkDropdown
              className="CorporateInterface__dropdown"
              selected={selectedTarget}
              options={transferOptions}
              onSelected={setTargetAccount}
              displayText={transferLabel(transferOptions, selectedTarget)}
            />
          </label>
          <label className="CorporateInterface__field">
            <span>Сколько</span>
            <input
              className="StyleGuide__textInput StyleGuide__textInput--cyan"
              value={transferAmount}
              placeholder="сумма"
              onChange={(event) => setTransferAmount(event.currentTarget.value)}
            />
          </label>
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
            disabled={!sourceRef.kind || !targetRef.kind || selectedSource === selectedTarget || !corporation.canManage}
            onClick={() =>
              act('government_transfer', {
                corporation_id: corporation.id,
                source_kind: sourceRef.kind,
                source_id: sourceRef.id,
                target_kind: targetRef.kind,
                target_id: targetRef.id,
                amount: Number(transferAmount) || 0,
              })
            }
          >
            <Icon name="right-left" />
            <span>Перевод</span>
          </button>
        </div>
        <div className="CorporateInterface__hint">
          Выберите активные счета источника и получателя.
        </div>
      </div>

      <ProfitPanel corporation={corporation} />

      <GovernmentTaxMonitorPanel corporation={corporation} />
    </div>
  );
}

function getTransferOptions(monitor?: GovernmentTaxMonitor) {
  const options: { value: string; displayText: string }[] = [
    {
      value: 'civil:',
      displayText: 'Городской счет',
    },
  ];
  for (const corporation of monitor?.corporations || []) {
    options.push({
      value: `corporation:${corporation.id}`,
      displayText: `${corporation.name} / ${formatCredits(corporation.balance || 0)}`,
    });
  }
  for (const business of monitor?.businesses || []) {
    options.push({
      value: `business:${business.id}`,
      displayText: `${business.name} / ${formatCredits(business.balance || 0)}`,
    });
  }
  for (const account of monitor?.accounts || []) {
    options.push({
      value: `account:${account.id}`,
      displayText: `#${account.id} / ${account.name} / ${formatCredits(account.balance || 0)}`,
    });
  }
  return options;
}

function parseTransferRef(value: string) {
  const [kind = '', id = ''] = value.split(':');
  return { kind, id };
}

function transferLabel(
  options: { value: string; displayText: string }[],
  value: string,
) {
  return options.find((option) => option.value === value)?.displayText || value;
}

function CorporateDragField(props: {
  label: string;
  value: number;
  min?: number;
  max?: number;
  step?: number;
  className?: string;
  formatValue: (value: number) => string;
  onChange: (value: number) => void;
}) {
  const [draftValue, setDraftValue] = useState<number | null>(null);
  const min = props.min ?? 0;
  const max = props.max ?? 100;
  const step = props.step ?? 1;
  const range = Math.max(1, max - min);
  const clampValue = (value: number) => Math.max(min, Math.min(max, value));
  const snapValue = (value: number) =>
    clampValue(Math.round(value / step) * step);
  const currentValue = clampValue(draftValue ?? props.value ?? min);
  const currentPercent = ((currentValue - min) / range) * 100;

  const startDrag = (event: ReactMouseEvent<HTMLDivElement, MouseEvent>) => {
    event.preventDefault();
    event.stopPropagation();

    const rect = event.currentTarget.getBoundingClientRect();
    let nextValue = currentValue;
    const updateValue = (clientX: number) => {
      nextValue = snapValue(
        min + ((clientX - rect.left) / rect.width) * range,
      );
      setDraftValue(nextValue);
    };
    const onMove = (moveEvent: MouseEvent) => updateValue(moveEvent.clientX);
    const onUp = () => {
      document.removeEventListener('mousemove', onMove);
      document.removeEventListener('mouseup', onUp);
      setDraftValue(null);
      props.onChange(nextValue);
    };

    updateValue(event.clientX);
    document.addEventListener('mousemove', onMove);
    document.addEventListener('mouseup', onUp);
  };

  return (
    <div
      className={`StyleGuide__dragField CorporateInterface__dragField ${props.className || ''}`}
      onMouseDown={startDrag}
      title="Удерживайте ЛКМ и тяните внутри поля."
    >
      <div
        className="StyleGuide__dragFieldHandle"
        style={{ left: `${currentPercent}%` }}
      />
      <div className="StyleGuide__dragFieldContent">
        <span>{props.label}</span>
        <b>{props.formatValue(currentValue)}</b>
      </div>
    </div>
  );
}

function CorporatePercentDragField(props: {
  label: string;
  value: number;
  onChange: (value: number) => void;
}) {
  return (
    <CorporateDragField
      className="CorporateInterface__percentDrag"
      label={props.label}
      value={props.value}
      min={0}
      max={100}
      step={1}
      formatValue={(value) => `${value}%`}
      onChange={props.onChange}
    />
  );
}

function CorporateCreditsDragField(props: {
  label: string;
  value: number;
  onChange: (value: number) => void;
}) {
  const max = Math.max(1000, Math.ceil((props.value || 0) / 1000) * 1000);

  return (
    <CorporateDragField
      className="CorporateInterface__creditsDrag"
      label={props.label}
      value={props.value}
      min={0}
      max={max}
      step={50}
      formatValue={formatCredits}
      onChange={props.onChange}
    />
  );
}

function ServicesTab(props: { corporation: Corporation }) {
  const { act } = useBackend<CorporateInterfaceData>();
  const { corporation } = props;
  const services = corporation.services || [];
  const enabledServices = services.filter((service) => service.enabled);

  return (
    <div className="CorporateInterface__tabGrid">
      {!!corporation.cargoTracking?.length && (
        <div className="StyleGuide__blockShell CorporateInterface__wide">
          <div className="StyleGuide__blockTitle">My cargo</div>
          <Table>
            <Table.Row header>
              <Table.Cell>Item</Table.Cell>
              <Table.Cell>Status</Table.Cell>
              <Table.Cell>X, Y, Z</Table.Cell>
              <Table.Cell />
            </Table.Row>
            {corporation.cargoTracking.map((shipment) => (
              <Table.Row key={shipment.ref}>
                <Table.Cell>{shipment.name}</Table.Cell>
                <Table.Cell>{shipment.status}</Table.Cell>
                <Table.Cell>{shipment.position}</Table.Cell>
                <Table.Cell>
                  {!!shipment.canClear && (
                    <button
                      type="button"
                      title="Stop tracking"
                      className="StyleGuide__cutButton"
                      onClick={() =>
                        act('clear_cargo_tracking', {
                          corporation_id: corporation.id,
                          shipment_ref: shipment.ref,
                        })
                      }
                    >
                      <Icon name="xmark" />
                    </button>
                  )}
                </Table.Cell>
              </Table.Row>
            ))}
          </Table>
        </div>
      )}
      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Tax enforcement</div>
        <div className="CorporateInterface__actions">
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
            disabled={!corporation.canManage}
            onClick={() =>
              act('collect_tax_debts', {
                corporation_id: corporation.id,
                kind: 'all',
                target: '',
              })
            }
          >
            <Icon name="scale-balanced" />
            <span>Collect debts</span>
          </button>
        </div>
      </div>

      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Состояние услуг</div>
        <LabeledList>
          <LabeledList.Item label="Цена подписчика">
            {formatCredits(corporation.subscriptionCost || 0)}
          </LabeledList.Item>
          <LabeledList.Item label="Включено">
            {enabledServices.length
              ? enabledServices.map((service) => service.label).join(', ')
              : 'Нет активного эдикта услуг'}
          </LabeledList.Item>
          <LabeledList.Item label="Режим">
            {corporation.serviceAutoEnabled ? 'автоматический' : 'очередь'}
          </LabeledList.Item>
          <LabeledList.Item label="Agents">
            {corporation.agentsAvailable || 0} / {corporation.agentPool || 0}
          </LabeledList.Item>
        </LabeledList>
        <div className="CorporateInterface__serviceControls">
          <button
            type="button"
            disabled={!corporation.canManage}
            className={[
              'StyleGuide__switch',
              corporation.serviceAutoEnabled && 'active',
            ]
              .filter(Boolean)
              .join(' ')}
            onClick={() =>
              act('toggle_service_auto', {
                corporation_id: corporation.id,
              })
            }
          >
            <span>
              {corporation.serviceAutoEnabled ? 'Автоуслуги: вкл.' : 'Автоуслуги: выкл.'}
            </span>
            <span className="StyleGuide__switchMark" />
          </button>
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            disabled={!corporation.canSubscribe}
            onClick={() =>
              act('subscribe', {
                corporation_id: corporation.id,
              })
            }
          >
            <Icon name="id-badge" />
            <span>Subscribe</span>
          </button>
        </div>
        {!!corporation.serviceChip && (
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            onClick={() =>
              act('use_service_chip', { corporation_id: corporation.id })
            }
          >
            <Icon name="microchip" />
            <span>Сервисный чип</span>
          </button>
        )}
        <div className="CorporateInterface__subTitle">Каталог</div>
        {!services.length ? (
          <div className="StyleGuide__placeholder">
            У этой корпорации пока нет каталога услуг.
          </div>
        ) : (
          <div className="CorporateInterface__serviceRow">
            {services.map((service) => (
              <Tooltip key={service.id} content={service.description} position="bottom">
                <button
                  type="button"
                  disabled={!service.enabled}
                  className={[
                    'StyleGuide__dataCard',
                    service.enabled
                      ? 'StyleGuide__dataCard--enabled'
                      : 'StyleGuide__dataCard--disabled',
                  ].join(' ')}
                  onClick={() =>
                    act('request_service', {
                      corporation_id: corporation.id,
                      service_id: service.id,
                    })
                  }
                >
                  <div className="StyleGuide__dataCardContent">
                    <b>{service.label}</b>
                    <span>{service.enabled ? 'Доступно' : 'Закрыто'}</span>
                  </div>
                </button>
              </Tooltip>
            ))}
          </div>
        )}
      </div>

      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Очередь</div>
        {!corporation.serviceRequests?.length ? (
          <div className="StyleGuide__placeholder">Заявок на услуги нет.</div>
        ) : (
          <Table>
            <Table.Row header>
              <Table.Cell>Услуга</Table.Cell>
              <Table.Cell>Клиент</Table.Cell>
              <Table.Cell>Статус</Table.Cell>
              <Table.Cell collapsing>Цена</Table.Cell>
              <Table.Cell collapsing>Возраст</Table.Cell>
              <Table.Cell collapsing>Действия</Table.Cell>
            </Table.Row>
            {corporation.serviceRequests.map((request) => (
              <Table.Row key={request.id}>
                <Table.Cell>{request.service}</Table.Cell>
                <Table.Cell>{request.customer}</Table.Cell>
                <Table.Cell>{formatStatus(request.status)}</Table.Cell>
                <Table.Cell>{formatCredits(request.cost)}</Table.Cell>
                <Table.Cell>{request.age}</Table.Cell>
                <Table.Cell>
                  <button
                    type="button"
                    className="StyleGuide__iconButton StyleGuide__iconButton--green StyleGuide__iconButton--compact"
                    disabled={request.status !== 'created' || !corporation.canManage}
                    onClick={() =>
                      act('complete_service_request', {
                        corporation_id: corporation.id,
                        request_id: request.id,
                      })
                    }
                  >
                    <Icon name="check" />
                  </button>
                  <button
                    type="button"
                    className="StyleGuide__iconButton StyleGuide__iconButton--red StyleGuide__iconButton--compact"
                    disabled={request.status !== 'created' || !corporation.canManage}
                    onClick={() =>
                      act('cancel_service_request', {
                        corporation_id: corporation.id,
                        request_id: request.id,
                      })
                    }
                  >
                    <Icon name="xmark" />
                  </button>
                  <button
                    type="button"
                    className="StyleGuide__iconButton StyleGuide__iconButton--compact"
                    disabled={request.status !== 'created' || !corporation.canManage}
                    onClick={() =>
                      act('outsource_service_request', {
                        corporation_id: corporation.id,
                        request_id: request.id,
                      })
                    }
                  >
                    <Icon name="file-signature" />
                  </button>
                </Table.Cell>
              </Table.Row>
            ))}
          </Table>
        )}
      </div>

      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Автоматы</div>
        {!corporation.vendors?.length ? (
          <div className="StyleGuide__placeholder">
            Зарегистрированных корпоративных автоматов нет.
          </div>
        ) : (
          <Table>
            <Table.Row header>
              <Table.Cell>Автомат</Table.Cell>
              <Table.Cell>Зона</Table.Cell>
              <Table.Cell collapsing>Продажи</Table.Cell>
              <Table.Cell collapsing>Выручка</Table.Cell>
              <Table.Cell>Последний товар</Table.Cell>
            </Table.Row>
            {corporation.vendors.map((vendor, index) => (
              <Table.Row key={`${vendor.name}-${index}`}>
                <Table.Cell>{vendor.name}</Table.Cell>
                <Table.Cell>{vendor.area}</Table.Cell>
                <Table.Cell>{vendor.sales || 0}</Table.Cell>
                <Table.Cell>{formatCredits(vendor.revenue || 0)}</Table.Cell>
                <Table.Cell>{vendor.lastProduct || '-'}</Table.Cell>
              </Table.Row>
            ))}
          </Table>
        )}
      </div>
    </div>
  );
}

function ResearchTab(props: {
  corporation: Corporation;
  dataType: string;
  amount: string;
  setDataType: (value: string) => void;
  setAmount: (value: string) => void;
}) {
  const { act } = useBackend<CorporateInterfaceData>();
  const { corporation, dataType, amount, setDataType, setAmount } = props;
  const amountNumber = Number(amount) || 0;
  const [technologyView, setTechnologyView] = useState('available');

  return (
    <div className="CorporateInterface__tabGrid">
      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Исследовательские данные</div>
        <div className="CorporateInterface__researchControls">
          <input
            className="StyleGuide__textInput StyleGuide__textInput--cyan"
            value={dataType}
            placeholder="тип данных"
            onChange={(event) => setDataType(event.currentTarget.value)}
          />
          <input
            className="StyleGuide__textInput StyleGuide__textInput--cyan"
            value={amount}
            placeholder="кол-во"
            onChange={(event) => setAmount(event.currentTarget.value)}
          />
          <button
              type="button"
              disabled={!amountNumber || !corporation.canManage}
              className="StyleGuide__cutButton StyleGuide__cutButton--cyan-light"
              onClick={() =>
                act('test_activity', {
                  corporation_id: corporation.id,
                  data_type: dataType,
                  amount: amountNumber,
                })
              }
            >
              <Icon name="plus" />
              <span>Тест данных</span>
            </button>
          <button
              type="button"
              disabled={!corporation.researchPoints || !corporation.canManage}
              className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
              onClick={() =>
                act('exchange_research', {
                  corporation_id: corporation.id,
                  amount: Math.min(10, corporation.researchPoints),
                })
              }
            >
              <Icon name="coins" />
              <span>Обмен</span>
            </button>
        </div>
        {!corporation.researchData?.length ? (
          <div className="StyleGuide__placeholder">Сохраненных данных нет.</div>
        ) : (
          <Table>
            <Table.Row header>
              <Table.Cell>Тип</Table.Cell>
              <Table.Cell collapsing>Кол-во</Table.Cell>
              <Table.Cell collapsing>Действия</Table.Cell>
            </Table.Row>
            {corporation.researchData.map((entry) => (
              <Table.Row key={entry.type}>
                <Table.Cell>{entry.type}</Table.Cell>
                <Table.Cell>{entry.amount}</Table.Cell>
                <Table.Cell>
                  <button
                    type="button"
                    className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                    disabled={!corporation.canManage}
                    onClick={() =>
                      act('convert_data', {
                        corporation_id: corporation.id,
                        data_type: entry.type,
                        amount: entry.amount,
                      })
                    }
                  >
                    <Icon name="flask" />
                    Конвертировать
                  </button>
                </Table.Cell>
              </Table.Row>
            ))}
          </Table>
        )}
      </div>

      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Технологические узлы</div>
        <CorporateTechnologyWeb
          corporation={corporation}
          activeView={technologyView}
          setActiveView={setTechnologyView}
        />
      </div>

      <ForeignTechnologyPanel corporation={corporation} />
    </div>
  );
}

export type CorporateResearch = Pick<
  Corporation,
  | 'id'
  | 'name'
  | 'canManage'
  | 'researchPoints'
  | 'technologies'
  | 'foreignTechBonus'
  | 'stolenTechnologies'
  | 'stolenProgress'
>;

export function CorporateTechnologyWeb(props: {
  corporation: CorporateResearch;
  activeView: string;
  setActiveView: (value: string) => void;
  diskTransfer?: {
    canWrite: boolean;
    download: (technologyId: string) => void;
  };
}) {
  const { act } = useBackend<CorporateInterfaceData>();
  const { corporation, activeView, setActiveView, diskTransfer } = props;
  const technologies = corporation.technologies || [];
  const technologyById = Object.fromEntries(
    technologies.map((technology) => [technology.id, technology]),
  );
  const visibleTechnologies = technologies.filter((technology) => {
    if (activeView === 'exportable') {
      return !!technology.exportable;
    }
    const prereqDone = (technology.prereqIds || []).every(
      (id) => !!technologyById[id]?.unlocked,
    );
    if (activeView === 'researched') {
      return !!technology.unlocked;
    }
    if (activeView === 'future') {
      return !technology.unlocked && !prereqDone;
    }
    return !technology.unlocked && prereqDone;
  });

  return (
    <div className="CorporateInterface__techWeb">
      <div className="CorporateInterface__techWebHeader">
        <div>
          <b>{corporation.researchPoints} RP</b>
          <span>
            Бонус реверса чужих технологий: скидка {corporation.foreignTechBonus || 0}%
          </span>
        </div>
        <div className="StyleGuide__textSwitch CorporateInterface__techFilters">
          {[
            ['available', 'Доступно'],
            ['researched', 'Изучено'],
            ['future', 'Будущее'],
            ...(diskTransfer ? [['exportable', 'Для записи']] : []),
          ].map(([id, label]) => (
            <button
              key={id}
              type="button"
              className={activeView === id ? 'active' : ''}
              onClick={() => setActiveView(id)}
            >
              {label}
            </button>
          ))}
        </div>
      </div>

      {!visibleTechnologies.length ? (
        <div className="StyleGuide__placeholder">
          В этом режиме нет технологических узлов.
        </div>
      ) : (
        <div className="CorporateInterface__nodeGrid">
          {visibleTechnologies.map((technology) => (
            <CorporateTechnologyNode
              key={technology.id}
              corporation={corporation}
              technology={technology}
              technologyById={technologyById}
              diskTransfer={diskTransfer}
              onResearch={() =>
                act('unlock_technology', {
                  corporation_id: corporation.id,
                  technology_id: technology.id,
                })
              }
            />
          ))}
        </div>
      )}
    </div>
  );
}

function CorporateTechnologyNode(props: {
  corporation: CorporateResearch;
  technology: CorporateTechnology;
  technologyById: Record<string, CorporateTechnology>;
  onResearch: () => void;
  diskTransfer?: {
    canWrite: boolean;
    download: (technologyId: string) => void;
  };
}) {
  const { corporation, technology, technologyById, onResearch, diskTransfer } =
    props;
  const prereqs = (technology.prereqIds || [])
    .map((id) => technologyById[id]?.name || id)
    .join(', ');
  const unlocks = (technology.unlockIds || [])
    .map((id) => technologyById[id]?.name || id)
    .join(', ');
  const prereqDone = (technology.prereqIds || []).every(
    (id) => !!technologyById[id]?.unlocked,
  );
  const progressValue = technology.cost
    ? Math.min(1, corporation.researchPoints / technology.cost)
    : 1;
  const descriptionTooltip = [
    technology.description,
    unlocks ? `Открывает: ${unlocks}` : '',
  ]
    .filter(Boolean)
    .join('\n');

  return (
    <div
      className={[
        'CorporateInterface__techNode',
        technology.unlocked && 'researched',
        !technology.unlocked && prereqDone && 'available',
        !technology.unlocked && !prereqDone && 'future',
      ]
        .filter(Boolean)
        .join(' ')}
    >
      <div className="CorporateInterface__techNodeBody">
        <div className="CorporateInterface__techNodeContent">
          <Tooltip content={descriptionTooltip} position="bottom">
            <div className="CorporateInterface__techNodeTitle">
              <span>T{technology.tier}</span>
              <b>{technology.name}</b>
            </div>
          </Tooltip>
          <div className="CorporateInterface__techNodeMeta">
            <span>Данные: {technology.dataType || 'общие'}</span>
            {!!technology.standard && <span>Стартовый стандарт</span>}
            {!!technology.openResearch && (
              <span>Может изучить любая корпорация</span>
            )}
            {!!technology.discount && <span>Скидка: {technology.discount} RP</span>}
            {!!prereqs && <span>Требует: {prereqs}</span>}
          </div>
          <div className="CorporateInterface__techNodeProgress">
            <div className="CorporateInterface__techNodeMeter">
              <span style={{ width: `${Math.round(progressValue * 100)}%` }} />
            </div>
            <div className="CorporateInterface__techNodeCost">
              RP {Math.min(corporation.researchPoints, technology.cost)}/{technology.cost}
            </div>
          </div>
        </div>
      </div>
      {diskTransfer && !!technology.exportable ? (
        <button
          type="button"
          disabled={!diskTransfer.canWrite}
          className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
          onClick={() => diskTransfer.download(technology.id)}
        >
          <Icon name="floppy-disk" />
          <span>Скачать данные на диск</span>
        </button>
      ) : (
      <Tooltip content={unlocks || 'Прямых открытий нет'} position="bottom">
        <button
          type="button"
          disabled={!!technology.unlocked || !technology.canUnlock || !corporation.canManage}
          className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
          onClick={onResearch}
        >
          <Icon name={technology.unlocked ? 'check' : 'lightbulb'} />
          <span>{technology.unlocked ? 'Готово' : 'Изучить'}</span>
        </button>
      </Tooltip>
      )}
    </div>
  );
}

export function ForeignTechnologyPanel(props: { corporation: CorporateResearch }) {
  const { act } = useBackend<CorporateInterfaceData>();
  const { corporation } = props;

  return (
    <div className="StyleGuide__blockShell CorporateInterface__wide">
      <div className="StyleGuide__blockTitle">Реверс-инжиниринг</div>
      {!corporation.stolenTechnologies?.length &&
      !corporation.stolenProgress?.length ? (
        <div className="StyleGuide__placeholder">Записей чужих технологий нет.</div>
      ) : (
        <Table>
          <Table.Row header>
            <Table.Cell>Технология</Table.Cell>
            <Table.Cell>Источник</Table.Cell>
            <Table.Cell>Прогресс</Table.Cell>
          </Table.Row>
          {(corporation.stolenTechnologies || []).map((entry) => (
            <Table.Row key={`stolen-${entry.id}`}>
              <Table.Cell>{entry.name || entry.id}</Table.Cell>
              <Table.Cell>{entry.sourceName || entry.source}</Table.Cell>
              <Table.Cell>скопировано</Table.Cell>
            </Table.Row>
          ))}
          {(corporation.stolenProgress || []).map((entry) => (
            <Table.Row key={`progress-${entry.source}-${entry.id}`}>
              <Table.Cell>{entry.name || entry.id}</Table.Cell>
              <Table.Cell>{entry.sourceName || entry.source}</Table.Cell>
              <Table.Cell>
                <div className="CorporateInterface__inlineAction">
                  <span>{entry.progress}%</span>
                    <button
                      type="button"
                      className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                      disabled={corporation.researchPoints < 20 || !corporation.canManage}
                      onClick={() =>
                        act('invest_foreign_tech', {
                          corporation_id: corporation.id,
                          source: entry.source,
                          technology_id: entry.id,
                          points: 20,
                        })
                      }
                    >
                      <Icon name="flask" />
                      +1%
                    </button>
                </div>
              </Table.Cell>
            </Table.Row>
          ))}
        </Table>
      )}
    </div>
  );
}

function EdictsTab(props: { corporation: Corporation }) {
  const { act } = useBackend<CorporateInterfaceData>();
  const { corporation } = props;
  const [selectedId, setSelectedId] = useState('');
  const [replacement, setReplacement] = useState('');
  const edicts = corporation.edicts || [];
  const levels = corporation.minorEdictProgression
    ? [0, 1, 2, 3, 4, 5]
    : [...new Set(edicts.map((edict) => edict.level))].sort((a, b) => a - b);
  const upgrades = {
    2: 'Усиливается выбор L1 до 20%',
    4: 'Усиливается выбор L3 до 20%',
    5: 'Оба выбора усиливаются до 30%',
  };
  const selected = edicts.find((edict) => edict.id === selectedId);
  const replacements = selected?.replacements || [];
  const selectedReplacement = replacements.length === 1
    ? replacements[0].id
    : replacements.find((edict) => edict.id === replacement)?.id;
  const restrictions = selected && (
    (selected.level === 0 && 'Подписка действует с начала раунда.') ||
    (selected.active && 'Эдикт уже действует.') ||
    (selected.locked && `Требуется уровень корпорации L${selected.level}.`) ||
    (!corporation.canManage && 'Эдикты принимает представитель корпорации.') ||
    (corporation.balance < selected.switchCost && 'На счёте корпорации недостаточно средств.')
  );

  return (
    <div className="StyleGuide__blockShell CorporateInterface__wide">
      <div className="StyleGuide__blockTitle">Эдикты</div>
      {!edicts.length ? (
        <div className="StyleGuide__placeholder">Эдиктов для этой сущности пока нет.</div>
      ) : levels.map((level) => corporation.minorEdictProgression && level in upgrades ? (
        <div
          key={level}
          className="CorporateInterface__edictUpgrade"
          data-unlocked={corporation.level >= level}
        >
          <b>L{level}</b> {upgrades[level as keyof typeof upgrades]}
          <span>{corporation.level >= level ? 'Открыто' : 'При повышении'}</span>
        </div>
      ) : (
        <div
          key={level}
          className={[
            'CorporateInterface__edictGrid',
            level === 0 && 'CorporateInterface__edictGrid--subscription',
            level > 0 && corporation.minorEdictProgression && 'CorporateInterface__edictGrid--minor',
          ].filter(Boolean).join(' ')}
        >
          {edicts.filter((edict) => edict.level === level).map((edict) => (
            <button
              key={edict.id}
              type="button"
              title={edict.rank ? `${edict.name} · ${edict.rank * 10}%` : edict.name}
              aria-pressed={edict.id === selectedId}
              className={[
                'CorporateInterface__edictSwitch',
                'StyleGuide__switch',
                edict.active && 'active',
                edict.locked && 'locked',
              ]
                .filter(Boolean)
                .join(' ')}
              onClick={() => {
                setSelectedId(edict.id);
                setReplacement('');
              }}
            >
              <span>{edict.rank ? `${edict.rank * 10}%` : `L${edict.level}`}</span>
              <b>{edict.name}</b>
            </button>
          ))}
        </div>
      ))}
      {!!corporation.nextLevelCost && (
        <div className="CorporateInterface__actions">
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            disabled={!corporation.canManage || corporation.balance < corporation.nextLevelCost}
            onClick={() => act('buy_level_upgrade', {
              corporation_id: corporation.id,
              target_level: corporation.level + 1,
            })}
          >
            Повысить до L{corporation.level + 1} за {formatCredits(corporation.nextLevelCost)}
          </button>
          {!corporation.canManage
            ? <span>Повышение покупает представитель.</span>
            : corporation.balance < corporation.nextLevelCost && <span>На счёте корпорации недостаточно средств.</span>}
        </div>
      )}
      {selected && (
        <div className="StyleGuide__innerPanel">
          <div className="StyleGuide__blockTitle">{selected.name}</div>
          {!!corporation.minorEdictProgression && selected.level > 0 && (
            <p>{selected.rank ? `Текущий бонус ${selected.rank * 10}%.` : 'Бонус с первого ранга 10%.'}</p>
          )}
          <Box mb={1}>{selected.description}</Box>
          {restrictions ? (
            <div className="StyleGuide__placeholder">{restrictions}</div>
          ) : (
            <div className="CorporateInterface__actions">
              {replacements.length > 1 && (
                <CyberpunkDropdown
                  options={replacements.map((edict) => ({ value: edict.id, displayText: edict.name }))}
                  selected={replacement}
                  displayText={replacements.find((edict) => edict.id === replacement)?.name || 'Какой эдикт заменить?'}
                  onSelected={setReplacement}
                />
              )}
              <button
                type="button"
                className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                disabled={!!selected.switchCost && !selectedReplacement}
                onClick={() => act('choose_edict', {
                  corporation_id: corporation.id,
                  edict_id: selected.id,
                  expected_edict: selectedReplacement,
                  confirmed: 1,
                })}
              >
                {selected.switchCost ? `Заменить за ${formatCredits(selected.switchCost)}` : 'Принять эдикт'}
              </button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

function ContractsTab(props: { corporation: Corporation }) {
  const { act, data } = useBackend<CorporateInterfaceData>();
  const { corporation } = props;
  const [pendingCancellation, setPendingCancellation] = useState<number>();
  const availableTypes = contractTypes.filter(
    ([type]) => type !== 'dungeon' || data.dungeonContracts,
  );

  return (
    <div className="CorporateInterface__tabGrid">
      {data.programSection === 'contracts' && (
        <div className="CorporateInterface__wide NtosContracts">
          <ContractCreation corporateName={corporation.name} corporateBalance={corporation.balance}
            disabled={!corporation.canManage} />
        </div>
      )}
      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Корпоративные контракты</div>
        <div className="CorporateInterface__actions">
          {(data.programSection === "contracts" ? [] : availableTypes).map(([type, label]) => (
            <button
              key={type}
              type="button"
              disabled={!corporation.canManage}
              className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
              onClick={() =>
                act('create_corporate_contract', {
                  corporation_id: corporation.id,
                  contract_type: type,
                })
              }
            >
              <Icon name="file-signature" />
              <span>{label}</span>
            </button>
          ))}
          {corporation.id !== 'government' && (
            <button
              type="button"
              disabled={!corporation.taxDebt || !corporation.canManage}
              className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
              onClick={() =>
                act('pay_corporate_taxes', {
                  corporation_id: corporation.id,
                  amount: corporation.taxDebt || 0,
                })
              }
            >
              <Icon name="coins" />
              <span>Оплатить налоги</span>
            </button>
          )}
        </div>
        {!corporation.contracts?.length ? (
          <div className="StyleGuide__placeholder">Корпоративных контрактов нет.</div>
        ) : (
          <Table>
            <Table.Row header>
              <Table.Cell>Контракт</Table.Cell>
              <Table.Cell>Тип</Table.Cell>
              <Table.Cell>Статус</Table.Cell>
              <Table.Cell collapsing>Оплата</Table.Cell>
              <Table.Cell collapsing>Срок</Table.Cell>
              {data.programSection === 'contracts' && <Table.Cell collapsing>Действия</Table.Cell>}
            </Table.Row>
            {corporation.contracts.map((contract) => (
              <Table.Row key={contract.id}>
                <Table.Cell>{contract.title}</Table.Cell>
                <Table.Cell>{formatContractType(contract.type)}</Table.Cell>
                <Table.Cell>{formatStatus(contract.status)}</Table.Cell>
                <Table.Cell>{formatCredits(contract.payment)}</Table.Cell>
                <Table.Cell>{compactDeadline(contract.deadline)}</Table.Cell>
                {data.programSection === 'contracts' && (
                  <Table.Cell>
                    {!!contract.canCollectResources && (
                      <button type="button" className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                        onClick={() => act('collect_submitted_resources', { contract_id: contract.id })}>
                        {contract.status === 'completed' ? 'Забрать добычу' : 'Вернуть сданное'}
                      </button>
                    )}
                    {!!contract.canConfirm && (
                      <button type="button" className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                        onClick={() => act('confirm_corporate_contract', { contract_id: contract.id })}>
                        Подтвердить сдачу
                      </button>
                    )}
                    {!!contract.canCancel && (
                      <button type="button" className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
                        onClick={() => {
                          if (pendingCancellation === contract.id) {
                            act('cancel_corporate_contract', { contract_id: contract.id });
                            setPendingCancellation(undefined);
                          } else {
                            setPendingCancellation(contract.id);
                          }
                        }}>
                        {pendingCancellation === contract.id ? 'Подтвердить отмену' : 'Отменить'}
                      </button>
                    )}
                  </Table.Cell>
                )}
              </Table.Row>
            ))}
          </Table>
        )}
      </div>
    </div>
  );
}

function GovernmentTaxesTab(props: { corporation: Corporation }) {
  const { act } = useBackend<CorporateInterfaceData>();
  const { corporation } = props;
  const monitor = corporation.taxMonitor;

  return (
    <div className="CorporateInterface__tabGrid">
      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Налог корпораций</div>
        {!monitor?.corporations?.length ? (
          <div className="StyleGuide__placeholder">Корпораций под учетом нет.</div>
        ) : (
          <div className="CorporateInterface__taxRateList">
            {monitor.corporations.map((entry) => (
              <div className="CorporateInterface__taxRateRow" key={entry.id}>
                <CorporatePercentDragField
                  label={entry.name}
                  value={entry.taxRate || 0}
                  onChange={(value) =>
                    act('set_tax_setting', {
                      corporation_id: corporation.id,
                      kind: 'corporation',
                      target: entry.id,
                      value,
                    })
                  }
                />
              </div>
            ))}
          </div>
        )}
      </div>

      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Налог бизнесов</div>
        <div className="CorporateInterface__taxRateList">
          <div className="CorporateInterface__taxRateRow">
            <CorporatePercentDragField
              label="Все бизнесы"
              value={monitor?.businessDefaultTaxRate || 0}
              onChange={(value) =>
                act('set_tax_setting', {
                  corporation_id: corporation.id,
                  kind: 'business_default',
                  target: '',
                  value,
                })
              }
            />
          </div>
        </div>
      </div>

      <div className="StyleGuide__blockShell CorporateInterface__wide">
        <div className="StyleGuide__blockTitle">Аренда жилья</div>
        {!monitor?.housing?.length ? (
          <div className="StyleGuide__placeholder">Районов жилья нет.</div>
        ) : (
          <div className="CorporateInterface__taxRateList">
            {monitor.housing.map((entry) => (
              <div className="CorporateInterface__rentRateRow" key={entry.areaKey}>
                <CorporateCreditsDragField
                  label={`${entry.area}${entry.apartments ? ` / ${entry.apartments}` : ''}`}
                  value={entry.rent || 0}
                  onChange={(value) =>
                    act('set_tax_setting', {
                      corporation_id: corporation.id,
                      kind: 'housing',
                      target: entry.areaKey,
                      value,
                    })
                  }
                />
                <button
                  type="button"
                  disabled={!corporation.canManage}
                  className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
                  onClick={() =>
                    act('charge_housing_rent', {
                      corporation_id: corporation.id,
                      area_key: entry.areaKey,
                    })
                  }
                >
                  <Icon name="receipt" />
                  <span>Списать</span>
                </button>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}

function compactDeadline(deadline: string) {
  if (!deadline || deadline === 'expired') {
    return deadline === 'expired' ? 'истек' : '-';
  }
  const parts = deadline.match(/\d+/g)?.map(Number) || [];
  if (!parts.length) {
    return deadline;
  }
  const pad = (value: number) => String(value).padStart(2, '0');
  if (parts.length >= 4) {
    return `${parts[0]}д ${parts[1]}:${pad(parts[2])}:${pad(parts[3])}`;
  }
  if (parts.length === 3) {
    return `${parts[0]}:${pad(parts[1])}:${pad(parts[2])}`;
  }
  if (parts.length === 2) {
    return `${parts[0]}:${pad(parts[1])}`;
  }
  return `0:${pad(parts[0])}`;
}

function formatCredits(amount: number) {
  return `${formatMoney(amount)} кр`;
}

function formatStatus(status: string) {
  const statuses: Record<string, string> = {
    created: 'создан',
    active: 'активен',
    completed: 'завершен',
    cancelled: 'отменен',
    failed: 'провален',
    paid: 'оплачен',
    overdue: 'просрочен',
  };
  return statuses[status] || status || '-';
}

function formatContractType(type: string) {
  return contractTypes.find(([id]) => id === type)?.[1] || type || '-';
}

function formatProfitKind(kind: string) {
  if (kind === 'income') {
    return 'доход';
  }
  if (kind === 'expense') {
    return 'расход';
  }
  return kind || '-';
}

function formatProfitSource(source: string) {
  const sources: Record<string, string> = {
    'activity': 'активность',
    'corporate vending fee': 'комиссия корпоративных автоматов',
    'emergency power import': 'аварийный импорт энергии',
    'energy collector sale': 'продажа энергии с платных генераторов',
    'energy sale': 'продажа энергии',
    'research exchange': 'обмен исследований',
  };
  if (source?.startsWith('service:')) {
    return `услуга: ${source.replace('service:', '').trim()}`;
  }
  if (source?.startsWith('subscription:')) {
    return `подписка: ${source.replace('subscription:', '').trim()}`;
  }
  return sources[source] || source || '-';
}

function MoneyValue(props: { amount: number }) {
  return (
    <span className="CorporateInterface__moneyValue">
      {formatCredits(props.amount)}
    </span>
  );
}

function MoneyCell(props: { amount: number }) {
  return (
    <Table.Cell className="CorporateInterface__moneyCell">
      <MoneyValue amount={props.amount} />
    </Table.Cell>
  );
}

function ProfitPanel(props: { corporation: Corporation }) {
  const { corporation } = props;
  const records = corporation.profitRecords || [];

  return (
    <div className="StyleGuide__blockShell CorporateInterface__wide">
      <div className="StyleGuide__blockTitle">Прибыль</div>
      {!records.length ? (
        <div className="StyleGuide__placeholder">Записей прибыли нет.</div>
      ) : (
        <Table className="CorporateInterface__taxTable">
          <Table.Row header>
            <Table.Cell className="CorporateInterface__nameCell">Источник</Table.Cell>
            <Table.Cell className="CorporateInterface__centerCell">Тип</Table.Cell>
            <Table.Cell className="CorporateInterface__centerCell">Кол-во</Table.Cell>
            <Table.Cell className="CorporateInterface__moneyCell">Всего</Table.Cell>
            <Table.Cell className="CorporateInterface__moneyCell">Чистыми</Table.Cell>
            <Table.Cell className="CorporateInterface__moneyCell">Налог</Table.Cell>
            <Table.Cell className="CorporateInterface__nameCell">Последнее</Table.Cell>
          </Table.Row>
          {records.map((record) => (
            <Table.Row key={`${record.kind}-${record.source}`}>
              <Table.Cell className="CorporateInterface__nameCell">
                {formatProfitSource(record.source)}
              </Table.Cell>
              <Table.Cell className="CorporateInterface__centerCell">
                {formatProfitKind(record.kind)}
              </Table.Cell>
              <Table.Cell className="CorporateInterface__centerCell">
                {record.count || 0}
              </Table.Cell>
              <MoneyCell amount={record.gross || 0} />
              <MoneyCell amount={record.net || 0} />
              <MoneyCell amount={record.tax || 0} />
              <Table.Cell className="CorporateInterface__nameCell">
                {record.lastSeen || '-'}
              </Table.Cell>
            </Table.Row>
          ))}
        </Table>
      )}
    </div>
  );
}

const employeeAccessLevels = [
  { value: 'none', displayText: 'Нет', clearance: 0 },
  { value: 'guest', displayText: 'Гостевой', clearance: 3 },
  { value: 'agent', displayText: 'Агентурный', clearance: 7 },
  { value: 'management', displayText: 'Управление', clearance: 15 },
];

function PayrollAmount(props: {
  id: string;
  label: string;
  value: string;
  onChange: (value: string) => void;
  min?: number;
  max: number;
  placeholder?: string;
  disabled?: boolean;
  children: ReactNode;
}) {
  return (
    <div className="CorporateInterface__staffLine">
      <label htmlFor={props.id}>{props.label}</label>
      <input
        id={props.id}
        className="StyleGuide__textInput"
        type="number"
        min={props.min ?? 0}
        max={props.max}
        placeholder={props.placeholder}
        value={props.value}
        disabled={props.disabled}
        onChange={(event) => props.onChange(event.currentTarget.value)}
      />
      {props.children}
    </div>
  );
}

function EmployeesPanel(props: {
  corporation: Corporation;
  candidates: PickerRow[];
}) {
  const { corporation, candidates } = props;
  const { act } = useBackend<CorporateInterfaceData>();
  const [selected, setSelected] = useState<string>();
  const [candidateId, setCandidateId] = useState<string>();
  const [startingWage, setStartingWage] = useState(
    String(corporation.defaultWage),
  );
  const [newWage, setNewWage] = useState('');
  const [bonus, setBonus] = useState('');
  const candidate = candidates.find((person) => person.id === candidateId);
  const employee = corporation.employees.find(
    (person) => person.key === selected,
  );
  const canManage = !!(Number(corporation.personnelClearance) & 8);
  const canEdit =
    employee &&
    employee.key !== corporation.ownEmployeeKey &&
    employee.class !== 'representative';
  const accessLevel = employeeAccessLevels.find(
    (level) => level.clearance === employee?.clearance,
  );
  const validWage = (value: string) =>
    value !== '' &&
    Number.isInteger(Number(value)) &&
    Number(value) >= 0 &&
    Number(value) <= corporation.maxWage;
  const dispatch = (action: string, params = {}) =>
    act(action, { corporation_id: corporation.id, ...params });

  return (
    <div className="StyleGuide__blockShell CorporateInterface__wide">
      <div className="StyleGuide__blockTitle">
        <Icon name="users" /> Оклады и доступы · {corporation.employees.length}
      </div>
      <CyberpunkPicker
        source="corporate-employees"
        selected={employee && `${employee.name} · ${employee.role}`}
        placeholder="Найти сотрудника"
        options={corporation.employees.map((person) => ({
          id: person.key,
          label: person.name,
          detail: `${person.role} · ${formatCredits(person.wage)}. за ${corporation.payrollMinutes} мин.`,
        }))}
        onSelect={(person) => {
          setSelected(person.id);
          setNewWage('');
          setBonus('');
        }}
      />
      {employee && (
        <div className="StyleGuide__innerPanel" key={employee.key}>
          <div className="CorporateInterface__staffLine">
            <b>
              Оклад · {formatCredits(employee.wage)}. за{' '}
              {corporation.payrollMinutes} мин.
            </b>
            <span>Допуск</span>
            {canEdit ? (
              <CyberpunkDropdown
                options={employeeAccessLevels}
                selected={accessLevel?.value || ''}
                displayText={accessLevel?.displayText || 'Настроить допуск'}
                onSelected={(level) => {
                  if (level !== accessLevel?.value) {
                    dispatch('set_employee_access', {
                      employee_key: employee.key,
                      level,
                    });
                  }
                }}
              />
            ) : (
              <span>{accessLevel?.displayText}</span>
            )}
          </div>
          {canManage && canEdit && (
            <PayrollAmount
              id="corporate-wage"
              label="Новый оклад, кр."
              max={corporation.maxWage}
              placeholder={String(employee.wage)}
              value={newWage}
              onChange={setNewWage}
            >
              <CutButton
                icon="check"
                disabled={!validWage(newWage) || Number(newWage) === employee.wage}
                onClick={() => {
                  dispatch('set_employee_wage', {
                    employee_key: employee.key,
                    wage: Number(newWage),
                  });
                  setNewWage('');
                }}
              >
                Установить оклад
              </CutButton>
            </PayrollAmount>
          )}
          {canManage && (
            <PayrollAmount
              id="corporate-bonus"
              label="Разовая премия, кр."
              min={1}
              max={100000}
              value={bonus}
              onChange={setBonus}
            >
              <CutButton
                icon="coins"
                disabled={
                  !Number.isInteger(Number(bonus)) ||
                  Number(bonus) < 1 ||
                  Number(bonus) > 100000
                }
                onClick={() => {
                  dispatch('employee_bonus', {
                    employee_key: employee.key,
                    amount: Number(bonus),
                  });
                  setBonus('');
                }}
              >
                Выписать премию
              </CutButton>
            </PayrollAmount>
          )}
          {canManage && canEdit && (
            <div className="CorporateInterface__dismiss">
              <CutButton
                icon="user-minus"
                tone="red-dark"
                confirmContent="Подтвердить увольнение"
                onClick={() => {
                  dispatch('remove_employee', { employee_key: employee.key });
                  setSelected(undefined);
                }}
              >
                Уволить
              </CutButton>
            </div>
          )}
        </div>
      )}
      <div className="StyleGuide__blockTitle">
        <Icon name="user-plus" /> Найм
      </div>
      <CyberpunkPicker
        source="hire-corporate-candidate"
        selected={candidate?.label}
        placeholder="Найти кандидата рядом"
        options={candidates}
        onSelect={(person) => setCandidateId(person.id)}
      />
      <PayrollAmount
        id="corporate-starting-wage"
        label={`Оклад за ${corporation.payrollMinutes} мин., кр.`}
        max={corporation.maxWage}
        disabled={!canManage}
        value={canManage ? startingWage : String(corporation.defaultWage)}
        onChange={setStartingWage}
      >
        <CutButton
          icon="paper-plane"
          disabled={!candidate || (canManage && !validWage(startingWage))}
          onClick={() => {
            if (!candidate) return;
            dispatch('hire_employee', {
              candidate: candidate.id,
              wage: canManage ? Number(startingWage) : corporation.defaultWage,
            });
            setCandidateId(undefined);
            setStartingWage(String(corporation.defaultWage));
          }}
        >
          Предложить работу
        </CutButton>
      </PayrollAmount>
      <div className="CorporateInterface__staffNote">
        Кандидат должен принять приглашение на работу.
        {!corporation.payrollEnabled && ' Выплаты приостановлены.'}
      </div>
      {canManage && (
        <BinarySwitch
          label="Выплата окладов и рабочие приложения терминала"
          checked={!!corporation.payrollEnabled}
          onClick={() => dispatch('toggle_payroll')}
        />
      )}
    </div>
  );
}

function SupplyPanel(props: { corporation: Corporation; vendors: SupplyVendor[]; canManage: boolean }) {
  const { corporation, vendors, canManage } = props;
  const { act } = useBackend<CorporateInterfaceData>();
  return (
    <div className="StyleGuide__blockShell CorporateInterface__wide">
      <div className="StyleGuide__blockTitle">Снабжение</div>
      <div className="CorporateInterface__actions">
        <CyberpunkToggle
          label={`Пополнение · ${corporation.supplyEnabled ? 'вкл.' : 'выкл.'}`}
          checked={!!corporation.supplyEnabled}
          disabled={!canManage}
          onClick={() => act('supply_toggle', { corporation_id: corporation.id })}
        />
        <CyberpunkToggle
          label={`Автопополнение · ${corporation.supplyAutoEnabled ? 'вкл.' : 'выкл.'}`}
          checked={!!corporation.supplyAutoEnabled}
          disabled={!canManage || !corporation.supplyEnabled}
          onClick={() => act('supply_auto_toggle', { corporation_id: corporation.id })}
        />
      </div>
      {!vendors.length && <div className="StyleGuide__placeholder">Нет автоматов снабжения.</div>}
      {vendors.map((vendor) => (
        <details key={vendor.id} className="StyleGuide__innerPanel">
          <summary>{vendor.name} · {vendor.area}
            {vendor.pending ? ' · ожидает поставку' : vendor.candidate ? ' · кандидат на пополнение' : ''}
          </summary>
          {vendor.products.length ? (
            <Table>
              {vendor.products.map((product) => (
                <Table.Row key={product.id}>
                  <Table.Cell>{product.name}</Table.Cell>
                  <Table.Cell>{product.stock} / {product.capacity}</Table.Cell>
                </Table.Row>
              ))}
            </Table>
          ) : (
            <div className="StyleGuide__placeholder">
              Ассортимент пуст. Возьми образец в руку и выбери «Настроить товар» на самом автомате.
            </div>
          )}
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            disabled={!canManage || !corporation.supplyEnabled || !vendor.canRefill || !!vendor.pending}
            onClick={() => act('supply_order', { corporation_id: corporation.id, vendor: vendor.id })}
          >
            Пополнить
          </button>
        </details>
      ))}
    </div>
  );
}

function CatalogPanel(props: { apps: NonNullable<CorporateInterfaceData['corporateApps']>; canInstall: boolean }) {
  const { act } = useBackend<CorporateInterfaceData>();
  return (
    <div className="StyleGuide__blockShell CorporateInterface__wide">
      <div className="StyleGuide__blockTitle">Корпоративное ПО</div>
      {!props.canInstall && <div className="StyleGuide__placeholder">Вставьте ключ этой корпорации.</div>}
      {props.apps.map((app) => (
        <div key={app.id} className="StyleGuide__innerPanel CorporateInterface__actions">
          <span>{app.name}</span>
          <button type="button" className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            disabled={!!app.installed || !props.canInstall} onClick={() => act('install_corporate_app', { app: app.id })}>
            {app.installed ? 'Установлено' : 'Скачать'}
          </button>
        </div>
      ))}
    </div>
  );
}

function GovernmentTaxMonitorPanel(props: { corporation: Corporation }) {
  const { act } = useBackend<CorporateInterfaceData>();
  const { corporation } = props;

  return (
    <div className="StyleGuide__blockShell CorporateInterface__wide CorporateInterface__taxMonitor">
      <div className="StyleGuide__blockTitle">Налоговый монитор правительства</div>
      <div className="CorporateInterface__subTitle">Бизнесы</div>
      <Table className="CorporateInterface__taxTable">
        <Table.Row header>
          <Table.Cell className="CorporateInterface__nameCell">Бизнес</Table.Cell>
          <Table.Cell className="CorporateInterface__nameCell">Владелец</Table.Cell>
          <Table.Cell className="CorporateInterface__nameCell">Зона</Table.Cell>
          <Table.Cell className="CorporateInterface__centerCell">Ставка</Table.Cell>
          <Table.Cell className="CorporateInterface__moneyCell">Долг</Table.Cell>
          <Table.Cell className="CorporateInterface__moneyCell">Уплачено</Table.Cell>
          <Table.Cell className="CorporateInterface__centerCell">Просрочка</Table.Cell>
          <Table.Cell className="CorporateInterface__actionsCell">Действия</Table.Cell>
        </Table.Row>
        {(corporation.taxMonitor?.businesses || []).map((business) => (
          <Table.Row key={business.id}>
            <Table.Cell className="CorporateInterface__nameCell">{business.name}</Table.Cell>
            <Table.Cell className="CorporateInterface__nameCell">{business.owner}</Table.Cell>
            <Table.Cell className="CorporateInterface__nameCell">{business.area}</Table.Cell>
            <Table.Cell className="CorporateInterface__centerCell">{business.taxRate || 0}%</Table.Cell>
            <MoneyCell amount={business.taxDebt || 0} />
            <MoneyCell amount={business.taxPaid || 0} />
            <Table.Cell className="CorporateInterface__centerCell">
              {business.overdue ? 'да' : 'нет'}
            </Table.Cell>
            <Table.Cell className="CorporateInterface__actionsCell">
              <button
                type="button"
                disabled={!corporation.canManage || !business.taxDebt}
                className="StyleGuide__iconButton"
                onClick={() =>
                  act('collect_tax_debts', {
                    corporation_id: corporation.id,
                    kind: 'business',
                    target: String(business.id),
                  })
                }
              >
                <Icon name="coins" />
              </button>
              <button
                type="button"
                disabled={!corporation.canManage}
                className="StyleGuide__iconButton"
                onClick={() =>
                  act('government_sanction', {
                    corporation_id: corporation.id,
                    kind: 'business',
                    target: String(business.id),
                    sanction: 'fine',
                  })
                }
              >
                <Icon name="gavel" />
              </button>
              <button
                type="button"
                disabled={!corporation.canManage}
                className="StyleGuide__iconButton"
                onClick={() =>
                  act('government_sanction', {
                    corporation_id: corporation.id,
                    kind: 'business',
                    target: String(business.id),
                    sanction: 'audit',
                  })
                }
              >
                <Icon name="magnifying-glass-chart" />
              </button>
              <button
                type="button"
                disabled={!corporation.canManage}
                className="StyleGuide__iconButton"
                onClick={() =>
                  act('government_sanction', {
                    corporation_id: corporation.id,
                    kind: 'business',
                    target: String(business.id),
                    sanction: 'revoke',
                  })
                }
              >
                <Icon name="ban" />
              </button>
            </Table.Cell>
          </Table.Row>
        ))}
      </Table>
      <div className="CorporateInterface__subTitle">Корпорации</div>
      <Table className="CorporateInterface__taxTable">
        <Table.Row header>
          <Table.Cell className="CorporateInterface__nameCell">Корпорация</Table.Cell>
          <Table.Cell className="CorporateInterface__centerCell">Ставка</Table.Cell>
          <Table.Cell className="CorporateInterface__moneyCell">Долг</Table.Cell>
          <Table.Cell className="CorporateInterface__moneyCell">Уплачено</Table.Cell>
          <Table.Cell className="CorporateInterface__moneyCell">Баланс</Table.Cell>
          <Table.Cell className="CorporateInterface__centerCell">Просрочка</Table.Cell>
          <Table.Cell className="CorporateInterface__actionsCell">Действия</Table.Cell>
        </Table.Row>
        {(corporation.taxMonitor?.corporations || []).map((entry) => (
          <Table.Row key={entry.id}>
            <Table.Cell className="CorporateInterface__nameCell">{entry.name}</Table.Cell>
            <Table.Cell className="CorporateInterface__centerCell">{entry.taxRate || 0}%</Table.Cell>
            <MoneyCell amount={entry.taxDebt || 0} />
            <MoneyCell amount={entry.taxPaid || 0} />
            <MoneyCell amount={entry.balance || 0} />
            <Table.Cell className="CorporateInterface__centerCell">
              {entry.overdue ? 'да' : 'нет'}
            </Table.Cell>
            <Table.Cell className="CorporateInterface__actionsCell">
              <button
                type="button"
                disabled={!corporation.canManage || !entry.taxDebt}
                className="StyleGuide__iconButton"
                onClick={() =>
                  act('collect_tax_debts', {
                    corporation_id: corporation.id,
                    kind: 'corporation',
                    target: entry.id,
                  })
                }
              >
                <Icon name="coins" />
              </button>
              <button
                type="button"
                disabled={!corporation.canManage}
                className="StyleGuide__iconButton"
                onClick={() =>
                  act('government_sanction', {
                    corporation_id: corporation.id,
                    kind: 'corporation',
                    target: entry.id,
                    sanction: 'fine',
                  })
                }
              >
                <Icon name="gavel" />
              </button>
              <button
                type="button"
                disabled={!corporation.canManage}
                className="StyleGuide__iconButton"
                onClick={() =>
                  act('government_sanction', {
                    corporation_id: corporation.id,
                    kind: 'corporation',
                    target: entry.id,
                    sanction: 'audit',
                  })
                }
              >
                <Icon name="magnifying-glass-chart" />
              </button>
              <button
                type="button"
                disabled={!corporation.canManage}
                className="StyleGuide__iconButton"
                onClick={() =>
                  act('government_sanction', {
                    corporation_id: corporation.id,
                    kind: 'corporation',
                    target: entry.id,
                    sanction: 'suspend',
                  })
                }
              >
                <Icon name="ban" />
              </button>
            </Table.Cell>
          </Table.Row>
        ))}
      </Table>
      <div className="CorporateInterface__subTitle">Счета</div>
      <Table className="CorporateInterface__taxTable">
        <Table.Row header>
          <Table.Cell className="CorporateInterface__idCell">ID</Table.Cell>
          <Table.Cell className="CorporateInterface__nameCell">Владелец</Table.Cell>
          <Table.Cell className="CorporateInterface__moneyCell">Баланс</Table.Cell>
          <Table.Cell className="CorporateInterface__moneyCell">Долг</Table.Cell>
        </Table.Row>
        {(corporation.taxMonitor?.accounts || []).map((entry) => (
          <Table.Row key={entry.id}>
            <Table.Cell className="CorporateInterface__idCell">{entry.id}</Table.Cell>
            <Table.Cell className="CorporateInterface__nameCell">{entry.name}</Table.Cell>
            <MoneyCell amount={entry.balance || 0} />
            <MoneyCell amount={entry.debt || 0} />
          </Table.Row>
        ))}
      </Table>
    </div>
  );
}

function HistoryPanel(props: { corporation: Corporation }) {
  const { corporation } = props;

  return (
    <div className="StyleGuide__blockShell CorporateInterface__wide">
      <div className="StyleGuide__blockTitle">История</div>
      {!corporation.history?.length ? (
        <div className="StyleGuide__placeholder">Записей нет.</div>
      ) : (
        <div className="CorporateInterface__history">
          {corporation.history.map((entry, index) => (
            <span key={index}>{entry}</span>
          ))}
        </div>
      )}
    </div>
  );
}

function MetricPanel(props: { title: string; children: ReactNode }) {
  return (
    <div className="StyleGuide__blockShell">
      <div className="StyleGuide__blockTitle">{props.title}</div>
      <div className="StyleGuide__blockMetrics">{props.children}</div>
    </div>
  );
}
