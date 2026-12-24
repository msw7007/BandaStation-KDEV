import { Icon } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type Data = {
  capacity: number;
  registrationSeconds: number;
  slots: {
    index: number;
    name: string;
    eta: number;
    integrity: number;
    body?: BooleanLike;
  }[];
  active?: string;
  towing?: BooleanLike;
  parked?: BooleanLike;
  canStore?: BooleanLike;
  storeReason?: string;
  bodyInBay?: string;
  bodyRef?: string;
  canStoreBody?: BooleanLike;
  bodyReason?: string;
  bayClear?: BooleanLike;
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
    towing,
    parked,
    canStore,
    storeReason,
    bodyInBay,
    bodyRef,
    canStoreBody,
    bodyReason,
    bayClear,
    canDispatch,
    unregistered,
    unregisteredRef,
    canRegister,
    registering,
  } = data;

  const bodies = slots.filter((slot) => slot.body).length;
  const bayBlocked = slots.some(
    ({ body, eta }) => eta <= 0 && (body ? !bayClear : !active && !canDispatch),
  );
  const unloading = (
    <p>
      Оборудование с деталями и пустые ящики сохранятся. Содержимое ящиков и
      незакреплённые вещи выгрузят у терминала.
    </p>
  );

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
              Машины {slots.length - bodies}/{capacity}
            </div>
            <div className="StyleGuide__statusPill">
              Кузов {bodies}/1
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
                {towing ? 'Сдать со сцепкой' : 'Вернуть в гараж'}
              </CutButton>
            }
          >
            <b>{active || 'Машина не выдана'}</b>
            {!!towing && (
              <>
                <p>Машину и кузов можно будет вызвать по отдельности.</p>
                {unloading}
              </>
            )}
            {!!active && !canStore && (
              <p>
                {storeReason || (parked
                  ? 'Остановите машину и освободите салон.'
                  : 'Поставьте машину целиком в зону возврата 3×3.')}
              </p>
            )}
          </CyberPanel>
          {!!bodyInBay && (
            <CyberPanel
              title="Кузов в зоне возврата"
              buttons={
                <CutButton
                  icon="warehouse"
                  disabled={!canStoreBody || !bodyRef}
                  onClick={() => act('storeBody', { body: bodyRef })}
                >
                  Сдать кузов
                </CutButton>
              }
            >
              <b>{bodyInBay}</b>
              {!towing && unloading}
              {!canStoreBody && !!bodyReason && <p>{bodyReason}</p>}
            </CyberPanel>
          )}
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
            <p>У каждого персонажа есть отдельное бесплатное место для кузова.</p>
            {!slots.length && <p>Гараж пуст.</p>}
            {bayBlocked && <p>Освободите зону выдачи.</p>}
            {slots.map(({ index, name, integrity, eta, body }) => (
              <div className="CityGarage__vehicle" key={index}>
                <div>
                  <b>{name}</b>
                  <div className="StyleGuide__thinProgressMeta">
                    <span>{body ? 'Кузов' : 'Корпус'}</span>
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
                  icon={body ? 'truck' : 'car'}
                  disabled={!(body ? bayClear : canDispatch) || eta > 0}
                  onClick={() => act('dispatch', { index })}
                >
                  {eta > 0
                    ? `Доставка · ${eta} мин`
                    : body
                      ? 'Вызвать кузов'
                      : 'Вызвать'}
                </CutButton>
              </div>
            ))}
          </CyberPanel>
        </main>
      </Window.Content>
    </Window>
  );
};
