import { useEffect, useState } from 'react';
import { Icon, Input } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow, Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

import './CyberpunkPassport.scss';

type Entry = {
  id: string;
  name: string;
  job?: string;
  waitDays?: number;
  reviewed?: BooleanLike;
};
type ResultsStep = 'ask_rep' | 'rep' | 'ask_review' | 'review' | 'done';
type Review = { author: string; date: string; rating: number; text: string };
type Result = { label: string; done: number; failed: number };
type Profile = Entry & {
  job: string;
  rep: number;
  ex: number;
  results: Result[];
  visible: BooleanLike;
  photo?: string;
  counts: number[];
  reviews: Review[];
  page: number;
  pages: number;
};
type Asset = { id: string; name: string };
type Report = {
  document: string;
  name: string;
  level: number;
  xp: number;
  next?: number;
  xpGain: number;
  funds: number;
  gain: number;
  frozen: BooleanLike;
  items: (Asset & { modules: number; implant: BooleanLike; preset: BooleanLike })[];
  offers: (Asset & { price: number; upgrade: BooleanLike; vehicle: BooleanLike })[];
};
type Data = {
  reports?: Report[];
  pda: BooleanLike;
  final: BooleanLike;
  card: BooleanLike;
  preview?: BooleanLike;
  query: string;
  own?: string;
  entries?: Entry[];
  profile?: Profile;
  page: number;
  pages: number;
  edit?: BooleanLike;
  canReview?: BooleanLike;
  step?: ResultsStep;
  seconds?: number;
  transferPercent?: number;
  message?: string;
};

export function CyberpunkPassport() {
  const { act, data } = useBackend<Data>();
  const { profile, own } = data;
  const [inventory, setInventory] = useState(false);
  const [query, setQuery] = useState(data.query || '');
  const prompt = data.step === 'ask_rep' || data.step === 'ask_review' || data.step === 'done';
  const award = data.step === 'rep';
  const advance = (step: ResultsStep) => {
    setQuery('');
    act('step', { step });
  };
  const content = (
    <>
      <NetworkHeader
        icon="id-card"
        title={data.preview ? 'Мой паспорт' : data.final ? 'Итоги раунда' : 'Городской реестр'}
        subtitle="Брайт-Сити · Паспорт"
      >
        {!!data.message && <span role="status">{data.message}</span>}
        {!!data.reports?.length && (
          <CutButton icon={inventory ? 'arrow-left' : 'box-open'} onClick={() => setInventory(!inventory)}>
            {inventory ? 'Назад' : data.final ? 'Выкуп и опыт' : 'Прогресс и вещи'}
          </CutButton>
        )}
        {!!data.final && <ResultsClock seconds={data.seconds || 0} />}
        {!!data.preview && !!data.transferPercent && (
          <span className="CyberNet__hint">Перенос {percent(data.transferPercent)}</span>
        )}
        {!!data.preview && profile && (
          <>
            <CutButton
              icon="camera"
              disabled={!profile.visible}
              onClick={() => act('portrait', { id: profile.id })}
            >
              Обновить фото
            </CutButton>
            <div style={{ width: '12.5rem' }}>
              <BinarySwitch
                checked={!!profile.visible}
                label="Показывать фото"
                tooltip="Показывать портрет в городском реестре и на ID-карте"
                onClick={() => act('visibility', { id: profile.id })}
              />
            </div>
          </>
        )}
        {!data.card && !data.preview && !prompt && (
          <>
            {!!data.final && !profile && (
              <CutButton icon="arrow-right" onClick={() => advance(award ? 'ask_review' : 'done')}>
                {award ? 'К отзывам' : 'Завершить'}
              </CutButton>
            )}
            {!data.final && !!own && own !== profile?.id && (
              <CutButton icon="user" onClick={() => act('inspect', { id: own })}>
                Мой паспорт
              </CutButton>
            )}
            {!!profile && (
              <CutButton icon="address-book" onClick={() => act('directory')}>
                {data.final ? 'Участники' : 'К поиску'}
              </CutButton>
            )}
          </>
        )}
      </NetworkHeader>
      {inventory && data.reports ? (
        <div className="Passport__inventory">
          {data.reports.map((report) => <Progress key={report.document} report={report} />)}
        </div>
      ) : prompt ? (
        <ResultsPrompt advance={advance} />
      ) : profile ? (
        <Dossier key={profile.id} profile={profile} />
      ) : (
        <>
          <div className="Passport__lookup">
            <Input
              fluid
              placeholder={data.final ? "Имя, должность или номер документа" : "Имя или номер документа"}
              maxLength={64}
              value={query}
              onChange={setQuery}
              onEnter={() => act('lookup', { query })}
            />
            <CutButton icon="search" onClick={() => act('lookup', { query })}>
              Найти
            </CutButton>
            <CutButton
              icon="rotate-left"
              onClick={() => {
                setQuery('');
                act('lookup', { query: '' });
              }}
            >
              Все
            </CutButton>
          </div>
          <div className="CyberNet__workspace">
            <CyberPanel
              title={data.final ? (award ? 'Кому выдать REP' : 'О ком оставить отзыв') : 'Жители'}
              buttons={<Pages page={data.page} pages={data.pages} />}
              scrollable
            >
              {!data.entries?.length && (
                <div className="CyberNet__hint">Совпадений нет.</div>
              )}
              <div className="Passport__entries">
                {data.entries?.map((entry) => data.final ? (
                  <Candidate key={entry.id} entry={entry} award={award} />
                ) : (
                  <button
                    type="button"
                    key={entry.id}
                    className="CyberNet__card"
                    onClick={() => act('inspect', { id: entry.id })}
                  >
                    <b>{entry.name}</b>
                    <span>{entry.id} ›</span>
                  </button>
                ))}
              </div>
            </CyberPanel>
          </div>
        </>
      )}
    </>
  );
  const className = 'CyberpunkPanel StyleGuide CyberNet Passport';
  return data.pda ? (
    <NtosWindow width={720} height={595}>
      <NtosWindow.Content fitted className={className}>
        {content}
      </NtosWindow.Content>
    </NtosWindow>
  ) : (
    <Window width={720} height={560}>
      <Window.Content fitted className={className}>
        {content}
      </Window.Content>
    </Window>
  );
}

function Progress({ report }: { report: Report }) {
  const { data, act } = useBackend<Data>();
  return (
    <CyberPanel title={report.name}>
      <div className="Passport__totals">
        <b>Уровень {report.level} / 20</b>
        <span>Опыт {report.xp}{report.next ? ' / ' + report.next : ' · MAX'}
          {!!data.final && ' (+' + report.xpGain + ')'}
        </span>
        <b>{report.funds} метасредств{!!data.final && ' (+' + report.gain + ')'}</b>
      </div>
      {!!data.final && !!report.frozen && (
        <p>Прогресс сохранён без изменений. Персонаж погиб или был воскрешён менее 15 минут назад.</p>
      )}
      {!!data.final && !report.frozen && (
        <>
          <h3>Выкуп до перезагрузки</h3>
          {!report.offers.length && <p>Предложений нет.</p>}
          {report.offers.map((offer) => (
            <div className="Passport__asset" key={offer.id}>
              <span>{offer.vehicle ? 'Гараж' : offer.upgrade ? 'Улучшения' : 'Вещь'} · {offer.name}</span>
              <CutButton icon="coins" disabled={offer.price > report.funds}
                onClick={() => act('buy_asset', { document: report.document, asset: offer.id })}>
                Выкупить · {offer.price}
              </CutButton>
            </div>
          ))}
        </>
      )}
      <h3>Гардероб · {report.items.length}</h3>
      {!!data.preview && (
        <p>Выберите стартовые вещи и импланты. Если слот занят, вещь останется в гардеробе.
          Верните выданные вещи в гардероб или держите при себе к концу раунда.</p>
      )}
      {report.items.map((item) => (
        <div className="Passport__asset" key={item.id}>
          <span>{item.name}{item.modules > 0 && ' · модулей ' + item.modules}</span>
          {!!data.preview && (
            <BinarySwitch label={item.implant ? 'Установить на старте' : 'Надеть на старте'} checked={!!item.preset}
              onClick={() => act('preset', { id: report.document, asset: item.id })} />
          )}
        </div>
      ))}
    </CyberPanel>
  );
}

function percent(value: number) {
  return String(value).replace('.', ',') + '%';
}

function ResultsClock({ seconds }: { seconds: number }) {
  const [left, setLeft] = useState(seconds);
  useEffect(() => {
    const until = Date.now() + seconds * 1000;
    setLeft(seconds);
    const id = setInterval(() => {
      const remaining = Math.max(0, Math.ceil((until - Date.now()) / 1000));
      setLeft(remaining);
      if (!remaining) clearInterval(id);
    }, 1000);
    return () => clearInterval(id);
  }, [seconds]);
  return (
    <span className="Passport__clock">
      <Icon name="clock" /> {Math.floor(left / 60)}:{String(left % 60).padStart(2, '0')}
    </span>
  );
}

function ResultsPrompt({ advance }: { advance: (step: ResultsStep) => void }) {
  const { data } = useBackend<Data>();
  const rep = data.step === 'ask_rep';
  const done = data.step === 'done';
  return (
    <div className="Passport__prompt">
      <div className="Passport__dialog CyberNet__card">
        <Icon name={done ? 'check' : rep ? 'award' : 'comment-dots'} size={3} />
        <h2>
          {done ? 'Спасибо за игру!' : rep
            ? 'Хотите повысить репутацию игрока?'
            : 'Хотите оставить IC-отзыв?'}
        </h2>
        <div className="Passport__detail">
          {done ? 'До перезагрузки можно поблагодарить других участников и оставить отзывы.'
            : rep ? 'Анонимная благодарность за игру. Одному игроку можно дать +1 REP раз в 30 дней.'
              : 'Подписанный отзыв влияет только на репутацию персонажа. Один отзыв об игроке за раунд.'}
        </div>
        <div className="Passport__choices">
          {done ? (
            <>
              <CutButton icon="award" onClick={() => advance('rep')}>Выдать REP</CutButton>
              <CutButton icon="pen" onClick={() => advance('review')}>Оставить отзыв</CutButton>
            </>
          ) : (
            <>
              <CutButton icon="check" tone="cyan-light" onClick={() => advance(rep ? 'rep' : 'review')}>Да</CutButton>
              <CutButton icon="xmark" tone="red-dark" onClick={() => advance(rep ? 'ask_review' : 'done')}>Нет</CutButton>
            </>
          )}
        </div>
      </div>
      {!!data.transferPercent && (
        <span className="Passport__rate">Ваш коэффициент переноса · {percent(data.transferPercent)}</span>
      )}
    </div>
  );
}

function Candidate({ entry, award }: { entry: Entry; award: boolean }) {
  const { act } = useBackend<Data>();
  return (
    <div className="Passport__candidate CyberNet__card">
      <b>{entry.name}</b>
      <span className="Passport__detail">{entry.job} · {entry.id}</span>
      {award ? (
        <CutButton
          icon="award"
          disabled={!!entry.waitDays}
          confirmContent="Подтвердить выдачу REP"
          onClick={() => act('commend', { id: entry.id })}
        >
          {entry.waitDays ? 'REP через ' + entry.waitDays + ' дн.' : 'Выдать REP'}
        </CutButton>
      ) : (
        <CutButton
          icon="pen"
          disabled={!!entry.reviewed}
          onClick={() => act('inspect', { id: entry.id })}
        >
          {entry.reviewed ? 'Отзыв уже оставлен' : 'Написать отзыв'}
        </CutButton>
      )}
    </div>
  );
}

function Pages(props: { page: number; pages: number; id?: string }) {
  const { act } = useBackend<Data>();
  const { page, pages, id } = props;
  if (!(pages > 1)) {
    return null;
  }
  function go(page: number) {
    act(id ? 'comments' : 'browse', { id, page });
  }
  return (
    <div className="CyberNet__row">
      <CutButton disabled={page <= 1} onClick={() => go(page - 1)}>
        ‹
      </CutButton>
      {page} / {pages}
      <CutButton disabled={page >= pages} onClick={() => go(page + 1)}>
        ›
      </CutButton>
    </div>
  );
}

const ratings = ['Плохо', 'Средне', 'Отлично'];
function Stars({ value }: { value: number }) {
  return (
    <span className="Passport__stars" title={ratings[value]}>
      {['☆☆', '★☆', '★★'][value]}
    </span>
  );
}

function Dossier({ profile }: { profile: Profile }) {
  const { data, act } = useBackend<Data>();
  const [tab, setTab] = useState(data.final && data.canReview ? 'write' : 'reviews');
  const [text, setText] = useState('');
  const [rating, setRating] = useState<number>();
  const [job, setJob] = useState(profile.job);
  const { id, ex, rep } = profile;
  const failed = profile.results.reduce((sum, row) => sum + row.failed, 0);
  const active = tab === 'write' && !data.canReview ? 'reviews' : tab;
  const count = profile.counts.reduce((sum, n) => sum + n, 0);
  return (
    <>
      <div className="Passport__identity CyberNet__card">
        <div>
          <div className="CyberNet__row">
            <span className="Passport__number">{id || 'Номер ещё не выдан'}</span>
            {data.own === id && <span>Мой паспорт</span>}
          </div>
          <h2>{profile.name}</h2>
          <div className="Passport__job">{profile.job}</div>
          <div className="Passport__scores">
            <span>REP <strong>{rep}</strong></span>
            <span>EX <strong>{ex}</strong></span>
            {[2, 1, 0].map((n) => (
              <span key={n}><Stars value={n} /> {profile.counts[n]}</span>
            ))}
          </div>
          <div className="CyberNet__actions">
            <CutButton
              icon="comments"
              tone={active === 'reviews' ? 'cyan-light' : 'cyan-dark'}
              onClick={() => setTab('reviews')}
            >
              Отзывы · {count}
            </CutButton>
            <CutButton
              icon="chart-bar"
              tone={active === 'ex' ? 'cyan-light' : 'cyan-dark'}
              onClick={() => setTab('ex')}
            >
              Статистика EX
            </CutButton>
          </div>
        </div>
        <div className="Passport__face">
          {profile.photo ? (
            <img src={'data:image/png;base64,' + profile.photo} alt="Фото" />
          ) : (
            <>
              <Icon name="user" size={3} />
              {profile.visible ? 'Нет фото' : 'Фото скрыто'}
            </>
          )}
        </div>
      </div>
      <div className="CyberNet__actions">
        {!!data.edit && (
          <CutButton icon="sliders" onClick={() => setTab('edit')}>
            Изменить должность
          </CutButton>
        )}
        {!!data.canReview && (
          <CutButton icon="pen" onClick={() => setTab('write')}>
            Оставить отзыв
          </CutButton>
        )}
      </div>
      <div className="CyberNet__workspace" key={active}>
        {active === 'ex' && (
          <CyberPanel
            title="История контрактов"
            buttons={ex + failed ? Math.round(100 * ex / (ex + failed)) + '% успеха' : ''}
            scrollable
          >
            <table className="Passport__stats">
              <thead>
                <tr><th>Тип</th><th>Выполнено</th><th>Провалено</th></tr>
              </thead>
              <tbody>
                {profile.results.map((row) => (
                  <tr key={row.label}>
                    <td>{row.label}</td><td>{row.done}</td><td>{row.failed}</td>
                  </tr>
                ))}
              </tbody>
              <tfoot>
                <tr><th>Всего</th><th>{ex}</th><th>{failed}</th></tr>
              </tfoot>
            </table>
          </CyberPanel>
        )}
        {active === 'reviews' && (
          <CyberPanel
            title="Отзывы"
            buttons={<Pages id={id} page={profile.page} pages={profile.pages} />}
            scrollable
          >
            {!count && <div className="CyberNet__hint">Пока нет отзывов.</div>}
            {profile.reviews.map((review, i) => (
              <div className="Passport__review" key={i}>
                <div className="CyberNet__row">
                  <Stars value={review.rating} />
                  <b>{review.author}</b>
                  <span className="CyberNet__meta">{review.date}</span>
                </div>
                {review.text}
              </div>
            ))}
          </CyberPanel>
        )}
        {active === 'write' && (
          <CyberPanel title="Подписанный отзыв" scrollable>
            <div className="CyberNet__actions">
              {[2, 1, 0].map((value) => (
                <CutButton
                  key={value}
                  tone={rating === value ? 'cyan-light' : 'cyan-dark'}
                  onClick={() => setRating(value)}
                >
                  <Stars value={value} /> {ratings[value]}
                </CutButton>
              ))}
            </div>
            <textarea
              value={text}
              onChange={(e) => setText(e.target.value)}
              maxLength={300}
              placeholder="Комментарий по желанию"
            />
            <div className="CyberNet__row">
              <CutButton
                icon="paper-plane"
                disabled={rating === undefined}
                confirmContent="Опубликовать"
                onClick={() => act('review', { id, rating, text })}
              >
                Отправить
              </CutButton>
              <span className="CyberNet__hint">Подпись и текст видны всем.</span>
            </div>
          </CyberPanel>
        )}
        {active === 'edit' && !!data.edit && (
          <CyberPanel title="Публичные данные" scrollable>
            <h4>Должность</h4>
            <div className="Passport__lookup">
              <Input fluid value={job} onChange={setJob} maxLength={40} />
              <CutButton icon="save" onClick={() => act('occupation', { id, job })}>
                Сохранить
              </CutButton>
            </div>
          </CyberPanel>
        )}
      </div>
    </>
  );
}
