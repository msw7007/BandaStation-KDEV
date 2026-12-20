import { useState } from 'react';
import { Icon, Input } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow, Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

import './CyberpunkPassport.scss';

type Entry = { id: string; name: string };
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
type Data = {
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
  waitDays?: number;
  message?: string;
};

export function CyberpunkPassport() {
  const { act, data } = useBackend<Data>();
  const { profile, own } = data;
  const [query, setQuery] = useState(data.query || '');
  const content = (
    <>
      <NetworkHeader
        icon="id-card"
        title={data.preview ? 'Мой паспорт' : data.final ? 'Участники раунда' : 'Городской реестр'}
        subtitle="Брайт-Сити · Паспорт"
      >
        {!!data.message && <span role="status">{data.message}</span>}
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
        {!data.card && !data.preview && (
          <>
            {!!own && own !== profile?.id && (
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
      {profile ? (
        <Dossier key={profile.id} profile={profile} />
      ) : (
        <>
          <div className="Passport__lookup">
            <Input
              fluid
              placeholder="Имя или номер документа"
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
              title={data.final ? 'Итоги раунда' : 'Жители'}
              buttons={<Pages page={data.page} pages={data.pages} />}
              scrollable
            >
              {!data.entries?.length && (
                <div className="CyberNet__hint">Совпадений нет.</div>
              )}
              <div className="Passport__entries">
                {data.entries?.map((entry) => (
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
  const [tab, setTab] = useState('reviews');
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
        {!!data.final && typeof data.waitDays === 'number' && (
          <CutButton
            icon="award"
            tone="red-dark"
            disabled={data.waitDays > 0}
            tooltip="Анонимно. Один раз за 30 дней для этого игрока."
            confirmContent="Подтвердить выдачу REP"
            onClick={() => act('commend', { id })}
          >
            {data.waitDays ? 'REP через ' + data.waitDays + ' дн.' : 'Выдать REP'}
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
