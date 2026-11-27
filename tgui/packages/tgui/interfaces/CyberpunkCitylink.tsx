import { useState } from 'react';
import { Box, Button, Input, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Contact = {
  key: string;
  name: string;
  group: string;
  online: BooleanLike;
};

type Data = {
  ownKey: string;
  contacts: Contact[];
  peer?: string;
  incoming: BooleanLike;
  ringing: BooleanLike;
};

export function CyberpunkCitylink() {
  const { act, data } = useBackend<Data>();
  const [key, setKey] = useState('');
  const [message, setMessage] = useState('');
  const send = () => {
    if (!message.trim()) {
      return;
    }
    act('send', { message });
    setMessage('');
  };

  return (
    <Window width={540} height={455}>
      <Window.Content scrollable>
        <Section title="Ваш ключ">
          <Box color="label" style={{ fontFamily: 'monospace' }}>
            {data.ownKey}
          </Box>
          <Stack mt={1}>
            <Stack.Item grow>
              <Input
                fluid
                maxLength={16}
                placeholder="Ключ абонента"
                value={key}
                onChange={setKey}
              />
            </Stack.Item>
            <Button
              icon="phone"
              disabled={key.trim().length !== 16 || !!data.peer}
              onClick={() => act('call', { key })}
            >
              Вызов
            </Button>
            <Button
              icon="map-marker-alt"
              disabled={key.trim().length !== 16}
              onClick={() => act('locate', { key })}
            >
              На карте
            </Button>
          </Stack>
        </Section>
        {!!data.peer && (
          <Section
            title={data.peer}
            buttons={
              <Button icon="phone-slash" onClick={() => act('hangup')}>
                Завершить
              </Button>
            }
          >
            {data.ringing ? (
              data.incoming ? (
                <Button icon="phone" color="good" onClick={() => act('accept')}>
                  Принять вызов
                </Button>
              ) : (
                <Box>Ожидание ответа…</Box>
              )
            ) : (
              <Stack>
                <Stack.Item grow>
                  <Input
                    fluid
                    maxLength={256}
                    placeholder="Реплика в личный канал"
                    value={message}
                    onChange={setMessage}
                    onEnter={send}
                  />
                </Stack.Item>
                <Button
                  icon="paper-plane"
                  disabled={!message.trim()}
                  onClick={send}
                >
                  Отправить
                </Button>
              </Stack>
            )}
          </Section>
        )}
        <Section title="Контакты">
          {!data.contacts?.length && (
            <Box color="label">Новый контакт можно добавить при осмотре.</Box>
          )}
          {data.contacts?.map((contact) => (
            <Stack key={contact.key} align="center" py={0.5}>
              <Stack.Item grow>
                <Box bold>{contact.name}</Box>
                <Box color="label" fontSize="0.9em">
                  {contact.group} · {contact.online ? 'На связи' : 'Недоступен'}
                </Box>
              </Stack.Item>
              <Button
                icon="phone"
                tooltip="Вызов"
                disabled={!contact.online || !!data.peer}
                onClick={() => act('call', { key: contact.key })}
              />
              <Button
                icon="map-marker-alt"
                tooltip="На карте"
                disabled={!contact.online}
                onClick={() => act('locate', { key: contact.key })}
              />
            </Stack>
          ))}
        </Section>
      </Window.Content>
    </Window>
  );
}
