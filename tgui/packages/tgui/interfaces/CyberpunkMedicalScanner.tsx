import type { CSSProperties, RefObject } from 'react';
import { useLayoutEffect, useRef, useState } from 'react';
import { Icon, Tooltip } from 'tgui-core/components';

import { resolveAsset } from '../assets';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import '../styles/interfaces/CyberpunkMedicalScanner.scss';

const zones = {
  head: { name: 'Голова и шея', layout: 'head', point: [50, 6] },
  r_arm: { name: 'Правая рука', layout: 'right-arm', point: [19, 35] },
  l_arm: { name: 'Левая рука', layout: 'left-arm', point: [81, 35] },
  r_leg: { name: 'Правая нога', layout: 'right-leg', point: [36, 71] },
  l_leg: { name: 'Левая нога', layout: 'left-leg', point: [64, 71] },
  chest: { name: 'Торс и пах', layout: 'torso', point: [51, 40] },
} as const;
type ZoneId = keyof typeof zones;
const zoneIds = Object.keys(zones) as ZoneId[];

const damageTypes = [
  ['Удар', '#9caef0'],
  ['Прокол', '#db9e78'],
  ['Порез', '#f48393'],
  ['Нагрев', '#edb969'],
  ['Холод', '#84c8f5'],
  ['Кислота', '#a9cb7c'],
] as const;

const organs = {
  eyes: 'Глаза',
  brain: 'Мозг',
  ears: 'Уши',
  heart: 'Сердце',
  lungs: 'Лёгкие',
  liver: 'Печень',
  stomach: 'Желудок',
  appendix: 'Аппендикс',
} as const;
type OrganId = keyof typeof organs;
const organIds = Object.keys(organs) as OrganId[];

const organPoints: Record<OrganId, readonly [number, number]> = {
  eyes: [45, 9],
  brain: [50, 6],
  ears: [55, 10],
  heart: [54, 27],
  lungs: [46, 24],
  liver: [44, 34],
  stomach: [53, 37],
  appendix: [44, 44],
};

type Wound = { name: string; treatment?: string };
type BodyZone = {
  missing: boolean;
  maxDamage?: number;
  totalDamage?: number;
  damage?: number[];
  pain?: number;
  wounds?: Wound[];
};
type Pressure = {
  value: number;
  posture: string;
  heartEfficiency: number;
  stamina: number;
  maxStamina: number;
} & (
  | { resting: true; restingFloor: number; restingStep: number }
  | { resting: false; baseline: number; heart: number; exertion: number }
);
type Organ = {
  name: string;
  efficiency: number;
  damage: number;
  maxDamage: number;
  failing: boolean;
  robotic: boolean;
};
type OrganReadings = {
  primary: Partial<Record<OrganId, Organ>>;
  implants: { name: string; failing?: boolean; chip?: boolean }[];
  tail: string | null;
  wings: string | null;
  lungPunctures: number;
};
type Reagent = { name: string; amount: number; overdosed: boolean };
type Chemistry = { blood: Reagent[]; stomach: Reagent[] | null; time: string };
type Scan = {
  patient: string;
  recordedAt: number;
  time: string;
  chemistry?: Chemistry | null;
} & (
  | { chemistryOnly: true }
  | {
      chemistryOnly: false;
      alive: boolean;
      health: number;
      maxHealth: number;
      bleeding: boolean;
      oxygenation: number;
      oxygenLoss: number;
      toxinLoss: number;
      pain: number;
      pressure: Pressure;
      blood: number | null;
      humanoidity: number | null;
      chromity: number;
      baseChromity: number;
      overheat: number;
      overheatLimit: number;
      zones: Partial<Record<ZoneId, BodyZone>>;
      condensed: boolean;
      canReadWounds: boolean;
      organs: OrganReadings | null;
    }
);
type HealthScan = Extract<Scan, { chemistryOnly: false }>;
const number = (value: number) => String(value).replace('.', ',');
const percent = (value: number | null) =>
  value === null ? '—' : `${number(value)}%`;
const clampPercent = (value: number) => Math.min(100, Math.max(0, value));
const pointStyle = ([x, y]: readonly [number, number]) =>
  ({ '--x': `${x}%`, '--y': `${y}%` }) as CSSProperties;

export function CyberpunkMedicalScanner() {
  const { data } = useBackend<Scan>();
  const art = resolveAsset('cp13_medical_body.webp');

  return (
    <Window width={720} height={790}>
      <Window.Content scrollable className="CyberpunkPanel StyleGuide">
        {data.patient && (
          <div
            className="MedicalScanner"
            style={{ '--body-art': `url("${art}")` } as CSSProperties}
          >
            <ScanContent key={data.recordedAt} scan={data} />
          </div>
        )}
      </Window.Content>
    </Window>
  );
}

function ScanContent({ scan }: { scan: Scan }) {
  const [tab, setTab] = useState<'body' | 'organs'>('body');
  return (
    <>
      <header className="patient StyleGuide__compactHeader">
        <div>
          <h1>{scan.patient}</h1>
          <span className="scan-time">
            {scan.time}
            {!scan.chemistryOnly &&
              ` · Здоровье ${number(scan.health)}/${scan.maxHealth}`}
          </span>
        </div>
        {!scan.chemistryOnly && (!scan.alive || !!scan.bleeding) && (
          <span className="warning">
            <Icon name={scan.alive ? 'tint' : 'skull'} />
            {scan.alive ? 'Кровотечение' : 'Признаки жизни отсутствуют'}
          </span>
        )}
      </header>
      {scan.chemistryOnly ? (
        <ChemistryResults chemistry={scan.chemistry} />
      ) : (
        <>
          <div className="StyleGuide__topTabs MedicalScanner__tabs">
            <button
              type="button"
              className={tab === 'body' ? 'active' : undefined}
              aria-pressed={tab === 'body'}
              onClick={() => setTab('body')}
            >
              <Icon name="user" /> Тело
            </button>
            {(scan.organs || scan.chemistry) && (
              <button
                type="button"
                className={tab === 'organs' ? 'active' : undefined}
                aria-pressed={tab === 'organs'}
                onClick={() => setTab('organs')}
              >
                <Icon name="heartbeat" /> Органы
              </button>
            )}
          </div>
          <div hidden={tab !== 'body'}>
            <BodyScan scan={scan} />
          </div>
          {tab === 'organs' &&
            (scan.organs ? (
              <Organs readings={scan.organs} chemistry={scan.chemistry} />
            ) : (
              scan.chemistry && <ChemistryResults chemistry={scan.chemistry} />
            ))}
        </>
      )}
    </>
  );
}

function BodyScan({ scan }: { scan: HealthScan }) {
  const map = useRef<HTMLDivElement>(null);
  const [selected, setSelected] = useState<ZoneId>(() =>
    zoneIds.reduce((best, zone) =>
      (scan.zones[zone]?.pain ?? -1) > (scan.zones[best]?.pain ?? -1)
        ? zone
        : best,
    ),
  );
  const [pressureOpen, setPressureOpen] = useState(false);
  const selectedZone = scan.zones[selected];
  const hasZoneReadings = zoneIds.some((id) => !!scan.zones[id]);
  useLeaderLines(map);

  return (
    <div className="scan-pane">
      <div className="body-map" ref={map}>
        <svg className="leaders" aria-hidden="true">
          {zoneIds.map((zone) => (
            <g
              data-leader={zone}
              key={zone}
              className={selected === zone ? 'selected' : ''}
            >
              <path />
              <circle r="2.5" />
            </g>
          ))}
        </svg>
        <div className="tile vital toxin">
          <span className="tile-label">Токсинный урон</span>
          <strong>
            {number(scan.toxinLoss)} <small>ед.</small>
          </strong>
        </div>
        <div className="tile vital oxygen">
          <span className="tile-label">Нехватка O₂</span>
          <strong>
            {number(scan.oxygenLoss)} <small>ед.</small>
          </strong>
          <span className="vital-secondary">
            Оксигенация <b>{percent(scan.oxygenation)}</b>
          </span>
        </div>
        <button
          className="tile vital pressure"
          type="button"
          aria-expanded={pressureOpen}
          onClick={() => setPressureOpen(!pressureOpen)}
        >
          <span className="tile-label">Давление</span>
          <strong>
            {number(scan.pressure.value)} <small>% от базового</small>
          </strong>
          <span className="pressure-action">
            Разбор <Icon name={pressureOpen ? 'chevron-up' : 'chevron-down'} />
          </span>
        </button>
        <div className="tile vital pain">
          <span className="tile-label">Общая боль</span>
          <strong>
            {number(scan.pain)} <small>ед.</small>
          </strong>
        </div>
        {zoneIds.map((id) => (
          <ZoneCard
            key={id}
            id={id}
            zone={scan.zones[id]}
            active={id === selected}
            onSelect={() => setSelected(id)}
          />
        ))}
        <div className="body" data-body>
          <div
            className="body-art"
            role="img"
            aria-label="Карта боли по зонам тела"
          />
          {zoneIds.map((id) => {
            const zone = scan.zones[id];
            if (zone?.missing) {
              return (
                <div
                  key={id}
                  className={`limb-absent region-${id}`}
                  aria-hidden="true"
                />
              );
            }
            if (!zone?.pain) {
              return null;
            }
            return (
              <div
                key={id}
                className={`heat region-${id}`}
                style={{ opacity: clampPercent(zone.pain) / 100 }}
                aria-hidden="true"
              />
            );
          })}
          {zoneIds.map((id) => (
            <button
              key={id}
              className="pin"
              type="button"
              data-pin={id}
              style={pointStyle(zones[id].point)}
              aria-label={zones[id].name}
              aria-pressed={selected === id}
              onClick={() => setSelected(id)}
            />
          ))}
        </div>
      </div>
      {hasZoneReadings ? (
        <div className="legend">
          <span>Слабая боль</span>
          <span className="legend-ramp" />
          <span>Сильная боль</span>
        </div>
      ) : (
        <p className="scan-note">
          {scan.condensed
            ? 'Сокращённый режим. Alt+ЛКМ по сканеру переключает детализацию.'
            : 'Шкалы по зонам доступны при продвинутом сканировании.'}
        </p>
      )}
      <dl className="overview">
        <Readout label="Гуманоидность">{percent(scan.humanoidity)}</Readout>
        <Readout label="Хромирование">{`${number(scan.chromity)} / ${number(scan.baseChromity)}`}</Readout>
        <Readout label="Перегрев">{`${number(scan.overheat)} / ${number(scan.overheatLimit)}`}</Readout>
        <Readout label="Запас крови">{percent(scan.blood)}</Readout>
      </dl>
      {pressureOpen && <PressureDetails reading={scan.pressure} />}
      {selectedZone && (
        <section className="detail" aria-live="polite">
          <div>
            <h3>{zones[selected].name}</h3>
            <p>
              {selectedZone.missing
                ? 'Часть тела отсутствует'
                : selectedZone.wounds?.map((wound) => wound.name).join(' · ') ||
                  (scan.canReadWounds
                    ? 'Травмы не обнаружены'
                    : 'Подробности травм доступны в режиме ран или при биосканировании.')}
            </p>
          </div>
          <dl>
            <Readout label="Урон">
              {selectedZone.totalDamage === undefined
                ? '—'
                : `${number(selectedZone.totalDamage)} ед.`}
            </Readout>
            <Readout label="Боль">
              {selectedZone.pain === undefined
                ? '—'
                : `${number(selectedZone.pain)} ед.`}
            </Readout>
          </dl>
        </section>
      )}
    </div>
  );
}

function ZoneCard({
  id,
  zone,
  active,
  onSelect,
}: {
  id: ZoneId;
  zone?: BodyZone;
  active: boolean;
  onSelect: () => void;
}) {
  const total =
    zone?.totalDamage !== undefined && zone.maxDamage
      ? percent(Math.round((zone.totalDamage * 100) / zone.maxDamage))
      : '—';
  return (
    <article
      className={`tile zone ${zones[id].layout}${active ? ' selected' : ''}`}
      data-zone={id}
    >
      <button type="button" aria-pressed={active} onClick={onSelect}>
        <span>{zones[id].name}</span>
        <strong className={zone?.missing ? 'missing' : ''}>
          {zone?.missing ? 'Отсутствует' : total}
        </strong>
      </button>
      {!!zone?.damage && (
        <ul className="damage-list">
          {damageTypes.map(([label, color], index) => {
            const damage = zone.damage![index];
            const fill = clampPercent((damage / (zone.maxDamage || 1)) * 100);
            return (
              <li className="damage-item" key={label}>
                <Tooltip content={`${label} · ${number(damage)} ед.`}>
                  <button
                    type="button"
                    className="track-button"
                    aria-label={`${label}, ${number(damage)} ед.`}
                    style={
                      {
                        '--channel': color,
                        '--damage': `${fill}%`,
                      } as CSSProperties
                    }
                  >
                    <span
                      className="track StyleGuide__thinProgressTrack"
                      aria-hidden="true"
                    />
                  </button>
                </Tooltip>
              </li>
            );
          })}
        </ul>
      )}
      {!!zone?.wounds?.length && (
        <ul className="injuries">
          {zone.wounds.map((wound, index) => (
            <li className="injury" key={wound.name + index}>
              {wound.treatment ? (
                <Tooltip content={wound.treatment}>
                  <button type="button">{wound.name}</button>
                </Tooltip>
              ) : (
                <span>{wound.name}</span>
              )}
            </li>
          ))}
        </ul>
      )}
    </article>
  );
}

function Readout({ label, children }: { label: string; children: string }) {
  return (
    <div>
      <dt>{label}</dt>
      <dd>{children}</dd>
    </div>
  );
}

function PressureDetails({ reading }: { reading: Pressure }) {
  return (
    <section className="pressure-detail">
      <header>
        <h3>Что влияет на давление</h3>
        <span>{reading.posture}</span>
      </header>
      {reading.resting ? (
        <dl>
          <Readout label="Нижняя граница">
            {percent(reading.restingFloor)}
          </Readout>
          <Readout label="Снижение каждые 2 с">
            {`${number(reading.restingStep)} п. п.`}
          </Readout>
        </dl>
      ) : (
        <dl>
          <Readout label="Базовый вклад">
            {`${number(reading.baseline)} п. п.`}
          </Readout>
          <Readout label={`Сердце · ${percent(reading.heartEfficiency)}`}>
            {`+${number(reading.heart)} п. п.`}
          </Readout>
          <Readout
            label={`Выносливость · ${reading.stamina}/${reading.maxStamina}`}
          >
            {`+${number(reading.exertion)} п. п.`}
          </Readout>
        </dl>
      )}
    </section>
  );
}

function Organs({
  readings,
  chemistry,
}: {
  readings: OrganReadings;
  chemistry?: Chemistry | null;
}) {
  return (
    <div className="organ-map">
      {organIds.map((id) => {
        const organ = readings.primary?.[id];
        return (
          <section className={`organ-card ${id}`} key={id}>
            <h3>{organs[id]}</h3>
            {organ ? (
              <>
                <div
                  className={`organ-status${organ.failing ? ' organ-alert' : ''}`}
                >
                  <span>
                    {organ.failing ? 'Отказ органа' : 'Эффективность'}
                  </span>
                  <b>{percent(organ.efficiency)}</b>
                </div>
                {!!organ.damage && (
                  <span className="organ-alert">
                    Урон {number(organ.damage)}/{organ.maxDamage}
                  </span>
                )}
                {!!organ.robotic && (
                  <span className="scan-note">{organ.name}</span>
                )}
                {id === 'lungs' && !!readings.lungPunctures && (
                  <span className="organ-alert">
                    Проколы: {readings.lungPunctures}
                  </span>
                )}
              </>
            ) : (
              <span className="scan-note">Сигнал не найден</span>
            )}
            {id === 'liver' && chemistry && (
              <ChemistryList label="В крови" reagents={chemistry.blood} />
            )}
            {id === 'stomach' && chemistry && (
              <ChemistryList label="В желудке" reagents={chemistry.stomach} />
            )}
          </section>
        );
      })}
      <div className="body organ-body" aria-hidden="true">
        <div className="body-art" />
        {organIds.map((id) => {
          const organ = readings.primary?.[id];
          return (
            organ && (
              <span
                className={`organ-point${organ.damage || organ.failing ? ' marked' : ''}`}
                key={id}
                style={pointStyle(organPoints[id])}
              />
            )
          );
        })}
      </div>
      <section className="organ-card extras">
        <h3>Особенности тела</h3>
        <dl className="reagents">
          <Readout label="Хвост">{readings.tail || 'Нет'}</Readout>
          <Readout label="Крылья">{readings.wings || 'Нет'}</Readout>
        </dl>
      </section>
      <section className="organ-card implants">
        <h3>Чипы и импланты</h3>
        {readings.implants?.length ? (
          <dl className="reagents">
            {readings.implants.map((implant, index) => (
              <Readout key={implant.name + index} label={implant.name}>
                {implant.chip
                  ? 'Чип'
                  : implant.failing
                    ? 'Отказ'
                    : 'Установлен'}
              </Readout>
            ))}
          </dl>
        ) : (
          <span className="scan-note">Не обнаружены</span>
        )}
      </section>
      {chemistry && (
        <span className="scan-note chemical-time">
          Химический анализ · {chemistry.time}
        </span>
      )}
    </div>
  );
}

function ChemistryResults({ chemistry }: { chemistry?: Chemistry | null }) {
  return (
    <section className="chemistry-results" aria-label="Реагенты">
      <div className="organ-card">
        <ChemistryList label="В крови" reagents={chemistry?.blood} />
      </div>
      <div className="organ-card">
        <ChemistryList label="В желудке" reagents={chemistry?.stomach} />
      </div>
    </section>
  );
}

function ChemistryList({
  label,
  reagents,
}: {
  label: string;
  reagents?: Reagent[] | null;
}) {
  return (
    <>
      <h4>{label}</h4>
      {reagents?.length ? (
        <dl className="reagents">
          {reagents.map(({ name, amount, overdosed }, index) => (
            <div key={name + index}>
              <dt>
                {name}
                {overdosed && (
                  <span className="organ-alert"> · передозировка</span>
                )}
              </dt>
              <dd>{number(amount)} ед.</dd>
            </div>
          ))}
        </dl>
      ) : (
        <span className="scan-note">
          {reagents === undefined
            ? 'Требуется химический анализ'
            : reagents === null
              ? 'Нет сигнала'
              : 'Реагенты не обнаружены'}
        </span>
      )}
    </>
  );
}

function useLeaderLines(ref: RefObject<HTMLDivElement | null>) {
  useLayoutEffect(() => {
    const map = ref.current;
    if (!map) return;
    const body = map.querySelector('[data-body]');
    if (!body) return;
    const placeLines = () => {
      const origin = map.getBoundingClientRect();
      if (!origin.width) return;
      const x = origin.left + map.clientLeft;
      const y = origin.top + map.clientTop;
      for (const id of zoneIds) {
        const tile = map
          .querySelector(`[data-zone="${id}"]`)!
          .getBoundingClientRect();
        const target = map
          .querySelector(`[data-pin="${id}"]`)!
          .getBoundingClientRect();
        const line = map.querySelector(`[data-leader="${id}"] path`)!;
        const dot = map.querySelector(`[data-leader="${id}"] circle`)!;
        const tx = target.left + target.width / 2 - x;
        const ty = target.top + target.height / 2 - y;
        const midX = tile.left + tile.width / 2 - x;
        const midY = tile.top + tile.height / 2 - y;
        let route: string;
        if (id === 'head') {
          route = `M ${midX} ${tile.bottom - y} L ${tx} ${ty}`;
        } else if (id === 'chest') {
          const rail = body.getBoundingClientRect().right - x + 4;
          const end = tile.top - y;
          route = `M ${midX} ${end} V ${end - 5} H ${rail} V ${ty} H ${tx}`;
        } else {
          const start = (id.startsWith('r_') ? tile.right : tile.left) - x;
          route = `M ${start} ${midY} H ${start + (tx - start) * 0.38} L ${tx} ${ty}`;
        }
        line.setAttribute('d', route);
        dot.setAttribute('cx', String(tx));
        dot.setAttribute('cy', String(ty));
      }
    };
    placeLines();
    const observer = new ResizeObserver(placeLines);
    observer.observe(map);
    return () => observer.disconnect();
  }, [ref]);
}
