import { Button } from 'tgui-core/components';

import { useBackend } from '../../backend';

const knobs = [
  ['frequency', 'Частота'],
  ['amplitude', 'Амплитуда'],
  ['phase', 'Фаза'],
] as const;
const labels = ['Пульс', 'Дыхание', 'Нейросигнал', 'Миограмма'];
const cyan = '#53eaff';
const amber = '#ffbc68';
const green = '#61ffc1';

type Channel = {
  settings: Record<(typeof knobs)[number][0], number>;
  reference: number[];
  signal: number[];
  matched: boolean;
};

type SyncData = {
  sync: { channels: Channel[]; held: number; duration: number };
};

// Two copies let the scope scroll continuously between server updates.
const points = (samples: number[]) =>
  [...samples, ...samples, samples[0]]
    .map((height, x) => `${x},${-height}`)
    .join(' ');

const Scope = ({ channel }: { channel: Channel }) => (
  <svg
    viewBox="0 -36 120 72"
    width="100%"
    height="60"
    preserveAspectRatio="none"
    aria-hidden="true"
    style={{
      display: 'block',
      backgroundColor: '#041016',
      backgroundImage:
        'linear-gradient(#16404a66 1px, transparent 1px), linear-gradient(90deg, #16404a66 1px, transparent 1px)',
      backgroundSize: '10% 25%',
    }}
  >
    <path d="M0 0 H120" stroke="#286070" />
    <g fill="none" strokeWidth="2" strokeLinejoin="round">
      <animateTransform
        attributeName="transform"
        type="translate"
        from="0 0"
        to="-120 0"
        dur="9s"
        repeatCount="indefinite"
      />
      <polyline
        stroke={channel.matched ? green : amber}
        points={points(channel.signal)}
        vectorEffect="non-scaling-stroke"
      />
      {!channel.matched && (
        <polyline
          stroke={cyan}
          strokeDasharray="5 3"
          points={points(channel.reference)}
          vectorEffect="non-scaling-stroke"
        />
      )}
    </g>
  </svg>
);

export const Sync = () => {
  const { act, data } = useBackend<SyncData>();
  const { channels, held, duration } = data.sync;
  const aligned = channels.every((channel) => channel.matched);

  return (
    <div className="StyleGuide__blockShell" style={{ gap: '8px' }}>
      <div>
        Совместите <span style={{ color: amber }}>сигнал</span> с{' '}
        <span style={{ color: cyan }}>пунктирным эталоном</span> на всех каналах.
        Сохраняйте совпадение {duration / 10} с.
      </div>
      {channels.map((channel, index) => (
        <div
          key={labels[index]}
          style={{
            display: 'grid',
            gridTemplateColumns: '95px minmax(0, 1fr) repeat(3, 92px)',
            alignItems: 'center',
            gap: '6px',
            borderTop: '1px solid #17414e',
            paddingTop: '6px',
          }}
        >
          <div>
            <b>{labels[index]}</b>
            <div
              style={{
                color: channel.matched ? green : amber,
                fontSize: '0.85rem',
                marginTop: '4px',
              }}
            >
              {channel.matched ? 'Совпадение' : 'Настройка'}
            </div>
          </div>
          <Scope channel={channel} />
          {knobs.map(([knob, label]) => {
            const value = channel.settings[knob];
            const phase = knob === 'phase';
            const tune = (delta: number) =>
              act('sync_tune', { channel: index + 1, knob, delta });
            return (
              <div key={knob} style={{ textAlign: 'center' }}>
                <div style={{ color: '#b7d3dd', marginBottom: '6px' }}>
                  {label}
                </div>
                <div
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                  }}
                >
                  <Button
                    icon="minus"
                    tooltip={`${labels[index]} · ${label} −`}
                    disabled={!phase && value === 2}
                    onClick={() => tune(-1)}
                  />
                  <b>{phase ? `${value * 45}°` : value}</b>
                  <Button
                    icon="plus"
                    tooltip={`${labels[index]} · ${label} +`}
                    disabled={!phase && value === 6}
                    onClick={() => tune(1)}
                  />
                </div>
              </div>
            );
          })}
        </div>
      ))}
      <div style={{ color: aligned ? green : '#b7d3dd' }}>
        {aligned
          ? `Сигналы совпали. Не меняйте настройки ещё ${Math.ceil((duration - held) / 10)} с.`
          : 'Сначала подберите число волн, затем их высоту и сдвиг пиков.'}
      </div>
      <div style={{ height: '5px', background: '#143643' }}>
        <div
          style={{
            width: `${(held / duration) * 100}%`,
            height: '100%',
            background: green,
          }}
        />
      </div>
    </div>
  );
};
