import { useState } from 'react';
import { Box, Button, Input, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';

type AppCrackerData = {
  log: string[];
  connected: BooleanLike;
  connectedName: string;
  connectedDns: string;
  selected: BooleanLike;
  selectedName: string;
  selectedDns: string;
  cracking: BooleanLike;
  nextCrack: number;
  integrity: number;
};

export const NtosAppCracker = () => {
  const { act, data } = useBackend<AppCrackerData>();
  const {
    log = [],
    connected,
    connectedName,
    connectedDns,
    selected,
    selectedName,
    selectedDns,
    cracking,
    nextCrack,
    integrity,
  } = data;
  const [command, setCommand] = useState('');

  const submit = (value = command) => {
    const trimmed = value.trim();
    if (!trimmed) {
      return;
    }
    act('submit', { command: trimmed });
    setCommand('');
  };

  return (
    <NtosWindow width={760} height={560}>
      <NtosWindow.Content className="CyberpunkPanel StyleGuide">
        <Stack vertical fill>
          <Stack.Item>
            <Section
              title="Взлом приложений"
              buttons={
                <Button icon="trash" onClick={() => act('clear')}>
                  Очистить
                </Button>
              }
            >
              <Stack>
                <Stack.Item grow>
                  <Box color="label">Узел</Box>
                  <Box>
                    {connected ? `${connectedDns} ${connectedName}` : '—'}
                  </Box>
                </Stack.Item>
                <Stack.Item grow>
                  <Box color="label">Объект</Box>
                  <Box>
                    {selected ? `${selectedDns} ${selectedName}` : '—'}
                  </Box>
                </Stack.Item>
                <Stack.Item>
                  <Box color="label">ЛЁД</Box>
                  <Box>{connected ? `${integrity}%` : '-'}</Box>
                </Stack.Item>
                <Stack.Item>
                  <Box color="label">Взлом</Box>
                  <Box color={cracking ? 'orange' : 'good'}>
                    {cracking ? `${nextCrack} с` : 'ожидание'}
                  </Box>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Section fill scrollable title="Терминал">
              <Box
                style={{
                  fontFamily: 'monospace',
                  whiteSpace: 'pre-wrap',
                  lineHeight: '1.35',
                }}
              >
                {log.map((line, index) => (
                  <Box key={index} color={line.includes('ERR') ? 'bad' : line.includes('TRACE') ? 'orange' : undefined}>
                    {line}
                  </Box>
                ))}
              </Box>
            </Section>
          </Stack.Item>
          <Stack.Item>
            <Section>
              <Stack>
                <Stack.Item grow>
                  <Input
                    autoFocus
                    fluid
                    value={command}
                    placeholder="help"
                    onChange={(value: string) => setCommand(value)}
                    onEnter={(value: string) => submit(value)}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button icon="terminal" onClick={() => submit()}>
                    Выполнить
                  </Button>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
        </Stack>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
