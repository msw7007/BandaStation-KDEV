import {
  Box,
  Button,
  NoticeBox,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  proper_name: string;
  wires: Wire[];
  status: string[];
};

type Wire = {
  color: string;
  shownColor: string;
  cut: BooleanLike;
  attached: BooleanLike;
  wire: string;
};

export const Wires = (props) => {
  const { data } = useBackend<Data>();
  const { proper_name, status = [], wires = [] } = data;
  const dynamicHeight = 150 + wires.length * 30 + (proper_name ? 30 : 0);

  return (
    <Window width={350} height={dynamicHeight} theme="cyberpunk">
      <Window.Content className="CyberpunkPanel StyleGuide">
        <Stack fill vertical>
          {!!proper_name && (
            <Stack.Item>
              <NoticeBox textAlign="center">
                {proper_name} Wire Configuration
              </NoticeBox>
            </Stack.Item>
          )}
          <Stack.Item grow>
            <Section fill>
              <WireMap />
            </Section>
          </Stack.Item>
          {!!status.length && (
            <Stack.Item>
              <Section>
                {status.map((status) => (
                  <Box key={status}>{status}</Box>
                ))}
              </Section>
            </Stack.Item>
          )}
        </Stack>
      </Window.Content>
    </Window>
  );
};

const WireMap = () => {
  const { act, data } = useBackend<Data>();

  return (
    <Table>
      {data.wires?.map((wire) => {
        const color = wire.shownColor.replace(' ', '');
        const params = { wire: wire.color };
        return (
          <Table.Row
            key={wire.color}
            className="candystripe"
            onMouseEnter={() => act('inspect_wire', params)}
          >
            <Table.Cell collapsing color={color}>
              {wire.shownColor}
            </Table.Cell>
            <Table.Cell color={color}>
              {!!wire.wire && <i>({wire.wire})</i>}
            </Table.Cell>
            <Table.Cell collapsing textAlign="right" py={0.25}>
              <Button
                content={wire.cut ? 'Mend' : 'Cut'}
                onClick={() => act('cut', params)}
              />
              <Button content="Pulse" onClick={() => act('pulse', params)} />
              <Button
                content={wire.attached ? 'Detach' : 'Attach'}
                onClick={() => act('attach', params)}
              />
            </Table.Cell>
          </Table.Row>
        );
      })}
    </Table>
  );
};
