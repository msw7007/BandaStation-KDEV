import { Box, LabeledList, Stack, Table } from 'tgui-core/components';
import { formatMoney } from 'tgui-core/format';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type BusinessRegistryEntry = {
  id: number;
  name: string;
  direction: string;
  registeredTo: string;
  owner: string;
  area: string;
  taxDebt: number;
  taxPaid: number;
  taxRate: number;
  status: string;
};

type Data = {
  accountName?: string;
  businesses: BusinessRegistryEntry[];
};

export const NtosBusinessRegistry = () => {
  const { data } = useBackend<Data>();
  const { accountName, businesses = [] } = data;

  return (
    <NtosWindow width={760} height={560}>
      <NtosWindow.Content
        scrollable
        className="CyberpunkPanel StyleGuide CyberRecords"
      >
        <CyberPanel title="Городской реестр предприятий">
          <LabeledList>
            <LabeledList.Item label="Пользователь">
              {accountName || 'общий терминал'}
            </LabeledList.Item>
            <LabeledList.Item label="Зарегистрировано">
              {businesses.length}
            </LabeledList.Item>
          </LabeledList>
        </CyberPanel>

        <CyberPanel title="Легальные предприятия">
          {!businesses.length ? (
            <Box className="CyberpunkPanel__Muted">
              В городе нет зарегистрированных предприятий.
            </Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell collapsing>ID</Table.Cell>
                <Table.Cell>Название</Table.Cell>
                <Table.Cell>Направление</Table.Cell>
                <Table.Cell>Район</Table.Cell>
                <Table.Cell>Статус</Table.Cell>
              </Table.Row>
              {businesses.map((business) => (
                <Table.Row key={business.id}>
                  <Table.Cell>#{business.id}</Table.Cell>
                  <Table.Cell>
                    <Stack vertical>
                      <Stack.Item>{business.name}</Stack.Item>
                      <Stack.Item className="CyberpunkPanel__Muted">
                        {business.owner} / {business.registeredTo}
                      </Stack.Item>
                    </Stack>
                  </Table.Cell>
                  <Table.Cell>{business.direction}</Table.Cell>
                  <Table.Cell>{business.area}</Table.Cell>
                  <Table.Cell>
                    {business.status} · налог {business.taxRate}% · долг{' '}
                    {formatMoney(business.taxDebt)} кр. · уплачено{' '}
                    {formatMoney(business.taxPaid)} кр.
                  </Table.Cell>
                </Table.Row>
              ))}
            </Table>
          )}
        </CyberPanel>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
