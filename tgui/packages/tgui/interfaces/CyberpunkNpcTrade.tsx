// CYBERPUNK BUILD - rebuild and delete before release
import { useState } from 'react';
import { Input } from 'tgui-core/components';

import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CyberpunkDropdown } from './common/CyberpunkDropdown';
import { NetworkHeader } from './common/CyberNetwork';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type TradeItem = {
  id: string;
  name: string;
  description: string;
  category: string;
  tier: number;
  buyPrice: number;
  sellPrice: number;
  stock: number;
};

type SellableItem = {
  ref: string;
  name: string;
  price: number;
};

type NpcTradeData = {
  npcName: string;
  title: string;
  faction: string;
  lastMessage?: string;
  balance: number;
  items: TradeItem[];
  sellable: SellableItem[];
};

const categories: Record<string, string> = {
  armor: 'Защита',
  cars: 'Детали машин',
  net: 'Щепки и демоны',
  pharma: 'Препараты',
  tools: 'Инструменты',
  medicine: 'Хирургия',
  bags: 'Сумки и пояса',
  resale: 'От игроков',
  weapons: 'Оружие',
  food: 'Еда',
  ingredients: 'Ингредиенты',
  water: 'Напитки',
  cigarettes: 'Табак',
  toys: 'Игрушки',
  equipment: 'Снаряжение',
  clothing: 'Одежда',
  implants: 'Импланты',
  modules: 'Модули',
  parts: 'Детали',
  supplies: 'Снабжение',
  misc: 'Прочее',
};

export const CyberpunkNpcTrade = () => {
  const { act, data } = useBackend<NpcTradeData>();
  const [category, setCategory] = useState('Все разделы');
  const [search, setSearch] = useState('');
  const [inStock, setInStock] = useState(false);
  const items = data.items || [];
  const section = (item: TradeItem) => categories[item.category] || item.category;
  const options = ['Все разделы', ...new Set(items.map(section))];
  const activeCategory = options.includes(category) ? category : options[0];
  const query = search.trim().toLowerCase();
  const visible = items.filter((item) =>
    (!inStock || item.stock !== 0) &&
    (activeCategory === options[0] || activeCategory === section(item)) &&
    [item.name, item.description, section(item)].some(
      (text) => text?.toLowerCase().includes(query),
    ),
  );

  return (
    <Window title="Торговля" width={842} height={586}>
      <Window.Content fitted className="CyberpunkPanel StyleGuide CyberNet">
        <NetworkHeader icon="store" title={data.npcName} subtitle={data.title}>
          <b>{data.balance} кр.</b>
          <CutButton icon="arrow-left" onClick={() => act('dialog')}>К разговору</CutButton>
        </NetworkHeader>
        <div className="CyberShop__filters">
          <Input
            value={search}
            placeholder="Найти товар"
            onChange={setSearch}
            fluid
          />
          <CyberpunkDropdown
            options={options}
            selected={activeCategory}
            onSelected={setCategory}
          />
          <BinarySwitch label="В наличии" checked={inStock} onClick={() => setInStock(!inStock)} />
        </div>
        <div className="CyberNet__workspace" style={{ gridTemplateColumns: '2fr 1fr' }}>
          <CyberPanel title="В продаже" buttons={visible.length + ' / ' + items.length} scrollable>
            {!visible.length && (
              <div className="CyberNet__hint">
                {items.length ? 'По этим условиям товаров нет.' : 'Прилавок пуст.'}
              </div>
            )}
            {visible.map((item) => (
              <div key={item.id} className="CyberNet__pair CyberNet__card">
                <div>
                  <b>{item.name} · T{item.tier}</b>
                  <div className="CyberNet__hint">{item.description}</div>
                  <div className="CyberNet__row">
                    {section(item)}
                    {item.stock >= 0 && ' · Остаток ' + item.stock}
                    {item.sellPrice > 0 && ' · Скупка ' + item.sellPrice + ' кр.'}
                  </div>
                </div>
                <CutButton
                  icon="basket-shopping"
                  disabled={!item.stock || data.balance < item.buyPrice}
                  tooltip={!item.stock ? 'Распродано' : data.balance < item.buyPrice ? 'Недостаточно средств' : 'Купить'}
                  onClick={() => act('buy', { id: item.id })}>
                  {item.buyPrice} кр.
                </CutButton>
              </div>
            ))}
          </CyberPanel>
          <CyberPanel title="Продать" subtitle="Из рук" scrollable>
            {!data.sellable?.length && (
              <div className="CyberNet__hint">
                Возьмите в руку предмет, который принимает этот торговец.
              </div>
            )}
            {data.sellable?.map((item) => (
              <div key={item.ref} className="CyberNet__card" style={{ marginBottom: '0.6rem' }}>
                <b>{item.name}</b>
                <div className="CyberNet__actions" style={{ marginTop: '0.5rem' }}>
                  <CutButton icon="coins" confirmContent="Продать?"
                    onClick={() => act('sell', { ref: item.ref })}>
                    Получить {item.price} кр.
                  </CutButton>
                </div>
              </div>
            ))}
          </CyberPanel>
        </div>
        {!!data.lastMessage && <div className="CyberNet__row">{data.lastMessage}</div>}
      </Window.Content>
    </Window>
  );
};
