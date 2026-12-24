import { useState } from 'react';
import {
  DmIcon,
  Icon,
  Image,
  Input,
  NoticeBox,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { capitalizeAll, createSearch } from 'tgui-core/string';

import { useBackend } from '../backend';
import { JOBS_RU } from '../bandastation/ru_jobs';
import { Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { CutButton } from './common/CyberpunkControls';
import { CyberpunkDropdown } from './common/CyberpunkDropdown';
import { getLayoutState, LAYOUT } from './common/LayoutToggle';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type StockItem = {
  amount: number;
  free: boolean;
};

type ProductRecord = {
  path: string;
  name: string;
  price: number;
  ref: string;
  category: string;
  colorable: boolean;
  premium: boolean;
  subscriptionOnly?: BooleanLike;
  image?: string;
  icon?: string;
  icon_state?: string;
};

type UserData = {
  name: string;
  cash: number;
  job: string;
  department: string;
};

type Category = {
  icon: string;
};

type VendingData = {
  canOrderStock?: BooleanLike;
  canConfigureAssortment?: BooleanLike;
  subscriptionStock?: BooleanLike;
  starlightContractTurnIn?: BooleanLike;
  cargoTracking?: boolean;
  diagnostics?: {
    type: 'medical' | 'technical';
    canPrint: boolean;
    price: number;
  };
  corporateChip?: { name: string; price: number };
  corporateSubscription?: {
    benefits: string;
    edictServices: BooleanLike;
    name: string;
    price: number;
    subscribed: BooleanLike;
    services: {
      id: string;
      label: string;
      description: string;
      icon: string;
    }[];
  };
  corporateMarkup?: number;
  ryaznovScrapPrice?: number;
  corporateAid?: { label: string; drone: BooleanLike; cost: number };
  corporateSupply?: { active: boolean; interval: string; next: string };
  all_products_free: boolean;
  ad: string;
  department: string;
  jobDiscount: number;
  displayed_currency_icon: string;
  displayed_currency_name: string;
  product_records: ProductRecord[];
  coin_records: ProductRecord[];
  hidden_records: ProductRecord[];
  user: UserData | null;
  stock: Record<string, StockItem>;
  extended_inventory: boolean;
  access: boolean;
  categories: Record<string, Category>;
};

const serviceNames: Record<string, string> = {
  medical: 'Медицинская помощь',
  body: 'Стабилизация тела',
  stealth: 'Скрытность',
  chemistry: 'Набор химикатов',
  technical: 'Техподдержка',
  salvage: 'Комплект материалов',
  fortify: 'Укрепление',
  power: 'Настройка питания',
  delivery: 'Доставка груза',
  return: 'Возврат товара',
  transport: 'Вызов транспорта',
  influence: 'Импульс влияния',
};

export const Vending = () => {
  const { act, data } = useBackend<VendingData>();
  const {
    all_products_free: free,
    user,
    ad,
    product_records = [],
    coin_records = [],
    hidden_records = [],
    categories = {},
    corporateSubscription: subscription,
    displayed_currency_name: currency,
  } = data;

  const [category, setCategory] = useState('');
  const [search, setSearch] = useState('');
  const [layout, setLayout] = useState(
    getLayoutState(LAYOUT.Grid) || LAYOUT.Grid,
  );
  const list = layout === LAYOUT.List;
  const inventory = [
    ...product_records,
    ...coin_records,
    ...(data.extended_inventory ? hidden_records : []),
  ].filter(
    (item) => item && (!item.subscriptionOnly || data.subscriptionStock),
  );
  const available = new Set(inventory.map((item) => item.category));
  const sections = Object.keys(categories).filter((name) =>
    available.has(name),
  );
  const active = sections.includes(category) ? category : '';
  const categoryLabel = (name: string) =>
    name === 'Products' ? 'Товары' : name;
  const matches = createSearch(
    search.trim(),
    (item: ProductRecord) => item.name,
  );
  const visible = inventory.filter(
    (item) =>
      (!active || active === item.category) &&
      (!search.trim() || matches(item)),
  );

  return (
    <Window width={556} height={635}>
      <Window.Content
        fitted
        className="CyberpunkPanel StyleGuide CyberNet CyberVending"
      >
        <NetworkHeader
          icon="store"
          title={subscription?.name || 'Торговый автомат'}
          subtitle={subscription ? 'Корпоративный автомат' : 'Самообслуживание'}
        >
          {free ? (
            <b>Бесплатно</b>
          ) : user ? (
            <b>
              <Icon name={data.displayed_currency_icon || 'coins'} />{' '}
              {user.cash || 0}
              {currency}
            </b>
          ) : (
            <span className="CyberNet__danger">Нет ID-карты</span>
          )}
        </NetworkHeader>
        {!free && user && (
          <div className="CyberNet__row">
            <Icon name="id-card" />
            <b>{user.name || 'Неизвестно'}</b>
            <span className="CyberNet__hint">
              {JOBS_RU[user.job] || user.job || 'Без работы'}
            </span>
          </div>
        )}
        <Services />
        {!!ad && <div className="CyberNet__hint CyberVending__ad">{ad}</div>}
        <div className="CyberShop__filters">
          <Input
            fluid
            onChange={setSearch}
            value={search}
            placeholder="Найти товар"
          />
          {sections.length > 1 && (
            <CyberpunkDropdown
              selected={active}
              displayText={active ? categoryLabel(active) : 'Все разделы'}
              options={[
                { value: '', displayText: 'Все разделы' },
                ...sections.map((name) => ({
                  value: name,
                  displayText: categoryLabel(name),
                })),
              ]}
              onSelected={setCategory}
            />
          )}
          <CutButton
            icon={list ? 'border-all' : 'list'}
            onClick={() => {
              const next = list ? LAYOUT.Grid : LAYOUT.List;
              setLayout(next);
              act('change_ui_state', { new_state: next });
            }}
          >
            {list ? 'Сетка' : 'Список'}
          </CutButton>
        </div>
        <CyberPanel
          title="Товары"
          buttons={visible.length + ' / ' + inventory.length}
          className="CyberVending__catalog"
          scrollable
        >
          {!visible.length && (
            <div className="CyberNet__hint">
              {inventory.length
                ? 'По этим условиям товаров нет.'
                : 'Автомат пуст.'}
            </div>
          )}
          <div className={'CyberVending__products' + (list ? ' list' : '')}>
            {visible.map((product) => (
              <Product
                key={product.ref}
                product={product}
                productStock={data.stock[product.path]}
                fluid={list}
              />
            ))}
          </div>
        </CyberPanel>
      </Window.Content>
    </Window>
  );
};

function Services() {
  const { data, act } = useBackend<VendingData>();
  const {
    corporateSubscription: subscription,
    corporateSupply: supply,
    corporateMarkup: markup,
    corporateChip: chip,
    corporateAid: aid,
    diagnostics,
    ryaznovScrapPrice: scrap,
  } = data;

  if (
    !subscription &&
    !supply &&
    typeof markup !== 'number' &&
    !chip &&
    !aid &&
    !diagnostics &&
    !scrap &&
    !data.canConfigureAssortment &&
    !data.starlightContractTurnIn &&
    !data.cargoTracking
  ) {
    return null;
  }

  return (
    <CyberPanel title="Услуги" className="CyberVending__services" scrollable>
      {subscription?.benefits && <div className="CyberNet__hint">{subscription.benefits}</div>}
      {supply && (
        <div className="CyberNet__hint">
          Сертификация {supply.active ? 'действует' : 'не действует'} · Интервал{' '}
          {supply.interval} · Следующая поставка через {supply.next}
        </div>
      )}
      <div className="CyberNet__actions">
        {subscription && (
          <CutButton
            icon="id-card"
            disabled={subscription.subscribed}
            onClick={() => act('buy_corporate_subscription', { price: subscription.price })}
          >
            {subscription.subscribed
              ? 'Подписка активна'
              : 'Оформить подписку · ' + subscription.price + ' кр.'}
          </CutButton>
        )}
        {!!subscription?.edictServices && (
          <CutButton icon="layer-group" onClick={() => act('edict_services')}>
            Услуги · {subscription.name}
          </CutButton>
        )}
        {subscription?.services?.map((service) => (
          <CutButton
            key={service.id}
            icon={service.icon}
            tooltip={service.description}
            onClick={() =>
              act('request_corporate_service', { service: service.id })
            }
          >
            {serviceNames[service.id] || service.label}
          </CutButton>
        ))}
        {!!data.canConfigureAssortment && (
          <CutButton
            icon="box"
            tooltip="Возьми образец товара в активную руку"
            onClick={() => act('configure_assortment')}
          >
            Настроить товар
          </CutButton>
        )}
        {!!data.starlightContractTurnIn && (
          <CutButton
            icon="box"
            onClick={() => act('submit_starlight_contract')}
          >
            Сдать груз Старлайту
          </CutButton>
        )}
        {!!data.cargoTracking && (
          <CutButton
            icon="location-dot"
            onClick={() => act('attach_cargo_tracker')}
          >
            Закрепить маяк на грузе
          </CutButton>
        )}
        {diagnostics && (
          <CutButton
            icon="magnifying-glass"
            onClick={() => act('corporate_diagnostics')}
          >
            {diagnostics.type === 'medical'
              ? 'Проверить здоровье'
              : 'Проверить оборудование'}
            {diagnostics.price > 0 && ' · ' + diagnostics.price + ' кр.'}
          </CutButton>
        )}
        {!!diagnostics?.canPrint && (
          <CutButton
            icon="print"
            onClick={() => act('print_corporate_diagnostics')}
          >
            Распечатать отчёт
          </CutButton>
        )}
        {typeof markup === 'number' && (
          <CutButton icon="tags" onClick={() => act('set_corporate_markup')}>
            Изменить цены · {markup}%
          </CutButton>
        )}
        {!!scrap && (
          <CutButton icon="recycle" onClick={() => act('sell_ryaznov_scrap')}>
            Сдать обломки · {scrap} кр. за шт.
          </CutButton>
        )}
        {chip && (
          <CutButton icon="microchip" onClick={() => act('buy_corporate_chip')}>
            {chip.name} · {chip.price} кр.
          </CutButton>
        )}
        {aid && (
          <CutButton onClick={() => act('corporate_local_aid')}>
            {aid.label} · {aid.cost} кр.
          </CutButton>
        )}
        {!!aid?.drone && (
          <CutButton
            icon="helicopter"
            onClick={() => act('corporate_aid_drone')}
          >
            Вызвать дрон по договору
          </CutButton>
        )}
      </div>
    </CyberPanel>
  );
}

/** Displays user details if an ID is present and the user is on the station */
export const UserDetails = () => {
  const { data } = useBackend<VendingData>();
  const { user } = data;

  return (
    <NoticeBox m={0} color={user ? 'blue' : undefined}>
      <Stack align="center">
        <Stack.Item>
          <Icon name="id-card" size={1.5} />
        </Stack.Item>
        <Stack.Item>
          {user
            ? `${user.name || 'Unknown'} | ${JOBS_RU[user.job] || user.job || 'Без работы'}`
            : 'ID-карта не обнаружена! Обратитесь к главе персонала.'}
        </Stack.Item>
      </Stack>
    </NoticeBox>
  );
};

function Product(props: {
  product: ProductRecord;
  productStock?: StockItem;
  fluid: boolean;
}) {
  const { act, data } = useBackend<VendingData>();
  const { product, productStock, fluid } = props;
  const { department, jobDiscount, all_products_free, user } = data;
  const remaining = productStock?.amount ?? 0;
  const free = all_products_free || productStock?.free || product.price === 0;
  const discount = !product.premium && department === user?.department;
  const price = discount
    ? Math.round(product.price * jobDiscount)
    : product.price;
  const canOrder =
    !!productStock &&
    !!data.canOrderStock &&
    !product.premium &&
    remaining === 0;
  const reason =
    remaining === 0 && !canOrder
      ? 'Распродано'
      : !all_products_free && !user
        ? 'Нужна ID-карта'
        : !free && price > (user?.cash ?? 0)
          ? 'Недостаточно средств'
          : '';
  const label = capitalizeAll(product.name);
  const size = fluid ? 32 : 64;
  const sprite = (
    <Image
      className={'vending32x32 ' + product.path}
      width="32px"
      height="32px"
      style={{ transform: 'scale(' + size / 32 + ')' }}
    />
  );

  return (
    <div className="CyberVending__product">
      <button
        type="button"
        className="CyberVending__buy"
        disabled={!!reason}
        title={reason ? label + ' · ' + reason : label}
        onClick={() =>
          act(canOrder ? 'order_missing_stock' : 'vend', {
            ref: product.ref,
            discountless: !!product.premium,
          })
        }
      >
        <span className="CyberVending__image">
          {product.image ? (
            <Image
              src={'data:image/png;base64,' + product.image}
              width={size + 'px'}
              height={size + 'px'}
            />
          ) : product.icon && product.icon_state ? (
            <DmIcon
              icon={product.icon}
              icon_state={product.icon_state}
              height={size + 'px'}
              width={size + 'px'}
              fallback={sprite}
            />
          ) : (
            sprite
          )}
        </span>
        <span className="CyberVending__name">{label}</span>
        <span className="CyberVending__stock">
          {canOrder
            ? 'Заказать'
            : remaining
              ? 'Остаток · ' + remaining
              : 'Распродано'}
        </span>
        <b>{free ? 'Бесплатно' : price + data.displayed_currency_name}</b>
      </button>
      {!!product.colorable && !canOrder && (
        <CutButton
          icon="palette"
          tooltip="Изменить цвет"
          disabled={!!reason}
          onClick={() => act('select_colors', { ref: product.ref })}
        >
          Цвет
        </CutButton>
      )}
    </div>
  );
}
