import { useState } from 'react';
import { Box, Input, LabeledList, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CutButton } from './common/CyberpunkControls';

type IceCell = {
  index: number;
  value: string;
  row: number;
  column: number;
  selected: boolean;
  playable: boolean;
};

type IceSequence = {
  values: string[];
  completed: boolean;
  progress: number;
};

const memoryKinds = {
  identity: 'Наблюдения',
  cryptokey: 'Криптоключи',
  citylink: 'СитиЛинк',
  demon: 'Демоны',
  story: 'Воспоминания',
  note: 'Заметки',
  chat: 'Переписка',
};

const modes: Record<string, string> = {
  off: 'Подавлен',
  block: 'Запуск заблокирован',
  fast: 'Ускорен',
  slow: 'Замедлен',
  invert: 'Сигнал искажён',
};

type MemoryEntry = {
  id: string;
  kind: keyof typeof memoryKinds;
  label: string;
  detail?: string;
  preview?: string;
  erasable: boolean;
};

type ContactData = {
  contact: true;
  physical?: boolean;
  target: string;
  exposed: boolean;
  tapping: boolean;
  cooldown: number;
  control?: string;
  legs: boolean;
  arms: boolean;
  permission?: 'plant_memory' | 'erase_memory';
  memory?: MemoryEntry[] | null;
  implants: {
    id: string;
    name: string;
    failed: boolean;
    mode?: string;
    commands: { id: string; label: string }[];
  }[];
};

type CyberIceHackData = {
  contact?: false;
  grid_size: number;
  cells: IceCell[];
  sequences: IceSequence[];
  selected_values: string[];
  completed_sequences: string[][];
  alarm_risk: number;
  alarm_chance: number;
  alarm_reduction: number;
  next_axis?: string;
  time_left?: number;
  hacking_skill: number;
  reserve: number;
  max_reserve: number;
  breached: boolean;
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

export const CyberIceHack = () => {
  const { act, data } = useBackend<CyberIceHackData | ContactData>();
  if (data.contact) {
    return <NeuralContact data={data} />;
  }
  const direction =
    data.next_axis === 'horizontal'
      ? 'По строке'
      : data.next_axis === 'vertical'
        ? 'По столбцу'
        : 'Верхний ряд';
  const gridSize = Math.max(5, data.grid_size || 5);
  const gridGap = gridSize >= 9 ? 3 : gridSize >= 7 ? 4 : 6;
  const gridFontSize = gridSize >= 9 ? 15 : gridSize >= 7 ? 18 : 24;

  return (
    <Window title="Взлом ЛЬДА" width={820} height={620}>
      <Window.Content
        scrollable
        className="CyberpunkPanel StyleGuide"
        style={{
          background: cy.bg,
          color: cy.text,
        }}
      >
        <Stack fill>
          <Stack.Item grow>
            <Section
              title={direction}
              buttons={
                <Stack>
                  <Stack.Item>
                    <CutButton
                      icon="rotate-left"
                      disabled={!data.selected_values.length}
                      onClick={() => act('reset')}
                    >
                      Сбросить
                    </CutButton>
                  </Stack.Item>
                  <Stack.Item>
                    <CutButton
                      icon="check"
                      disabled={!data.completed_sequences.length}
                      onClick={() => act('confirm')}
                    >
                      Пробить
                    </CutButton>
                  </Stack.Item>
                </Stack>
              }
              style={{
                background: cy.panel,
                border: `1px solid ${cy.redDark}`,
              }}
            >
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: `repeat(${gridSize}, minmax(0, 1fr))`,
                  gap: `${gridGap}px`,
                  justifyContent: 'center',
                  width: '100%',
                  maxWidth: '100%',
                  padding: '10px',
                }}
              >
                {data.cells.map((cell) => {
                  const isSelected = cell.selected;
                  return (
                    <button
                      key={cell.index}
                      type="button"
                      disabled={data.breached || !cell.playable}
                      onClick={() => act('select', { index: cell.index })}
                      style={{
                        aspectRatio: '1 / 1',
                        minWidth: 0,
                        minHeight: 0,
                        width: '100%',
                        padding: 0,
                        border:
                          '1px solid ' +
                          (cell.playable
                            ? cy.cyan
                            : isSelected
                              ? cy.red
                              : '#15333c'),
                        background: cell.playable
                          ? '#083b4b'
                          : isSelected
                            ? cy.redDark
                            : cy.bg,
                        color: cell.playable
                          ? cy.cyan
                          : isSelected
                            ? cy.text
                            : '#8aa1ab',
                        cursor: cell.playable ? 'pointer' : 'default',
                        fontFamily: 'monospace',
                        fontSize: `${gridFontSize}px`,
                        fontWeight: 800,
                        lineHeight: '1',
                        textAlign: 'center',
                      }}
                    >
                      {cell.value}
                    </button>
                  );
                })}
              </div>
            </Section>
          </Stack.Item>

          <Stack.Item width="270px">
            <Section
              title="Защита"
              style={{
                background: cy.panel,
                border: `1px solid ${cy.redDark}`,
              }}
            >
              <LabeledList>
                <LabeledList.Item label="ЛЁД">
                  {data.reserve}/{data.max_reserve}
                </LabeledList.Item>
                <LabeledList.Item label="Взлом">
                  {data.hacking_skill}
                </LabeledList.Item>
                <LabeledList.Item label="Снижение риска">
                  <span
                    style={{ color: data.alarm_reduction ? cy.cyan : cy.muted }}
                  >
                    {data.alarm_reduction || 0}%
                  </span>
                </LabeledList.Item>
                <LabeledList.Item label="Риск">
                  <span style={{ color: data.alarm_chance ? cy.red : cy.cyan }}>
                    {data.alarm_chance || 0}%
                  </span>
                </LabeledList.Item>
                <LabeledList.Item label="Осталось">
                  {data.time_left === null || data.time_left === undefined
                    ? 'Без лимита'
                    : `${Math.ceil(data.time_left)} с`}
                </LabeledList.Item>
              </LabeledList>
              <Box mt={1} color={cy.text}>
                Начни сверху, выбери второй символ в той же строке. Дальше
                чередуй столбец и строку.
              </Box>
              <Box mt={0.5} color={cy.red}>
                Тревога прервёт взлом.
              </Box>
            </Section>

            <Section
              title="Цепочки"
              style={{
                background: cy.panel,
                border: `1px solid ${cy.redDark}`,
              }}
            >
              <Stack vertical>
                {data.sequences.map((sequence, index) => (
                  <Stack.Item key={index}>
                    <div
                      style={{
                        border: `1px solid ${sequence.completed ? cy.cyan : cy.redDark}`,
                        background: sequence.completed
                          ? 'rgba(24, 216, 255, 0.12)'
                          : 'rgba(5, 8, 13, 0.75)',
                        color: sequence.completed ? cy.cyan : cy.text,
                        padding: '7px',
                        fontFamily: 'monospace',
                        fontSize: '14px',
                        letterSpacing: '0',
                        wordBreak: 'break-word',
                      }}
                    >
                      {sequence.values.map((value, valueIndex) => (
                        <span
                          key={`${index}-${valueIndex}`}
                          style={{
                            color:
                              sequence.completed ||
                              valueIndex < sequence.progress
                                ? cy.cyan
                                : cy.text,
                            fontWeight:
                              sequence.completed ||
                              valueIndex < sequence.progress
                                ? 800
                                : 500,
                          }}
                        >
                          {value}
                          {valueIndex < sequence.values.length - 1 ? ' → ' : ''}
                        </span>
                      ))}
                    </div>
                  </Stack.Item>
                ))}
              </Stack>
            </Section>

            <Section
              title="Буфер"
              style={{
                background: cy.panel,
                border: `1px solid ${cy.redDark}`,
              }}
            >
              <div
                style={{
                  background: cy.panelSoft,
                  border: `1px solid ${cy.cyanSoft}`,
                  color: data.selected_values.length ? cy.cyan : cy.muted,
                  fontFamily: 'monospace',
                  fontSize: '14px',
                  minHeight: '34px',
                  padding: '8px',
                  wordBreak: 'break-word',
                }}
              >
                {data.selected_values.length
                  ? data.selected_values.join(' → ')
                  : 'Нет символов'}
              </div>
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

function NeuralContact({ data }: { data: ContactData }) {
  const { act } = useBackend();
  const [speech, setSpeech] = useState('');
  if (data.physical) {
    return (
      <Window title="Нейроинтерфейс · Контакт" width={640} height={520}>
        <Window.Content className="CyberpunkPanel StyleGuide" scrollable>
          <Section title={data.target}>
            <Box mb={1} color={cy.cyan}>
              Держитесь рядом с носителем до завершения записи
            </Box>
            <MemoryBrowser
              entries={data.memory || []}
              permission={data.permission}
              physical
            />
          </Section>
        </Window.Content>
      </Window>
    );
  }
  const viewingMemory = !!data.memory;
  const busy = data.cooldown > 0;
  const drives = [
    ...(data.legs
      ? [
          ['north', 'Север'],
          ['west', 'Запад'],
          ['south', 'Юг'],
          ['east', 'Восток'],
        ]
      : []),
    ...(data.arms
      ? [
          ['drop', 'Разжать кисть'],
          ['take', 'Поднять предмет впереди'],
        ]
      : []),
  ];
  return (
    <Window title="Нейроинтерфейс" width={720} height={600}>
      <Window.Content
        className="CyberpunkPanel StyleGuide"
        style={{ background: cy.bg, color: cy.text }}
      >
        <Stack vertical fill>
          <Stack.Item>
            <Section
              title={data.target}
              buttons={
                <Box color={cy.red}>
                  {busy ? `Пауза ${data.cooldown} с` : 'ЛЁД пробит'}
                </Box>
              }
            >
              <Stack align="center">
                <Stack.Item>
                  <CutButton
                    icon="microchip"
                    tone={!viewingMemory ? 'cyan-light' : 'cyan-dark'}
                    onClick={() => act('memory', { open: false })}
                  >
                    Импланты
                  </CutButton>
                </Stack.Item>
                <Stack.Item>
                  <CutButton
                    icon="memory"
                    tone={viewingMemory ? 'cyan-light' : 'cyan-dark'}
                    onClick={() => act('memory', { open: true })}
                  >
                    Память
                  </CutButton>
                </Stack.Item>
                <Stack.Item grow />
                {!!data.control && <Stack.Item>{data.control}</Stack.Item>}
                {!!(data.control || data.tapping) && (
                  <Stack.Item>
                    <CutButton
                      tone="red-dark"
                      icon="unlink"
                      onClick={() => act('stop')}
                    >
                      Прервать перехват
                    </CutButton>
                  </Stack.Item>
                )}
              </Stack>
            </Section>
          </Stack.Item>
          <Stack.Item grow style={{ overflowY: 'auto' }}>
            {data.memory ? (
              <MemoryBrowser
                entries={data.memory}
                permission={data.permission}
              />
            ) : (
              <>
                <Section title="Нейросвязь">
                  <Box mb={1} color={data.exposed ? cy.red : cy.text}>
                    {data.exposed
                      ? 'Нейрозащита снята. Враждебные демоны усилены вдвое.'
                      : 'Атака мозга удвоит силу или длительность враждебных демонов до перезапуска ЛЬДА.'}
                  </Box>
                  <Stack>
                    <Stack.Item>
                      <CutButton
                        icon="eye"
                        disabled={data.tapping || busy}
                        onClick={() => act('tap')}
                      >
                        {data.tapping
                          ? 'Зрение подключено'
                          : 'Смотреть глазами цели · 10 с'}
                      </CutButton>
                    </Stack.Item>
                    {!data.exposed && (
                      <Stack.Item>
                        <CutButton
                          icon="brain"
                          tone="red-dark"
                          onClick={() => act('brain')}
                        >
                          Атаковать мозг
                        </CutButton>
                      </Stack.Item>
                    )}
                  </Stack>
                </Section>
                {drives.length > 0 && (
                  <Section title="Приводы конечностей">
                    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
                      {drives.map(([command, label]) => (
                        <CutButton
                          key={command}
                          disabled={busy}
                          onClick={() => act('drive', { command })}
                        >
                          {label}
                        </CutButton>
                      ))}
                    </div>
                  </Section>
                )}
                <Section title="Импланты">
                  <Box color={cy.muted} mb={1}>
                    {data.implants.length
                      ? 'Подавление сохраняется до перезапуска ЛЬДА. Перехват сигнала длится до 8 секунд и обрывается при потере связи.'
                      : 'Нет доступных имплантов.'}
                  </Box>
                  {data.implants.map((implant) => (
                    <Box
                      key={implant.id}
                      py={1}
                      style={{ borderTop: '1px solid #144452' }}
                    >
                      <Stack align="center">
                        <Stack.Item grow bold>
                          {implant.name}
                        </Stack.Item>
                        {!!implant.mode && (
                          <Stack.Item color={cy.red}>
                            {modes[implant.mode]}
                          </Stack.Item>
                        )}
                        <Stack.Item>
                          <CutButton
                            tone="red-dark"
                            icon="bolt"
                            disabled={implant.failed || busy}
                            onClick={() => act('fault', { id: implant.id })}
                          >
                            {implant.failed ? 'Отказ' : 'Вызвать сбой'}
                          </CutButton>
                        </Stack.Item>
                      </Stack>
                      <div
                        style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}
                      >
                        {implant.commands?.map(({ id, label }) => (
                          <div
                            key={id}
                            style={{
                              display: 'flex',
                              gap: 6,
                              marginTop: 5,
                              flexGrow: id === 'say' ? 1 : 0,
                            }}
                          >
                            {id === 'say' && (
                              <Box style={{ flexGrow: 1 }}>
                                <Input
                                  fluid
                                  className="StyleGuide__textInput StyleGuide__textInput--cyan"
                                  value={speech}
                                  placeholder="Реплика цели"
                                  maxLength={120}
                                  onChange={setSpeech}
                                />
                              </Box>
                            )}
                            <CutButton
                              disabled={
                                busy || (id === 'say' && !speech.trim())
                              }
                              onClick={() => {
                                act('command', {
                                  id: implant.id,
                                  command: id,
                                  ...(id === 'say' ? { text: speech } : {}),
                                });
                                if (id === 'say') setSpeech('');
                              }}
                            >
                              {label}
                            </CutButton>
                          </div>
                        ))}
                      </div>
                    </Box>
                  ))}
                </Section>
              </>
            )}
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
}

function MemoryBrowser({
  entries,
  permission,
  physical,
}: {
  physical?: boolean;
  entries: MemoryEntry[];
  permission: ContactData['permission'];
}) {
  const { act } = useBackend();
  const [phrase, setPhrase] = useState('');
  const [category, setCategory] = useState('');
  const [expanded, setExpanded] = useState('');
  const available = Object.keys(memoryKinds).filter((key) =>
    entries.some((entry) => entry.kind === key),
  );
  const selected = available.includes(category) ? category : available[0];
  return (
    <>
      {permission === 'plant_memory' && (
        <Section title="Ложное воспоминание">
          <Stack align="center">
            <Stack.Item grow>
              <Input
                fluid
                className="StyleGuide__textInput StyleGuide__textInput--red"
                placeholder="Что запомнит цель?"
                maxLength={240}
                value={phrase}
                onChange={setPhrase}
              />
            </Stack.Item>
            <Stack.Item>
              <CutButton
                tone="red-dark"
                disabled={!phrase.trim()}
                confirmContent="Подтвердить"
                onClick={() => act('plant', { text: phrase })}
              >
                Внедрить
              </CutButton>
            </Stack.Item>
          </Stack>
        </Section>
      )}
      <Section title="Память">
        <Box mb={1} color={permission ? cy.red : cy.muted}>
          {permission === 'erase_memory'
            ? 'Демон может стереть одну запись.'
            : permission === 'plant_memory'
              ? 'Демон может внедрить одно воспоминание.'
              : 'Копирование оставит оригинал у владельца.'}
        </Box>
        {!available.length && <Box>Нет доступных записей.</Box>}
        <div
          style={{ display: 'flex', gap: 5, flexWrap: 'wrap', marginBottom: 8 }}
        >
          {available.map((key) => (
            <CutButton
              key={key}
              tone={selected === key ? 'cyan-light' : 'cyan-dark'}
              onClick={() => setCategory(key)}
            >
              {memoryKinds[key as keyof typeof memoryKinds]}
            </CutButton>
          ))}
        </div>
        {entries
          .filter((entry) => entry.kind === selected)
          .map((entry) => (
            <Box
              key={entry.id}
              py={1}
              style={{
                borderTop: '1px solid #144452',
                overflowWrap: 'anywhere',
              }}
            >
              <Stack align="center">
                <Stack.Item grow style={{ minWidth: 0 }}>
                  <Box bold>{entry.label}</Box>
                  {!!entry.detail && <Box color={cy.cyan}>{entry.detail}</Box>}
                </Stack.Item>
                {!!entry.preview && (
                  <Stack.Item>
                    <CutButton
                      onClick={() =>
                        setExpanded(expanded === entry.id ? '' : entry.id)
                      }
                    >
                      {expanded === entry.id ? 'Скрыть' : 'Прочитать'}
                    </CutButton>
                  </Stack.Item>
                )}
                {!physical && entry.kind !== 'chat' && (
                  <Stack.Item>
                    <CutButton
                      icon="copy"
                      onClick={() => act('copy', { id: entry.id })}
                    >
                      Копировать
                    </CutButton>
                  </Stack.Item>
                )}
                {permission === 'erase_memory' && !!entry.erasable && (
                  <Stack.Item>
                    <CutButton
                      tone="red-dark"
                      confirmContent="Подтвердить"
                      onClick={() => act('erase', { id: entry.id })}
                    >
                      Стереть
                    </CutButton>
                  </Stack.Item>
                )}
              </Stack>
              {expanded === entry.id && (
                <Box mt={1} style={{ whiteSpace: 'pre-wrap' }}>
                  {entry.preview}
                </Box>
              )}
            </Box>
          ))}
      </Section>
    </>
  );
}
