import { useState } from 'react';
import { Button, Section, Stack } from 'tgui-core/components';
import { resolveAsset } from '../../assets';

import { CyberpunkDropdown } from './CyberpunkDropdown';
import { CyberpunkPicker } from './CyberpunkPicker';

type Position = { x: number; y: number; z: number };
type Floor = {
  z: number;
  number: number;
  west: number;
  north: number;
  width: number;
  height: number;
  image: string;
};

type Unit = Position & {
  role?: string;
  ref: string;
  name: string;
  status: string;
  incident?: string;
  available?: number;
  partner?: string;
  destination?: string;
};

export type StaffDispatchData = {
  units: Unit[];
  floors: Floor[];
  currentZ?: number;
  districts?: { value: string; displayText: string }[];
};

const commandOptions = [
  { value: 'go', displayText: 'Прибыть' },
  { value: 'hold', displayText: 'Держать точку' },
  { value: 'patrol', displayText: 'Обойти точку' },
  { value: 'escort', displayText: 'Забрать задержанного' },
];

function isOnFloor(point: Position, floor: Floor) {
  return (
    point.z === floor.z &&
    point.x >= floor.west &&
    point.x < floor.west + floor.width &&
    point.y <= floor.north &&
    point.y > floor.north - floor.height
  );
}

function markerPosition(point: Position, floor: Floor) {
  return {
    left: `${((point.x - floor.west + 0.5) * 100) / floor.width}%`,
    top: `${((floor.north - point.y + 0.5) * 100) / floor.height}%`,
  };
}

export function CyberpunkDispatch(props: {
  data: StaffDispatchData;
  act: (action: string, payload: Record<string, unknown>) => void;
}) {
  const { units, floors, currentZ, districts } = props.data;
  const [district, setDistrict] = useState(districts?.[0]?.value || '');
  const [partner, setPartner] = useState('');
  const [selected, setSelected] = useState('');
  const [command, setCommand] = useState('go');
  const [zoom, setZoom] = useState(1);
  const [point, setPoint] = useState<Position>(() => ({
    x: 0,
    y: 0,
    z: floors.find((floor) => floor.z === currentZ)?.z || floors[0]?.z || 1,
  }));
  const floor = floors.find((candidate) => candidate.z === point.z);
  const unitOptions = [
    { id: '', label: 'Ближайший свободный' },
    ...units.map((unit) => ({
      id: unit.ref,
      label: unit.name,
      detail: [unit.role, unit.incident || unit.status, `${unit.x}, ${unit.y}, ${unit.z}`].filter(Boolean).join(" · "),
    })),
  ];
  const available = units.filter((unit) => unit.available);
  const canPick = (ref: string) =>
    !ref || available.some((unit) => unit.ref === ref);
  const districtOptions = [
    ...(districts || []),
    { value: '', displayText: 'Точка на карте' },
  ];
  const canSend =
    (district
      ? districts?.some((option) => option.value === district)
      : !!floor && isOnFloor(point, floor)) &&
    (districts
      ? available.length >= 2 &&
        canPick(selected) &&
        canPick(partner) &&
        (!selected || selected !== partner)
      : units.length > 0 &&
        (!selected || units.some((unit) => unit.ref === selected)));

  const officerField = (
    label: string,
    ref: string,
    excluded: string,
    onSelected: (value: string) => void,
  ) => (
    <Stack.Item grow basis="14rem" minWidth={0}>
      <div className="StyleGuide__formField" role="group" aria-label={label}>
        <span>{label}</span>
        <CyberpunkDropdown
          inlineMenu
          options={[
            { value: '', displayText: 'Ближайший свободный' },
            ...available
              .filter((unit) => unit.ref !== excluded)
              .map((unit) => ({ value: unit.ref, displayText: unit.name })),
          ]}
          selected={ref}
          displayText={
            ref
              ? available.find((unit) => unit.ref === ref)?.name || 'Недоступен'
              : 'Ближайший свободный'
          }
          onSelected={onSelected}
        />
      </div>
    </Stack.Item>
  );

  const selectUnit = (ref: string) => {
    setSelected(ref);
    const unit = units.find((candidate) => candidate.ref === ref);
    if (
      unit &&
      !point.x &&
      !point.y &&
      floors.some((item) => item.z === unit.z)
    ) {
      setPoint({ x: 0, y: 0, z: unit.z });
    }
  };

  return (
    <Section title={districts ? 'Городской патруль' : 'Диспетчерская'}>
      <Stack vertical fill>
        {districts && (
          <Stack.Item>
            <Stack align="start" wrap="wrap">
              {officerField('Первый номер', selected, partner, selectUnit)}
              {officerField('Напарник', partner, selected, setPartner)}
            </Stack>
          </Stack.Item>
        )}
        <Stack.Item>
          <Stack align="start" wrap="wrap">
            {districts ? (
              <Stack.Item grow basis="16rem" minWidth={0}>
                <div className="StyleGuide__formField" role="group" aria-label="Район">
                  <span>Район</span>
                  <CyberpunkDropdown
                    inlineMenu
                    options={districtOptions}
                    selected={district}
                    displayText={
                      districtOptions.find((option) => option.value === district)
                        ?.displayText || 'Выберите район'
                    }
                    onSelected={setDistrict}
                  />
                </div>
              </Stack.Item>
            ) : (
              <Stack.Item grow basis="16rem" minWidth={0}>
                <div
                  className="StyleGuide__formField"
                  role="group"
                  aria-label="Наряд"
                >
                  <span>Наряд</span>
                  <CyberpunkPicker
                    source="dispatch-unit"
                    options={unitOptions}
                    selected={
                      unitOptions.find((option) => option.id === selected)
                        ?.label || 'Наряд недоступен'
                    }
                    onSelect={(unit) => selectUnit(unit.id)}
                  />
                </div>
              </Stack.Item>
            )}
            <Stack.Item grow basis="14rem" minWidth={0}>
              <div
                className="StyleGuide__formField"
                role="group"
                aria-label="Приказ"
              >
                <span>Приказ</span>
                <CyberpunkDropdown
                  inlineMenu
                  options={commandOptions}
                  selected={command}
                  displayText={
                    commandOptions.find((option) => option.value === command)
                      ?.displayText || 'Прибыть'
                  }
                  onSelected={setCommand}
                />
              </div>
            </Stack.Item>
            <Stack.Item style={{ paddingTop: '0.85rem' }}>
              <button
                type="button"
                className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                disabled={!canSend}
                onClick={() => {
                  props.act('staff_dispatch', {
                    ...(district ? { district } : point),
                    unit: selected,
                    partner,
                    command,
                  });
                  if (districts) {
                    setSelected('');
                    setPartner('');
                  }
                }}
              >
                {districts ? 'Направить двойку' : 'Отправить'}
              </button>
            </Stack.Item>
          </Stack>
        </Stack.Item>
        {districts && (
          <Stack.Item>
            <div style={{ color: available.length < 2 ? '#ffd065' : '#55dbed' }}>
              {available.length < 2
                ? 'Нет свободной двойки'
                : 'Свободные патрульные · ' + available.length}
            </div>
            {units
              .filter((unit) => !unit.available)
              .map((unit) => (
                <div key={unit.ref}>
                  <b>{unit.name}</b>
                  {' · '}
                  {[unit.incident || unit.status, unit.destination, unit.partner]
                    .filter(Boolean)
                    .join(' · ')}
                </div>
              ))}
          </Stack.Item>
        )}
        {!district && (
          <Stack.Item>
            <Stack align="center" wrap="wrap">
              {(['x', 'y'] as const).map((axis) => (
                <Stack.Item key={axis} width="4rem">
                  <label className="StyleGuide__formField">
                    <span>{axis.toUpperCase()}</span>
                    <input
                      className="StyleGuide__textInput StyleGuide__textInput--cyan"
                      type="number"
                      min={1}
                      value={point[axis] || ''}
                      onChange={(event) =>
                        setPoint({
                          ...point,
                          [axis]: Number(event.currentTarget.value),
                        })
                      }
                    />
                  </label>
                </Stack.Item>
              ))}
              <Stack.Item>
                {floors.map(({ z, number }) => (
                  <Button
                    key={z}
                    selected={z === point.z}
                    onClick={() => setPoint({ x: 0, y: 0, z })}
                  >
                    Z{number}
                  </Button>
                ))}
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="minus"
                  tooltip="Уменьшить карту"
                  disabled={zoom === 1}
                  onClick={() => setZoom(Math.max(1, zoom - 0.5))}
                />
                <Button
                  icon="plus"
                  tooltip="Увеличить карту"
                  disabled={zoom === 4}
                  onClick={() => setZoom(Math.min(4, zoom + 0.5))}
                />
              </Stack.Item>
            </Stack>
          </Stack.Item>
        )}
        {!district && floor && (
          <Stack.Item>
            <div
              key={floor.z}
              style={{
                width: '100%',
                height: 'clamp(20rem, 55vh, 36rem)',
                overflow: 'auto',
                background: '#080e14',
              }}
            >
              <div
                style={{
                  position: 'relative',
                  width: `${zoom * 100}%`,
                  cursor: 'crosshair',
                }}
                onClick={(event) => {
                  const bounds = event.currentTarget.getBoundingClientRect();
                  const col = Math.floor(
                    ((event.clientX - bounds.left) * floor.width) /
                      bounds.width,
                  );
                  const row = Math.floor(
                    ((event.clientY - bounds.top) * floor.height) /
                      bounds.height,
                  );
                  const target = {
                    x: floor.west + col,
                    y: floor.north - row,
                    z: floor.z,
                  };
                  if (isOnFloor(target, floor)) {
                    setPoint(target);
                  }
                }}
              >
                <img
                  alt={`Наномапа этажа Z${floor.number}`}
                  src={resolveAsset(floor.image)}
                  draggable={false}
                  style={{
                    display: 'block',
                    width: '100%',
                    imageRendering: 'pixelated',
                    aspectRatio: `${floor.width} / ${floor.height}`,
                  }}
                />
                {units
                  .filter((unit) => isOnFloor(unit, floor))
                  .map((unit) => (
                    <span
                      key={unit.ref}
                      title={unit.name}
                      style={{
                        ...markerPosition(unit, floor),
                        position: 'absolute',
                        width: '0.55rem',
                        height: '0.55rem',
                        borderRadius: '50%',
                        transform: 'translate(-50%, -50%)',
                        background:
                          selected === unit.ref || partner === unit.ref
                            ? '#ffe173'
                            : '#63eaf7',
                        border: '1px solid #080e14',
                      }}
                    />
                  ))}
                {isOnFloor(point, floor) && (
                  <span
                    style={{
                      ...markerPosition(point, floor),
                      position: 'absolute',
                      width: '0.8rem',
                      height: '0.8rem',
                      transform: 'translate(-50%, -50%)',
                      border: '2px solid #ff546b',
                      pointerEvents: 'none',
                    }}
                  />
                )}
              </div>
            </div>
          </Stack.Item>
        )}
      </Stack>
    </Section>
  );
}
