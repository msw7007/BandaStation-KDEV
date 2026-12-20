import { Box, Button, LabeledList, Stack, Table } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type Contract = {
  id: number;
  title: string;
  type: string;
  target: string;
  status: string;
  creator: string;
  contractor?: string;
  payment: number;
  deposit: number;
  deadline: string;
  canAccept: BooleanLike;
  canRefuse: BooleanLike;
  canAct: BooleanLike;
};

type Stats = {
  accepted: number;
  completed: number;
  failed: number;
  open: number;
  success_percent: number;
};

type Data = {
  contracts: Contract[];
  stats?: Stats;
};

export const CyberpunkContractPhone = () => {
  const { act, data } = useBackend<Data>();
  const { contracts = [], stats } = data;

  return (
    <Window width={680} height={560}>
      <Window.Content
        scrollable
        className="CyberpunkPanel StyleGuide CyberRecords"
      >
        <CyberPanel title="Работа по контрактам">
          <LabeledList>
            <LabeledList.Item label="Открыто">
              {stats?.open ?? 0}
            </LabeledList.Item>
            <LabeledList.Item label="Выполнено">
              {stats?.completed ?? 0}
            </LabeledList.Item>
            <LabeledList.Item label="Успешность">
              {stats?.success_percent ?? 0}%
            </LabeledList.Item>
          </LabeledList>
        </CyberPanel>

        <CyberPanel title={`Контракты (${contracts.length})`}>
          {!contracts.length ? (
            <Box color="label">Доступных контрактов нет.</Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell collapsing>ID</Table.Cell>
                <Table.Cell>Задание</Table.Cell>
                <Table.Cell>Цель</Table.Cell>
                <Table.Cell collapsing>Оплата</Table.Cell>
                <Table.Cell collapsing>Срок</Table.Cell>
                <Table.Cell collapsing />
              </Table.Row>
              {contracts.map((contract) => (
                <Table.Row key={contract.id}>
                  <Table.Cell collapsing>#{contract.id}</Table.Cell>
                  <Table.Cell>
                    <Stack vertical>
                      <Stack.Item>{contract.title}</Stack.Item>
                      <Stack.Item color="label">
                        {contract.type} / {contract.status} / {contract.creator}
                      </Stack.Item>
                    </Stack>
                  </Table.Cell>
                  <Table.Cell>{contract.target}</Table.Cell>
                  <Table.Cell collapsing>{contract.payment}</Table.Cell>
                  <Table.Cell collapsing>{contract.deadline}</Table.Cell>
                  <Table.Cell collapsing>
                    <Button
                      icon="check"
                      tooltip="Принять"
                      disabled={!contract.canAccept}
                      onClick={() => act('accept', { id: contract.id })}
                    />
                    <Button
                      icon="xmark"
                      color="bad"
                      tooltip="Отказаться"
                      disabled={!contract.canRefuse}
                      onClick={() => act('refuse', { id: contract.id })}
                    />
                    <Button
                      icon="location-crosshairs"
                      tooltip="Проверить выполнение"
                      disabled={!contract.canAct}
                      onClick={() => act('check', { id: contract.id })}
                    />
                    <Button
                      icon="file-shield"
                      tooltip="Раскрыть сведения"
                      onClick={() => act('disclose', { id: contract.id })}
                    />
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
