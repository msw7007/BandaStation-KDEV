// CYBERPUNK BUILD - rebuild and delete before release
import {
  Box,
  Button,
  LabeledList,
  ProgressBar,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { VehicleCabin } from './common/VehicleCabin';

export const CyberpunkVehicle = () => {
  const { act, data } = useBackend();
  if (data.cabin) {
    return <VehicleCabin />;
  }
  const {
    name,
    integrity,
    maxIntegrity,
    fuel,
    maxFuel,
    resourceType,
    speed,
    maxSpeed,
    surfaceGrip,
    drift,
    occupants,
    maxOccupants,
    mechanisms,
    mechanismSlots,
    canRemovePart,
    mechanismData = [],
    parts = [],
    vectors = {},
  } = data;

  return (
    <Window width={560} height={520}>
      <Window.Content scrollable className="CyberpunkPanel">
        <Stack vertical>
          <Stack.Item>
            <Section title={name}>
              <LabeledList>
                <LabeledList.Item label="Корпус">
                  <ProgressBar
                    minValue={0}
                    maxValue={maxIntegrity}
                    value={integrity}
                    ranges={{
                      good: [maxIntegrity * 0.6, maxIntegrity],
                      average: [maxIntegrity * 0.25, maxIntegrity * 0.6],
                      bad: [0, maxIntegrity * 0.25],
                    }}
                  >
                    {integrity} / {maxIntegrity}
                  </ProgressBar>
                </LabeledList.Item>
                <LabeledList.Item label="Ресурс">
                  <ProgressBar
                    minValue={0}
                    maxValue={maxFuel}
                    value={fuel}
                    ranges={{
                      good: [maxFuel * 0.5, maxFuel],
                      average: [maxFuel * 0.15, maxFuel * 0.5],
                      bad: [0, maxFuel * 0.15],
                    }}
                  >
                    {resourceType}: {fuel} / {maxFuel}
                  </ProgressBar>
                </LabeledList.Item>
                <LabeledList.Item label="Скорость">
                  {speed} / {maxSpeed} пикс./с {drift ? '(занос)' : ''}
                </LabeledList.Item>
                <LabeledList.Item label="Сцепление">
                  {surfaceGrip}
                </LabeledList.Item>
                <LabeledList.Item label="В салоне">
                  {occupants} / {maxOccupants}
                </LabeledList.Item>
                <LabeledList.Item label="Механизмы">
                  {mechanisms} / {mechanismSlots}
                </LabeledList.Item>
              </LabeledList>
            </Section>
          </Stack.Item>

          <Stack.Item>
            <Section title="Движение">
              <Table>
                <Table.Row header>
                  <Table.Cell>Вектор</Table.Cell>
                  <Table.Cell collapsing>X</Table.Cell>
                  <Table.Cell collapsing>Y</Table.Cell>
                </Table.Row>
                {['control', 'directed', 'movement', 'grip'].map((key) => (
                  <Table.Row key={key}>
                    <Table.Cell>{key}</Table.Cell>
                    <Table.Cell>{vectors[key]?.x ?? 0}</Table.Cell>
                    <Table.Cell>{vectors[key]?.y ?? 0}</Table.Cell>
                  </Table.Row>
                ))}
              </Table>
            </Section>
          </Stack.Item>

          <Stack.Item>
            <Section title="Детали Старлайт">
              {parts.map((part) => (
                <Box key={part.category} className="CyberpunkPanel__Card">
                  <LabeledList>
                    <LabeledList.Item label={part.name}>
                      <ProgressBar
                        minValue={0}
                        maxValue={part.maxHealth}
                        value={part.health}
                        ranges={{
                          good: [part.maxHealth * 0.6, part.maxHealth],
                          average: [
                            part.maxHealth * 0.25,
                            part.maxHealth * 0.6,
                          ],
                          bad: [0, part.maxHealth * 0.25],
                        }}
                      >
                        {part.health} / {part.maxHealth}
                      </ProgressBar>
                    </LabeledList.Item>
                    <LabeledList.Item label="Производитель">
                      {part.manufacturer}
                    </LabeledList.Item>
                    <LabeledList.Item label="Эффект">
                      {part.effect}
                    </LabeledList.Item>
                  </LabeledList>
                  <Button
                    icon="wrench"
                    disabled={!canRemovePart}
                    tooltip="Откройте панель и возьмите ключ и отвёртку в разные руки."
                    onClick={() => act('removePart', { ref: part.ref })}
                  >
                    Снять деталь
                  </Button>
                </Box>
              ))}
            </Section>
          </Stack.Item>

          <Stack.Item>
            <Section title="Установленные механизмы">
              {!mechanismData.length && (
                <Box className="CyberpunkPanel__Muted">
                  Механизмы не установлены.
                </Box>
              )}
              {!!mechanismData.length && (
                <Table>
                  <Table.Row header>
                    <Table.Cell>Название</Table.Cell>
                    <Table.Cell collapsing>Прочность</Table.Cell>
                    <Table.Cell collapsing />
                  </Table.Row>
                  {mechanismData.map((mechanism) => (
                    <Table.Row key={mechanism.index}>
                      <Table.Cell>{mechanism.name}</Table.Cell>
                      <Table.Cell>
                        {mechanism.integrity} / {mechanism.maxIntegrity}
                      </Table.Cell>
                      <Table.Cell>
                        <Button
                          icon="eject"
                          tooltip="Извлечь механизм"
                          onClick={() =>
                            act('ejectMechanism', { index: mechanism.index })
                          }
                        />
                      </Table.Cell>
                    </Table.Row>
                  ))}
                </Table>
              )}
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
// CYBERPUNK BUILD - rebuild and delete before release
