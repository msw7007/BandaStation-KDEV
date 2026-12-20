// CYBERPUNK BUILD - rebuild and delete before release
import { useState } from 'react';
import { Input } from 'tgui-core/components';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type DialogOption = {
  id: string;
  label: string;
  text: string;
};

type ServiceOption = {
  id: string;
  name: string;
  description: string;
  price: number;
  available: boolean;
  eta?: number;
  fees?: Record<string, number>;
  subject?: string;
  subjectId?: string;
  items?: {
    name: string;
    integrity: number;
    maxIntegrity: number;
  }[];
};

type NpcDialogData = {
  delivery?: number;
  fixer?: {
    id?: number;
    title?: string;
    description?: string;
    payment?: number;
    destination?: string;
    remaining?: number;
    local?: boolean;
    jobs: {
      route: string;
      title: string;
      description: string;
      payment: number;
      destination: string;
      reward: string;
      price: number;
    }[];
    rewards: { id: number; reward: string; price: number }[];
  };
  npcName: string;
  offers?: { label: string; group: string; price: number }[];
  title: string;
  faction: string;
  greeting: string;
  selectedText: string;
  lastMessage?: string;
  balance: number;
  canTrade: boolean;
  dialogOptions: DialogOption[];
  services: ServiceOption[];
};

const serviceIcons: Record<string, string> = {
  install: 'microchip',
  motor: 'wrench',
  tune: 'gears',
  dealer: 'car',
  data: 'database',
  commission: 'laptop-code',
  tattoo: 'pen-nib',
  ink: 'pen-nib',
  directions: 'location-dot',
  hair: 'scissors',
  healing: 'heart-pulse',
  repair: 'wrench',
  designer: 'shirt',
  stylist: 'scissors',
};

function Dossier({ service }: { service: ServiceOption }) {
  const { act, data } = useBackend<NpcDialogData>();
  const [extras, setExtras] = useState<string[]>([]);
  const fees = service.fees || {};
  const total = extras.reduce((sum, key) => sum + fees[key], service.price);
  return (
    <div className="CyberNet__card" style={{ marginBottom: '0.55rem' }}>
      <div className="CyberNet__pair">
        <b>{service.name} · {service.price} кр.</b>
        <span>{service.subject || 'Цель не выбрана'}</span>
      </div>
      <p className="CyberNet__hint">{service.description}</p>
      {Object.entries(fees).map(([key, price]) => (
        <BinarySwitch
          key={key}
          label={key}
          detail={<span>+{price} кр.</span>}
          checked={extras.includes(key)}
          onClick={() => setExtras(extras.includes(key)
            ? extras.filter((item) => item !== key)
            : [...extras, key])}
        />
      ))}
      <div className="CyberNet__actions" style={{ marginTop: '0.5rem' }}>
        <CutButton
          icon="user-secret"
          disabled={!service.subjectId || total > data.balance}
          confirmContent={'Оплатить ' + total + ' кр.?'}
          onClick={() => act('service', {
            id: service.id, extras, total, subjectId: service.subjectId,
          })}>
          Заказать досье · {total} кр.
        </CutButton>
      </div>
    </div>
  );
}

function Pickup({ service, close }: { service: ServiceOption; close: () => void }) {
  const { act, data } = useBackend<NpcDialogData>();
  const [search, setSearch] = useState('');
  const [lines, setLines] = useState<number[]>([]);
  const offers = data.offers || [];
  const total = lines.reduce((sum, id) => sum + (offers[id - 1]?.price || 0), 0);
  const remove = (id: number) => setLines(lines.filter((_, i) => i !== lines.indexOf(id)));
  return (
    <div className="CyberNet__workspace CyberNet__node">
      <CyberPanel title="Ускоренная доставка" subtitle={service.description} scrollable>
        <CutButton icon="arrow-left" onClick={close}>К услугам</CutButton>
        {service.eta !== undefined ? (
          <div className="CyberNet__actions" style={{ marginTop: '1rem' }}>
            <CutButton
              icon="box"
              disabled={service.eta > 0}
              onClick={() => act('service', { id: service.id, collect: true })}>
              {service.eta ? 'В пути · ' + service.eta + ' с' : 'Забрать мешок'}
            </CutButton>
          </div>
        ) : (
          <>
            <h4>Заказ · {lines.length} / 20</h4>
            {offers.map(({ label, price }, i) => {
              const count = lines.filter((id) => id === i + 1).length;
              return count ? (
                <div className="CyberNet__pair" key={i}>
                  <span>{label} × {count} · {price * count}</span>
                  <CutButton tone="red-dark" onClick={() => remove(i + 1)}>−</CutButton>
                </div>
              ) : null;
            })}
            <div className="CyberNet__actions" style={{ marginTop: '1rem' }}>
              <CutButton
                icon="basket-shopping"
                disabled={!lines.length || total > data.balance}
                confirmContent={'Списать ' + total + ' кр.?'}
                onClick={() => act('service', { id: service.id, lines, total })}>
                Заказать · {total} кр.
              </CutButton>
            </div>
            {total > data.balance && <div className="CyberNet__danger">Недостаточно средств</div>}
          </>
        )}
      </CyberPanel>
      <CyberPanel title="Глобальный рынок" subtitle="Цены включают доставку" scrollable>
        {service.eta !== undefined ? (
          <div className="CyberNet__hint">Ваш заказ хранится до получения.</div>
        ) : (
          <>
            <Input placeholder="Товар или раздел" value={search} onChange={setSearch} width="100%" />
            {offers.map(({ label, group, price }, i) => (
              (label + ' ' + group).toLowerCase().includes(search.trim().toLowerCase()) && (
                <div className="CyberNet__card CyberNet__pair" key={i}>
                  <div><b>{label}</b><div className="CyberNet__hint">{group}</div></div>
                  <CutButton icon="plus" disabled={lines.length >= 20}
                    onClick={() => setLines([...lines, i + 1])}>
                    {price} кр.
                  </CutButton>
                </div>
              )
            ))}
          </>
        )}
      </CyberPanel>
    </div>
  );
}

export const CyberpunkNpcDialog = () => {
  const { act, data } = useBackend<NpcDialogData>();
  const services = data.services || [];
  const [market, setMarket] = useState(false);
  const pickup = services.find((s) => s.id === 'pickup');
  return (
    <Window title="Разговор" width={762} height={572}>
      <Window.Content fitted className="CyberpunkPanel StyleGuide CyberNet">
        <NetworkHeader icon="comments" title={data.npcName} subtitle={data.title}>
          <b>{data.balance} кр.</b>
          {!!data.delivery && (
            <CutButton icon="box" onClick={() => act('deliver', { id: data.delivery })}>
              Передать груз №{data.delivery}
            </CutButton>
          )}
          {!!data.canTrade && (
            <CutButton icon="basket-shopping" onClick={() => act('trade')}>
              К товарам
            </CutButton>
          )}
        </NetworkHeader>
        {data.fixer ? (
          <FixerDesk job={data.fixer} />
        ) : market && pickup ? (
          <Pickup key={pickup.eta === undefined ? 'cart' : 'order'} service={pickup} close={() => setMarket(false)} />
        ) : (
        <div className={'CyberNet__workspace ' + (services.length ? 'CyberNet__node' : 'CyberNet__trace')}>
          <CyberPanel title="Разговор" scrollable>
            <div className="CyberNet__card">
              {data.selectedText || data.greeting}
            </div>
            {(data.dialogOptions || []).map((option) => (
              <div className="CyberNet__actions" style={{ marginTop: '0.6rem' }} key={option.id}>
                <CutButton onClick={() => act('select_dialog', { id: option.id })}>
                  {option.label}
                </CutButton>
              </div>
            ))}
          </CyberPanel>
          {!!services.length && (
            <CyberPanel title="Услуги" subtitle="Стоимость по текущему состоянию" scrollable>
              {services.map((service) => {
                if (service.id === 'informant') {
                  return <Dossier key={service.subjectId || service.id} service={service} />;
                }
                const variable = service.id === 'healing' || service.id === 'repair';
                const partial = variable && service.available && service.price > data.balance;
                return (
                  <div className="CyberNet__card" key={service.id} style={{ marginBottom: '0.55rem' }}>
                    <div className="CyberNet__pair">
                      <b>{service.name}</b>
                      <CutButton
                        icon={serviceIcons[service.id]}
                        disabled={!service.available}
                        confirmContent={!service.price || service.id === 'commission' ? undefined : partial ? 'Оплатить часть?' : 'Оплатить?'}
                        onClick={() => service.id === 'pickup' ? setMarket(true) : act('service', { id: service.id })}>
                        {service.price ? service.price + ' кр.' : variable ? 'Не требуется' : 'Открыть'}
                      </CutButton>
                    </div>
                    <div className="CyberNet__hint">{service.description}</div>
                    {service.items?.map((item, index) => (
                      <div className="CyberNet__row" key={index}>
                        {item.name} · {item.integrity}/{item.maxIntegrity}
                      </div>
                    ))}
                    {partial && (
                      <div className="CyberNet__row">
                        На полную оплату не хватает. Спишется до {data.balance} кр.
                      </div>
                    )}
                    {!service.available && service.price > 0 && (
                      <div className="CyberNet__danger">Недостаточно средств</div>
                    )}
                  </div>
                );
              })}
            </CyberPanel>
          )}
        </div>
        )}
        {!!data.lastMessage && <div className="CyberNet__row">{data.lastMessage}</div>}
      </Window.Content>
    </Window>
  );
};

function FixerDesk({ job }: { job: NonNullable<NpcDialogData['fixer']> }) {
  const { act, data } = useBackend<NpcDialogData>();
  const [page, setPage] = useState('Работа');
  const [selected, setSelected] = useState('tools');
  const choice = job.jobs.find((entry) => entry.route === selected) ?? job.jobs[0];
  return (
    <div className="CyberNet__workspace CyberNet__trace">
      <CyberPanel title="Фиксер" scrollable>
        <div className="CyberNet__actions">
          {['Работа', 'Сдать вещи', 'Для тебя'].map((tab) => (
            <CutButton key={tab} onClick={() => setPage(tab)}
              tone={page === tab ? 'red-dark' : undefined}>
              {tab}{tab === 'Для тебя' && ' · ' + job.rewards.length}
            </CutButton>
          ))}
        </div>
        {page === 'Работа' && (
          job.destination ? (
            <div className="CyberNet__card">
              <div className="CyberNet__pair">
                <b>{job.title} · №{job.id}</b>
                <span>{job.payment} кр.</span>
              </div>
              <p>{job.destination} · осталось {job.remaining} мин.</p>
              <p>{job.description}</p>
              {!!job.local && (
                <CutButton tone="red-dark" confirmContent="Подтвердить отказ?"
                  onClick={() => act('fixer', { command: 'refuse', id: job.id })}>
                  Отказаться от заказа
                </CutButton>
              )}
            </div>
          ) : choice ? (
            <>
              <div className="CyberNet__actions" style={{ flexWrap: 'wrap' }}>
                {job.jobs.map((item) => (
                  <CutButton key={item.route} onClick={() => setSelected(item.route)}
                    tone={choice === item ? 'red-dark' : undefined}>
                    {item.title}
                  </CutButton>
                ))}
              </div>
              <div className="CyberNet__card" style={{ marginTop: '0.6rem' }}>
                <div className="CyberNet__pair">
                  <b>{choice.destination}</b>
                  <span>15 мин. · {choice.payment} кр.</span>
                </div>
                <p>{choice.description}</p>
                <p>После сдачи можно выкупить · {choice.reward} · {choice.price} кр.</p>
                <CutButton icon="briefcase" onClick={() => act('fixer', { command: 'accept', route: choice.route })}>
                  Взять заказ
                </CutButton>
              </div>
            </>
          ) : <div className="CyberNet__card">Все заказы выполнены.</div>
        )}
        {page === 'Сдать вещи' && (
          <div className="CyberNet__card">
            <p>Принимаю товары с городских прилавков. Профильные продавцы заплатят больше.
              Редкие вещи можно выкупить здесь же.</p>
            <CutButton icon="hand-holding-dollar" onClick={() => act('trade')}>
              Оценить вещи в руках
            </CutButton>
          </div>
        )}
        {page === 'Для тебя' && (
          job.rewards.length ? (
            <>
              <p>Отложено до конца смены. Освободи руку для покупки.</p>
              {job.rewards.map((item) => (
                <div className="CyberNet__card" key={item.id} style={{ marginBottom: '0.55rem' }}>
                  <div className="CyberNet__pair">
                    <b>{item.reward}</b>
                    <CutButton icon="bag-shopping" disabled={data.balance < item.price}
                      onClick={() => act('fixer', { command: 'buy', id: item.id })}>
                      Выкупить · {item.price} кр.
                    </CutButton>
                  </div>
                </div>
              ))}
            </>
          ) : <div className="CyberNet__card">Сейчас для тебя ничего нет.</div>
        )}
      </CyberPanel>
    </div>
  );
}
