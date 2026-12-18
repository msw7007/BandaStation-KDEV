import { Icon } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type Data = {
  capacity: number;
  registrationSeconds: number;
  slots: { index: number; name: string; eta: number; integrity: number }[];
  active?: string;
  parked?: BooleanLike;
  canStore?: BooleanLike;
  canDispatch?: BooleanLike;
  unregistered?: string;
  unregisteredRef?: string;
  canRegister?: BooleanLike;
  registering?: BooleanLike;
};

export const CyberpunkGarage = () => {
  const { act, data } = useBackend<Data>();
  const {
    capacity,
    registrationSeconds,
    slots,
    active,
    parked,
    canStore,
    canDispatch,
    unregistered,
    unregisteredRef,
    canRegister,
    registering,
  } = data;

  return (
    <Window width={490} height={506}>
      <Window.Content scrollable>
        <main className="CharacterSetup StyleGuide CityGarage">
          <header className="StyleGuide__compactHeader">
            <div>
              <span className="StyleGuide__eyebrow">Транспорт</span>
              <h1>
                <Icon name="warehouse" /> Гараж
              </h1>
            </div>
            <div className="StyleGuide__statusPill">
              {slots.length} / {capacity}
            </div>
          </header>
          <CyberPanel
            title="В городе"
            buttons={
              <CutButton
                icon="warehouse"
                disabled={!canStore}
                onClick={() => act('store')}
              >
                Вернуть в гараж
              </CutButton>
            }
          >
            <b>{active || 'Машина не выдана'}</b>
            {!!active && !canStore && (
              <p>
                {parked
                  ? 'Остановите машину и освободите салон.'
                  : 'Поставьте машину целиком в зону возврата 3×3.'}
              </p>
            )}
          </CyberPanel>
          <CyberPanel
            title="Регистрация"
            buttons={
              <CutButton
                icon="id-card"
                disabled={!canRegister || !!registering}
                onClick={() => act('register', { car: unregisteredRef })}
              >
                {registering
                  ? 'Регистрация…'
                  : `Оформить · ${registrationSeconds} с`}
              </CutButton>
            }
          >
            {registering
              ? 'Идёт регистрация. Оставайтесь у терминала.'
              : unregistered ||
                'Поставьте свободную машину целиком в зону 3×3.'}
            {!!unregistered && !registering && !canRegister && (
              <p>
                Остановите машину, освободите салон и проверьте места в гараже.
              </p>
            )}
          </CyberPanel>
          <CyberPanel title="Мой транспорт">
            {!slots.length && <p>Гараж пуст.</p>}
            {slots.length > 0 && !active && !canDispatch && (
              <p>Освободите зону выдачи.</p>
            )}
            {slots.map(({ index, name, integrity, eta }) => (
              <div className="CityGarage__vehicle" key={index}>
                <div>
                  <b>{name}</b>
                  <div className="StyleGuide__thinProgressMeta">
                    <span>Корпус</span>
                    <b>{integrity}%</b>
                  </div>
                  <div className="StyleGuide__thinProgressTrack">
                    <div
                      style={{
                        width: `${Math.min(100, Math.max(0, integrity))}%`,
                      }}
                    />
                  </div>
                </div>
                <CutButton
                  icon="car"
                  disabled={!canDispatch || eta > 0}
                  onClick={() => act('dispatch', { index })}
                >
                  {eta > 0 ? "Доставка · " + eta + " мин" : "Вызвать"}
                </CutButton>
              </div>
            ))}
          </CyberPanel>
        </main>
      </Window.Content>
    </Window>
  );
};
