import { useEffect, useRef, useState } from 'react';
import { Box, Button, Icon, ProgressBar, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Position = { x: number; y: number };
type Cell = Position & {
  city: BooleanLike;
  mine?: BooleanLike;
  visited: BooleanLike;
  name: string;
  elevation: number;
  medium: 'sea' | 'coast' | 'land';
  reachable: BooleanLike;
  steps?: number;
  parentX?: number;
  parentY?: number;
  seconds?: number;
  marks: string[];
};

type Data = {
  cells?: Cell[];
  origin?: Position;
  elevations?: number[];
  reliefSize: number;
  gridSize: number;
  transport: string;
  rate: number;
  canTravel?: BooleanLike;
  journey?: Position & {
    remaining: number;
    duration: number;
    reason?: string;
    arrowMode: BooleanLike;
  };
};

type InputMode = 'map' | 'arrows';

const panelColor = '#101b1e';
const edgeColor = '#324849';
const amber = '#ffd47d';

const elevationsPalette = [
  [25, 57, 55],
  [40, 82, 66],
  [83, 115, 78],
  [132, 133, 88],
  [163, 146, 109],
  [188, 174, 147],
  [222, 217, 198],
];

const seaPalette = [
  [58, 114, 127],
  [35, 82, 110],
  [21, 53, 86],
  [11, 30, 57],
];

const terrainColors = [
  { label: 'Море', color: '#285c7a' },
  { label: 'Побережье', color: '#abc9ad' },
  { label: 'Низины', color: '#3a705d' },
  { label: 'Плато', color: '#8a895a' },
  { label: 'Высоты', color: '#c0ae8d' },
];

function isSamePosition(a: Position | undefined, b: Position | undefined) {
  return !!a && !!b && a.x === b.x && a.y === b.y;
}

function formatTime(seconds: number) {
  const total = Math.ceil(seconds);
  const minutes = Math.floor(total / 60);
  return minutes ? `${minutes} мин ${total % 60} с` : `${total} с`;
}

function Relief(props: { heights: number[]; samples: number }) {
  const { heights, samples } = props;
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
    const pitch = last / size;
    const shoreColor = [171, 201, 173];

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
        const sx = x * pitch;
        const sy = y * pitch;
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
            wet ? -elevation / 175 : elevation / 300,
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
        const slope = Math.max(
          -23,
          Math.min(23, (east + south - 2 * elevation) * -3),
        );
        const grain = ((x * 41 + y * 23) % 7) - 3;
        const offset = (y * size + x) * 4;
        const shading = wet
          ? contour
            ? 0.87
            : 1
          : major
            ? 0.6
            : contour
              ? 0.78
              : 1;
        for (let channel = 0; channel < 3; channel++) {
          image.data[offset + channel] = coastline
            ? shoreColor[channel]
            : (low[channel] + (high[channel] - low[channel]) * fraction) *
                shading +
              (wet ? 0 : slope) +
              grain;
        }
        image.data[offset + 3] = 255;
      }
    }
    ctx.putImageData(image, 0, 0);
  }, [heights, samples]);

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

function buildDisplayedRoute(cells: Cell[], origin: Position, target: Cell) {
  const path: Position[] = [target];
  let current = target;
  while (!isSamePosition(current, origin)) {
    const previous = cells.find(
      (cell) => cell.x === current.parentX && cell.y === current.parentY,
    );
    if (!previous || path.length >= cells.length) {
      return [];
    }
    path.push(previous);
    current = previous;
  }
  return path.reverse();
}

function CityMarker() {
  return (
    <span
      aria-hidden="true"
      style={{
        position: 'absolute',
        inset: '11% 0 9%',
        display: 'flex',
        flexDirection: 'column',
        justifyContent: 'center',
        alignItems: 'center',
        gap: '3px',
        pointerEvents: 'none',
      }}
    >
      <span
        style={{
          display: 'flex',
          alignItems: 'end',
          gap: '2px',
          padding: '4px 5px 3px',
          background: '#12191d',
          border: '1px solid #ffeaa2',
          borderRadius: '3px',
          boxShadow: '0 0 0 2px #151c21aa, 0 3px 5px #0007',
        }}
      >
        {[8, 13, 18, 10].map((height) => (
          <span
            key={height}
            style={{
              display: 'block',
              width: '4px',
              height: `${height}px`,
              background:
                'repeating-linear-gradient(#ffeaa2 0 2px, #aa8549 2px 3px)',
            }}
          />
        ))}
      </span>
      <span
        style={{
          padding: '1px 2px',
          borderRadius: '2px',
          background: '#12191de8',
          color: '#ffeaa2',
          fontSize: '0.72em',
          fontWeight: 700,
          whiteSpace: 'nowrap',
        }}
      >
        Брайт Сити
      </span>
    </span>
  );
}

function Route(props: {
  origin: Position;
  path: Position[];
  gridSize: number;
  progress: number;
}) {
  const { origin, path, gridSize, progress } = props;
  const canvasRef = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    const ctx = canvas?.getContext('2d');
    if (!canvas || !ctx || path.length < 2) {
      return;
    }
    const center = canvas.width / 2;
    const cellSide = canvas.width / gridSize;
    const points = path.map(({ x, y }) => ({
      x: center + (x - origin.x) * cellSide,
      y: center + (origin.y - y) * cellSide,
    }));

    ctx.clearRect(0, 0, canvas.width, canvas.height);
    ctx.lineJoin = 'round';
    ctx.lineWidth = 5;
    ctx.strokeStyle = '#152623e8';
    ctx.beginPath();
    ctx.moveTo(points[0].x, points[0].y);
    for (const point of points.slice(1)) {
      ctx.lineTo(point.x, point.y);
    }
    ctx.stroke();
    ctx.lineWidth = 2;
    ctx.strokeStyle = amber;
    ctx.setLineDash([7, 4]);
    ctx.stroke();
    ctx.setLineDash([]);

    if (progress > 0) {
      const distance = (points.length - 1) * progress;
      const index = Math.min(points.length - 2, Math.floor(distance));
      const fraction = distance - index;
      const current = points[index];
      const next = points[index + 1];
      const markerX = current.x + (next.x - current.x) * fraction;
      const markerY = current.y + (next.y - current.y) * fraction;
      ctx.beginPath();
      ctx.moveTo(points[0].x, points[0].y);
      for (const point of points.slice(1, index + 1)) {
        ctx.lineTo(point.x, point.y);
      }
      ctx.lineTo(markerX, markerY);
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(markerX, markerY, 4, 0, Math.PI * 2);
      ctx.fillStyle = '#fff4c8';
      ctx.fill();
    }
  }, [origin.x, origin.y, path, gridSize, progress]);

  return (
    <canvas
      ref={canvasRef}
      aria-hidden="true"
      width={540}
      height={540}
      style={{
        position: 'absolute',
        inset: 0,
        width: '100%',
        height: '100%',
        pointerEvents: 'none',
      }}
    />
  );
}

export function CyberpunkOvermap() {
  const { act, data } = useBackend<Data>();
  const { origin, journey, gridSize, reliefSize, elevations, canTravel } = data;
  const [inputMode, setInputMode] = useState<InputMode>('map');
  const [selection, setSelection] = useState<Position>();
  const [hover, setHover] = useState<Position>();

  if (!origin || !elevations || !data.cells?.length) {
    return (
      <Window width={865} height={665}>
        <Window.Content>Загрузка карты…</Window.Content>
      </Window>
    );
  }

  const cells = data.cells;
  const focused = journey || selection || origin;
  const target = cells.find((cell) => isSamePosition(cell, focused));
  const selectedDestination =
    target && !isSamePosition(target, origin) ? target : undefined;
  const reachableDestination = selectedDestination?.reachable
    ? selectedDestination
    : undefined;
  const route = reachableDestination
    ? buildDisplayedRoute(cells, origin, reachableDestination)
    : [];
  const arrowMode = journey ? !!journey.arrowMode : inputMode === 'arrows';
  const progress = journey
    ? Math.max(0, Math.min(1, 1 - journey.remaining / journey.duration))
    : 0;
  const inMap = (x: number, y: number) =>
    cells.some((cell) => cell.x === x && cell.y === y);

  function moveSelection(dx: number, dy: number) {
    const x = focused.x + dx;
    const y = focused.y + dy;
    if (!journey && inMap(x, y)) {
      setSelection({ x, y });
    }
  }

  function arrow(icon: string, label: string, dx: number, dy: number) {
    return (
      <Button
        fluid
        icon={icon}
        tooltip={label}
        textAlign="center"
        disabled={
          !arrowMode || !!journey || !inMap(focused.x + dx, focused.y + dy)
        }
        onClick={() => moveSelection(dx, dy)}
      />
    );
  }

  return (
    <Window width={865} height={665}>
      <Window.Content scrollable>
        <Box
          style={{
            minWidth: '690px',
            minHeight: '608px',
            background: '#0b1215',
            padding: '15px',
            border: `1px solid ${edgeColor}`,
          }}
        >
          <Stack align="center" justify="space-between" mb={1}>
            <Stack.Item>
              <Box fontSize="1.4em" bold color={amber}>
                Загородная карта
              </Box>
            </Stack.Item>
            <Stack.Item color="#b7c9c3">
              {data.transport} · {data.rate} сект./мин
            </Stack.Item>
          </Stack>
          <div
            style={{
              display: 'grid',
              gridTemplateColumns: 'minmax(0, 1fr) 235px',
              gap: '16px',
              alignItems: 'start',
            }}
          >
            <Box>
              <div
                style={{
                  position: 'relative',
                  width: '100%',
                  aspectRatio: '1',
                  overflow: 'hidden',
                  background: '#213831',
                  border: `1px solid ${edgeColor}`,
                }}
              >
                <Relief heights={elevations} samples={reliefSize} />
                {!!route.length && (
                  <Route
                    origin={origin}
                    path={route}
                    gridSize={gridSize}
                    progress={progress}
                  />
                )}
                <div
                  style={{
                    position: 'absolute',
                    inset: 0,
                    display: 'grid',
                    gridTemplateColumns: `repeat(${gridSize}, 1fr)`,
                    gridTemplateRows: `repeat(${gridSize}, 1fr)`,
                  }}
                >
                  {cells.map((cell) => {
                    const here = isSamePosition(cell, origin);
                    const selected = isSamePosition(cell, selectedDestination);
                    const highlighted = isSamePosition(cell, hover);
                    const id = `${cell.x},${cell.y}`;
                    const details = `${cell.name} (${id}) · ${cell.elevation} м`;
                    const selectable = !journey && !arrowMode && !here;
                    return (
                      <button
                        key={id}
                        type="button"
                        disabled={!selectable}
                        title={details}
                        aria-label={details}
                        aria-pressed={selected}
                        onPointerEnter={() => setHover(cell)}
                        onPointerLeave={() => setHover(undefined)}
                        onFocus={() => setHover(cell)}
                        onBlur={() => setHover(undefined)}
                        onClick={() => setSelection(cell)}
                        style={{
                          position: 'relative',
                          padding: 0,
                          minWidth: 0,
                          margin: 0,
                          border:
                            cell.medium === 'sea'
                              ? '1px solid #a2d1e222'
                              : '1px solid #d1e0c233',
                          background: selected
                            ? cell.reachable
                              ? '#ffc25c35'
                              : '#83c6ed40'
                            : highlighted && selectable
                              ? '#bde0c02f'
                              : 'transparent',
                          boxShadow: selected
                            ? `inset 0 0 0 2px ${cell.reachable ? amber : '#91d8ff'}`
                            : here
                              ? 'inset 0 0 0 2px #8ce4cc'
                              : undefined,
                          color: '#f4f1dc',
                          cursor: selectable ? 'pointer' : 'default',
                          textShadow: '0 1px 2px #061010, 0 0 4px #061010',
                        }}
                      >
                        {cell.city ? (
                          <CityMarker />
                        ) : cell.mine ? (
                          <Icon name="mountain" size={1} color={amber} />
                        ) : (
                          <>
                            {(cell.marks.length > 0 ||
                              cell.visited ||
                              here) && (
                              <Icon
                                name={
                                  cell.marks.length
                                    ? 'broadcast-tower'
                                    : here
                                      ? 'map-marker-alt'
                                      : 'dot-circle'
                                }
                                size={cell.marks.length ? 1 : 0.7}
                                color={
                                  cell.marks.length
                                    ? amber
                                    : here
                                      ? '#8ce4cc'
                                      : '#f4f1dc'
                                }
                              />
                            )}
                            <span
                              style={{
                                position: 'absolute',
                                right: '3px',
                                bottom: '2px',
                                fontFamily: 'monospace',
                                fontSize: '0.75em',
                                color:
                                  cell.medium === 'sea' ? '#a7c9d6' : undefined,
                              }}
                            >
                              {id}
                            </span>
                          </>
                        )}
                      </button>
                    );
                  })}
                </div>
                <div
                  aria-hidden="true"
                  style={{
                    position: 'absolute',
                    left: 6,
                    top: 6,
                    background: '#091214df',
                    color: '#e5e2c9',
                    padding: '4px 6px',
                    pointerEvents: 'none',
                  }}
                >
                  <Icon name="arrow-up" /> С
                </div>
              </div>
              <Stack align="center" mt={1} color="#b7c9c3">
                {terrainColors.map((terrain) => (
                  <Stack.Item key={terrain.label} mr={1}>
                    <Box
                      inline
                      width="11px"
                      height="8px"
                      backgroundColor={terrain.color}
                      mr={0.6}
                    />
                    {terrain.label}
                  </Stack.Item>
                ))}
                <Stack.Item grow textAlign="right">
                  Горизонтали через 100 м
                </Stack.Item>
              </Stack>
            </Box>
            <Box
              style={{
                border: `1px solid ${edgeColor}`,
                background: panelColor,
                padding: '12px',
              }}
            >
              <Stack mb={1.5}>
                <Stack.Item grow>
                  <Button
                    fluid
                    selected={!arrowMode}
                    icon="map"
                    disabled={!!journey}
                    onClick={() => setInputMode('map')}
                  >
                    По карте
                  </Button>
                </Stack.Item>
                <Stack.Item grow>
                  <Button
                    fluid
                    selected={arrowMode}
                    icon="arrows-alt"
                    disabled={!!journey}
                    onClick={() => setInputMode('arrows')}
                  >
                    Стрелками
                  </Button>
                </Stack.Item>
              </Stack>
              {arrowMode && (
                <div
                  style={{
                    display: 'grid',
                    gridTemplateColumns: 'repeat(3, 1fr)',
                    gap: '4px',
                    margin: '0 auto 14px',
                    maxWidth: '144px',
                  }}
                >
                  <span />
                  {arrow('arrow-up', 'Север', 0, 1)}
                  <span />
                  {arrow('arrow-left', 'Запад', -1, 0)}
                  <Box textAlign="center" color={amber} pt={0.4}>
                    <Icon name="crosshairs" />
                  </Box>
                  {arrow('arrow-right', 'Восток', 1, 0)}
                  <span />
                  {arrow('arrow-down', 'Юг', 0, -1)}
                </div>
              )}
              <Box color="#b7c9c3" mb={0.5}>
                {journey ? 'Пункт назначения' : 'Выбранный квадрат'}
              </Box>
              <Box color={amber} bold fontSize="1.16em">
                {target?.name || 'Квадрат'}
              </Box>
              <Box color="#b7c9c3" mt={0.5} mb={1.5}>
                ({focused.x}, {focused.y}) ·{' '}
                {target?.medium === 'sea'
                  ? `глубина ${Math.abs(target.elevation)} м`
                  : `${target?.elevation ?? '—'} м`}
              </Box>
              {!!target?.marks.length && (
                <Box mb={1.5} color={amber}>
                  {target.marks.map((mark) => (
                    <Box key={mark}>
                      <Icon name="broadcast-tower" mr={0.5} /> {mark}
                    </Box>
                  ))}
                </Box>
              )}
              {reachableDestination && (
                <Box mb={1.5}>По суше · {reachableDestination.steps} сект.</Box>
              )}
              {selectedDestination && !reachableDestination && (
                <Box color="#a9d3e9" mb={1.5}>
                  {selectedDestination.medium === 'sea'
                    ? 'Нужен морской транспорт'
                    : 'Нет сухопутного маршрута'}
                </Box>
              )}
              {journey ? (
                <ProgressBar value={progress} color="average">
                  {journey.reason ||
                    `В пути · ${formatTime(journey.remaining)}`}
                </ProgressBar>
              ) : (
                <Button
                  fluid
                  color="average"
                  icon="route"
                  disabled={!reachableDestination || !canTravel}
                  onClick={() =>
                    act('travel', {
                      x: String(focused.x),
                      y: String(focused.y),
                      mode: inputMode,
                    })
                  }
                >
                  {reachableDestination
                    ? `Отправиться · ${formatTime(reachableDestination.seconds ?? 0)}`
                    : selectedDestination
                      ? 'Переход недоступен'
                      : 'Выберите назначение'}
                </Button>
              )}
              {hover &&
                !journey &&
                !arrowMode &&
                !isSamePosition(hover, focused) && (
                  <Box color="#a3b8ae" mt={1}>
                    {cells.find((cell) => isSamePosition(cell, hover))?.name}
                  </Box>
                )}
            </Box>
          </div>
        </Box>
      </Window.Content>
    </Window>
  );
}
