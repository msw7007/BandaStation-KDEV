// CYBERPUNK BUILD - rebuild and delete before release
import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  LabeledList,
  Stack,
  Table,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type TerminalContract = {
  id: number;
  title: string;
  type: string;
  target: string;
  progress: string;
  compatible: BooleanLike;
  canDispatchCourier?: BooleanLike;
};

type TerminalMail = {
  id: number;
  label: string;
  sender: string;
  item: string;
  contractId?: number;
  source: string;
};

type Data = {
  terminal: string;
  online: BooleanLike;
  hasRelay: BooleanLike;
  heldItem?: string;
  contracts: TerminalContract[];
  mail: TerminalMail[];
};

export const CyberpunkContractTerminal = () => {
  const { act, data } = useBackend<Data>();
  const {
    terminal,
    online,
    hasRelay,
    heldItem,
    contracts = [],
    mail = [],
  } = data;
  const [recipient, setRecipient] = useState('');

  return (
    <Window width={620} height={560}>
      <Window.Content
        scrollable
        className="CyberpunkPanel StyleGuide CyberRecords"
      >
        <CyberPanel
          title="Терминал контрактов"
          buttons={
            !!hasRelay && (
              <Button icon="network-wired" onClick={() => act('relay')}>
                Сетевое реле
              </Button>
            )
          }
        >
          <LabeledList>
            <LabeledList.Item label="Терминал">
              {terminal || 'неизвестен'}
            </LabeledList.Item>
            <LabeledList.Item label="Статус">
              {online ? 'в сети' : 'отключён'}
            </LabeledList.Item>
            <LabeledList.Item label="В руке">
              {heldItem || 'ничего'}
            </LabeledList.Item>
          </LabeledList>
        </CyberPanel>

        <CyberPanel title="Грузы">
          <Stack>
            <Stack.Item grow>
              <Button
                fluid
                icon="box"
                disabled={!heldItem || !online}
                onClick={() => act('submit_held')}
              >
                Сдать груз по контракту
              </Button>
            </Stack.Item>
          </Stack>
          <Stack mt={1}>
            <Stack.Item grow>
              <Input
                fluid
                placeholder="Имя получателя"
                value={recipient}
                onChange={setRecipient}
              />
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="paper-plane"
                disabled={!heldItem || !recipient || !online}
                onClick={() => act('send_mail', { recipient })}
              >
                Отправить предмет
              </Button>
            </Stack.Item>
          </Stack>
        </CyberPanel>

        <CyberPanel title={`Входящие (${mail.length})`}>
          {!mail.length ? (
            <Box className="CyberpunkPanel__Muted">
              Для этой карты нет отправлений.
            </Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell>Предмет</Table.Cell>
                <Table.Cell>Отправитель</Table.Cell>
                <Table.Cell>Источник</Table.Cell>
                <Table.Cell collapsing />
              </Table.Row>
              {mail.map((entry) => (
                <Table.Row key={entry.id}>
                  <Table.Cell>{entry.item || entry.label}</Table.Cell>
                  <Table.Cell>{entry.sender}</Table.Cell>
                  <Table.Cell>{entry.source}</Table.Cell>
                  <Table.Cell collapsing>
                    <Button
                      icon="inbox"
                      disabled={!online}
                      onClick={() => act('claim_mail', { id: entry.id })}
                    >
                      Забрать
                    </Button>
                  </Table.Cell>
                </Table.Row>
              ))}
            </Table>
          )}
        </CyberPanel>

        <CyberPanel title={`Подходящие контракты (${contracts.length})`}>
          {!contracts.length ? (
            <Box className="CyberpunkPanel__Muted">
              На этом терминале нет подходящих контрактов.
            </Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell collapsing>ID</Table.Cell>
                <Table.Cell>Название</Table.Cell>
                <Table.Cell>Тип</Table.Cell>
                <Table.Cell>Цель</Table.Cell>
                <Table.Cell collapsing>Прогресс</Table.Cell>
                <Table.Cell collapsing />
              </Table.Row>
              {contracts.map((contract) => (
                <Table.Row key={contract.id}>
                  <Table.Cell collapsing>#{contract.id}</Table.Cell>
                  <Table.Cell>{contract.title}</Table.Cell>
                  <Table.Cell>{contract.type}</Table.Cell>
                  <Table.Cell>{contract.target}</Table.Cell>
                  <Table.Cell collapsing>{contract.progress}</Table.Cell>
                  <Table.Cell collapsing>
                    <Button
                      icon="truck"
                      disabled={
                        !online || !heldItem || !contract.canDispatchCourier
                      }
                      onClick={() =>
                        act('dispatch_ai_courier', { id: contract.id })
                      }
                    >
                      Курьер
                    </Button>
                  </Table.Cell>
                </Table.Row>
              ))}
            </Table>
          )}
        </CyberPanel>
      </Window.Content>
    </Window>
  );
};
