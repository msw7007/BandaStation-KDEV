// CYBERPUNK BUILD - rebuild and delete before release
import {
  type ChangeEvent,
  type MouseEvent as ReactMouseEvent,
  type ReactNode,
  useState,
} from 'react';
import { Icon } from 'tgui-core/components';
import { formatMoney } from 'tgui-core/format';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { CyberpunkPicker, type PickerKind, type PickerRow } from './common/CyberpunkPicker';
import { CyberpunkToggle as Toggle } from './common/CyberpunkToggle';

type ContractStats = {
  created: number;
  accepted: number;
  completed: number;
  failed: number;
  cancelled: number;
  open?: number;
  success_percent?: number;
};

type FundingOption = {
  id: number;
  name: string;
  balance: number;
};

type ReservableItem = {
  ref: string;
  name: string;
  type: string;
  tier: number;
  amount: number;
  value: number;
  supportsCondition?: BooleanLike;
};

type Contract = {
  id: number;
  title: string;
  description: string;
  type: string;
  target: string;
  status: string;
  creator: string;
  contractor?: string;
  assignedContractor?: string;
  recipient?: string;
  recipientRoute?: string;
  recipientCorporation?: string;
  canRoute?: BooleanLike;
  payment: number;
  deposit: number;
  penalty: number;
  penaltyOutstanding?: number;
  taxPaid: number;
  legal: BooleanLike;
  public: BooleanLike;
  corporation?: string;
  creatorConfirmRequired: BooleanLike;
  directAccessCode?: string;
  requiredAmount: number;
  deliveredAmount: number;
  requiredPercent: number;
  conditions?: ContractCondition[];
  failureConditions?: ContractCondition[];
  evidenceDisclosed?: BooleanLike;
  evidenceSummary?: string;
  deadline: string;
  canAccept: BooleanLike;
  canRefuse: BooleanLike;
  canManage: BooleanLike;
  canConfirm?: BooleanLike;
  canCollectResources?: BooleanLike;
  canAct: BooleanLike;
  contractorStats?: ContractStats;
  history?: string[];
};

type ContractCondition = {
  id: string;
  name: string;
  description?: string;
  target?: string;
  targetArea?: string;
  targetType?: string;
  targetX?: number;
  targetY?: number;
  targetZ?: number;
  targetRadius?: number;
  requiredAmount?: number;
  deliveredAmount?: number;
  requiredPercent?: number;
  minimumQuality?: number;
  minimumRarity?: number;
  minimumCondition?: number;
  destinationKind?: string;
  destination?: string;
  targetKind?: string;
  sabotageMode?: string;
  repairMode?: string;
  guardKind?: string;
  eliminationMode?: string;
  partialPayment?: BooleanLike;
};

type Data = {
  accountName?: string;
  accountBalance: number;
  userStats: ContractStats;
  contracts: Contract[];
  offeredContracts: Contract[];
  ownedContracts: Contract[];
  organizationContracts?: Contract[];
  recipientOptions?: { id: string; name: string; corporation: string }[];
  managedBusinessContracts?: Contract[];
  acceptedContracts: Contract[];
  directContract?: Contract;
  fundingOptions?: FundingOption[];
  reservableItems?: ReservableItem[];
};

const contractTypes: [string, string][] = [
  ['delivery', 'Перевозка'],
  ['repair', 'Ремонт'],
  ['build', 'Стройка'],
  ['guard', 'Охрана'],
  ['mining', 'Запрос'],
  ['sabotage', 'Саботаж'],
  ['elimination', 'Устранение'],
];

const destinationKinds: [string, string][] = [
  ['creator', 'Создатель'],
  ['recipient', 'Получатель'],
  ['terminal', 'Терминал'],
  ['zone', 'Зона'],
];

const deliveryTargetKinds: [string, string][] = [
  ['item', 'Предмет'],
  ['object', 'Найти предмет или объект'],
  ['machine', 'Машина'],
  ['mob', 'Персонаж'],
  ['cargo', 'Груз'],
];

const contractRarities: [string, string][] = ['Любая', 'Обычная', 'Необычная', 'Редкая', 'Эпическая', 'Легендарная'].map((label, index) => [String(index), label]);

const repairModes: [string, string][] = [
  ['integrity', 'Прочность'],
  ['functional', 'Функциональность'],
];

const guardKinds: [string, string][] = [
  ['target', 'Цель'],
  ['area', 'Зона'],
  ['cargo', 'Груз'],
];

const sabotageModes: [string, string][] = [
  ['damage', 'Повредить'],
  ['disabled', 'Отключить'],
  ['unpowered', 'Обесточить'],
  ['broken', 'Сломать'],
  ['hacked', 'Взломать'],
  ['emagged', 'Emag'],
  ['destroyed', 'Уничтожить'],
];

const eliminationModes: [string, string][] = [
  ['critical', 'Крит'],
  ['dead', 'Смерть'],
  ['incapacitated', 'Выведен из строя'],
  ['removed', 'Выведен из раунда'],
];

function contractTypeLabel(type: string) {
  if (type === 'dungeon') {
    return 'Экспедиция в подземелье';
  }
  return contractTypes.find(([value]) => value === type)?.[1] || type || '-';
}

function boolLabel(value: BooleanLike) {
  return value ? 'да' : 'нет';
}

function toneClass(tone?: 'base' | 'good' | 'bad') {
  if (tone === 'good') {
    return 'StyleGuide__textGood';
  }
  if (tone === 'bad') {
    return 'StyleGuide__textBad';
  }
  return 'StyleGuide__textBase';
}

function statusTone(status: string): 'base' | 'good' | 'bad' {
  if (['completed', 'accepted'].includes(status)) {
    return 'good';
  }
  if (['failed', 'cancelled', 'expired'].includes(status)) {
    return 'bad';
  }
  return 'base';
}

function moneyText(value: number) {
  return `${formatMoney(value || 0)} кр`;
}

function numInputHandler(setter: (value: number) => void) {
  return (event: ChangeEvent<HTMLInputElement>) =>
    setter(Number(event.currentTarget.value) || 0);
}

const Dropdown = (props: {
  options: [string, string][];
  selected: string;
  onSelected: (value: string) => void;
  filterable?: boolean;
  placeholder?: string;
}) => {
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState('');
  const selectedLabel =
    props.options.find(([value]) => value === props.selected)?.[1] ||
    props.selected ||
    props.placeholder;
  const normalizedQuery = query.trim().toLowerCase().replaceAll('ё', 'е');
  const options = props.options.filter(([, label]) =>
    label.toLowerCase().replaceAll('ё', 'е').includes(normalizedQuery),
  );

  return (
    <div className="StyleGuide__dropdown">
      <button
        type="button"
        className="StyleGuide__dropdownControl"
        aria-expanded={open}
        onClick={() => setOpen(!open)}
      >
        <span>{selectedLabel}</span>
        <Icon name="chevron-down" />
      </button>
      {open && (
        <div
          className="StyleGuide__dropdownMenu"
          style={{ position: 'static', maxHeight: '12rem', overflowY: 'auto' }}
        >
          {props.filterable && (
            <input
              className="StyleGuide__textInput"
              placeholder="Поиск по названию"
              value={query}
              onChange={(event) => setQuery(event.currentTarget.value)}
            />
          )}
          {!options.length && <span>Совпадений нет.</span>}
          {options.map(([value, label]) => (
            <button
              key={value}
              type="button"
              className={props.selected === value ? 'selected' : ''}
              onClick={() => {
                props.onSelected(value);
                setQuery('');
                setOpen(false);
              }}
            >
              {label}
            </button>
          ))}
        </div>
      )}
    </div>
  );
};

const DragField = (props: {
  label: string;
  value: number;
  min?: number;
  max?: number;
  step?: number;
  tone?: 'base' | 'good' | 'bad';
  formatValue?: (value: number) => string;
  onChange: (value: number) => void;
}) => {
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
      nextValue = snapValue(min + ((clientX - rect.left) / rect.width) * range);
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
      className={[
        'StyleGuide__dragField',
        props.tone === 'bad' && 'StyleGuide__dragField--red',
        props.tone === 'good' && 'StyleGuide__dragField--cyan',
      ]
        .filter(Boolean)
        .join(' ')}
      onMouseDown={startDrag}
      title="Удерживайте ЛКМ и тяните внутри поля."
    >
      <div
        className="StyleGuide__dragFieldHandle"
        style={{ left: `${currentPercent}%` }}
      />
      <div className="StyleGuide__dragFieldContent">
        <span>{props.label}</span>
        <b>{props.formatValue ? props.formatValue(currentValue) : currentValue}</b>
      </div>
    </div>
  );
};

export const NtosContracts = () => {
  const { data } = useBackend<Data>();
  const {
    accountName,
    accountBalance,
    userStats,
    contracts = [],
    offeredContracts = [],
    ownedContracts = [],
    organizationContracts = [],
    managedBusinessContracts = [],
    acceptedContracts = [],
    directContract,
  } = data;
  const [tab, setTab] = useState('accepted');

  return (
    <NtosWindow width={860} height={760}>
      <NtosWindow.Content scrollable className="CyberpunkPanel StyleGuide NtosContracts">
        <div className="StyleGuide__blockShell">
          <div className="StyleGuide__blockTitle">Аккаунт</div>
          <div className="StyleGuide__formGrid">
            <dl className="StyleGuide__definitionGrid">
              <dt>ID счет</dt>
              <dd>{accountName || 'ID счет не найден'}</dd>
              <dt>Баланс</dt>
              <dd>{formatMoney(accountBalance)} кр</dd>
            </dl>
            <dl className="StyleGuide__definitionGrid">
              <dt>Создано</dt>
              <dd>{userStats?.created || 0}</dd>
              <dt>Принято</dt>
              <dd>{userStats?.accepted || 0}</dd>
              <dt>Готово / провал</dt>
              <dd>
                {userStats?.completed || 0} / {userStats?.failed || 0}
              </dd>
              <dt>Открыто / успех</dt>
              <dd>
                {userStats?.open || 0} / {userStats?.success_percent || 0}%
              </dd>
            </dl>
          </div>
        </div>

        <div className="StyleGuide__blockShell">
          <div className="StyleGuide__blockTitle">Контракты</div>
          <div className="StyleGuide__topTabSwitch">
            {[
              ['accepted', 'Мои', 'clipboard-check'],
              ['board', 'Доска', 'table-list'],
              ['create', 'Создать', 'file-signature'],
            ].map(([id, label, icon]) => (
              <button
                key={id}
                type="button"
                className={tab === id ? 'active' : ''}
                onClick={() => setTab(id)}
              >
                <Icon name={icon} />
                <span>{label}</span>
              </button>
            ))}
          </div>
        </div>

        {tab === 'accepted' && (
          <>
            <ContractList title="Входящие предложения" contracts={offeredContracts} />
            <ContractList title="Принятые контракты" contracts={acceptedContracts} />
            <ContractList title="Созданные мной" contracts={ownedContracts} />
            {organizationContracts.length > 0 && (
              <ContractList title="Заявки организации" contracts={organizationContracts} />
            )}
            {managedBusinessContracts.length > 0 && (
              <ContractList title="Контракты бизнеса" contracts={managedBusinessContracts} />
            )}
          </>
        )}
        {tab === 'board' && (
          <BoardView contracts={contracts} directContract={directContract} />
        )}
        {tab === 'create' && <ContractCreation disabled={!accountName} />}
      </NtosWindow.Content>
    </NtosWindow>
  );
};

const BoardView = (props: { contracts: Contract[]; directContract?: Contract }) => {
  const [boardTab, setBoardTab] = useState('public');

  return (
    <div className="StyleGuide__blockShell">
      <div className="StyleGuide__blockTitle">Доска контрактов</div>
      <div className="StyleGuide__textSwitch">
        <button
          type="button"
          className={boardTab === 'public' ? 'active' : ''}
          onClick={() => setBoardTab('public')}
        >
          Публичные
        </button>
        <button
          type="button"
          className={boardTab === 'direct' ? 'active' : ''}
          onClick={() => setBoardTab('direct')}
        >
          Прямой доступ
        </button>
      </div>
      {boardTab === 'public' ? (
        <ContractBoard contracts={props.contracts} />
      ) : (
        <DirectContract contract={props.directContract} />
      )}
    </div>
  );
};

const DirectContract = (props: { contract?: Contract }) => {
  const { act } = useBackend<Data>();
  const [contractId, setContractId] = useState('');
  return (
    <div className="StyleGuide__innerPanel">
      <div className="StyleGuide__blockTitle">Прямой доступ</div>
      <div className="StyleGuide__formGrid">
        <input
          className="StyleGuide__textInput StyleGuide__textInput--cyan"
          placeholder="ID контракта или приватный код"
          value={contractId}
          onChange={(event) => setContractId(event.currentTarget.value)}
        />
        <button
          type="button"
          className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
          onClick={() => act('direct_lookup', { id: contractId })}
        >
          <Icon name="search" />
          <span>Открыть</span>
        </button>
      </div>
      {!!props.contract && (
        <div className="StyleGuide__listStack">
          <div className="StyleGuide__blockTitle">Найденный контракт</div>
          <ContractDetails contract={props.contract} />
        </div>
      )}
    </div>
  );
};

const ContractBoard = (props: { contracts: Contract[] }) => {
  const contracts = props.contracts || [];
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const selectedContract =
    contracts.find((contract) => contract.id === selectedId) || contracts[0];

  return (
    <div className="StyleGuide__innerPanel">
      <div className="StyleGuide__blockTitle">
        Публичные контракты ({contracts.length})
      </div>
      <div className="StyleGuide__masterDetail">
        <div className="StyleGuide__masterList">
          {contracts.map((contract) => (
            <button
              key={contract.id}
              type="button"
              className={[
                'StyleGuide__dataCard',
                selectedContract?.id === contract.id && 'active',
              ]
                .filter(Boolean)
                .join(' ')}
              onClick={() => setSelectedId(contract.id)}
            >
              <div className="StyleGuide__dataCardContent">
                <div className="StyleGuide__dataCardTitle">
                  <b>
                    #{contract.id} {contract.title}
                  </b>
                  <small className={toneClass('good')}>{moneyText(contract.payment)}</small>
                </div>
                <div className="StyleGuide__miniMeta">
                  <span>{contractTypeLabel(contract.type)}</span>
                  <span className={toneClass(statusTone(contract.status))}>
                    {contract.status}
                  </span>
                </div>
                <span>{contract.target}</span>
              </div>
            </button>
          ))}
          {!contracts.length && (
            <div className="StyleGuide__placeholder">Контрактов нет.</div>
          )}
        </div>
        <div className="StyleGuide__detailPane">
          {selectedContract ? (
            <ContractDetails contract={selectedContract} />
          ) : (
            <div className="StyleGuide__placeholder">
              Выберите контракт слева.
            </div>
          )}
        </div>
      </div>
    </div>
  );
};

const ContractList = (props: { title: string; contracts: Contract[] }) => {
  const { contracts = [] } = props;
  return (
    <div className="StyleGuide__blockShell">
      <div className="StyleGuide__blockTitle">
        {props.title} ({contracts.length})
      </div>
      <div className="StyleGuide__listStack">
        {contracts.map((contract) => (
          <ContractDetails key={contract.id} contract={contract} collapsed />
        ))}
        {!contracts.length && (
          <div className="StyleGuide__placeholder">Контрактов нет.</div>
        )}
      </div>
    </div>
  );
};

const ContractDetails = (props: { contract: Contract; collapsed?: boolean }) => {
  const { contract } = props;
  const { act, data } = useBackend<Data>();
  const dropoff = contract.conditions?.find((condition) =>
    condition.destinationKind && condition.destinationKind !== 'anywhere');
  const dropoffLabel = dropoff?.destination || (dropoff?.destinationKind === 'coordinates'
    ? `${dropoff.targetX}, ${dropoff.targetY}, Z${dropoff.targetZ}`
    : 'Создатель');
  const routeOptions: [string, string][] = (data.recipientOptions || [])
    .filter((option) => contract.canManage || option.corporation === contract.recipientCorporation)
    .map((option) => [option.id, option.name]);
  if (contract.canManage) {
    routeOptions.unshift(['', 'Открытый контракт']);
  }
  const content = (
    <>
      <ContractActions contract={contract} />
      {!!contract.canRoute && (
        <Field label="Перенаправить заявку" composite>
          <Dropdown
            options={routeOptions}
            selected={contract.recipientRoute || ''}
            onSelected={(route) => act('route', { id: contract.id, recipient_route: route })}
          />
        </Field>
      )}
      <div className="StyleGuide__contractMatrix">
        <ContractCell
          label="Статус"
          value={contract.status}
          tone={statusTone(contract.status)}
        />
        <ContractCell label="Тип" value={contractTypeLabel(contract.type)} />
        <ContractCell label="Цель" value={contract.target} />
        {dropoff && <ContractCell label="Пункт сдачи" value={dropoffLabel} />}
        <ContractCell label="Оплата" value={moneyText(contract.payment)} tone="good" />
        <ContractCell label="Создатель" value={contract.creator} />
        {!!contract.recipient && <ContractCell label="Адресат" value={contract.recipient} />}
        <ContractCell
          label="Источник"
          value={
            contract.corporation
              ? `корпорация / ${contract.corporation}`
              : contract.legal
                ? 'легальный'
                : 'теневой'
          }
          tone={contract.legal ? 'good' : 'bad'}
        />
        <ContractCell
          label="Исполнитель"
          value={contract.contractor || contract.assignedContractor || 'любой'}
        />
        <ContractCell
          label="Срок"
          value={contract.deadline}
          tone={contract.deadline === 'expired' ? 'bad' : 'base'}
        />
        <ContractCell label="Депозит" value={moneyText(contract.deposit)} />
        <ContractCell
          label="Штраф"
          value={moneyText(contract.penalty)}
          tone={contract.penalty > 0 ? 'bad' : 'base'}
        />
        {!!contract.penaltyOutstanding && (
          <ContractCell
            label="Долг по штрафу"
            value={moneyText(contract.penaltyOutstanding)}
            tone="bad"
          />
        )}
        <ContractCell
          label="Налог"
          value={moneyText(contract.taxPaid)}
          tone={contract.taxPaid > 0 ? 'bad' : 'base'}
        />
        <ContractCell
          label="Условие"
          value={`${contract.deliveredAmount}/${contract.requiredAmount}, ${contract.requiredPercent}%`}
          tone={contract.deliveredAmount >= contract.requiredAmount ? 'good' : 'base'}
        />
        <ContractCell
          label="Доказательство"
          value={contract.evidenceDisclosed ? 'раскрыто' : contract.legal ? 'гражданское' : 'криминальное'}
          tone={contract.evidenceDisclosed ? 'bad' : 'base'}
        />
        {!!contract.directAccessCode && (
          <ContractCell
            label="Приватный код"
            value={contract.directAccessCode}
            tone="good"
          />
        )}
      </div>
      {!!contract.description && (
        <div className="StyleGuide__trapezoidNote">{contract.description}</div>
      )}
      {!!contract.conditions?.length && (
        <details>
          <summary>Условия выполнения</summary>
          {contract.conditions.map((condition) => (
            <div key={condition.id} className="StyleGuide__trapezoidNote">
              {condition.name}: {condition.target || '-'}
              {condition.targetType ? ` / ${condition.targetType}` : ''}
              {condition.targetArea ? ` / ${condition.targetArea}` : ''}
              {!!condition.minimumQuality && ` · Качество от ${condition.minimumQuality}%`}
              {!!condition.minimumCondition && ` · Состояние от ${condition.minimumCondition}%`}
              {!!condition.minimumRarity && ` · Редкость от «${contractRarities[condition.minimumRarity]?.[1]}»`}
            </div>
          ))}
        </details>
      )}
      {!!contract.failureConditions?.length && (
        <details>
          <summary>Условия провала</summary>
          {contract.failureConditions.map((condition) => (
            <div key={condition.id} className="StyleGuide__trapezoidNote">
              {condition.name}: {condition.description || '-'}
            </div>
          ))}
        </details>
      )}
      {!!contract.evidenceSummary && (
        <div className="StyleGuide__trapezoidNote">{contract.evidenceSummary}</div>
      )}
      {!!contract.history?.length && !props.collapsed && (
        <details>
          <summary>История</summary>
          {contract.history.map((entry, index) => (
            <div key={index} className="StyleGuide__trapezoidNote">
              {entry}
            </div>
          ))}
        </details>
      )}
    </>
  );

  return (
    <article className="StyleGuide__dataCard">
      <div className="StyleGuide__dataCardContent">
        <div className="StyleGuide__dataCardTitle">
          <b>
            #{contract.id} {contract.title}
          </b>
          <small className={toneClass('good')}>{moneyText(contract.payment)}</small>
        </div>
        {props.collapsed ? <details>{content}</details> : content}
      </div>
    </article>
  );
};

const ContractCell = (props: {
  label: string;
  value: ReactNode;
  tone?: 'base' | 'good' | 'bad';
}) => (
  <div className="StyleGuide__contractCell">
    <span>{props.label}</span>
    <b className={toneClass(props.tone)}>{props.value}</b>
  </div>
);

const ContractActions = (props: { contract: Contract }) => {
  const { act } = useBackend<Data>();
  const { contract } = props;
  return (
    <div className="StyleGuide__actionRow">
      {!!contract.canCollectResources && (
        <button
          type="button"
          className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
          onClick={() => act('collect_submitted_resources', { id: contract.id })}
        >
          <Icon name="box" />
          <span>{contract.status === 'completed' ? 'Забрать сданное' : 'Вернуть сданное'}</span>
        </button>
      )}
      {!!contract.canAccept && (
        <button
          type="button"
          className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
          onClick={() => act('accept', { id: contract.id })}
        >
          <Icon name="handshake" />
          <span>Принять</span>
        </button>
      )}
      {!!contract.canRefuse && (
        <button
          type="button"
          className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
          onClick={() => act('refuse_offer', { id: contract.id })}
        >
          <Icon name="times" />
          <span>Отказать</span>
        </button>
      )}
      {!!contract.canAct && (
        <>
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            onClick={() => act('mark_held', { id: contract.id })}
          >
            <Icon name="tag" />
            <span>Пометить</span>
          </button>
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
            onClick={() => act('submit_held', { id: contract.id })}
          >
            <Icon name="box" />
            <span>Сдать из рук</span>
          </button>
          {contract.type !== 'mining' && (
            <button
              type="button"
              className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
              onClick={() => act('check_target', { id: contract.id })}
            >
              <Icon name="search" />
              <span>Проверить цель</span>
            </button>
          )}
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
            onClick={() => act('abandon', { id: contract.id })}
          >
            <Icon name="ban" />
            <span>Бросить</span>
          </button>
        </>
      )}
      {!!contract.canManage && (
        <>
          {!!contract.canConfirm && (
            <button
              type="button"
              className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
              onClick={() => act('creator_complete', { id: contract.id })}
            >
              <Icon name="check" />
              <span>Подтвердить</span>
            </button>
          )}
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
            onClick={() => act('cancel', { id: contract.id })}
          >
            <Icon name="times" />
            <span>Отменить</span>
          </button>
        </>
      )}
      {(!!contract.canManage || !!contract.canAct) && !contract.evidenceDisclosed && (
        <button
          type="button"
          className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
          title={
            contract.legal
              ? 'Внести отметку в историю контракта'
              : 'Передать сведения о контракте службе безопасности'
          }
          onClick={() => act('disclose_evidence', { id: contract.id })}
        >
          <Icon name="balance-scale" />
          <span>Раскрыть как улику</span>
        </button>
      )}
    </div>
  );
};

const Field = (props: {
  label: string;
  children: ReactNode;
  tone?: 'base' | 'good' | 'bad';
  composite?: boolean;
  wide?: boolean;
}) => {
  const Container = props.composite ? 'div' : 'label';
  return (
    <Container
      role={props.composite ? 'group' : undefined}
      aria-label={props.composite ? props.label : undefined}
      className={[
        'StyleGuide__formField',
        props.tone && `StyleGuide__formField--${props.tone}`,
      ]
        .filter(Boolean)
        .join(' ')}
      style={{ alignSelf: 'start', gridColumn: props.wide ? '1 / -1' : undefined }}
    >
      <span>{props.label}</span>
      {props.children}
    </Container>
  );
};

export const ContractCreation = (props: { disabled: boolean; corporateName?: string; corporateBalance?: number }) => {
  const { act, data } = useBackend<Data>();
  const fundingOptions = data.fundingOptions || [];
  const reservableItems = data.reservableItems || [];
  const [fundingBusinessId, setFundingBusinessId] = useState(0);
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [target, setTarget] = useState('');
  const [deliveryTarget, setDeliveryTarget] = useState('');
  const [assignedContractor, setAssignedContractor] = useState<PickerRow>();
  const [recipientRoute, setRecipientRoute] = useState('');
  const recipientOptions: [string, string][] = [
    ['', 'Открытый контракт'],
    ...(data.recipientOptions || []).map<[string, string]>((option) => [option.id, option.name]),
  ];
  const [contractType, setContractType] = useState('delivery');
  const [payment, setPayment] = useState(100);
  const [deposit, setDeposit] = useState(0);
  const [penalty, setPenalty] = useState(0);
  const [duration, setDuration] = useState(30);
  const [requiredAmount, setRequiredAmount] = useState(1);
  const [requiredPercent, setRequiredPercent] = useState(75);
  const [targetArea, setTargetArea] = useState('');
  const [targetType, setTargetType] = useState('');
  const [targetX, setTargetX] = useState(0);
  const [targetY, setTargetY] = useState(0);
  const [targetZ, setTargetZ] = useState(0);
  const [targetRadius, setTargetRadius] = useState(0);
  const [minimumQuality, setMinimumQuality] = useState(0);
  const [minimumRarity, setMinimumRarity] = useState(0);
  const [minimumCondition, setMinimumCondition] = useState(0);
  const [miningSelection, setMiningSelection] = useState<PickerRow>();
  const [deliverySelection, setDeliverySelection] = useState<PickerRow>();
  const [deliveryTargetKind, setDeliveryTargetKind] = useState('item');
  const [destinationKind, setDestinationKind] = useState('creator');
  const [destination, setDestination] = useState<PickerRow>();
  const [repairMode, setRepairMode] = useState('integrity');
  const [guardKind, setGuardKind] = useState('target');
  const [sabotageMode, setSabotageMode] = useState('damage');
  const [eliminationMode, setEliminationMode] = useState('critical');
  const [legal, setLegal] = useState(true);
  const [isPublic, setPublic] = useState(true);
  const [creatorConfirm, setCreatorConfirm] = useState(false);
  const [reservedItemRef, setReservedItemRef] = useState('');
  const [partialGuardPayment, setPartialGuardPayment] = useState(false);
  const isDelivery = contractType === 'delivery';
  const isMining = contractType === 'mining';
  const isRepair = contractType === 'repair';
  const isBuild = contractType === 'build';
  const isGuard = contractType === 'guard';
  const isSabotage = contractType === 'sabotage';
  const targetKinds: PickerKind[] = isMining
    ? ['item_type', 'item_map']
    : contractType === 'elimination'
      ? ['mob_map']
      : ['machine_map', 'machine_type', 'item_map', 'item_type'];
  const usesDropoff = isDelivery || isMining;
  const usesLocation = isRepair || isBuild || isGuard || isSabotage;
  const usesThreshold = isRepair || isBuild || isSabotage;
  const usesDestinationPicker = usesDropoff && ['recipient', 'terminal', 'zone'].includes(destinationKind);
  const destinationPickerKind: PickerKind = destinationKind === 'recipient'
    ? 'mob_map'
    : destinationKind === 'terminal' ? 'machine_map' : 'area_map';
  const selectedReservedItem = reservableItems.find((item) => item.ref === reservedItemRef);
  const deliveryNeedsReservedItem = isDelivery && ['item', 'cargo'].includes(deliveryTargetKind);
  const effectiveTarget = !isDelivery
    ? target
    : deliveryNeedsReservedItem
      ? selectedReservedItem?.name || ''
      : deliveryTarget;
  const itemRequirements = isMining
    ? miningSelection?.itemRequirements
    : isDelivery && deliveryTargetKind === 'object'
      ? deliverySelection?.itemRequirements
      : undefined;
  const usesCondition = deliveryNeedsReservedItem
    ? !!selectedReservedItem?.supportsCondition
    : !!itemRequirements?.condition;
  const availableRarities = itemRequirements?.rarities || [];
  const rarityOptions = contractRarities.filter(
    ([value]) => value === '0' || availableRarities.includes(Number(value)),
  );
  const maxAmount = deliveryNeedsReservedItem ? Math.min(100, selectedReservedItem?.amount || 1) : 100;
  const usesAmount = !!effectiveTarget && (isMining || isGuard ||
    (isDelivery && deliveryTargetKind !== 'mob' && maxAmount > 1));
  const resetRequirements = () => {
    setRequiredAmount(1);
    setMinimumQuality(0);
    setMinimumRarity(0);
    setMinimumCondition(0);
  };
  const creationDisabled =
    props.disabled ||
    ((isDelivery || isMining) && !effectiveTarget) ||
    (usesDestinationPicker && !destination);

  return (
    <div className="StyleGuide__blockShell">
      <div className="StyleGuide__blockTitle">Создать контракт</div>

      <div className="StyleGuide__createLayout">
        <div className="StyleGuide__innerPanel StyleGuide__createPanel">
          <div className="StyleGuide__blockTitle">Основа</div>
          <div className="StyleGuide__formGrid">
            <Field label="Название">
              <input
                className="StyleGuide__textInput StyleGuide__textInput--cyan"
                value={title}
                onChange={(event) => setTitle(event.currentTarget.value)}
              />
            </Field>
            <Field label="Вид" composite>
              <Dropdown
                options={contractTypes}
                selected={contractType}
                onSelected={(value) => {
                  if (value !== contractType) {
                    setTarget('');
                    setTargetType('');
                    setMiningSelection(undefined);
                    resetRequirements();
                  }
                  setContractType(value);
                }}
              />
            </Field>
            {!isDelivery && (
              <Field label={isMining ? 'Что запросить' : 'Цель'} composite wide>
                <CyberpunkPicker
                  key={contractType}
                  source={isMining ? "contract-mining" : "contract-target"}
                  kinds={targetKinds}
                  selected={target}
                  allowCustom
                  onSelect={(row) => {
                    setTarget(row.label);
                    if (isMining) {
                      setMiningSelection(row);
                    }
                    resetRequirements();
                    setTargetType(contractType === 'elimination' ? '' : row.type || '');
                    if (usesLocation && row.x && row.y && row.z) {
                      setTargetX(row.x);
                      setTargetY(row.y);
                      setTargetZ(row.z);
                    }
                  }}
                />
              </Field>
            )}
            <Field label="Адресат" composite>
              <Dropdown
                options={recipientOptions}
                selected={recipientRoute}
                onSelected={setRecipientRoute}
              />
            </Field>
            {!recipientRoute && (
              <Field label="Исполнитель" composite>
                <CyberpunkPicker
                  source="contract-assignee"
                  kinds={['mob_map']}
                  selected={assignedContractor?.label}
                  placeholder="Любой исполнитель"
                  onSelect={setAssignedContractor}
                />
                {assignedContractor && (
                  <button
                    type="button"
                    className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                    onClick={() => setAssignedContractor(undefined)}
                  >
                    Сбросить исполнителя
                  </button>
                )}
              </Field>
            )}
          </div>

          <Field label="Описание">
            <textarea
              className="StyleGuide__textInput StyleGuide__textInput--cyan"
              value={description}
              onChange={(event) => setDescription(event.currentTarget.value)}
            />
          </Field>
        </div>

        <div className="StyleGuide__innerPanel StyleGuide__createPanel">
          <div className="StyleGuide__blockTitle">Оплата</div>
          {!!fundingOptions.length && (
            <div className="StyleGuide__textSwitch StyleGuide__textSwitch--vertical">
              {fundingOptions.map((option) => (
                <button
                  key={option.id}
                  type="button"
                  className={fundingBusinessId === option.id ? 'active' : ''}
                  onClick={() => setFundingBusinessId(option.id)}
                >
                  {option.name} / {formatMoney(option.balance)} кр
                </button>
              ))}
            </div>
          )}
          {!fundingOptions.length && (
            <div className="StyleGuide__trapezoidNote">
              {props.corporateName || 'Личный счет'} / {formatMoney(props.corporateBalance ?? data.accountBalance)} кр
            </div>
          )}
          <div className="StyleGuide__moneyGrid">
            <Field label="Оплата" tone="good">
              <input
                className="StyleGuide__textInput StyleGuide__textInput--cyan"
                type="number"
                min={0}
                value={payment}
                onChange={numInputHandler(setPayment)}
              />
            </Field>
            <Field label="Депозит">
              <input
                className="StyleGuide__textInput"
                type="number"
                min={0}
                value={deposit}
                onChange={numInputHandler(setDeposit)}
              />
            </Field>
            <Field label="Штраф" tone="bad">
              <input
                className="StyleGuide__textInput StyleGuide__textInput--red"
                type="number"
                min={0}
                value={penalty}
                onChange={numInputHandler(setPenalty)}
              />
            </Field>
          </div>
          <div className="StyleGuide__sliderStack">
            <DragField
              label="Срок"
              value={duration}
              min={1}
              max={180}
              step={1}
              formatValue={(value) => `${value} мин`}
              onChange={setDuration}
            />
          </div>
        </div>
      </div>

      <div className="StyleGuide__innerPanel StyleGuide__createPanel">
        <div className="StyleGuide__blockTitle">
          Детали: {contractTypeLabel(contractType)}
        </div>
        <div className="StyleGuide__formGrid">
          {isDelivery && (
            <Field label="Что перевезти" composite>
              <Dropdown
                options={deliveryTargetKinds}
                selected={deliveryTargetKind}
                onSelected={(value) => {
                  if (value !== deliveryTargetKind) {
                    setDeliveryTargetKind(value);
                    setDeliveryTarget('');
                    setDeliverySelection(undefined);
                    resetRequirements();
                    setReservedItemRef('');
                  }
                }}
              />
            </Field>
          )}
          {usesDropoff && (
            <Field label={isMining ? 'Куда сдать' : 'Куда перевезти'} composite>
              <Dropdown
                options={props.corporateName ? [...destinationKinds, ['corporate_lobby', 'Вестибюль корпорации']] : destinationKinds}
                selected={destinationKind}
                onSelected={(value) => {
                  if (value !== destinationKind) {
                    setDestinationKind(value);
                    setDestination(undefined);
                  }
                }}
              />
            </Field>
          )}
          {isRepair && (
            <Field label="Критерий ремонта" composite>
              <Dropdown
                options={repairModes}
                selected={repairMode}
                onSelected={setRepairMode}
              />
            </Field>
          )}
          {isGuard && (
            <Field label="Что охранять" composite>
              <Dropdown
                options={guardKinds}
                selected={guardKind}
                onSelected={setGuardKind}
              />
            </Field>
          )}
          {contractType === 'elimination' && (
            <Field label="Критерий устранения" composite>
              <Dropdown
                options={eliminationModes}
                selected={eliminationMode}
                onSelected={setEliminationMode}
              />
            </Field>
          )}
          {isDelivery && (
            <Field
              label={deliveryTargetKind === 'mob' ? 'Кого доставить' : 'Что доставить'}
              composite
              wide
            >
              {deliveryNeedsReservedItem ? (
                reservableItems.length ? (
                  <CyberpunkPicker
                    source="reserved-item"
                    options={reservableItems.map((item) => ({
                      id: item.ref,
                      label: item.name,
                      detail: 'T' + item.tier + ' · ' + formatMoney(item.value) + ' кр',
                    }))}
                    selected={selectedReservedItem?.name}
                    onSelect={(row) => {
                      setReservedItemRef(row.id);
                      resetRequirements();
                    }}
                  />
                ) : (
                  <div className="StyleGuide__trapezoidNote">
                    Нет переносимых предметов для резерва.
                  </div>
                )
              ) : (
                <CyberpunkPicker
                  key={deliveryTargetKind}
                  source="delivery-target"
                  kinds={deliveryTargetKind === 'mob'
                    ? ['mob_map', 'mob_type', 'mob_role']
                    : deliveryTargetKind === 'machine'
                      ? ['machine_type', 'machine_map']
                      : ['item_type', 'item_map', 'inventory']}
                  selected={deliveryTarget}
                  allowCustom={deliveryTargetKind !== 'machine'}
                  onSelect={(row) => {
                    setDeliveryTarget(row.label);
                    setDeliverySelection(row);
                    resetRequirements();
                  }}
                />
              )}
            </Field>
          )}
        </div>
        <div className="StyleGuide__sliderStack">
          {usesAmount && (
            <DragField
              label="Количество"
              value={Math.min(requiredAmount, maxAmount)}
              min={1}
              max={maxAmount}
              step={1}
              onChange={setRequiredAmount}
            />
          )}
          {usesThreshold && (
            <DragField
              label={isSabotage ? 'Порог повреждения' : 'Порог целостности'}
              value={requiredPercent}
              min={0}
              max={100}
              step={5}
              tone={isSabotage ? 'bad' : 'good'}
              formatValue={(value) => `${value}%`}
              onChange={setRequiredPercent}
            />
          )}
          {!!itemRequirements?.quality && (
            <DragField
              label="Минимальное качество"
              value={minimumQuality}
              min={0}
              max={100}
              step={5}
              tone="good"
              formatValue={(value) => value ? `${value}%` : 'Любое'}
              onChange={setMinimumQuality}
            />
          )}
          {usesCondition && (
            <DragField
              label="Минимальное состояние"
              value={minimumCondition}
              min={0}
              max={100}
              step={5}
              tone="good"
              formatValue={(value) => value ? `${value}%` : 'Любое'}
              onChange={setMinimumCondition}
            />
          )}
          {rarityOptions.length > 1 && (
            <Field label="Минимальная редкость" composite wide>
              <Dropdown
                options={rarityOptions}
                selected={String(minimumRarity)}
                onSelected={(value) => setMinimumRarity(Number(value))}
              />
            </Field>
          )}
        </div>

        {isMining && effectiveTarget && destinationKind !== 'recipient' && (
          <div className="StyleGuide__trapezoidNote">
            Сдайте предметы в выбранной точке или лично получателю.
          </div>
        )}

        {isDelivery && effectiveTarget && ['object', 'machine'].includes(deliveryTargetKind) && (
          <div className="StyleGuide__trapezoidNote">
            Соберите всё у точки доставки и нажмите «Проверить цель».
            Для предмета в руках можно нажать «Сдать из рук».
          </div>
        )}
        {usesDestinationPicker && (
          <div className="StyleGuide__formGrid">
            <Field label={destinationKinds.find(([kind]) => kind === destinationKind)?.[1] || 'Пункт сдачи'} composite>
              <CyberpunkPicker
                key={destinationKind}
                source={`contract-dropoff-${destinationKind}`}
                kinds={[destinationPickerKind]}
                selected={destination?.label}
                onSelect={setDestination}
              />
            </Field>
          </div>
        )}

        {isSabotage && (
          <Field label="Способ саботажа" tone="bad" composite>
            <Dropdown
              options={sabotageModes}
              selected={sabotageMode}
              onSelected={setSabotageMode}
            />
          </Field>
        )}

        {usesLocation && (
          <div className="StyleGuide__formGrid StyleGuide__formGrid--location">
            <Field label="Зона">
              <input className="StyleGuide__textInput" value={targetArea} onChange={(event) => setTargetArea(event.currentTarget.value)} />
            </Field>
            <Field label="X">
              <input className="StyleGuide__textInput" type="number" value={targetX} onChange={numInputHandler(setTargetX)} />
            </Field>
            <Field label="Y">
              <input className="StyleGuide__textInput" type="number" value={targetY} onChange={numInputHandler(setTargetY)} />
            </Field>
            <Field label="Z">
              <input className="StyleGuide__textInput" type="number" value={targetZ} onChange={numInputHandler(setTargetZ)} />
            </Field>
            <Field label="Радиус">
              <input className="StyleGuide__textInput" type="number" value={targetRadius} onChange={numInputHandler(setTargetRadius)} />
            </Field>
          </div>
        )}
      </div>

      <div className="StyleGuide__formGrid StyleGuide__formGrid--toggles">
        <Toggle label={`Легальный: ${boolLabel(legal)}`} checked={legal} onClick={() => setLegal(!legal)} />
        <Toggle label={`Публичный: ${boolLabel(isPublic)}`} checked={isPublic} onClick={() => setPublic(!isPublic)} />
        <Toggle label={`Ручное подтверждение: ${boolLabel(creatorConfirm)}`} checked={creatorConfirm} onClick={() => setCreatorConfirm(!creatorConfirm)} />
        {isGuard && (
          <Toggle label={`Частичная охрана: ${boolLabel(partialGuardPayment)}`} checked={partialGuardPayment} onClick={() => setPartialGuardPayment(!partialGuardPayment)} />
        )}
      </div>

      <button
        type="button"
        className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
        disabled={creationDisabled}
        onClick={() =>
          act('create', {
            title,
            description,
            target: effectiveTarget,
            assigned_contractor_ref: recipientRoute ? '' : assignedContractor?.id || '',
            recipient_route: recipientRoute,
            contract_type: contractType,
            payment,
            deposit,
            penalty,
            duration_minutes: duration,
            required_amount: usesAmount ? Math.min(requiredAmount, maxAmount) : 1,
            required_percent: usesThreshold ? requiredPercent : 75,
            target_area: targetArea,
            target_type: isDelivery
              ? (deliveryTargetKind === 'mob' && !deliverySelection?.species && !deliverySelection?.role && deliverySelection?.z
                ? ''
                : deliverySelection?.type || '')
              : targetType,
            target_species: isDelivery ? deliverySelection?.species || '' : '',
            target_role: isDelivery ? deliverySelection?.role || '' : '',
            target_x: targetX,
            target_y: targetY,
            target_z: targetZ,
            target_radius: targetRadius,
            minimum_quality: itemRequirements?.quality ? minimumQuality : 0,
            minimum_condition: usesCondition ? minimumCondition : 0,
            minimum_rarity: availableRarities.includes(minimumRarity) ? minimumRarity : 0,
            delivery_target_kind: isDelivery ? deliveryTargetKind : 'item',
            destination_kind: usesDropoff ? destinationKind : '',
            destination_ref: usesDestinationPicker ? destination?.id : '',
            repair_mode: isRepair ? repairMode : 'integrity',
            guard_kind: isGuard ? guardKind : 'target',
            sabotage_mode: isSabotage ? sabotageMode : 'damage',
            elimination_mode: contractType === 'elimination' ? eliminationMode : 'critical',
            legal: legal ? 1 : 0,
            public_contract: isPublic ? 1 : 0,
            creator_confirm_required: creatorConfirm ? 1 : 0,
            reserve_held: deliveryNeedsReservedItem ? 1 : 0,
            reserved_item_ref: deliveryNeedsReservedItem ? reservedItemRef : '',
            partial_guard_payment: isGuard && partialGuardPayment ? 1 : 0,
            funding_business_id: fundingBusinessId,
          })
        }
      >
        <Icon name="file-signature" />
        <span>Зарезервировать оплату и опубликовать</span>
      </button>
    </div>
  );
};
// CYBERPUNK BUILD - rebuild and delete before release
