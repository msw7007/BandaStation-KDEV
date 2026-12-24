import { useState } from 'react';
import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  flesh: number;
  biomass: number;
  mutagen: number;
  growth?: { remaining: number; duration: number };
  sample?: { name: string; ref: string; genotype: string; tissueOnly?: boolean };
  hasNeutralAllele?: boolean;
  tissues?: { name: string; effects: string }[];
};

export const Biogenics = () => {
  const { act, data } = useBackend<Data>();
  const {
    flesh = 0,
    biomass = 0,
    mutagen = 0,
    growth,
    hasNeutralAllele,
    sample,
    tissues = [],
  } = data;
  const [minutesSaved, setMinutesSaved] = useState(0);
  const canGrowTissue = flesh >= 10 && biomass >= 5;
  const sampleRef = sample?.ref;

  return (
    <Window
      title="Станция биогеники"
      width={660}
      height={595}
      theme="cyberpunk"
    >
      <Window.Content
        scrollable
        className="DnaConsole CyberpunkPanel StyleGuide"
      >
        <Stack vertical>
          <Stack.Item>
            <Section
              title="Проба"
              buttons={
                sample ? (
                  <Button
                    icon="eject"
                    content="Извлечь"
                    disabled={!!growth}
                    onClick={() => act('eject', { sampleRef })}
                  />
                ) : (
                  <Button
                    icon="vial"
                    content="Выдать картридж"
                    onClick={() => act('dispense')}
                  />
                )
              }
            >
              {sample ? (
                <LabeledList>
                  <LabeledList.Item label="Картридж">
                    {sample.name}
                  </LabeledList.Item>
                  <LabeledList.Item label="Генотип">
                    <Box bold color="label">
                      {sample.genotype}
                    </Box>
                  </LabeledList.Item>
                </LabeledList>
              ) : (
                <Box>
                  Нажмите картриджем ЛКМ по животному или персонажу и вставьте
                  пробу в станцию. От персонажа можно вырастить органы и кожу.
                </Box>
              )}
            </Section>
          </Stack.Item>
          <Stack.Item>
            <Section title="Резервуар">
              <Stack wrap>
                <Stack.Item grow>
                  Синтеплоть <b>{Number(flesh.toFixed(1))} ед.</b>
                </Stack.Item>
                <Stack.Item grow>
                  Биомасса <b>{Number(biomass.toFixed(1))} ед.</b>
                </Stack.Item>
                <Stack.Item grow>
                  Мутаген <b>{Number(mutagen.toFixed(1))} ед.</b>
                </Stack.Item>
              </Stack>
              <Box mt={0.5} color="label">
                Для пополнения нажмите на станцию открытой ёмкостью с
                реагентами.
              </Box>
            </Section>
          </Stack.Item>
          {!!growth && (
            <Stack.Item>
              <Section title="Идёт выращивание">
                <ProgressBar
                  value={growth.duration - growth.remaining}
                  minValue={0}
                  maxValue={growth.duration}
                >
                  Осталось {Math.floor(growth.remaining / 60)}:
                  {String(growth.remaining % 60).padStart(2, '0')}
                </ProgressBar>
                <Box mt={0.5} color="label">
                  Результат появится у станции.
                </Box>
              </Section>
            </Stack.Item>
          )}
          {!!sample && !growth && (
            <Stack.Item>
              <Stack>
                {!sample.tissueOnly && <Stack.Item basis="225px">
                  <Stack vertical>
                    <Stack.Item>
                      <Section title="Клонирование">
                        <Box mb={0.5} color="label">
                          Минуты ускорения
                        </Box>
                        <Stack mb={1}>
                          {[0, 1, 2, 3].map((minutes) => (
                            <Stack.Item key={minutes} grow>
                              <Button
                                fluid
                                selected={minutesSaved === minutes}
                                onClick={() => setMinutesSaved(minutes)}
                              >
                                {minutes}
                              </Button>
                            </Stack.Item>
                          ))}
                        </Stack>
                        <Box mb={1}>
                          {4 - minutesSaved} мин · {minutesSaved} мутаций
                        </Box>
                        <Button
                          fluid
                          icon="clone"
                          content="Запустить клонирование"
                          onClick={() =>
                            act('clone', { sampleRef, minutesSaved })
                          }
                        />
                      </Section>
                    </Stack.Item>
                    <Stack.Item>
                      <Section title="Обработка пробы">
                        <Box mb={1} color="label">
                          Меняет нейтральную аллель за 5 ед. нестабильного
                          мутагена.
                        </Box>
                        <Button
                          fluid
                          icon="dna"
                          content="Мутировать аллель"
                          disabled={!hasNeutralAllele || mutagen < 5}
                          tooltip={
                            !hasNeutralAllele
                              ? 'У пробы нет нейтральных аллелей'
                              : mutagen < 5
                                ? 'Недостаточно мутагена'
                                : undefined
                          }
                          onClick={() => act('mutate', { sampleRef })}
                        />
                      </Section>
                    </Stack.Item>
                  </Stack>
                </Stack.Item>}
                <Stack.Item grow basis={0}>
                  <Section title="Органы и кожа">
                    <Box mb={0.5}>
                      2 мин · 10 ед. синтеплоти · 5 ед. биомассы
                    </Box>
                    {!canGrowTissue && (
                      <NoticeBox danger>
                        Пополните резервуар для выращивания ткани.
                      </NoticeBox>
                    )}
                    <LabeledList>
                      {tissues.map(({ name, effects }) => (
                        <LabeledList.Item
                          key={name}
                          label={name}
                          buttons={
                            <Button
                              icon="seedling"
                              content="Вырастить"
                              disabled={!canGrowTissue}
                              onClick={() =>
                                act('grow', { sampleRef, tissue: name })
                              }
                            />
                          }
                        >
                          {effects}
                        </LabeledList.Item>
                      ))}
                    </LabeledList>
                  </Section>
                </Stack.Item>
              </Stack>
            </Stack.Item>
          )}
        </Stack>
      </Window.Content>
    </Window>
  );
};
