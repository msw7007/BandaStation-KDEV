import type { PointerEvent } from 'react';
import { useEffect, useMemo, useRef, useState } from 'react';
import { DmIcon, Icon } from 'tgui-core/components';

import { resolveAsset } from '../assets';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';
import '../styles/interfaces/CyberpunkSurgeryField.scss';

type Point = [number, number];
type Guide = {
  shape: keyof typeof guideInstructions;
  points: Point[];
  tolerance: number;
  directional: boolean;
};
type Tool = {
  key: string;
  ref: string;
  name: string;
  group: string;
  held: boolean;
  donor: boolean;
  icon: string;
  iconState: string;
};
type StowOption = {
  kind: 'tray' | 'bag' | 'belt';
  ref: string;
  name: string;
};
type Vitals = {
  source: string;
  state: number;
  health: number;
  maxHealth: number;
  oxygen: number;
  pressure: number;
  blood: number | null;
  bleedRate: number;
  bruteLoss: number;
  fireLoss: number;
  toxLoss: number;
  oxyLoss: number;
};
type OperationPath = {
  id: string;
  label: string;
  site: string;
  anchor: Point;
  guide: Guide;
};

type PlottedPath = OperationPath & {
  points: Point[];
  scale: number;
  offset: Point;
};

type Bounds = { x: number; y: number; width: number; height: number };

type InjuredArea = {
  zoneId: string;
  label: string;
  anchor: Point;
  bleeding: boolean;
  wounds: { id: string; name: string; severity: string }[];
};

type SurgeryData = {
  observation?: false;
  patient: string;
  zone: string;
  zoneId: string;
  anchor: Point;
  steps: { id: string; label: string }[];
  paths?: OperationPath[];
  surgerySkill: number;
  surgeryErrorMultiplier?: number;
  revision: number;
  busy: boolean;
  feedback: string | null;
  accuracy: number | null;
  penalty: number | null;
  skinCut: boolean;
  skinOpen: boolean;
  clamped: boolean;
  injuries: InjuredArea[];
  vitals: Vitals | null;
  tools: Tool[];
  activeTool: string | null;
  activeToolRef: string | null;
  stowOptions: StowOption[];
  canDropTool: boolean;
};

type ObservationData = {
  observation: true;
  patient: string;
  areas: {
    zoneId: string;
    label: string;
    anchor: Point;
    states: string[];
  }[];
  injuries: InjuredArea[];
  vitals: Vitals | null;
};
const fieldSize = 1000;
const maxPoints = 128;
const emptyPaths: OperationPath[] = [];
const patientStates = [
  'В сознании',
  'Критическое',
  'Без сознания',
  'Тяжёлое критическое',
  'Мёртв',
];
const guideInstructions = {
  line: 'Проведите вдоль линии разреза.',
  spread: 'Проведите от одного края до другого.',
  loop: 'Обведите и замкните контур.',
  saw: 'Ведите по зигзагу от края до края.',
  drill: 'Начните у сплошной точки и ведите по спирали к центру.',
  seal: 'Пройдите по шву короткими поперечными движениями.',
  set: 'Проведите через центральную метку, совмещая края.',
  brace: 'Обведите зону фиксации дугой.',
  insert: 'От сплошной точки ведите к центру, чтобы установить предмет.',
  extract: 'Начните в центре и потяните к полому кольцу.',
  tighten: 'От сплошной точки двигайтесь по часовой стрелке.',
  loosen: 'От сплошной точки двигайтесь против часовой стрелки.',
  connect: 'Соедините две отмеченные точки.',
  tune: 'Последовательно пройдите контакты по линии.',
  sweep: 'Пройдите по зоне плавными проходами.',
  drain: 'От сплошной точки ведите наружу к полому кольцу.',
  shock: 'Пройдите по контуру разряда между метками.',
  press: 'Проведите через нижнюю точку на контуре компрессии.',
};
// Hit areas match the medical scanner art in the 1000 by 1000 field.
const arm = '561,194 598,211 626,259 656,343 714,463 730,511 699,554 668,520 624,451 593,381 558,292';
const leg = '500,485 578,465 603,518 592,660 605,750 581,863 602,913 601,952 539,952 525,908 525,827 509,772 514,659';
const anatomyZones = [
  { id: 'head', area: '451,63 550,62 551,150 566,195 434,195 449,149' },
  { id: 'chest', area: '432,194 568,194 568,296 584,434 578,496 500,512 422,496 416,434 432,296' },
  { id: 'r_arm', area: arm, mirror: true },
  { id: 'l_arm', area: arm },
  { id: 'r_leg', area: leg, mirror: true },
  { id: 'l_leg', area: leg },
];
const inventoryTabs = [
  { id: 'tools', label: 'Инструменты' },
  { id: 'organs', label: 'Органы и импланты' },
] as const;
type InventoryTab = (typeof inventoryTabs)[number]['id'];

const stowLabels = { tray: 'В лоток', bag: 'В сумку', belt: 'На пояс' };

function nextStep(data: SurgeryData) {
  if (data.clamped) {
    return 'Выберите нужный этап. Чтобы закрыть разрез, возьмите каутер и выберите «Прижечь разрез кожи».';
  }
  if (data.skinOpen) {
    return 'Возьмите гемостат, чтобы зажать сосуды.';
  }
  if (data.skinCut) {
    return 'Возьмите ретрактор, чтобы развести края разреза.';
  }
  return 'Выберите инструмент для нужного этапа.';
}

function pathPoints(points: Point[]) {
  return points.map(([x, y]) => x + ',' + y).join(' ');
}

function readPoint(event: PointerEvent<HTMLDivElement>): Point {
  const bounds = event.currentTarget.getBoundingClientRect();
  const fieldCoordinate = (offset: number, dimension: number) =>
    Math.min(
      fieldSize,
      Math.max(0, Math.round((offset * fieldSize) / dimension)),
    );
  return [
    fieldCoordinate(event.clientX - bounds.left, bounds.width),
    fieldCoordinate(event.clientY - bounds.top, bounds.height),
  ];
}

function pathBounds(path: OperationPath): Bounds {
  const x = path.guide.points.map(([pointX]) => pointX);
  const y = path.guide.points.map(([, pointY]) => pointY);
  // Reserve room for the hit area, corridor and endpoint markers.
  const pad = Math.max(19, path.guide.tolerance + 7);
  return {
    x: Math.min(...x) - pad,
    y: Math.min(...y) - pad,
    width: Math.max(...x) - Math.min(...x) + 2 * pad,
    height: Math.max(...y) - Math.min(...y) + 2 * pad,
  };
}

function plotPath(path: OperationPath, bounds: Bounds, x: number, y: number, scale = 1): PlottedPath {
  const offset: Point = [x - bounds.x * scale, y - bounds.y * scale];
  return {
    ...path,
    offset,
    scale,
    points: path.guide.points.map(([px, py]) => [px * scale + offset[0], py * scale + offset[1]]),
  };
}

function layoutPaths(paths: OperationPath[]) {
  const entries = paths.map((path) => ({ path, bounds: pathBounds(path) }));
  const occupied: Bounds[] = [];
  const plotted: PlottedPath[] = [];
  const margin = 12;
  for (const { path, bounds } of entries) {
    const { width, height } = bounds;
    const maxX = fieldSize - width - margin;
    const maxY = fieldSize - height - margin;
    const limitX = (value: number) => Math.min(maxX, Math.max(margin, value));
    const limitY = (value: number) => Math.min(maxY, Math.max(margin, value));
    const idealX = limitX(bounds.x);
    const idealY = limitY(bounds.y);
    const xs = new Set([idealX, margin, maxX]);
    const ys = new Set([idealY, margin, maxY]);
    for (const used of occupied) {
      xs.add(limitX(used.x - width));
      xs.add(limitX(used.x + used.width));
      ys.add(limitY(used.y - height));
      ys.add(limitY(used.y + used.height));
    }
    let position: Point | undefined;
    let nearest = Infinity;
    for (const x of xs) {
      for (const y of ys) {
        const distance = (x - idealX) ** 2 + (y - idealY) ** 2;
        if (
          distance >= nearest ||
          occupied.some((used) =>
            x < used.x + used.width && x + width > used.x &&
            y < used.y + used.height && y + height > used.y,
          )
        ) {
          continue;
        }
        nearest = distance;
        position = [x, y];
      }
    }
    if (!position) {
      // A dense catalogue still needs one independent hit area per step.
      const columns = Math.ceil(Math.sqrt(entries.length));
      const rows = Math.ceil(entries.length / columns);
      const cellWidth = (fieldSize - 2 * margin) / columns;
      const cellHeight = (fieldSize - 2 * margin) / rows;
      const ordered = [...entries].sort((a, b) =>
        a.path.anchor[1] - b.path.anchor[1] || a.path.anchor[0] - b.path.anchor[0],
      );
      return ordered.map(({ path, bounds }, index) => {
        const scale = Math.min(1, (cellWidth - margin) / bounds.width, (cellHeight - margin) / bounds.height);
        return plotPath(
          path, bounds,
          margin + (index % columns) * cellWidth + (cellWidth - bounds.width * scale) / 2,
          margin + Math.floor(index / columns) * cellHeight + (cellHeight - bounds.height * scale) / 2,
          scale,
        );
      });
    }
    occupied.push({ x: position[0], y: position[1], width, height });
    plotted.push(plotPath(path, bounds, position[0], position[1]));
  }
  return plotted;
}

function Track(props: { path: PlottedPath; highlighted: boolean; interactive: boolean }) {
  const { path, highlighted, interactive } = props;
  const { guide, points, scale } = path;
  const polyline = pathPoints(points);
  const [startX, startY] = points[0];
  const [endX, endY] = points[points.length - 1];
  const corridor = guide.tolerance * 2 * scale;
  return (
    <g className="CyberpunkSurgeryField__guide" data-highlighted={highlighted}>
      {highlighted && (
        <line x1={path.anchor[0]} y1={path.anchor[1]} x2={startX} y2={startY} className="CyberpunkSurgeryField__siteLink" />
      )}
      <polyline className="CyberpunkSurgeryField__corridor" points={polyline} strokeWidth={corridor} />
      <polyline className="CyberpunkSurgeryField__centerline" points={polyline} strokeWidth={3 * scale} />
      <circle cx={startX} cy={startY} r={8 * scale} />
      {guide.shape !== 'loop' && (
        <circle
          className={guide.directional ? 'CyberpunkSurgeryField__guideEnd' : undefined}
          cx={endX}
          cy={endY}
          r={8 * scale}
        />
      )}
      {interactive && (
        <polyline
          className="CyberpunkSurgeryField__hitArea"
          data-surgery-path={path.id}
          points={polyline}
          strokeWidth={Math.max(28, guide.tolerance * 2 + 8) * scale}
        />
      )}
    </g>
  );
}

function OperatingField(props: {
  data: SurgeryData;
  paths: OperationPath[];
  hoverId: string | null;
  injuredZone: string | null;
  onHover: (id: string | null) => void;
  onSelectZone: (zone: string) => void;
  onSubmit: (id: string, points: Point[]) => void;
}) {
  const { data, paths, hoverId, injuredZone, onHover, onSelectZone, onSubmit } = props;
  const { busy, revision, zoneId } = data;
  // Packing is purely visual. Translate the gesture back to the server's canonical path.
  const plotted = useMemo(() => layoutPaths(paths), [paths]);
  const trace = useRef<SVGPolylineElement>(null);
  const stroke = useRef<Point[]>([]);
  const drawing = useRef<PlottedPath | null>(null);
  const sent = useRef(false);
  const [drawingId, setDrawingId] = useState<string | null>(null);
  const highlighted = plotted.find((path) => path.id === (drawingId || hoverId));

  function paintTrace() {
    trace.current?.setAttribute('points', pathPoints(stroke.current));
  }

  function stopStroke() {
    drawing.current = null;
    stroke.current = [];
    setDrawingId(null);
    paintTrace();
  }

  useEffect(() => {
    sent.current = false;
    stopStroke();
  }, [revision, busy]);

  function handlePointerDown(event: PointerEvent<HTMLDivElement>) {
    if (busy || sent.current) {
      return;
    }
    if (event.button === 2) {
      const area = (event.target as Element).closest('[data-surgery-zone]');
      const zone = area?.getAttribute('data-surgery-zone');
      if (zone) {
        stopStroke();
        onHover(null);
        onSelectZone(zone);
      }
      return;
    }
    if (event.button !== 0) {
      return;
    }
    const point = readPoint(event);
    const active = drawing.current;
    if (active) {
      stroke.current.push(point);
      const [x, y] = active.offset;
      const canonical = stroke.current.map(([px, py]): Point => [
        Math.round((px - x) / active.scale),
        Math.round((py - y) / active.scale),
      ]);
      sent.current = true;
      drawing.current = null;
      setDrawingId(null);
      paintTrace();
      onSubmit(active.id, canonical);
      return;
    }
    const id = (event.target as Element).getAttribute('data-surgery-path');
    const path = plotted.find((item) => item.id === id);
    if (!path) {
      return;
    }
    event.currentTarget.focus();
    stroke.current = [point];
    drawing.current = path;
    setDrawingId(path.id);
    onHover(path.id);
    paintTrace();
  }

  function handlePointerMove(event: PointerEvent<HTMLDivElement>) {
    if (!drawing.current) {
      onHover((event.target as Element).getAttribute('data-surgery-path'));
      return;
    }
    const point = readPoint(event);
    const points = stroke.current;
    const [x, y] = points[points.length - 1];
    if ((point[0] - x) ** 2 + (point[1] - y) ** 2 < 9) {
      return;
    }
    if (points.length >= maxPoints - 1) {
      stroke.current = points.filter(
        (_point, index) => index % 2 === 0 || index === points.length - 1,
      );
    }
    stroke.current.push(point);
    paintTrace();
  }

  return (
    <div className="CyberpunkSurgeryField__surface" data-instructions>
      <div
        aria-label="Операционное поле"
        className="CyberpunkSurgeryField__field"
        onContextMenu={(event) => event.preventDefault()}
        onKeyDown={(event) => {
          if (event.key === 'Escape' && drawing.current) {
            event.stopPropagation();
            stopStroke();
          }
        }}
        onPointerCancel={stopStroke}
        onPointerDown={handlePointerDown}
        onPointerLeave={() => {
          if (drawing.current) {
            stopStroke();
          }
          onHover(null);
        }}
        onPointerMove={handlePointerMove}
        tabIndex={0}
      >
        <img
          alt=""
          className="CyberpunkSurgeryField__anatomy"
          draggable={false}
          src={resolveAsset('cp13_medical_body.webp')}
        />
        <svg
          aria-hidden="true"
          className="CyberpunkSurgeryField__overlay"
          viewBox={'0 0 ' + fieldSize + ' ' + fieldSize}
        >
          {anatomyZones.map(({ id, area, mirror }) => (
            <polygon
              className="CyberpunkSurgeryField__zone"
              data-active={id === zoneId}
              data-surgery-zone={id}
              key={id}
              points={area}
              transform={mirror ? 'translate(1000 0) scale(-1 1)' : undefined}
            />
          ))}
          <InjuryMarkers areas={data.injuries} highlightedZone={injuredZone} />
          {plotted.map((path) => (
            <Track key={path.id} path={path} highlighted={highlighted?.id === path.id} interactive={!busy && !drawingId} />
          ))}
          {!!plotted.length && (
            <polyline className="CyberpunkSurgeryField__trace" ref={trace} />
          )}
        </svg>
      </div>
      <div className="CyberpunkSurgeryField__instruction">
        {busy
          ? 'Дождитесь завершения действия.'
          : drawingId
            ? 'Ведите по траектории. ЛКМ — поднять инструмент, Esc — отменить.'
            : highlighted
              ? guideInstructions[highlighted.guide.shape]
              : plotted.length
                ? 'ЛКМ у начала траектории — начать жест. ПКМ — выбрать часть тела.'
                : nextStep(data)}
      </div>
    </div>
  );
}

function VitalBar(props: { label: string; value: string; percent?: number }) {
  const { label, value, percent } = props;

  return (
    <div className="CyberpunkSurgeryField__vital">
      {percent != null && (
        <span
          aria-hidden="true"
          className="CyberpunkSurgeryField__vitalFill"
          style={{ width: Math.min(100, Math.max(0, percent)) + '%' }}
        />
      )}
      <dt>{label}</dt>
      <dd>{value}</dd>
    </div>
  );
}

function VitalsPanel({ vitals }: { vitals: Vitals }) {
  const { source, state, health, maxHealth, oxygen, pressure, blood, bleedRate, bruteLoss, fireLoss, toxLoss, oxyLoss } = vitals;

  return (
    <>
      <p>{source}</p>
      <dl className="CyberpunkSurgeryField__vitals">
        <VitalBar label="Состояние" value={patientStates[state] || '—'} />
        <VitalBar
          label="Здоровье"
          percent={maxHealth > 0 ? (health / maxHealth) * 100 : undefined}
          value={maxHealth > 0 ? health + '/' + maxHealth : String(health)}
        />
        <VitalBar label="Оксигенация" percent={oxygen} value={oxygen + '%'} />
        <VitalBar label="Давление" percent={pressure} value={pressure + '%'} />
        <VitalBar
          label="Объём крови"
          percent={blood ?? undefined}
          value={blood == null ? '—' : blood + '%'}
        />
        {bleedRate > 0 && (
          <VitalBar label="Потеря крови" value={bleedRate + ' ед./с'} />
        )}
      </dl>
      <dl aria-label="Урон" className="CyberpunkSurgeryField__vitals">
        <VitalBar label="Ушибы" value={String(bruteLoss)} />
        <VitalBar label="Ожоги" value={String(fireLoss)} />
        <VitalBar label="Токсины" value={String(toxLoss)} />
        <VitalBar label="Кислородный урон" value={String(oxyLoss)} />
      </dl>
    </>
  );
}

function InjuryMarkers(props: {
  areas: InjuredArea[] | undefined;
  highlightedZone: string | null;
}) {
  return props.areas?.map(({ zoneId, anchor, bleeding }) => (
    <path
      className="CyberpunkSurgeryField__injuryMarker"
      d="M0 -10 L10 0 L0 10 L-10 0 Z"
      data-bleeding={bleeding}
      data-highlighted={zoneId === props.highlightedZone}
      key={zoneId}
      transform={`translate(${anchor[0] + 30} ${anchor[1] + 14})`}
    />
  ));
}

function PatientInjuries(props: {
  areas: InjuredArea[] | undefined;
  highlightedZone: string | null;
  onHighlight: (zoneId: string | null) => void;
}) {
  const { areas, highlightedZone, onHighlight } = props;
  return (
    <CyberPanel title="Раны и кровотечение">
      {areas?.length ? (
        <ul className="CyberpunkSurgeryField__steps">
          {areas.map(({ zoneId, label, bleeding, wounds }) => (
            <li
              data-highlighted={zoneId === highlightedZone}
              key={zoneId}
              onBlur={() => onHighlight(null)}
              onFocus={() => onHighlight(zoneId)}
              onPointerEnter={() => onHighlight(zoneId)}
              onPointerLeave={() => onHighlight(null)}
              tabIndex={0}
            >
              <strong>{label}</strong>
              {bleeding && <em className="CyberpunkSurgeryField__bleeding">Кровотечение</em>}
              {wounds.map(({ id, name, severity }) => (
                <span key={id}>{name} · {severity}</span>
              ))}
            </li>
          ))}
        </ul>
      ) : (
        <p>Раны не обнаружены.</p>
      )}
    </CyberPanel>
  );
}

function PatientDiagnostics(props: {
  vitals: Vitals | null;
  injuries: InjuredArea[] | undefined;
  highlightedZone: string | null;
  onHighlight: (zoneId: string | null) => void;
}) {
  const { vitals, injuries, highlightedZone, onHighlight } = props;
  if (!vitals) {
    return null;
  }

  return (
    <aside className="CyberpunkSurgeryField__sidebar CyberpunkSurgeryField__diagnostics">
      <CyberPanel title="Показания">
        <VitalsPanel vitals={vitals} />
      </CyberPanel>
      <PatientInjuries areas={injuries} highlightedZone={highlightedZone} onHighlight={onHighlight} />
    </aside>
  );
}

function SurgeryObservation({ data }: { data: ObservationData }) {
  const [hoveredZone, setHoveredZone] = useState<string | null>(null);
  const [injuredZone, setInjuredZone] = useState<string | null>(null);

  return (
    <Window title="Осмотр пациента" width={910} height={680}>
      <Window.Content className="CyberpunkSurgeryField__window" fitted scrollable>
        <main className="CyberpunkPanel StyleGuide CyberpunkSurgeryField">
          <header className="StyleGuide__header CyberpunkSurgeryField__header">
            <div className="CharacterSetup__brand">
              <Icon name="heart-pulse" />
              <b>{data.patient}</b>
            </div>
          </header>
          <div className="CyberpunkSurgeryField__layout" data-diagnostics={!!data.vitals}>
            <PatientDiagnostics
              vitals={data.vitals}
              injuries={data.injuries}
              highlightedZone={injuredZone}
              onHighlight={setInjuredZone}
            />
            <div className="CyberpunkSurgeryField__surface">
              <div aria-label="Схема тела" className="CyberpunkSurgeryField__field">
                <img
                  alt=""
                  className="CyberpunkSurgeryField__anatomy"
                  draggable={false}
                  src={resolveAsset('cp13_medical_body.webp')}
                />
                <svg
                  aria-hidden="true"
                  className="CyberpunkSurgeryField__overlay"
                  viewBox={'0 0 ' + fieldSize + ' ' + fieldSize}
                >
                  {data.areas.map(({ zoneId, anchor }) => (
                    <circle
                      className="CyberpunkSurgeryField__observationMarker"
                      cx={anchor[0]}
                      cy={anchor[1]}
                      data-highlighted={zoneId === hoveredZone}
                      key={zoneId}
                      r={12}
                    />
                  ))}
                  <InjuryMarkers areas={data.injuries} highlightedZone={injuredZone} />
                </svg>
              </div>
            </div>
            <aside className="CyberpunkSurgeryField__sidebar CyberpunkSurgeryField__actions">
              <CyberPanel title="Открытые разрезы">
                {data.areas.length ? (
                  <ul className="CyberpunkSurgeryField__steps">
                    {data.areas.map(({ zoneId, label, states }) => (
                      <li
                        data-highlighted={zoneId === hoveredZone}
                        key={zoneId}
                        onBlur={() => setHoveredZone(null)}
                        onFocus={() => setHoveredZone(zoneId)}
                        onPointerEnter={() => setHoveredZone(zoneId)}
                        onPointerLeave={() => setHoveredZone(null)}
                        tabIndex={0}
                      >
                        <strong>{label}</strong>
                        <span>{states.join(' · ')}</span>
                      </li>
                    ))}
                  </ul>
                ) : (
                  <p>Открытых разрезов не видно.</p>
                )}
              </CyberPanel>
            </aside>
          </div>
        </main>
      </Window.Content>
    </Window>
  );
}

function ToolStrip(props: {
  tools: Tool[];
  tab: InventoryTab;
  busy: boolean;
  onTake: (ref: string) => void;
}) {
  const { tools, tab, busy, onTake } = props;
  const showingOrgans = tab === 'organs';
  const strip = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const element = strip.current;
    if (!element) {
      return;
    }
    function onWheel(event: WheelEvent) {
      if (
        !element ||
        event.ctrlKey ||
        event.shiftKey ||
        Math.abs(event.deltaX) >= Math.abs(event.deltaY)
      ) {
        return;
      }
      const previous = element.scrollLeft;
      const scale =
        event.deltaMode === WheelEvent.DOM_DELTA_LINE
          ? 16
          : event.deltaMode === WheelEvent.DOM_DELTA_PAGE
            ? element.clientWidth
            : 1;
      element.scrollLeft += event.deltaY * scale;
      if (element.scrollLeft !== previous) {
        event.preventDefault();
      }
    }
    element.addEventListener('wheel', onWheel, { passive: false });
    return () => element.removeEventListener('wheel', onWheel);
  }, []);

  return (
    <div
      aria-label={showingOrgans ? 'Доступные органы' : 'Доступные инструменты'}
      className="CyberpunkSurgeryField__toolStrip"
      ref={strip}
      role="group"
      tabIndex={0}
    >
      {tools.length ? (
        tools.map((tool) => (
          <button
            aria-label={tool.name + ' · ' + tool.group}
            aria-pressed={!!tool.held}
            className={'CyberpunkSurgeryField__toolCard StyleGuide__cutButton ' +
              (tool.held ? 'StyleGuide__cutButton--cyan-light' : 'StyleGuide__cutButton--cyan-dark')}
            disabled={!!busy}
            key={tool.key}
            onClick={() => onTake(tool.ref)}
            title={tool.name + ' · ' + tool.group}
            type="button"
          >
            <span className="CyberpunkSurgeryField__toolSource">{tool.group}</span>
            <span aria-hidden="true" className="CyberpunkSurgeryField__toolIcon">
              <DmIcon
                fallback={<Icon name={tool.donor ? 'heart-pulse' : 'wrench'} />}
                icon={tool.icon}
                icon_state={tool.iconState}
              />
            </span>
            <span className="CyberpunkSurgeryField__toolName">{tool.name}</span>
          </button>
        ))
      ) : (
        <p>{showingOrgans ? 'Доступных органов нет.' : 'Доступных инструментов нет.'}</p>
      )}
    </div>
  );
}

export function CyberpunkSurgeryField() {
  const { act, data } = useBackend<SurgeryData | ObservationData>();
  const [hoverId, setHoverId] = useState<string | null>(null);
  const [injuredZone, setInjuredZone] = useState<string | null>(null);
  const [inventoryTab, setInventoryTab] = useState<InventoryTab>('tools');
  if (data.observation) {
    return <SurgeryObservation data={data} />;
  }
  const paths = data.paths ?? emptyPaths;
  const {
    accuracy,
    activeTool,
    activeToolRef,
    busy,
    canDropTool,
    clamped,
    feedback,
    patient,
    penalty,
    revision,
    skinCut,
    skinOpen,
    stowOptions = [],
    tools = [],
    vitals,
    zone,
  } = data;

  return (
    <Window title="Операционное поле" width={910} height={780}>
      <Window.Content className="CyberpunkSurgeryField__window" fitted scrollable>
        <main className="CyberpunkPanel StyleGuide CyberpunkSurgeryField" data-operating>
          <header className="StyleGuide__header CyberpunkSurgeryField__header">
            <div className="CharacterSetup__brand">
              <Icon name="heart-pulse" />
              <div>
                <b>{patient}</b>
                <span>{zone}</span>
              </div>
            </div>
            <span className="CyberpunkSurgeryField__skinStatus">
              {clamped
                ? 'Сосуды пережаты'
                : skinOpen
                  ? 'Края разведены'
                  : skinCut
                    ? 'Сделан разрез'
                    : 'Кожа не вскрыта'}
            </span>
          </header>
          {data.anchor && (
            <div className="CyberpunkSurgeryField__layout" data-diagnostics={!!vitals}>
              <PatientDiagnostics
                vitals={vitals}
                injuries={data.injuries}
                highlightedZone={injuredZone}
                onHighlight={setInjuredZone}
              />
              <OperatingField
                data={data}
                paths={paths}
                hoverId={hoverId}
                injuredZone={injuredZone}
                onHover={setHoverId}
                onSelectZone={(zone) => act('select_zone', { zone })}
                onSubmit={(step, points) => act('submit', { step, revision, points })}
              />
              <aside className="CyberpunkSurgeryField__sidebar CyberpunkSurgeryField__actions CyberpunkSurgeryField__actions--operating">
                <CyberPanel
                  title="Этапы операции"
                  scrollable
                  subtitle={
                    (activeTool || 'Возьмите инструмент') +
                    ' · Хирургия ' + data.surgerySkill + '/5' +
                    (data.surgeryErrorMultiplier != null ? ' · Ошибка ×' + data.surgeryErrorMultiplier : '')
                  }
                >
                  {paths.length ? (
                    <ul className="CyberpunkSurgeryField__steps">
                      {paths.map((path) => (
                        <li
                          data-highlighted={path.id === hoverId}
                          key={path.id}
                          onBlur={() => setHoverId(null)}
                          onFocus={() => setHoverId(path.id)}
                          onPointerEnter={() => setHoverId(path.id)}
                          onPointerLeave={() => setHoverId(null)}
                          tabIndex={0}
                        >
                          <strong>{path.label}</strong>
                          <span>{path.site}</span>
                        </li>
                      ))}
                    </ul>
                  ) : (
                    <p>С этим инструментом этапов нет.</p>
                  )}
                </CyberPanel>
                <CyberPanel title="Результат" scrollable>
                  <div aria-live="polite">
                    {feedback && <strong>{feedback}</strong>}
                    {accuracy != null && (
                      <p>Точность {accuracy}% · Риск провала от жеста {penalty}%</p>
                    )}
                  </div>
                </CyberPanel>
              </aside>
            </div>
          )}
          <CyberPanel
            className="CyberpunkSurgeryField__tools"
            title={
              <div aria-label="Вкладки операционного инвентаря" className="StyleGuide__textSwitch CyberpunkSurgeryField__inventoryTabs" role="group">
                {inventoryTabs.map(({ id, label }) => (
                  <button
                    aria-pressed={inventoryTab === id}
                    className={inventoryTab === id ? 'active' : undefined}
                    key={id}
                    onClick={() => setInventoryTab(id)}
                    type="button"
                  >
                    <span>{label}</span>
                  </button>
                ))}
              </div>
            }
            buttons={!!canDropTool && (
              <div aria-label="Убрать активный инструмент" className="CyberpunkSurgeryField__toolActions" role="group">
                {stowOptions.map(({ kind, ref, name }) => (
                  <button
                    className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                    disabled={!!busy}
                    key={kind}
                    onClick={() => act('stow', { kind, ref, tool: activeToolRef })}
                    title={name}
                    type="button"
                  >
                    {stowLabels[kind]}
                  </button>
                ))}
                <button
                  className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
                  disabled={!!busy}
                  onClick={() => act('drop')}
                  type="button"
                >
                  На пол
                </button>
              </div>
            )}
          >
            <ToolStrip
              busy={busy}
              key={inventoryTab}
              onTake={(ref) => act('take', { ref })}
              tab={inventoryTab}
              tools={tools.filter((tool) => (tool.donor ? 'organs' : 'tools') === inventoryTab)}
            />
          </CyberPanel>
        </main>
      </Window.Content>
    </Window>
  );
}
