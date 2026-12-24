// CYBERPUNK BUILD - rebuild and delete before release
import { useState } from 'react';
import {
  Box,
  Input,
  LabeledList,
  NumberInput,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';
import { formatMoney } from 'tgui-core/format';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { CyberpunkDropdown } from './common/CyberpunkDropdown';
import { CyberpunkPicker } from './common/CyberpunkPicker';
import {
  PropertyDirectory,
  PropertyHeader,
  PropertyHistory,
  PropertyTabs,
} from './common/PropertyTerminal';
import { RevenueSplit } from './common/RevenueSplit';

type Employee = {
  key: string;
  name: string;
  wage: number;
  commission: number;
  commissionLimit: number;
  access: Record<string, BooleanLike>;
};

type StockEntry = {
  name: string;
  amount: number;
  itemType?: string;
  canWithdraw?: BooleanLike;
  exportPrice: number;
  price: number;
  basePrice?: number;
};

type Delivery = {
  id: number;
  item: string;
  amount: number;
  source: string;
  destination: string;
  cost: number;
  status: string;
  aiCourierStatus?: string;
  eta: string;
};

type Offer = { name: string; price: number; amount?: number; category?: string };
type Company = { id: number; name: string };
type WarehouseOption = Company & { offers: Offer[] };
type Business = {
  id: number;
  name: string;
  direction: string;
  legal: BooleanLike;
  businessArea: string;
  owner: string;
  accountId: number;
  balance: number;
  debt: number;
  taxDebt: number;
  autoPayTaxes: BooleanLike;
  taxPaid: number;
  taxRate: number;
  premises: {
    valid: BooleanLike;
    validation: string;
  };
  warehouse: {
    enabled: BooleanLike;
    autoRestock: BooleanLike;
    autoBuy: BooleanLike;
    surplusPercent: number;
    markupPercent: number;
    buyLinks: string[];
    sellLinks: string[];
    valid: BooleanLike;
    validation: string;
  };
  employees: Employee[];
  pendingEmployees: Employee[];
  stock: StockEntry[];
  externalCatalog: Offer[];
  deliveries: Delivery[];
  savedObjects: number;
  savedAt?: string;
  loadedThisRound: BooleanLike;
  canSaveLoad: BooleanLike;
  canRestore: BooleanLike;
  canEdit: BooleanLike;
  canTerminal: BooleanLike;
  isOwner: BooleanLike;
  canFinance: BooleanLike;
  canStock: BooleanLike;
  canStaff: BooleanLike;
  canContracts: BooleanLike;
  canAcceptEmployment: BooleanLike;
  offeredWage?: number;
  payrollMinutes: number;
  history?: string[];
};

type Data = {
  visitors?: {
    opened?: BooleanLike;
    entry?: string;
    cashier?: string;
    menu: { id: string; name: string; price: number }[];
    places: { id: string; name: string; status: string }[];
  };
  accountName?: string;
  accountBalance: number;
  hasNeural: BooleanLike;
  terminalSize: string;
  terminalArea: string;
  terminalBusinessArea: BooleanLike;
  businesses: Company[];
  canRegisterHere: BooleanLike;
  registeredHere?: string;
  archiveVersion?: string;
  adjustments?: Record<string, number>;
  candidates?: string[];
  canCollectEquipment?: BooleanLike;
  equipment?: {
    beacon: 'deployed' | 'issued' | 'stored';
    missingModules: number;
    availableModules: number;
    vendors: number;
    unlinkedVendors: number;
    fabricators: number;
    unlinkedFabricators: number;
  };
  business?: Business;
  warehouseOptions?: WarehouseOption[];
  fixedBusiness?: BooleanLike;
  canTransferHere?: BooleanLike;
};

const accessLabels = [
  { key: 'terminal', label: 'Терминал', flag: 'canTerminal' },
  { key: 'finance', label: 'Финансы', flag: 'canFinance' },
  { key: 'stock', label: 'Склад', flag: 'canStock' },
  { key: 'staff', label: 'Персонал', flag: 'canStaff' },
  { key: 'contracts', label: 'Контракты', flag: 'canContracts' },
] as const;

const directions = [
  { value: 'general trade', displayText: 'Торговля' },
  { value: 'bar', displayText: 'Бар' },
  ...[
    'Кафе',
    'Мастерская',
    'Производство',
    'Медицина',
    'Услуги',
    'Логистика',
  ].map((value) => ({ value, displayText: value })),
];

const directionLabel = (direction: string) =>
  directions.find((option) => option.value === direction)?.displayText ??
  direction;

export const NtosBusinessTerminal = () => {
  const { act, data } = useBackend<Data>();
  const { business, businesses = [], accountName, hasNeural } = data;
  const remote = data.terminalSize === 'program';

  const register = !remote && !data.fixedBusiness && !!data.canRegisterHere;
  const recover = !remote && !data.fixedBusiness && !!data.canTransferHere;
  const switchCompany = !data.fixedBusiness && businesses.length > 1;
  const directory = (
    <PropertyDirectory
      title="Мои предприятия"
      entries={switchCompany ? businesses : []}
      selected={business?.id}
    >
      {register && !!data.registeredHere && (
        <Section title={`Восстановление · ${data.registeredHere}`}>
          <Box mb={1}>
            Вернутся счёт предприятия, запасы и список сотрудников. Текущую
            обстановку заменит имущество из описи.
          </Box>
          <CutButton
            key={data.archiveVersion}
            icon="rotate-left"
            confirmContent="Заменить обстановку?"
            onClick={() =>
              act('resume', { archiveVersion: data.archiveVersion })
            }
          >
            Восстановить предприятие
          </CutButton>
        </Section>
      )}
      {register && <BusinessForm key={data.archiveVersion || 'new'} />}
      {recover && (
        <Section title="Восстановление">
          <Box mb={1}>
            Выбери предприятие из городского архива. Его имущество заменит
            нынешнюю обстановку.
          </Box>
          <CutButton icon="building" onClick={() => act('move_property')}>
            Выбрать предприятие
          </CutButton>
        </Section>
      )}
      {!business && !register && !recover && (
        <Section title="Нет доступных предприятий">
          {remote
            ? 'Для открытия своего дела обратись к терминалу в свободном торговом помещении.'
            : 'Обратись к владельцу за доступом к предприятию.'}
        </Section>
      )}
    </PropertyDirectory>
  );

  return (
    <NtosWindow width={820} height={700}>
      <NtosWindow.Content
        fitted
        scrollable
        className="CyberpunkPanel StyleGuide PropertyTerminal"
      >
        <PropertyHeader
          icon="building"
          title={
            business ? `№${business.id} · ${business.name}` : 'Бизнес-терминал'
          }
          area={remote ? 'Удалённый доступ' : `Терминал · ${data.terminalArea}`}
          accountName={accountName}
          accountBalance={data.accountBalance ?? 0}
          hasNeural={hasNeural}
        />
        <PropertyTabs
          key={
            business?.canAcceptEmployment ? 'invite' : (business?.id ?? 'new')
          }
          tabs={[
            ...(business?.canAcceptEmployment
              ? [
                  {
                    label: 'Приглашение',
                    icon: 'envelope',
                    content: <BusinessInvite business={business} />,
                  },
                ]
              : []),
            ...(business && !business.canAcceptEmployment
              ? [
                  {
                    label: 'Обзор',
                    icon: 'chart-pie',
                    content: <BusinessSummary business={business} />,
                  },
                  {
                    label: 'Финансы',
                    icon: 'wallet',
                    content: <BusinessFinance business={business} />,
                  },
                  {
                    label: 'Склад',
                    icon: 'warehouse',
                    content: <BusinessWarehouse business={business} />,
                  },
                  ...(data.visitors
                    ? [{
                        label: 'Гости',
                        icon: 'utensils',
                        content: <BusinessVisitors key={business.id} business={business} />,
                      }]
                    : []),
                  {
                    label: 'Персонал',
                    icon: 'users',
                    content: <BusinessStaff business={business} />,
                  },
                  ...(business.canEdit
                    ? [
                        {
                          label: 'Настройки',
                          icon: 'gear',
                          content: <BusinessForm business={business} />,
                        },
                      ]
                    : []),
                  ...(business.isOwner
                    ? [
                        {
                          label: 'Архив',
                          icon: 'box-archive',
                          content: <BusinessArchive business={business} />,
                        },
                      ]
                    : []),
                ]
              : []),
            ...(!business || register || recover || switchCompany
              ? [
                  {
                    label: 'Предприятия',
                    icon: 'city',
                    content: directory,
                  },
                ]
              : []),
          ]}
        />
      </NtosWindow.Content>
    </NtosWindow>
  );
};

const BusinessInvite = (props: { business: Business }) => {
  const { act } = useBackend<Data>();
  const { business } = props;
  const offer = { id: business.id, wage: business.offeredWage };
  return (
    <Section title="Приглашение на работу">
      <Stack align="center">
        <Stack.Item grow>
          «{business.name}» предлагает работу.{' '}
          {business.offeredWage
            ? `Оклад — ${business.offeredWage} кр. за ${business.payrollMinutes} мин.`
            : 'Работа без оклада.'}
        </Stack.Item>
        <Stack.Item>
          <CutButton
            icon="times"
            tone="red-dark"
            onClick={() => act('decline_employee_invite', offer)}
          >
            Отклонить
          </CutButton>
        </Stack.Item>
        <Stack.Item>
          <CutButton
            icon="user-check"
            onClick={() => act('accept_employee_invite', offer)}
          >
            Принять
          </CutButton>
        </Stack.Item>
      </Stack>
    </Section>
  );
};

function BusinessSummary({ business }: { business: Business }) {
  const { data } = useBackend<Data>();
  const rights = accessLabels
    .filter(({ flag }) => business[flag])
    .map(({ label }) => label);
  return (
    <>
      <div className="StyleGuide__blockMetrics">
        <span>
          <small>Счёт предприятия</small>
          <b>{formatMoney(business.balance)} кр.</b>
        </span>
        <span>
          <small>Налог к уплате</small>
          <b>{formatMoney(business.taxDebt)} кр.</b>
        </span>
        <span>
          <small>Сотрудники</small>
          <b>{business.employees.length}</b>
        </span>
      </div>
      <Section title="Предприятие">
        <LabeledList>
          <LabeledList.Item label="Владелец">{business.owner}</LabeledList.Item>
          <LabeledList.Item label="Направление">
            {directionLabel(business.direction)}
          </LabeledList.Item>
          <LabeledList.Item label="Регистрация">
            {business.legal ? 'В реестре' : 'Без регистрации'}
          </LabeledList.Item>
          <LabeledList.Item label="Доступ">
            {business.isOwner
              ? 'Владелец'
              : rights.join(', ') || 'Только просмотр'}
          </LabeledList.Item>
        </LabeledList>
      </Section>
      <Section title="Помещение и логистика">
        <LabeledList>
          {data.terminalArea !== business.businessArea && (
            <LabeledList.Item label="Адрес">
              {business.businessArea}
            </LabeledList.Item>
          )}
          {!business.premises.valid && (
            <LabeledList.Item label="Помещение">
              {business.premises.validation}
            </LabeledList.Item>
          )}
          <LabeledList.Item label="Склад">
            {business.warehouse.validation}
          </LabeledList.Item>
          <LabeledList.Item label="Товарных позиций">
            {business.stock.length}
          </LabeledList.Item>
          <LabeledList.Item label="Поставок в пути">
            {
              business.deliveries.filter(
                ({ status }) => status !== 'completed' && status !== 'failed',
              ).length
            }
          </LabeledList.Item>
        </LabeledList>
      </Section>
    </>
  );
}

function BusinessArchive({ business }: { business: Business }) {
  const { act } = useBackend<Data>();
  return (
    <>
      <Section title="Городской архив">
        <Box mb={1}>
          {business.canRestore
            ? 'Архив готов к выдаче. Восстановление заменит нынешнюю обстановку и оборудование предприятия.'
            : business.loadedThisRound
              ? 'Помещение восстановлено. Новые изменения можно передать в архив.'
              : business.savedAt
                ? `Обстановка сохранена ${business.savedAt} назад. В описи — ${business.savedObjects}.`
                : 'Сохрани планировку, обстановку и оборудование предприятия в городском архиве.'}
        </Box>
        {business.canRestore ? (
          <CutButton
            icon="rotate-left"
            confirmContent="Заменить обстановку?"
            onClick={() => act('load', { id: business.id })}
          >
            Восстановить предприятие
          </CutButton>
        ) : (
          <CutButton
            icon="save"
            disabled={!business.canSaveLoad}
            onClick={() => act('save', { id: business.id })}
          >
            Сохранить в архиве
          </CutButton>
        )}
      </Section>
      <PropertyHistory history={business.history} />
    </>
  );
}

function BusinessForm({ business }: { business?: Business }) {
  const { act, data } = useBackend<Data>();
  const [name, setName] = useState(business?.name || '');
  const [direction, setDirection] = useState(
    business?.direction || 'general trade',
  );

  const [legal, setLegal] = useState(
    business ? !!business.legal : !!data.terminalBusinessArea,
  );
  const disabled = business
    ? !business.canEdit
    : !data.hasNeural || (legal && !data.terminalBusinessArea);
  const form = { name, direction, legal: legal ? 1 : 0 };
  const replacing = !business && !!data.registeredHere;
  return (
    <Section
      title={business ? 'Настройки предприятия' : 'Регистрация предприятия'}
    >
      <LabeledList>
        <LabeledList.Item label="Название">
          <Input
            fluid
            placeholder="Название предприятия"
            value={name}
            onChange={setName}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Направление">
          <CyberpunkDropdown
            inlineMenu
            options={directions}
            selected={direction}
            displayText={directionLabel(direction)}
            onSelected={setDirection}
          />
        </LabeledList.Item>
        {(!business || !!business.isOwner) && (
          <LabeledList.Item label="Статус">
            <BinarySwitch
              label="В городском реестре"
              checked={legal}
              disabled={!business && !data.terminalBusinessArea}
              onClick={() => setLegal(!legal)}
            />
            <Box mt={0.5} color="label">
              {legal
                ? 'Доступен внешний рынок. С продаж взимается налог.'
                : 'Предприятие не появится в реестре. Торговать можно только в городе.'}
            </Box>
          </LabeledList.Item>
        )}
      </LabeledList>
      <Box mt={1}>
        {replacing && (
          <Box mb={1} color="average">
            У нового предприятия будут пустой склад и нулевой баланс. Первое
            сохранение, включая автоматическое, заменит архив предприятия «
            {data.registeredHere}».
          </Box>
        )}
        <CutButton
          icon={business ? 'save' : 'file-signature'}
          confirmContent={
            replacing ? 'Открыть новое дело взамен прежнего?' : undefined
          }
          disabled={disabled}
          onClick={() =>
            business
              ? act('set_settings', { id: business.id, ...form })
              : act('create', { ...form, archiveVersion: data.archiveVersion })
          }
        >
          {business ? 'Сохранить изменения' : 'Открыть новое предприятие'}
        </CutButton>
        {!business && !data.hasNeural && ' Для открытия нужен нейроинтерфейс.'}
      </Box>
    </Section>
  );
}

const AutoPayTaxes = ({ business }: { business: Business }) => {
  const { act } = useBackend<Data>();
  return (
    <BinarySwitch
      label="Автооплата налога"
      checked={!!business.autoPayTaxes}
      disabled={!business.canFinance || !!business.canRestore}
      tooltip="Раз в минуту после выплаты зарплат налог списывается со счёта предприятия."
      onClick={() =>
        act('set_auto_pay_taxes', {
          id: business.id,
          enabled: business.autoPayTaxes ? 0 : 1,
        })
      }
    />
  );
};

const BusinessFinance = (props: { business: Business }) => {
  const { act } = useBackend<Data>();
  const { business } = props;
  const [amount, setAmount] = useState(100);

  return (
    <>
      <div className="StyleGuide__blockMetrics">
        <span>
          <small>Счёт №{business.accountId}</small>
          <b>{formatMoney(business.balance)} кр.</b>
        </span>
        <span>
          <small>Долг по счёту</small>
          <b>{formatMoney(business.debt)} кр.</b>
        </span>
        <span>
          <small>Налог к уплате</small>
          <b>{formatMoney(business.taxDebt)} кр.</b>
        </span>
      </div>
      <Section title="Расчёты">
        <Stack align="center" wrap>
          <Stack.Item>
            Сумма{' '}
            <NumberInput
              disabled={!business.canFinance}
              value={amount}
              minValue={1}
              maxValue={100000}
              step={10}
              onChange={setAmount}
            />
          </Stack.Item>
          <Stack.Item>
            <CutButton
              icon="arrow-down"
              disabled={!business.canFinance}
              onClick={() => act('deposit', { id: business.id, amount })}
            >
              Внести
            </CutButton>
          </Stack.Item>
          <Stack.Item>
            <CutButton
              icon="arrow-up"
              disabled={!business.canFinance}
              onClick={() => act('withdraw', { id: business.id, amount })}
            >
              Снять
            </CutButton>
          </Stack.Item>
          <Stack.Item>
            <CutButton
              icon="landmark"
              disabled={!business.canFinance || business.taxDebt <= 0}
              onClick={() => act('pay_taxes', { id: business.id, amount })}
            >
              Уплатить налог
            </CutButton>
          </Stack.Item>
        </Stack>
      </Section>
      <Section title="Налог с продаж">
        <LabeledList>
          <LabeledList.Item label="Ставка">
            {business.taxRate}%
          </LabeledList.Item>
          <LabeledList.Item label="Уплачено">
            {formatMoney(business.taxPaid)} кр.
          </LabeledList.Item>
          <LabeledList.Item label="Списание">
            <div className="StyleGuide__actionRow">
              <AutoPayTaxes business={business} />
              <Box color="label">
                {business.autoPayTaxes
                  ? 'Раз в минуту после выплаты зарплат'
                  : 'Вручную'}
              </Box>
            </div>
          </LabeledList.Item>
        </LabeledList>
      </Section>
    </>
  );
};

const productLabels: Record<string, string> = {
  iron: 'Железо',
  glass: 'Стекло',
  plastic: 'Пластик',
  'cable coil': 'Моток кабеля',
  'bruise pack': 'Перевязочный пакет',
  'medical gauze': 'Медицинская марля',
  screwdriver: 'Отвёртка',
  wrench: 'Гаечный ключ',
  'pocket crowbar': 'Карманный лом',
  wirecutters: 'Кусачки',
  multitool: 'Мультитул',
  'space beer': 'Космическое пиво',
  'Griffeater gin': 'Джин «Гриффитер»',
  'Tunguska triple distilled': 'Водка «Тунгуска»',
  "Captain Pete's Cuban spiced rum": 'Пряный ром капитана Пита',
  "Doublebeard's bearded special wine": 'Вино Даблбирда',
  'orange juice': 'Апельсиновый сок',
  'tomato juice': 'Томатный сок',
  'drinking glass': 'Стакан',
  'shot glass': 'Рюмка',
};
function productLabel(name: string) {
  return Object.hasOwn(productLabels, name) ? productLabels[name] : name;
}

function BusinessWarehouse({ business }: { business: Business }) {
  return (
    <PropertyTabs
      tabs={[
        {
          label: 'Остатки',
          icon: 'boxes-stacked',
          content: <Inventory business={business} />,
        },
        {
          label: 'Поставки',
          icon: 'truck',
          content: <Orders business={business} />,
        },
        ...(business.canStock
          ? [
              {
                label: 'Оборудование',
                icon: 'toolbox',
                content: <WarehouseEquipment business={business} />,
              },
            ]
          : []),
        ...(business.canStock || business.canFinance
          ? [
              {
                label: 'Параметры',
                icon: 'sliders',
                content: <WarehouseSettings business={business} />,
              },
            ]
          : []),
      ]}
    />
  );
}

function Inventory({ business }: { business: Business }) {
  const { act, data } = useBackend<Data>();
  const { equipment } = data;
  const [exportAmount, setExportAmount] = useState(1);
  const [prices, setPrices] = useState<Record<string, number>>({});
  return (
    <>
      {!!business.canStock && (
        <Section title="Приём и выдача">
          {!business.warehouse.valid && (
            <Box mb={1}>
              {business.warehouse.validation}
              {equipment?.beacon === 'stored' &&
                !!data.canCollectEquipment &&
                '. Забери маяк в разделе «Оборудование».'}
            </Box>
          )}
          <div className="StyleGuide__actionRow">
            {equipment && equipment.vendors > equipment.unlinkedVendors && (
              <CutButton
                icon="boxes-stacked"
                disabled={!business.canStock || !business.warehouse.valid}
                onClick={() => act('restock_vendors', { id: business.id })}
              >
                Пополнить автоматы
              </CutButton>
            )}
            <CutButton
              icon="hand-holding"
              disabled={!business.canStock || !business.warehouse.valid}
              onClick={() => act('deposit_warehouse_item', { id: business.id })}
            >
              Сдать предмет из руки
            </CutButton>
            <CutButton
              icon="magnet"
              disabled={!business.canStock || !business.warehouse.valid}
              onClick={() => act('absorb_warehouse_items', { id: business.id })}
            >
              Принять груз с площадки
            </CutButton>
          </div>
        </Section>
      )}
      <Section title="Товары">
        {business.stock.some((stock) => stock.exportPrice > 0) && (
          <Box mb={1}>
            На продажу за город{' '}
            <NumberInput
              disabled={!business.canStock || !business.canFinance}
              value={exportAmount}
              minValue={1}
              maxValue={1000}
              step={1}
              onChange={setExportAmount}
            />{' '}
            шт.
          </Box>
        )}
        {business.stock.length ? (
          <Table>
            <Table.Row header>
              <Table.Cell>Остатки</Table.Cell>
              <Table.Cell collapsing>Количество</Table.Cell>
              <Table.Cell>Цена за штуку</Table.Cell>
              <Table.Cell collapsing>Выдача</Table.Cell>
            </Table.Row>
            {business.stock.map((stock) => (
              <Table.Row key={stock.name}>
                <Table.Cell>{productLabel(stock.name)}</Table.Cell>
                <Table.Cell>{stock.amount}</Table.Cell>
                <Table.Cell>
                  <NumberInput
                    value={prices[stock.name] ?? stock.basePrice ?? 0}
                    minValue={0}
                    maxValue={1000000}
                    step={1}
                    disabled={!business.canFinance}
                    onChange={(price) =>
                      setPrices({ ...prices, [stock.name]: price })
                    }
                  />
                  <CutButton
                    disabled={!business.canFinance}
                    tooltip={`Цена для горожан — ${formatMoney(stock.price)} кр. Ноль вернёт исходную цену.`}
                    onClick={() =>
                      act('set_trade_price', {
                        id: business.id,
                        item: stock.name,
                        price: prices[stock.name] ?? stock.basePrice ?? 0,
                      })
                    }
                  >
                    Сохранить
                  </CutButton>
                </Table.Cell>
                <Table.Cell collapsing>
                  <CutButton
                    icon="box-open"
                    disabled={
                      !business.canStock ||
                      !business.warehouse.valid ||
                      !stock.canWithdraw
                    }
                    onClick={() =>
                      act('withdraw_warehouse_item', {
                        id: business.id,
                        item: stock.name,
                        amount: 1,
                      })
                    }
                  >
                    Выдать 1 шт.
                  </CutButton>
                  {stock.exportPrice > 0 && (
                    <CutButton
                      icon="truck"
                      tooltip={`За город · ${formatMoney(stock.exportPrice)} за единицу`}
                      disabled={
                        !business.canFinance ||
                        !business.canStock ||
                        !business.warehouse.valid ||
                        exportAmount > stock.amount
                      }
                      onClick={() =>
                        act('export_stock', {
                          id: business.id,
                          item: stock.name,
                          amount: exportAmount,
                        })
                      }
                    >
                      Продать за город ×{exportAmount}
                    </CutButton>
                  )}
                </Table.Cell>
              </Table.Row>
            ))}
          </Table>
        ) : (
          <Box className="CyberpunkPanel__Muted">
            На складе пока нет товаров.
          </Box>
        )}
      </Section>
    </>
  );
}

function Orders({ business }: { business: Business }) {
  const { act, data } = useBackend<Data>();
  const suppliers = [
    ...(business.externalCatalog.length
      ? [
          {
            id: 'external supplier',
            label: 'Внешний рынок',
            offers: business.externalCatalog,
          },
        ]
      : []),
    ...(data.warehouseOptions ?? [])
      .filter((option) => option.offers.length)
      .map((option) => ({
        id: String(option.id),
        label: option.name,
        offers: option.offers,
      })),
  ];
  const [sourceId, setSourceId] = useState(suppliers[0]?.id);
  const [item, setItem] = useState('');
  const [amount, setAmount] = useState(1);
  const source = suppliers.find((row) => row.id === sourceId);
  const offer = source?.offers.find((row) => row.name === item);
  const maxAmount = Math.min(1000, offer?.amount ?? 1000);
  const quantity = Math.min(amount, maxAmount);
  return (
    <>
      {!!business.canStock && (
        <Section title="Заказ товара">
          {!business.warehouse.valid ? (
            <Box>{business.warehouse.validation}</Box>
          ) : !suppliers.length ? (
            <Box>Пока никто не предлагает товары твоему складу.</Box>
          ) : (
            <LabeledList>
              <LabeledList.Item label="Поставщик">
                <CyberpunkPicker
                  source="business-supplier"
                  selected={source?.label}
                  placeholder="Выбрать поставщика"
                  options={suppliers}
                  onSelect={(row) => {
                    if (row.id !== sourceId) {
                      setSourceId(row.id);
                      setItem('');
                      setAmount(1);
                    }
                  }}
                />
              </LabeledList.Item>
              {source && (
                <LabeledList.Item label="Товар">
                  <CyberpunkPicker
                    key={source.id}
                    source="business-product"
                    selected={offer && productLabel(offer.name)}
                    placeholder="Выбрать товар"
                    options={source.offers.map((row) => ({
                      id: row.name,
                      label: productLabel(row.name),
                      detail: `${row.category ? row.category + ' · ' : ''}${formatMoney(row.price)} кр. за шт.${row.amount === undefined ? '' : ` · в продаже ${row.amount} шт.`}`,
                    }))}
                    onSelect={(row) => {
                      setItem(row.id);
                      setAmount(1);
                    }}
                  />
                </LabeledList.Item>
              )}
              {source && offer && (
                <LabeledList.Item label="Количество">
                  <NumberInput
                    value={quantity}
                    minValue={1}
                    maxValue={maxAmount}
                    step={1}
                    onChange={setAmount}
                  />{' '}
                  × {formatMoney(offer.price)} кр.{' '}
                  <CutButton
                    icon="truck"
                    disabled={
                      !business.canFinance &&
                      quantity * offer.price > business.balance
                    }
                    onClick={() =>
                      act('request_delivery', {
                        id: business.id,
                        source: source.id,
                        item: offer.name,
                        amount: quantity,
                      })
                    }
                  >
                    Заказать за {formatMoney(quantity * offer.price)} кр.
                  </CutButton>
                  {quantity * offer.price > business.balance && (
                    <Box mt={0.5} color="orange">
                      {business.canFinance
                        ? 'В долг пойдёт '
                        : 'Для заказа не хватает '}
                      {formatMoney(quantity * offer.price - business.balance)}{' '}
                      кр.
                    </Box>
                  )}
                </LabeledList.Item>
              )}
            </LabeledList>
          )}
        </Section>
      )}
      <Section title="Поставки">
        {business.deliveries.length ? (
          <Table>
            <Table.Row header>
              <Table.Cell>Поставка</Table.Cell>
              <Table.Cell collapsing>Цена</Table.Cell>
              <Table.Cell>Состояние</Table.Cell>
              <Table.Cell>Курьер</Table.Cell>
              <Table.Cell collapsing>Время</Table.Cell>
            </Table.Row>
            {business.deliveries.map((delivery) => (
              <Table.Row key={delivery.id}>
                <Table.Cell>
                  #{delivery.id} · {delivery.amount} ×{' '}
                  {productLabel(delivery.item)}
                  <br />
                  {delivery.source === 'external supplier'
                    ? 'Внешний рынок'
                    : delivery.source}{' '}
                  →{' '}
                  {delivery.destination === 'business warehouse'
                    ? 'Склад предприятия'
                    : delivery.destination}
                </Table.Cell>
                <Table.Cell collapsing>
                  {formatMoney(delivery.cost)} кр.
                </Table.Cell>
                <Table.Cell>
                  {delivery.status === 'completed'
                    ? 'Доставлено'
                    : delivery.status === 'failed'
                      ? 'Сорвано'
                      : 'В пути'}
                </Table.Cell>
                <Table.Cell>
                  {delivery.aiCourierStatus &&
                  delivery.aiCourierStatus !== 'not requested'
                    ? delivery.aiCourierStatus
                    : 'Не вызван'}
                </Table.Cell>
                <Table.Cell>{delivery.eta}</Table.Cell>
              </Table.Row>
            ))}
          </Table>
        ) : (
          <Box className="CyberpunkPanel__Muted">Поставок пока нет.</Box>
        )}
      </Section>
    </>
  );
}

function PartnerFilter({
  label,
  source,
  partners,
  selected,
  onChange,
}: {
  label: string;
  source: string;
  partners: Company[];
  selected: string[];
  onChange: (values: string[]) => void;
}) {
  const partnerFor = (key: string) =>
    partners.find(({ id }) => String(id) === key) ??
    partners.find(
      ({ name }) =>
        name.toLocaleLowerCase() === String(key).toLocaleLowerCase(),
    );
  const linked = new Set(selected.map(partnerFor));
  const options = partners
    .filter((partner) => !linked.has(partner))
    .map(({ id, name }) => ({ id: String(id), label: name }));
  return (
    <LabeledList.Item label={label}>
      {!!selected.length && (
        <div className="StyleGuide__actionRow">
          {selected.map((key) => (
            <CutButton
              key={key}
              icon="xmark"
              onClick={() =>
                onChange(selected.filter((value) => value !== key))
              }
            >
              {partnerFor(key)?.name ??
                (/^\d+$/.test(key) ? 'Недоступное предприятие' : key)}
            </CutButton>
          ))}
        </div>
      )}
      {!!options.length && (
        <CyberpunkPicker
          source={source}
          placeholder={
            selected.length ? 'Добавить предприятие' : 'Все предприятия'
          }
          options={options}
          onSelect={(row) => onChange([...selected, row.id])}
        />
      )}
    </LabeledList.Item>
  );
}

function WarehouseEquipment({ business }: { business: Business }) {
  const { act, data } = useBackend<Data>();
  const { equipment, canCollectEquipment } = data;
  if (!equipment) {
    return null;
  }
  return (
    <>
      <Section title="Грузовой маяк">
        {equipment.beacon === 'deployed' ? (
          <Box>
            Площадка развёрнута. Чтобы перенести её, сверни маяк пустой рукой и
            активируй на новом месте.
          </Box>
        ) : equipment.beacon === 'issued' ? (
          <Box>
            Маяк на руках. Активируй его в центре свободного участка 3×3 или
            приложи к терминалу предприятия для возврата.
          </Box>
        ) : (
          <>
            <Box mb={1}>
              Маяк хранится в терминале предприятия. Чтобы принимать груз,
              активируй маяк в центре свободного участка 3×3.
            </Box>
            {!!canCollectEquipment && (
              <CutButton
                icon="hand-holding"
                onClick={() => act('collect_beacon', { id: business.id })}
              >
                Забрать маяк
              </CutButton>
            )}
          </>
        )}
      </Section>
      {!!equipment.missingModules && (
        <Section title="Модули связи">
          <Box mb={1}>
            Автоматов без модуля — {equipment.missingModules}. Открой сервисную
            панель и установи модуль. Затем привяжи автомат к предприятию.
          </Box>
          {equipment.availableModules ? (
            canCollectEquipment ? (
              <CutButton
                icon="microchip"
                onClick={() =>
                  act('collect_vendor_module', { id: business.id })
                }
              >
                Получить модуль для автомата
              </CutButton>
            ) : (
              'Модуль можно получить в терминале предприятия.'
            )
          ) : (
            'Модули выданы.'
          )}
        </Section>
      )}
      {!!(equipment.vendors || equipment.fabricators) && (
        <Section title="Оборудование в помещении">
          <LabeledList>
            {!!equipment.vendors && (
              <LabeledList.Item label="Торговые автоматы">
                {equipment.unlinkedVendors ? (
                  <CutButton
                    icon="cash-register"
                    onClick={() => act('link_vendors', { id: business.id })}
                  >
                    Привязать автоматы ({equipment.unlinkedVendors})
                  </CutButton>
                ) : (
                  'Выручка поступает на счёт предприятия.'
                )}
              </LabeledList.Item>
            )}
            {!!equipment.fabricators && (
              <LabeledList.Item label="Автолаты и фабрикаторы">
                {equipment.unlinkedFabricators ? (
                  <CutButton
                    icon="industry"
                    onClick={() => act('link_production', { id: business.id })}
                  >
                    Подключить к складу ({equipment.unlinkedFabricators})
                  </CutButton>
                ) : (
                  'Подключены к складу.'
                )}
                <Box color="label" mt={0.5}>
                  При печати подключённые станки берут недостающее сырьё со
                  склада.
                </Box>
              </LabeledList.Item>
            )}
          </LabeledList>
        </Section>
      )}
    </>
  );
}

function WarehouseSettings({ business }: { business: Business }) {
  const { act, data } = useBackend<Data>();
  const { warehouseOptions: partners = [] } = data;
  const [enabled, setEnabled] = useState(!!business.warehouse.enabled);
  const [autoRestock, setAutoRestock] = useState(
    !!business.warehouse.autoRestock,
  );
  const [autoBuy, setAutoBuy] = useState(!!business.warehouse.autoBuy);
  const [surplus, setSurplus] = useState(
    business.warehouse.surplusPercent || 0,
  );
  const [markup, setMarkup] = useState(business.warehouse.markupPercent || 0);

  const [buyLinks, setBuyLinks] = useState(business.warehouse.buyLinks || []);
  const [sellLinks, setSellLinks] = useState(
    business.warehouse.sellLinks || [],
  );
  const buyers = [
    { id: 'civilian', label: 'Горожане' },
    { id: 'benn', label: 'Бэнь' },
    { id: 'ryaznov', label: 'Рязнов' },
    { id: 'starlight', label: 'Старлайт' },
    ...(data.adjustments?.field_medical !== undefined
      ? [{ id: 'field_medical', label: 'Кримсон Тим' }]
      : []),
    ...partners.map(({ id, name }) => ({ id: String(id), label: name })),
  ];
  const [buyer, setBuyer] = useState('civilian');
  const [adjustmentDraft, setAdjustment] = useState<number>();
  const adjustment = adjustmentDraft ?? data.adjustments?.[buyer] ?? 0;
  const selectedBuyer = buyers.find((row) => row.id === buyer);
  return (
    <>
      {!!business.canStock && (
        <Section title="Работа склада">
          <div className="StyleGuide__actionRow">
            <BinarySwitch
              label="Склад открыт"
              checked={enabled}
              onClick={() => setEnabled(!enabled)}
            />
            <BinarySwitch
              label="Пополнять автоматы"
              tooltip="Дроны пополняют автоматы из запасов на складе."
              checked={autoRestock}
              onClick={() => setAutoRestock(!autoRestock)}
            />
            {!!business.canFinance && autoRestock && (
              <BinarySwitch
                label="Автозакупка"
                tooltip="Если запасы кончатся, склад докупит товар у поставщиков в пределах средств на счёте."
                checked={autoBuy}
                onClick={() => setAutoBuy(!autoBuy)}
              />
            )}
            <span>
              Доля на продажу (%){' '}
              <NumberInput
                value={surplus}
                minValue={0}
                maxValue={100}
                step={5}
                onChange={setSurplus}
              />
            </span>
            <span>
              Наценка (%){' '}
              <NumberInput
                value={markup}
                minValue={-100}
                maxValue={500}
                step={5}
                onChange={setMarkup}
              />
            </span>
          </div>
          {!!(partners.length || buyLinks.length || sellLinks.length) && (
            <Box mt={1}>
              <LabeledList>
                <PartnerFilter
                  label="Поставщики"
                  source="business-buy"
                  partners={partners}
                  selected={buyLinks}
                  onChange={setBuyLinks}
                />
                <PartnerFilter
                  label="Покупатели"
                  source="business-sell"
                  partners={partners}
                  selected={sellLinks}
                  onChange={setSellLinks}
                />
              </LabeledList>
              <Box color="label" mt={0.5}>
                Добавь партнёров, чтобы торговать в городе только с ними. Пустой
                список снимает ограничения.
              </Box>
            </Box>
          )}
          <Box mt={1}>
            <CutButton
              icon="save"
              onClick={() =>
                act('set_warehouse', {
                  id: business.id,
                  enabled: enabled ? 1 : 0,
                  auto_restock: autoRestock ? 1 : 0,
                  auto_buy: autoRestock && autoBuy ? 1 : 0,
                  surplus_percent: surplus,
                  markup_percent: markup,
                  buy_links: buyLinks.join(','),
                  sell_links: sellLinks.join(','),
                })
              }
            >
              Сохранить настройки склада
            </CutButton>
          </Box>
        </Section>
      )}
      {!!business.canFinance && (
        <Section title="Скидки и наценки">
          <LabeledList>
            <LabeledList.Item label="Покупатель">
              <CyberpunkPicker
                source="business-pricing"
                options={buyers}
                selected={selectedBuyer?.label}
                placeholder="Выбрать покупателя"
                onSelect={(row) => {
                  setBuyer(row.id);
                  setAdjustment(undefined);
                }}
              />
            </LabeledList.Item>
            <LabeledList.Item label="Изменение цены">
              <NumberInput
                value={adjustment}
                minValue={-99}
                maxValue={500}
                step={1}
                unit="%"
                onChange={setAdjustment}
              />{' '}
              <CutButton
                icon="tag"
                disabled={!selectedBuyer}
                onClick={() =>
                  act('set_buyer_adjustment', {
                    id: business.id,
                    buyer,
                    adjustment,
                  })
                }
              >
                Применить к покупателю
              </CutButton>
            </LabeledList.Item>
          </LabeledList>
        </Section>
      )}
    </>
  );
}

function Commission({
  business,
  employee,
}: {
  business: Business;
  employee: Employee;
}) {
  const { act } = useBackend<Data>();
  const [limit, setLimit] = useState(employee.commissionLimit);
  return (
    <Section title="HoloPay и такси">
      Сейчас сотрудник получает {employee.commission}% от своих продаж.
      {!!business.isOwner && (
        <>
          <RevenueSplit limit={100} share={limit} onChange={setLimit} />
          <CutButton
            disabled={
              limit === employee.commissionLimit &&
              limit === employee.commission
            }
            onClick={() =>
              act('set_commission_limit', {
                id: business.id,
                employee: employee.key,
                percent: limit,
              })
            }
          >
            Установить долю и её предел
          </CutButton>
        </>
      )}
    </Section>
  );
}

function EmployeeWage(props: { business: Business; employee: Employee }) {
  const { act } = useBackend<Data>();
  const { business, employee } = props;
  const [draft, setDraft] = useState('');
  const amount = Number(draft);
  return (
    <Stack align="center">
      <Stack.Item grow>
        Оклад · {employee.wage} кр. за {business.payrollMinutes} мин.
      </Stack.Item>
      {!!business.isOwner && (
        <>
          <Stack.Item>Новый оклад, кр.</Stack.Item>
          <Stack.Item width="8rem">
            <input
              className="StyleGuide__textInput"
              aria-label={`Новый оклад для ${employee.name}`}
              type="number"
              min={0}
              max={100000}
              placeholder={String(employee.wage)}
              value={draft}
              onChange={(event) => setDraft(event.currentTarget.value)}
            />
          </Stack.Item>
          <Stack.Item>
            <CutButton
              icon="check"
              disabled={
                !draft ||
                !Number.isInteger(amount) ||
                amount < 0 ||
                amount > 100000 ||
                amount === employee.wage
              }
              onClick={() => {
                act('set_employee_wage', {
                  id: business.id,
                  employee: employee.key,
                  wage: amount,
                });
                setDraft('');
              }}
            >
              Установить оклад
            </CutButton>
          </Stack.Item>
        </>
      )}
    </Stack>
  );
}

const BusinessStaff = (props: { business: Business }) => {
  const { act, data } = useBackend<Data>();
  const { business } = props;
  const [name, setName] = useState('');
  const [wage, setWage] = useState(0);

  return (
    <Section title="Сотрудники и доступ">
      <Stack vertical>
        {!!business.canStaff && (
          <Stack.Item>
            <Stack>
              <Stack.Item grow>
                <CyberpunkPicker
                  source="business-staff"
                  options={(data.candidates ?? []).map((name) => ({
                    id: name,
                    label: name,
                  }))}
                  allowCustom
                  selected={name}
                  onSelect={(row) => setName(row.label)}
                  placeholder="Выбрать сотрудника"
                />
              </Stack.Item>
              <Stack.Item>
                Оклад за {business.payrollMinutes} мин., кр.{' '}
                <NumberInput
                  value={wage}
                  minValue={0}
                  maxValue={100000}
                  step={1}
                  onChange={setWage}
                />
              </Stack.Item>
              <Stack.Item>
                <CutButton
                  icon="user-plus"
                  disabled={!business.canStaff || !name.trim()}
                  onClick={() => {
                    act('add_employee', { id: business.id, name, wage });
                    setName('');
                  }}
                >
                  Пригласить
                </CutButton>
              </Stack.Item>
            </Stack>
          </Stack.Item>
        )}
        {business.employees.map((employee) => (
          <Section
            key={employee.key}
            title={employee.name}
            buttons={
              !!business.isOwner && (
                <CutButton
                  icon="user-times"
                  tone="red-dark"
                  confirmContent="Уволить сотрудника?"
                  onClick={() =>
                    act('remove_employee', {
                      id: business.id,
                      employee: employee.key,
                    })
                  }
                >
                  Уволить
                </CutButton>
              )
            }
          >
            <Stack vertical>
              <Stack.Item>
                <Commission
                  key={`commission-${employee.commissionLimit}`}
                  business={business}
                  employee={employee}
                />
                <EmployeeWage
                  key={employee.wage}
                  business={business}
                  employee={employee}
                />
              </Stack.Item>
              <Stack.Item>
                <Stack wrap>
                  {accessLabels.map((access) => (
                    <Stack.Item key={access.key}>
                      <BinarySwitch
                        label={access.label}
                        checked={!!employee.access?.[access.key]}
                        disabled={!business.canStaff || !business[access.flag]}
                        onClick={() =>
                          act('toggle_employee_access', {
                            id: business.id,
                            employee: employee.key,
                            access: access.key,
                          })
                        }
                      />
                    </Stack.Item>
                  ))}
                </Stack>
              </Stack.Item>
            </Stack>
          </Section>
        ))}
        {!!business.canStaff && !!business.pendingEmployees?.length && (
          <Section title="Отправленные приглашения">
            {business.pendingEmployees.map((employee) => (
              <Stack key={employee.key} align="center">
                <Stack.Item grow>
                  {employee.name} · оклад {employee.wage} кр. за{' '}
                  {business.payrollMinutes} мин.
                </Stack.Item>
                <Stack.Item>
                  <CutButton
                    icon="user-times"
                    tone="red-dark"
                    confirmContent="Отозвать приглашение?"
                    disabled={!business.canStaff}
                    onClick={() =>
                      act('remove_employee', {
                        id: business.id,
                        employee: employee.key,
                      })
                    }
                  >
                    Отозвать
                  </CutButton>
                </Stack.Item>
              </Stack>
            ))}
          </Section>
        )}
      </Stack>
    </Section>
  );
};

// CYBERPUNK BUILD - rebuild and delete before release

function BusinessVisitors({ business }: { business: Business }) {
  const { act, data } = useBackend<Data>();
  const [price, setPrice] = useState(75);
  const visitors = data.visitors;
  if (!visitors) return null;
  const { opened, entry, cashier, menu, places } = visitors;
  const send = (command: string, key?: string) =>
    act('visitors', { id: business.id, command, key, price });

  return (
    <>
      <Section title="Обслуживание">
        <Stack align="center">
          <Stack.Item grow>
            <BinarySwitch
              label={opened ? 'Принимаем гостей' : 'Смена закрыта'}
              checked={!!opened}
              onClick={() => send('toggle')}
            />
          </Stack.Item>
          <Stack.Item>
            <CutButton disabled={!!opened} onClick={() => send('entry')}>
              Вход · {entry || 'отметить под собой'}
            </CutButton>
          </Stack.Item>
          <Stack.Item>
            <CutButton disabled={!!opened} onClick={() => send('register')}>
              {cashier || 'Выбрать кассу'}
            </CutButton>
          </Stack.Item>
        </Stack>
        <Box mt={1} color="label">
          {opened
            ? 'Подайте заказ на стол гостя. Изменения меню действуют только на новые заказы.'
            : 'Отметьте вход в помещении. Для подачи нужны касса HoloPay и меню. Автомат работает самостоятельно.'}
        </Box>
      </Section>
      <Section title={`Места · ${places.length} / 16`}>
        <Stack mb={1}>
          {[
            ['seat', 'Столик'],
            ['counter', 'Стойка'],
            ['machine', 'Автомат'],
          ].map(([command, label]) => (
            <Stack.Item key={command}>
              <CutButton icon="plus" disabled={!!opened || places.length >= 16}
                onClick={() => send(command)}>
                {label}
              </CutButton>
            </Stack.Item>
          ))}
        </Stack>
        {places.map((place) => (
          <Stack key={place.id} align="center" mt={0.5}>
            <Stack.Item color="cyan">{place.name}</Stack.Item>
            <Stack.Item grow>{place.status}</Stack.Item>
            <Stack.Item>
              <CutButton tone="red-dark" disabled={!!opened}
                onClick={() => send('clear', place.id)}>Убрать</CutButton>
            </Stack.Item>
          </Stack>
        ))}
      </Section>
      <Section title={`Меню · ${menu.length} / 24`}>
        <Stack align="center" mb={1}>
          <Stack.Item grow>Возьмите в руку целое блюдо, напиток или одежду.</Stack.Item>
          <Stack.Item>
            <NumberInput value={price} minValue={1} maxValue={10000} step={1} onChange={setPrice} /> кр.
          </Stack.Item>
          <Stack.Item>
            <CutButton icon="plus" disabled={menu.length >= 24} onClick={() => send('sample')}>
              По образцу
            </CutButton>
          </Stack.Item>
        </Stack>
        {menu.map((item) => (
          <Stack key={item.id} align="center" mt={0.5}>
            <Stack.Item grow>{item.name}</Stack.Item>
            <Stack.Item color="cyan">{formatMoney(item.price)} кр.</Stack.Item>
            <Stack.Item>
              <CutButton tone="red-dark" onClick={() => send('remove', item.id)}>
                Убрать
              </CutButton>
            </Stack.Item>
          </Stack>
        ))}
      </Section>
    </>
  );
}
