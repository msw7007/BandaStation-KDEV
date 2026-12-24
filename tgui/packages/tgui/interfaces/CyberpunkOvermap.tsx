import { useEffect, useRef, useState } from 'react';
import { Icon } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

import './CyberpunkOvermap.scss';

type Point = { x: number; y: number };
type Tile = { dx: number; dy: number };
type Mark = Tile & { name: string; symbol: string };
type Cell = Point & {
  name: string;
  roads: number;
  trails: number;
  hub: BooleanLike;
  height: number;
  city: BooleanLike;
  mine: BooleanLike;
  relief?: string;
  biome: 'low' | 'high' | 'plateau' | 'sea' | 'coast';
};
type Data = {
  cells: Cell[];
  side: number;
  span: number;
  position?: Point & Tile;
  transport: string;
  marks: Record<string, Mark[]>;
  heights: number[];
  tiers: number[];
  cliffs: [number, number][];
  ramps: [number, number][];
  symbols: Record<string, string>;
};

const coordinates = ({ x, y }: Point) => `${x},${y}`;
const tileLabel = ({ dx, dy }: Tile) => `Тайл ${dx + 1}, ${dy + 1}`;
function fixedLandmark(cell: Cell) {
  if (cell.city) return 'city';
  if (cell.mine) return 'mine';
  if (cell.hub) return 'hub';
  return undefined;
}

// Each half-segment starts at the centre, keeping dashes aligned at sector edges.
const exits = [
  [1, 'С', 'V0'],
  [2, 'Ю', 'V40'],
  [4, 'В', 'H40'],
  [8, 'З', 'H0'],
] as const;

const routes = [
  ['trails', 'Грунтовка'],
  ['roads', 'Трасса'],
] as const;

function RouteLines(props: Pick<Cell, 'roads' | 'trails'> & { sample?: boolean }) {
  return (
    <svg
      aria-hidden="true"
      viewBox={props.sample ? '0 14 40 12' : '0 0 40 40'}
      preserveAspectRatio="none"
    >
      {routes.map(([kind]) => {
        const mask = props[kind];
        if (!mask) return null;
        const path = exits
          .filter(([bit]) => mask & bit)
          .map(([, , command]) => `M20 20${command}`)
          .join(' ');
        return (
          <g key={kind} className={`Overmap__${kind}`}>
            <path d={path} />
            <path d={path} />
          </g>
        );
      })}
    </svg>
  );
}

const terrain = {
  low: 'Низина',
  high: 'Высоты',
  plateau: 'Плато',
  sea: 'Открытое море',
  coast: 'Побережье',
};

// Interpolate every 160 m from the sandy shore through the steppe to bare rock.
const elevationsPalette = [
  [181, 154, 103],
  [116, 113, 70],
  [134, 128, 82],
  [162, 123, 80],
  [166, 119, 76],
  [153, 101, 78],
  [136, 98, 81],
  [130, 117, 108],
  [156, 153, 146],
  [194, 190, 174],
  [225, 222, 205],
];

// Most of the visible shelf is less than 200 m deep.
const seaPalette = [
  [50, 133, 131],
  [30, 99, 106],
  [16, 71, 84],
  [11, 48, 65],
  [8, 32, 49],
];

function Relief(
  props: Pick<Data, 'heights' | 'cliffs' | 'ramps'> & { samples: number },
) {
  const { heights, samples, cliffs, ramps } = props;
  const canvasRef = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    const ctx = canvas?.getContext('2d');
    if (!canvas || !ctx || heights.length !== samples * samples) {
      return;
    }

    const size = canvas.width;
    const image = ctx.createImageData(size, size);
    const last = samples - 1;
    const pitch = samples / size;
    const shoreColor = [164, 211, 199];

    function sample(x: number, y: number) {
      const col = Math.min(last - 1, Math.max(0, Math.floor(x)));
      const row = Math.min(last - 1, Math.max(0, Math.floor(y)));
      const fx = Math.min(1, Math.max(0, x - col));
      const fy = Math.min(1, Math.max(0, y - row));
      const upper = heights[row * samples + col];
      const lower = heights[(row + 1) * samples + col];
      const first = upper + (heights[row * samples + col + 1] - upper) * fx;
      const second =
        lower + (heights[(row + 1) * samples + col + 1] - lower) * fx;
      return first + (second - first) * fy;
    }

    for (let y = 0; y < size; y++) {
      for (let x = 0; x < size; x++) {
        const sx = x * pitch - 0.5;
        const sy = y * pitch - 0.5;
        const elevation = sample(sx, sy);
        const east = sample(sx + pitch, sy);
        const south = sample(sx, sy + pitch);
        const wet = elevation < 0;
        const coastline = wet !== east < 0 || wet !== south < 0;
        const palette = wet ? seaPalette : elevationsPalette;
        const scale = Math.max(
          0,
          Math.min(
            palette.length - 1.001,
            wet ? -elevation / 60 : elevation / 160,
          ),
        );
        const band = Math.floor(scale);
        const fraction = scale - band;
        const low = palette[band];
        const high = palette[band + 1];
        const contour =
          Math.floor(elevation / 100) !== Math.floor(east / 100) ||
          Math.floor(elevation / 100) !== Math.floor(south / 100);
        const major =
          Math.floor(elevation / 400) !== Math.floor(east / 400) ||
          Math.floor(elevation / 400) !== Math.floor(south / 400);
        // Light from the north-west keeps ridges convex and their lee in shadow.
        const slope = Math.max(
          -22,
          Math.min(25, (east + south - 2 * elevation) * 2.8),
        );
        const offset = (y * size + x) * 4;
        const noise = Math.imul(offset, 0x9e3779b1);
        const grain = (((noise >>> 16) ^ noise) & 15) * 0.33 - 2.5;
        const shading = wet
          ? contour
            ? 0.9
            : 1
          : major
            ? 0.66
            : contour
              ? 0.83
              : 1;
        for (let channel = 0; channel < 3; channel++) {
          const base = low[channel] + (high[channel] - low[channel]) * fraction;
          image.data[offset + channel] = coastline
            ? shoreColor[channel]
            : (base + (wet ? 0 : slope)) * shading + grain;
        }
        image.data[offset + 3] = 255;
      }
    }
    ctx.putImageData(image, 0, 0);
    // Each face belongs to its upper tile. The engine's direction bits are N,S,E,W.
    const step = size / samples;
    for (const [edges, color, width] of [
      [cliffs, '#201c2baf', 1.6],
      [ramps, '#ffcb57', 2.3],
    ] as const) {
      ctx.beginPath();
      for (const [i, mask] of edges) {
        const x = (i % samples) * step;
        const y = Math.floor(i / samples) * step;
        for (const side of [1, 2, 4, 8]) {
          if (!(mask & side)) continue;
          const left = x + (side === 4 ? step : 0);
          const top = y + (side === 2 ? step : 0);
          ctx.moveTo(left, top);
          ctx.lineTo(left + (side < 4 ? step : 0), top + (side < 4 ? 0 : step));
        }
      }
      if (edges === ramps) {
        // Keep the yellow approach legible across the lightest ridgelines.
        ctx.strokeStyle = '#38281f99';
        ctx.lineWidth = width + 1.6;
        ctx.stroke();
      }
      ctx.strokeStyle = color;
      ctx.lineWidth = width;
      ctx.stroke();
    }
  }, [heights, samples, cliffs, ramps]);

  return (
    <canvas
      ref={canvasRef}
      aria-hidden="true"
      width={540}
      height={540}
      style={{ display: 'block', width: '100%', height: '100%' }}
    />
  );
}

export function CyberpunkOvermap() {
  const { data } = useBackend<Data>();
  const { cells, side, span, position, transport, marks, heights, symbols } = data;
  const [selected, select] = useState<string>();
  if (!cells?.length || !heights || !position) return null;
  const current = coordinates(position);
  const here = cells.find((cell) => coordinates(cell) === current);
  const focus = cells.find((cell) => coordinates(cell) === selected) || here;
  if (!here || !focus) return null;
  const key = coordinates(focus);
  const samples = side * span;
  const sector = cells.indexOf(here);
  const localIndex = (x: number, y: number) =>
    (Math.floor(sector / side) * span + span - 1 - y) * samples +
    (sector % side) * span + x;
  const standing = localIndex(position.dx, position.dy);
  const altitude = data.tiers[standing];
  return (
    <Window width={850} height={680}>
      <Window.Content
        fitted
        className="CyberpunkPanel StyleGuide CyberNet Overmap"
      >
        <NetworkHeader
          icon="map-marked-alt"
          title="Пустоши"
          subtitle="GPS · Брайт-Сити"
        >
          <span>{transport}</span>
          <CutButton icon="crosshairs" onClick={() => select(undefined)}>
            Моя позиция
          </CutButton>
        </NetworkHeader>
        <div className="Overmap__body">
          <div className="Overmap__map">
            <Relief
              heights={heights}
              samples={samples}
              cliffs={data.cliffs}
              ramps={data.ramps}
            />
            <div
              className="Overmap__grid"
              style={{
                gridTemplateColumns: `repeat(${side}, 1fr)`,
                gridTemplateRows: `repeat(${side}, 1fr)`,
              }}
            >
              {cells.map((cell, index) => {
                const id = coordinates(cell);
                const active = id === current;
                const sites = marks[id];
                const landmark = fixedLandmark(cell) || sites?.[0]?.symbol;
                const names = sites?.map((site) => site.name).join(' · ');
                // Keep relief symbols to local summits so they don't cover roads.
                const summit =
                  cell.relief &&
                  !cell.roads &&
                  !cell.trails &&
                  [index - side, index + side, index - 1, index + 1].every(
                    (i) =>
                      !cells[i] ||
                      Math.abs(cells[i].x - cell.x) > 1 ||
                      cells[i].height < cell.height,
                  );
                const symbol = landmark || (summit && cell.relief);
                return (
                  <button
                    key={id}
                    type="button"
                    className={`Overmap__cell Overmap__cell--${cell.biome}`}
                    aria-label={`${cell.name} (${id})${names ? ` · ${names}` : ''}`}
                    aria-current={active ? 'location' : undefined}
                    aria-pressed={id === key}
                    onClick={() => select(id)}
                  >
                    {!!(cell.roads || cell.trails) && (
                      <RouteLines roads={cell.roads} trails={cell.trails} />
                    )}
                    {symbol && symbols[symbol] && (
                      <img
                        alt=""
                        className={
                          landmark ? 'Overmap__landmark' : 'Overmap__summit'
                        }
                        src={`data:image/png;base64,${symbols[symbol]}`}
                      />
                    )}
                    {sites?.length > 1 && (
                      <span
                        className={
                          active && position.dx >= span / 2
                            ? 'Overmap__count Overmap__count--left'
                            : 'Overmap__count'
                        }
                        aria-hidden="true"
                      >
                        {sites.length}
                      </span>
                    )}
                    {active && (
                      <span
                        className="Overmap__pin"
                        style={{
                          left: `${((position.dx + 0.5) / span) * 100}%`,
                          top: `${((span - position.dy - 0.5) / span) * 100}%`,
                        }}
                      />
                    )}
                  </button>
                );
              })}
            </div>
          </div>
          <aside>
            <CyberPanel title="Вы здесь">
              <strong>{here.name}</strong>
              <div className="Overmap__local">
                <div>
                  <div>Сектор ({current})</div>
                  <div>
                    {tileLabel(position)} · {span}×{span}
                  </div>
                  <div>Ступень {altitude} · {heights[standing]} м</div>
                </div>
                <div
                  className="Overmap__tiles"
                  aria-hidden="true"
                  style={{ gridTemplateColumns: `repeat(${span}, 1fr)` }}
                >
                  {Array.from({ length: span ** 2 }, (_, index) => {
                    const x = index % span;
                    const y = span - Math.floor(index / span) - 1;
                    const beacon = marks[current]?.find(
                      (mark) => mark.dx === x && mark.dy === y,
                    );
                    return (
                      <i
                        key={`${x},${y}`}
                        data-tier={data.tiers[localIndex(x, y)]}
                        title={beacon?.name}
                        className={
                          x === position.dx && y === position.dy
                            ? 'is-here'
                            : ''
                        }
                      />
                    );
                  })}
                </div>
              </div>
            </CyberPanel>
            <CyberPanel
              title={key === current ? 'Местность' : 'Выбранный сектор'}
            >
              {key !== current && <strong>{focus.name}</strong>}
              {key !== current && <div>Координаты ({key})</div>}
              <div>
                {terrain[focus.biome]}
                {key !== current && ` · центр ${focus.height} м`}
              </div>
              {routes.map(([kind, label]) =>
                focus[kind] ? (
                  <div key={kind} className="Overmap__route">
                    {label}
                    <strong>
                      {exits
                        .filter(([bit]) => focus[kind] & bit)
                        .map(([, direction]) => direction)
                        .join(' · ')}
                    </strong>
                  </div>
                ) : null,
              )}
              {!focus.roads && !focus.trails && (
                <div>{focus.biome === 'sea' ? 'Глубокая вода' : 'Бездорожье'}</div>
              )}
              {!!marks[key]?.length && (
                <div className="Overmap__beacons">
                  {marks[key].map((mark) => (
                    <div key={tileLabel(mark)}>
                      <span>
                        <Icon name="broadcast-tower" /> {mark.name}
                      </span>
                      <strong>{tileLabel(mark)}</strong>
                    </div>
                  ))}
                </div>
              )}
            </CyberPanel>
            <CyberPanel title="Ориентиры" className="Overmap__landmarks" scrollable>
              {cells.map((cell) => {
                const id = coordinates(cell);
                const fixed = fixedLandmark(cell);
                if (!fixed && !marks[id]?.length) return null;
                const entry = (symbol: string, name: string, tile?: string) => (
                  <CutButton
                    key={`${id}/${tile || symbol}`}
                    onClick={() => select(id)}
                  >
                    {symbols[symbol] && (
                      <img alt="" src={`data:image/png;base64,${symbols[symbol]}`} />
                    )}
                    <span>
                      {name} ({id})
                      {tile && <small>{tile}</small>}
                    </span>
                  </CutButton>
                );
                return [
                  fixed && entry(fixed, cell.name),
                  marks[id]?.map((mark) =>
                    entry(mark.symbol, mark.name, tileLabel(mark)),
                  ),
                ];
              })}
            </CyberPanel>
            <footer>
              <div className="Overmap__legend">
                <span><RouteLines sample roads={12} trails={0} />Трасса</span>
                <span><RouteLines sample roads={0} trails={12} />Грунтовка</span>
                <span><i className="Overmap__cliffKey" />Уступ</span>
                <span><i className="Overmap__rampKey" />Рампа</span>
              </div>
              <p>ЛКМ по уступу пустой рукой при сумме атлетики и акробатики ≥ 2.</p>
              <p>Для входа остановитесь и нажмите «Войти в зону».</p>
            </footer>
          </aside>
        </div>
      </Window.Content>
    </Window>
  );
}
