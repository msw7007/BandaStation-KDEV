import { useEffect, useRef, useState } from 'react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type PaintData = {
  garment: string;
  fee: number;
  balance: number;
  paid: boolean;
  changed: boolean;
  labels: string[];
  shades: string[];
  samples: { item?: string; worn?: string };
};

const palette = [
  '#ff3155', '#ff7941', '#ffce47', '#8ae554', '#21d7ac', '#00d7ff',
  '#4579f7', '#ad72f4', '#ff5eb5', '#fff1d8', '#ba8564', '#745044',
  '#ffffff', '#99a7bd', '#4a5267', '#151521',
];

export function CyberpunkPaintStation() {
  const { act, data } = useBackend<PaintData>();
  const { garment, fee, paid, balance, shades, labels, samples, changed } = data;
  const layered = labels.length > 1;
  const [index, setIndex] = useState(layered ? 1 : 0);
  const [ink, setInk] = useState(palette[0]);
  const [pending, setPending] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  useEffect(() => () => clearTimeout(timer.current), []);

  function choose(color: string, dragging = false) {
    setInk(color);
    if (!paid) return;
    // Coalesce drag events from the native colour picker before rendering sprites.
    clearTimeout(timer.current);
    setPending(dragging);
    if (dragging) {
      timer.current = setTimeout(() => {
        act('tint', { color, index });
        setPending(false);
      }, 150);
    } else {
      act('tint', { color, index });
    }
  }

  return (
    <Window title="Покраска одежды" width={656} height={452}>
      <Window.Content fitted className="CyberpunkPanel StyleGuide CyberNet">
        <NetworkHeader icon="shirt" title={garment} subtitle="Ателье · Покраска">
          <b className={!paid && balance < fee ? 'CyberNet__danger' : ''}>{balance} кр.</b>
          {!!paid && <span>Примерка оплачена</span>}
        </NetworkHeader>
        <div className="CyberNet__workspace" style={{ gridTemplateColumns: '1fr 1.1fr' }}>
          <CyberPanel title={paid ? 'Предпросмотр' : 'Исходный вид'} scrollable>
            <div style={{ display: 'flex', gap: '0.4rem', textAlign: 'center' }}>
              {(['item', 'worn'] as const).map((view) =>
                samples[view] ? (
                  <div key={view} className="CyberNet__card" style={{ flex: 1 }}>
                    <img
                      alt={view === 'item' ? 'Вещь' : 'На теле'}
                      src={'data:image/png;base64,' + samples[view]}
                      style={{ width: '8rem', imageRendering: 'pixelated' }}
                    />
                    <div className="CyberNet__hint">
                      {view === 'item' ? 'В инвентаре' : 'На теле'}
                    </div>
                  </div>
                ) : null,
              )}
            </div>
            <div style={{ display: 'grid', gap: '0.35rem', marginTop: '0.7rem' }}>
              {layered ? (
                <BinarySwitch
                  checked={index === 0}
                  disabled={pending}
                  label="Вся вещь"
                  onClick={() => setIndex(0)}
                />
              ) : (
                <div className="CyberNet__hint">
                  У вещи один слой. Цвет наносится на всю ткань.
                </div>
              )}
              {layered && labels.map((label, i) => (
                <BinarySwitch
                  key={label}
                  label={label}
                  checked={index === i + 1}
                  disabled={pending}
                  onClick={() => setIndex(i + 1)}
                  detail={
                    <span style={{ marginLeft: 'auto', marginRight: '0.6rem', borderLeft: '1rem solid ' + shades[i], paddingLeft: '0.5rem' }}>
                      {shades[i]}
                    </span>
                  }
                />
              ))}
            </div>
          </CyberPanel>
          <CyberPanel title="Палитра" buttons={index ? labels[index - 1] : 'Вся вещь'} scrollable>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(8, 1fr)', gap: '0.35rem' }}>
              {palette.map((color) => (
                <button
                  key={color}
                  type="button"
                  aria-label={color}
                  aria-pressed={ink === color}
                  onClick={() => choose(color)}
                  style={{
                    background: color,
                    height: '2.4rem',
                    cursor: 'pointer',
                    border: '1px solid #475c6a',
                    outline: ink === color ? '2px solid white' : undefined,
                  }}
                />
              ))}
            </div>
            <label className="CyberNet__row" style={{ margin: '0.9rem 0' }}>
              <input
                type="color"
                aria-label="Свой цвет"
                value={ink}
                style={{ width: '4rem', height: '2rem', cursor: 'pointer' }}
                onChange={(event) => choose(event.target.value, true)}
              />
              <b>{ink.toUpperCase()}</b>
              {paid ? (
                <CutButton icon="fill-drip" disabled={pending} onClick={() => choose(ink)}>
                  Нанести
                </CutButton>
              ) : 'Свой цвет'}
            </label>
            <div className="CyberNet__card">
              <b>{paid ? 'Примерка' : 'Примерка · ' + fee + ' кр.'}</b>
              <p className="CyberNet__hint">
                {paid
                  ? layered ? 'Выберите слой и цвет. Чтобы повторить один оттенок на другом слое, нажмите «Нанести».' : 'Цвет меняется на всей вещи. Подтвердите, чтобы закрепить результат.'
                  : 'Выберите цвет. После оплаты вы увидите результат и сможете менять цвета без доплаты.'}
              </p>
              <div className="CyberNet__danger">При отмене плата не возвращается.</div>
            </div>
          </CyberPanel>
        </div>
        <div className="CyberNet__actions">
          <CutButton icon="eject" tone="red-dark" onClick={() => act('cancel')}>
            {paid ? 'Отменить и забрать' : 'Забрать вещь'}
          </CutButton>
          {paid ? (
            <>
              <CutButton icon="rotate-left" disabled={pending || !changed} onClick={() => act('reset')}>
                Сбросить
              </CutButton>
              <CutButton icon="check" tone="cyan-light" disabled={pending || !changed} onClick={() => act('confirm')}>
                Подтвердить
              </CutButton>
            </>
          ) : (
            <CutButton icon="credit-card" tone="cyan-light" onClick={() => act('pay', { color: ink, index })}>
              Оплатить примерку · {fee} кр.
            </CutButton>
          )}
        </div>
      </Window.Content>
    </Window>
  );
}
