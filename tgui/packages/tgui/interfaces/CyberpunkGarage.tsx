import { Box, Button, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  capacity: number;
  registrationSeconds: number;
  slots: { index: number; name: string; integrity: number }[];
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
    <Window width={410} height={395}>
      <Window.Content className="CyberpunkPanel" scrollable>
        <Section
          title="Транспорт в городе"
          buttons={
            <Button
              icon="warehouse"
              disabled={!canStore}
              onClick={() => act('store')}
            >
              Поставить в гараж
            </Button>
          }
        >
          <Box bold>{active || 'Машина не выдана'}</Box>
          {!!active && (
            <Box className="CyberpunkPanel__Muted">
              {parked
                ? 'Машина в зоне. Остановитесь и освободите салон.'
                : 'Для возврата поставьте машину целиком в зону 3×3.'}
            </Box>
          )}
        </Section>
        <Section
          title="Регистрация"
          buttons={
            <Button
              icon="id-card"
              disabled={!canRegister}
              onClick={() => act('register', { car: unregisteredRef })}
            >
              Зарегистрировать · {registrationSeconds} сек
            </Button>
          }
        >
          <Box className="CyberpunkPanel__Muted">
            {registering
              ? 'Идёт регистрация. Оставайтесь у терминала.'
              : unregistered ||
                'Поставьте свободную машину целиком в зону 3×3.'}
          </Box>
          {!!unregistered && !registering && !canRegister && (
            <Box className="CyberpunkPanel__Muted">
              Остановите машину, освободите салон и проверьте места в гараже.
            </Box>
          )}
        </Section>
        <Section title={`В гараже ${slots.length}/${capacity}`}>
          {slots.length === 0 && <Box>Гараж пуст.</Box>}
          <Stack vertical>
            {slots.map(({ index, name, integrity }) => (
              <Stack.Item key={index}>
                <Stack align="center">
                  <Stack.Item grow>
                    <Box bold>{name}</Box>
                    <Box className="CyberpunkPanel__Muted">
                      Корпус {integrity}%
                    </Box>
                  </Stack.Item>
                  <Stack.Item>
                    <Button
                      icon="car"
                      disabled={!canDispatch}
                      onClick={() => act('dispatch', { index })}
                    >
                      Вызвать
                    </Button>
                  </Stack.Item>
                </Stack>
              </Stack.Item>
            ))}
          </Stack>
          {slots.length > 0 && !active && !canDispatch && (
            <Box mt={1} className="CyberpunkPanel__Muted">
              Освободите зону выдачи.
            </Box>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
