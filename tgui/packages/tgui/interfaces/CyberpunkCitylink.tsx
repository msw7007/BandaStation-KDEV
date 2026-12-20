import { useState } from 'react';
import { Box, Button, Input, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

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

  return (
    <Window width={540} height={455}>
      <Window.Content
        scrollable
        className="CyberpunkPanel StyleGuide CyberRecords"
      >
        <CyberPanel title="Ваш ключ">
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
            <CutButton
              icon="phone"
              disabled={key.trim().length !== 16 || !!data.peer}
              onClick={() => act('call', { key })}
            >
              Вызов
            </CutButton>
            <CutButton
              icon="map-marker-alt"
              disabled={key.trim().length !== 16}
              onClick={() => act('locate', { key })}
            >
              На карте
            </CutButton>
          </Stack>
        </CyberPanel>
        {!!data.peer && (
          <CyberPanel
            title={data.peer}
            buttons={
              <CutButton
                icon="phone-slash"
                tone="red-dark"
                onClick={() => act('hangup')}
              >
                {data.ringing
                  ? data.incoming
                    ? 'Отклонить'
                    : 'Отменить'
                  : 'Завершить'}
              </CutButton>
            }
          >
            {data.ringing ? (
              data.incoming ? (
                <CutButton icon="phone" onClick={() => act('accept')}>
                  Принять вызов
                </CutButton>
              ) : (
                <Box>Ожидание ответа…</Box>
              )
            ) : (
              <Box>
                Связь установлена. Говорите как обычно. Голограмму услышат рядом
                с собеседником.
              </Box>
            )}
          </CyberPanel>
        )}
        <CyberPanel title="Контакты">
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
                icon="id-card"
                tooltip="Открыть паспорт"
                disabled={!contact.online}
                onClick={() => act('passport', { key: contact.key })}
              />
              <Button
                icon="phone"
                tooltip="Вызов"
                disabled={!contact.online || !!data.peer}
                onClick={() => act('call', { key: contact.key })}
              />
              <Button
                icon="file-invoice-dollar"
                tooltip="HoloPay · Выставить счёт"
                disabled={!contact.online}
                onClick={() => act('invoice', { key: contact.key })}
              />
              <Button
                icon="map-marker-alt"
                tooltip="На карте"
                disabled={!contact.online}
                onClick={() => act('locate', { key: contact.key })}
              />
            </Stack>
          ))}
        </CyberPanel>
      </Window.Content>
    </Window>
  );
}
