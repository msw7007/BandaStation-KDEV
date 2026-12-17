import { useState } from 'react';
import { Box, Icon, Input, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { NetworkHeader, NetworkMeter } from './common/CyberNetwork';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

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
  submission_damage: number;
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
  red: '#ff334a',
  cyan: '#18d8ff',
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
  const tracks = `repeat(${data.grid_size}, minmax(0, 1fr))`;
  const remaining = data.time_left;
  const completed = data.sequences.filter(
    (sequence) => sequence.completed,
  ).length;

  return (
    <Window title="Взлом ЛЬДА" width={820} height={620}>
      <Window.Content
        fitted
        className="CyberpunkPanel StyleGuide CyberNet CyberIce"
      >
        <NetworkHeader
          icon="shield-alt"
          title="Матрица ЛЬДА"
          subtitle="Сетевой доступ"
        >
          {remaining != null && (
            <strong
              className={remaining <= 10 ? 'CyberNet__danger' : undefined}
            >
              <Icon name="clock" /> {Math.ceil(remaining)} с
            </strong>
          )}
          <CutButton
            icon="undo"
            disabled={!data.selected_values.length}
            onClick={() => act('reset')}
          >
            Сбросить
          </CutButton>
          <CutButton
            icon="bolt"
            disabled={!completed}
            onClick={() => act('confirm')}
          >
            Пробить{!!completed && ` · −${data.submission_damage}`}
          </CutButton>
        </NetworkHeader>
        <div className="CyberNet__workspace CyberIce__workspace">
          <CyberPanel
            className="CyberIce__matrix"
            title={direction}
            buttons={
              <Icon
                name={
                  data.next_axis === 'vertical'
                    ? 'arrows-alt-v'
                    : 'arrows-alt-h'
                }
              />
            }
          >
            <div
              className={
                'CyberIce__grid' +
                (data.grid_size >= 8 ? ' CyberIce__dense' : '')
              }
              style={{ gridTemplateColumns: tracks, gridTemplateRows: tracks }}
            >
              {data.cells.map((cell) => (
                <button
                  key={cell.index}
                  type="button"
                  className={cell.selected ? 'CyberIce__used' : undefined}
                  disabled={
                    !!data.breached || !cell.playable || !!cell.selected
                  }
                  onClick={() => act('select', { index: cell.index })}
                >
                  {cell.value}
                </button>
              ))}
            </div>
          </CyberPanel>
          <div className="CyberIce__side">
            <CyberPanel
              title="Защита"
              buttons={`Взлом · ${data.hacking_skill}`}
            >
              <NetworkMeter
                label="Резерв ЛЬДА"
                value={data.reserve}
                max={data.max_reserve}
              />
              <div className="CyberNet__pair CyberNet__meta">
                <span>Снижение риска</span>
                <strong>{data.alarm_reduction || 0}%</strong>
                <span>Риск тревоги</span>
                <strong
                  className={data.alarm_chance ? 'CyberNet__danger' : undefined}
                >
                  {data.alarm_chance || 0}%
                </strong>
              </div>
            </CyberPanel>
            <CyberPanel
              title="Цепочки"
              buttons={`${completed} / ${data.sequences.length}`}
              scrollable
            >
              {data.sequences.map((sequence, index) => (
                <div className="CyberIce__chain" key={index}>
                  <IceSymbols
                    values={sequence.values}
                    progress={
                      sequence.completed
                        ? sequence.values.length
                        : sequence.progress
                    }
                  />
                  {!!sequence.completed && <Icon name="check" />}
                </div>
              ))}
            </CyberPanel>
            <CyberPanel title="Буфер" className="CyberIce__buffer" scrollable>
              {data.selected_values.length ? (
                <IceSymbols
                  values={data.selected_values}
                  progress={data.selected_values.length}
                />
              ) : (
                <div className="CyberNet__hint">Пусто</div>
              )}
            </CyberPanel>
          </div>
        </div>
      </Window.Content>
    </Window>
  );
};

function IceSymbols({
  values,
  progress,
}: {
  values: string[];
  progress: number;
}) {
  return (
    <div
      className={
        values.length > 7
          ? 'CyberIce__symbols CyberIce__compact'
          : 'CyberIce__symbols'
      }
    >
      {values.map((value, index) => (
        <span
          key={index}
          className={index < progress ? 'CyberIce__matched' : undefined}
        >
          {value}
        </span>
      ))}
    </div>
  );
}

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
