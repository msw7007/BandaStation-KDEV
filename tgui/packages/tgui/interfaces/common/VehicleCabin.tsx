import { useState } from 'react';
import { Box, LabeledList, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { BinarySwitch, CutButton } from './CyberpunkControls';
import { RevenueSplit } from './RevenueSplit';

type Tariff = { base: number; distance: number; wait: number };
type Cabin = {
  driver: BooleanLike;
  doors: BooleanLike;
  locked: BooleanLike;
  broken: BooleanLike;
  belt: BooleanLike;
  pull: BooleanLike;
  trip?: number;
  merchant?: string;
  editable: BooleanLike;
  tariff?: Tariff;
  fares?: { name: string; due: number }[];
  share?: number;
  limit?: number;
};

const fields: Record<keyof Tariff, string> = {
  base: 'Посадка',
  distance: 'За 10 клеток пути',
  wait: 'За минуту стоянки',
};

function FareEditor({ tariff }: { tariff: Tariff }) {
  const { act } = useBackend<Cabin>();
  const [values, set] = useState(tariff);
  const keys = Object.keys(fields) as (keyof Tariff)[];
  const invalid = Object.values(values).some(
    (v) => !Number.isInteger(v) || v < 0 || v > 5000,
  );
  return (
    <>
      <LabeledList>
        {keys.map((field) => (
          <LabeledList.Item key={field} label={fields[field]}>
            <input
              type="number"
              min={0}
              max={5000}
              style={{ width: '6rem' }}
              className="StyleGuide__textInput"
              aria-label={fields[field]}
              value={values[field]}
              onChange={(e) =>
                set({ ...values, [field]: Number(e.currentTarget.value) })
              }
            />{' '}
            кр.
          </LabeledList.Item>
        ))}
      </LabeledList>
      <Box mt={1}>
        {keys.some((key) => tariff[key] !== values[key]) ? (
          <CutButton
            disabled={invalid}
            icon="check"
            onClick={() => act('setTariff', values)}
          >
            Сохранить тариф
          </CutButton>
        ) : (
          <CutButton icon="taxi" onClick={() => act('startTaxi')}>
            Включить таксометр
          </CutButton>
        )}
      </Box>
    </>
  );
}

function DriverShare({ limit, current }: { limit: number; current: number }) {
  const { act } = useBackend<Cabin>();
  const [share, setShare] = useState(current);
  return (
    <>
      <RevenueSplit limit={limit} share={share} onChange={setShare} />
      {current !== share && (
        <CutButton onClick={() => act('taxiShare', { share })}>
          Сохранить долю HoloPay
        </CutButton>
      )}
    </>
  );
}

export function VehicleCabin() {
  const { data, act } = useBackend<Cabin>();
  const { tariff, driver, fares, trip } = data;
  return (
    <Window width={415} height={tariff ? 525 : 235} title="Салон">
      <Window.Content scrollable>
        <Section title={driver ? 'Водитель' : 'Пассажир'}>
          {!!data.pull && (
            <Box mb={1}>
              <CutButton
                tone="red-light"
                icon="hand-paper"
                onClick={() => act('resist')}
              >
                Сопротивляться
              </CutButton>
            </Box>
          )}
          <BinarySwitch
            label="Ремень безопасности"
            checked={!!data.belt}
            onClick={() => act('belt')}
          />
          {!!data.doors && (
            <Box mt={1}>
              {data.broken ? (
                <Box color="bad">Стекло разбито, замок не держит</Box>
              ) : (
                <BinarySwitch
                  label="Блокировка дверей снаружи"
                  disabled={!driver}
                  checked={!!data.locked}
                  onClick={() => act('lock')}
                />
              )}
            </Box>
          )}
        </Section>
        {tariff && (
          <Section title={`Такси · ${data.merchant}`}>
            {data.editable && !trip ? (
              <FareEditor key={JSON.stringify(tariff)} tariff={tariff} />
            ) : (
              <>
                <LabeledList>
                  {(Object.keys(fields) as (keyof Tariff)[]).map((field) => (
                    <LabeledList.Item key={field} label={fields[field]}>
                      {tariff[field]} кр.
                    </LabeledList.Item>
                  ))}
                </LabeledList>
                {!trip && !!driver && (
                  <CutButton icon="taxi" onClick={() => act('startTaxi')}>
                    Включить таксометр
                  </CutButton>
                )}
                {!trip && !driver && (
                  <Box mt={1} color="label">
                    Таксометр выключен
                  </Box>
                )}
              </>
            )}
            {!trip && data.limit !== undefined && (
              <DriverShare
                key={data.share}
                limit={data.limit}
                current={data.share || 0}
              />
            )}
            {!!trip && (
              <Box mt={1}>
                {fares?.map((row, i) => (
                  <Stack key={i} justify="space-between">
                    <Stack.Item>{driver ? row.name : 'Ваш счёт'}</Stack.Item>
                    <Stack.Item bold color="cyan">
                      {row.due} кр.
                    </Stack.Item>
                  </Stack>
                ))}
                {driver ? (
                  <Box mt={1}>
                    {!fares?.length && (
                      <Box mb={1} color="label">
                        Никто ещё не принял тариф
                      </Box>
                    )}
                    <CutButton
                      tone="red-dark"
                      icon="stop"
                      onClick={() => act('stopTaxi', { trip })}
                    >
                      Завершить и рассчитать всех
                    </CutButton>
                  </Box>
                ) : (
                  <>
                    <Box my={1} color="label">
                      Оплата с личного счёта при выходе или завершении поездки.
                    </Box>
                    {!fares?.length && (
                      <CutButton
                        key={trip}
                        icon="check"
                        confirmContent="Подтвердить оплату"
                        onClick={() => act('acceptFare', { trip })}
                      >
                        Принять тариф
                      </CutButton>
                    )}
                  </>
                )}
              </Box>
            )}
          </Section>
        )}
      </Window.Content>
    </Window>
  );
}
