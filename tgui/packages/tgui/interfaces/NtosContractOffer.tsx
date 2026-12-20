// CYBERPUNK BUILD - rebuild and delete before release
import {
  Box,
  Button,
  Collapsible,
  LabeledList,
  Stack,
} from 'tgui-core/components';
import { formatMoney } from 'tgui-core/format';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type Contract = {
  id: number;
  title: string;
  description: string;
  type: string;
  target: string;
  status: string;
  creator: string;
  assignedContractor?: string;
  payment: number;
  deposit: number;
  penalty: number;
  legal: BooleanLike;
  pool: BooleanLike;
  corporation?: string;
  deadline: string;
  requiredAmount: number;
  deliveredAmount: number;
  requiredPercent: number;
  canAccept: BooleanLike;
  canRefuse: BooleanLike;
  history?: string[];
};

type Data = {
  contract?: Contract;
};

export const NtosContractOffer = () => {
  const { act, data } = useBackend<Data>();
  const { contract } = data;

  return (
    <NtosWindow width={560} height={520}>
      <NtosWindow.Content
        scrollable
        className="CyberpunkPanel StyleGuide CyberRecords"
      >
        {!contract ? (
          <CyberPanel title="Предложение контракта">
            <Box className="CyberpunkPanel__Muted">
              Предложение больше недоступно.
            </Box>
          </CyberPanel>
        ) : (
          <CyberPanel
            title={`#${contract.id} ${contract.title}`}
            buttons={
              <Stack>
                <Stack.Item>
                  <Button
                    icon="handshake"
                    disabled={!contract.canAccept}
                    onClick={() => act('accept')}
                  >
                    Принять
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="times"
                    color="bad"
                    disabled={!contract.canRefuse}
                    onClick={() => act('refuse_offer')}
                  >
                    Отказаться
                  </Button>
                </Stack.Item>
              </Stack>
            }
          >
            <LabeledList>
              <LabeledList.Item label="Статус">
                {contract.status}
              </LabeledList.Item>
              <LabeledList.Item label="Тип">{contract.type}</LabeledList.Item>
              <LabeledList.Item label="Цель">
                {contract.target}
              </LabeledList.Item>
              <LabeledList.Item label="Заказчик">
                {contract.creator}
              </LabeledList.Item>
              <LabeledList.Item label="Исполнитель">
                {contract.assignedContractor || 'не назначен'}
              </LabeledList.Item>
              <LabeledList.Item label="Оплата">
                {formatMoney(contract.payment)} кр.
              </LabeledList.Item>
              <LabeledList.Item label="Залог">
                {formatMoney(contract.deposit)} кр.
              </LabeledList.Item>
              <LabeledList.Item label="Штраф">
                {formatMoney(contract.penalty)} кр.
              </LabeledList.Item>
              <LabeledList.Item label="Срок">
                {contract.deadline}
              </LabeledList.Item>
              <LabeledList.Item label="Требование">
                {contract.deliveredAmount}/{contract.requiredAmount}, порог{' '}
                {contract.requiredPercent}%
              </LabeledList.Item>
            </LabeledList>
            {!!contract.description && <Box mt={1}>{contract.description}</Box>}
            <Collapsible title="История">
              {(contract.history || []).map((entry, index) => (
                <Box key={index} className="CyberpunkPanel__Muted">
                  {entry}
                </Box>
              ))}
            </Collapsible>
          </CyberPanel>
        )}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
// CYBERPUNK BUILD - rebuild and delete before release
