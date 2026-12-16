import { useState } from 'react';

import { Button, LabeledList, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CutButton } from './common/CyberpunkControls';

type CyberIceConfigData = {
  missing?: boolean;
  patient_name: string;
  model: string;
  model_name: string;
  timer: number;
  size: number;
  sequence: number;
  reserve: number;
  total: number;
  level: number;
  chromity_penalty: number;
  effective_chromity: number;
  current_reserve: number;
  max_reserve: number;
  timer_seconds: number;
  grid_size: number;
  sequence_length: number;
};

const cy = {
  bg: '#05080d',
  panel: '#0b141a',
  panelSoft: '#101b22',
  red: '#ff334a',
  redDark: '#4a0b13',
  cyan: '#18d8ff',
  cyanSoft: '#0b5f73',
  text: '#d7e7ee',
  muted: '#78909a',
};

export const CyberIceConfig = () => {
  const { data } = useBackend<CyberIceConfigData>();
  return <IceTuning key={data.model} data={data} />;
};

const IceTuning = ({ data }: { data: CyberIceConfigData }) => {
  const { act } = useBackend<CyberIceConfigData>();
  const [draft, setDraft] = useState({
    timer: data.timer || 0,
    size: data.size || 0,
    sequence: data.sequence || 0,
    reserve: data.reserve || 0,
  });

  if (data.missing) {
    return (
      <Window title="Настройка ЛЬДА" width={440} height={240}>
        <Window.Content
          className="CyberpunkPanel StyleGuide"
          scrollable
          style={{ background: cy.bg, color: cy.text }}
        >
          <Section title="ЛЁД" style={{ background: cy.panel }}>
            Нейроинтерфейс недоступен.
          </Section>
        </Window.Content>
      </Window>
    );
  }

  const total = draft.timer + draft.size + draft.sequence + draft.reserve;
  const valid = total === data.total;
  const adjust = (key: keyof typeof draft, delta: number) => {
    setDraft({
      ...draft,
      [key]: Math.max(0, draft[key] + delta),
    });
  };

  return (
    <Window title="Настройка ЛЬДА" width={560} height={594}>
      <Window.Content
        className="CyberpunkPanel StyleGuide"
        scrollable
        style={{ background: cy.bg, color: cy.text }}
      >
        <Stack vertical fill>
          <Stack.Item>
            <Section
              title="Состояние защиты"
              style={{
                background: cy.panel,
                border: `1px solid ${cy.redDark}`,
              }}
            >
              <LabeledList>
                <LabeledList.Item label="Пациент">
                  {data.patient_name || 'unknown'}
                </LabeledList.Item>
                <LabeledList.Item label="Модель">
                  {data.model_name || data.model}
                </LabeledList.Item>
                <LabeledList.Item label="Очки">
                  <span style={{ color: valid ? cy.cyan : cy.red }}>
                    {total}/{data.total}
                  </span>
                </LabeledList.Item>
                <LabeledList.Item label="Уровень">
                  {data.level}
                </LabeledList.Item>
                <LabeledList.Item label="Нагрузка">
                  <span style={{ color: cy.red }}>
                    -{data.chromity_penalty}
                  </span>
                </LabeledList.Item>
                <LabeledList.Item label="Хромность">
                  {data.effective_chromity}
                </LabeledList.Item>
              </LabeledList>
            </Section>
          </Stack.Item>

          <Stack.Item>
            <Section
              title="Модель"
              style={{
                background: cy.panel,
                border: `1px solid ${cy.redDark}`,
              }}
            >
              <Stack>
                <Stack.Item grow>
                  <Button
                    fluid
                    selected={data.model === 'basic'}
                    onClick={() => act('set_model', { model: 'basic' })}
                  >
                    Базовая
                  </Button>
                </Stack.Item>
                <Stack.Item grow>
                  <Button
                    fluid
                    selected={data.model === 'mk2'}
                    onClick={() => act('set_model', { model: 'mk2' })}
                  >
                    MK2
                  </Button>
                </Stack.Item>
                <Stack.Item grow>
                  <Button
                    fluid
                    selected={data.model === 'corporate'}
                    onClick={() => act('set_model', { model: 'corporate' })}
                  >
                    Корпоративная
                  </Button>
                </Stack.Item>
                <Stack.Item grow>
                  <Button
                    fluid
                    selected={data.model === 'improved'}
                    onClick={() => act('set_model', { model: 'improved' })}
                  >
                    Улучшенная
                  </Button>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>

          <Stack.Item grow>
            <Section
              title="Распределение очков"
              style={{
                background: cy.panel,
                border: `1px solid ${cy.redDark}`,
              }}
            >
              <IceRow
                label="Таймер"
                value={draft.timer}
                description={`До тревоги ${Math.round(data.timer_seconds)} с`}
                onMinus={() => adjust('timer', -1)}
                onPlus={() => adjust('timer', 1)}
              />
              <IceRow
                label="Размер"
                value={draft.size}
                description={`Поле ${data.grid_size}x${data.grid_size}`}
                onMinus={() => adjust('size', -1)}
                onPlus={() => adjust('size', 1)}
              />
              <IceRow
                label="Цепочка"
                value={draft.sequence}
                description={`Символов в цепочке ${data.sequence_length}`}
                onMinus={() => adjust('sequence', -1)}
                onPlus={() => adjust('sequence', 1)}
              />
              <IceRow
                label="Резерв"
                value={draft.reserve}
                description={`Осталось ${data.current_reserve}/${data.max_reserve}`}
                onMinus={() => adjust('reserve', -1)}
                onPlus={() => adjust('reserve', 1)}
              />
            </Section>
          </Stack.Item>

          <Stack.Item>
            <Stack>
              <Stack.Item grow>
                <CutButton
                  icon="check"
                  disabled={!valid}
                  onClick={() => act('set_distribution', draft)}
                >
                  Применить настройки
                </CutButton>
              </Stack.Item>
              <Stack.Item>
                <CutButton icon="rotate" onClick={() => act('restore')}>
                  Перезапустить ЛЁД
                </CutButton>
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const IceRow = (props: {
  label: string;
  value: number;
  description: string;
  onMinus: () => void;
  onPlus: () => void;
}) => (
  <div
    style={{
      display: 'grid',
      gridTemplateColumns: '100px 32px 48px 32px 1fr',
      gap: '6px',
      alignItems: 'center',
      marginBottom: '8px',
      padding: '7px',
      border: `1px solid ${cy.cyanSoft}`,
      background: cy.panelSoft,
    }}
  >
    <div style={{ color: cy.cyan, fontWeight: 800 }}>{props.label}</div>
    <Button icon="minus" onClick={props.onMinus} />
    <div style={{ textAlign: 'center', fontWeight: 800 }}>{props.value}</div>
    <Button icon="plus" onClick={props.onPlus} />
    <div style={{ color: cy.muted }}>{props.description}</div>
  </div>
);
