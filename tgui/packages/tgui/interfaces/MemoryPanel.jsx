// CYBERPUNK BUILD - rebuild and delete before release
import { useCopyToClipboard } from '@uidotdev/usehooks';
import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  Stack,
  Table,
  TextArea,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { CyberpunkDropdown } from './common/CyberpunkDropdown';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

const STORY_VALUE_KEY = -1;

const entryTypes = [
  { value: 'note', displayText: 'Заметка' },
  { value: 'key', displayText: 'Криптоключ' },
];

const MemoryQuality = (props) => {
  const { quality } = props;
  if (quality === STORY_VALUE_KEY) {
    return <Button icon="key" color="transparent" tooltip="Ключевое воспоминание" />;
  }
  return <Button icon="brain" color="transparent" tooltip="Воспоминание" />;
};

const memoryGroups = {
  identity: 'Кого видел и в чём',
  cryptokey: 'Криптоключи',
  demon: 'Демоны в нейроимпланте',
  citylink: 'Номера Ситилинка',
  note: 'Свои заметки',
  story: 'События',
};

const MemoryWriter = ({ disk, choices, act }) => {
  const [checked, setChecked] = useState(new Set());
  const selected = choices.filter((entry) => checked.has(entry.id));
  const update = (entries, enabled) => {
    setChecked((previous) => {
      const next = new Set(previous);
      for (const entry of entries) {
        if (enabled) {
          next.add(entry.id);
        } else {
          next.delete(entry.id);
        }
      }
      return next;
    });
  };

  return (
    <Window title="Записать данные" width={700} height={540}>
      <Window.Content fitted className="CyberpunkPanel StyleGuide CyberNet">
        <NetworkHeader
          icon="sd-card"
          title={disk.name}
          subtitle="Запись из памяти"
        >
          <CutButton icon="arrow-left" onClick={() => act('cancel_memory_write')}>
            К памяти
          </CutButton>
          <CutButton
            icon="save"
            tone="cyan-light"
            disabled={!selected.length}
            onClick={() =>
              act('write_memory_data', {
                disk: disk.ref,
                entries: selected.map((entry) => entry.id),
              })
            }
          >
            Записать ({selected.length})
          </CutButton>
        </NetworkHeader>
        <div className="CyberNet__memoryGroups">
          {!choices.length && (
            <div className="CyberNet__hint">В памяти нет записей для переноса.</div>
          )}
          {Object.entries(memoryGroups).map(([kind, title]) => {
            const group = choices.filter((entry) => entry.kind === kind);
            if (!group.length) {
              return null;
            }
            const count = group.filter((entry) => checked.has(entry.id)).length;
            const allChecked = count === group.length;
            return (
              <CyberPanel
                key={kind}
                title={title}
                buttons={
                  <BinarySwitch
                    label="Весь раздел"
                    detail={
                      <small>
                        {count} / {group.length}
                      </small>
                    }
                    checked={allChecked}
                    onClick={() => update(group, !allChecked)}
                  />
                }
              >
                {group.map((entry) => (
                  <BinarySwitch
                    key={entry.id}
                    label={entry.label}
                    detail={entry.detail && <small>{entry.detail}</small>}
                    checked={checked.has(entry.id)}
                    tooltip={entry.preview}
                    onClick={() => update([entry], !checked.has(entry.id))}
                  />
                ))}
              </CyberPanel>
            );
          })}
        </div>
      </Window.Content>
    </Window>
  );
};

export const MemoryPanel = () => {
  const { act, data } = useBackend();
  const [, copyToClipboard] = useCopyToClipboard();
  const memories = data.memories || [];
  const notes = data.notes || [];
  const cryptokeys = data.cryptokeys || [];
  const identityMemories = data.identityMemories || [];
  const [entryType, setEntryType] = useState('note');
  const [noteText, setNoteText] = useState('');
  const [keyName, setKeyName] = useState('');
  const [keyOwner, setKeyOwner] = useState('');
  const [keyCode, setKeyCode] = useState('');

  if (data.memoryDisk && data.memoryChoices) {
    return (
      <MemoryWriter
        key={data.memoryDisk.ref}
        disk={data.memoryDisk}
        choices={data.memoryChoices}
        act={act}
      />
    );
  }

  return (
    <Window title="Память" width={700} height={620}>
      <Window.Content scrollable className="CyberpunkPanel StyleGuide CyberRecords">
        <NetworkHeader
          icon="brain"
          title={data.memoryDisk?.name || 'Память'}
          subtitle={data.memoryDisk ? 'Подключённый носитель' : 'Нейроинтерфейс'}
        >
          {data.memoryDisk && (
            <CutButton icon="save" onClick={() => act('select_memory_data')}>
              Записать данные
            </CutButton>
          )}
        </NetworkHeader>
        {data.citylinkKey && (
          <CyberPanel title="Мой ключ Ситилинка">
            <Stack align="center">
              <Stack.Item grow className="CyberpunkPanel__Mono">
                {data.citylinkKey}
              </Stack.Item>
              <Stack.Item>
                <CutButton
                  icon="copy"
                  onClick={() => copyToClipboard(data.citylinkKey)}
                >
                  Скопировать
                </CutButton>
              </Stack.Item>
            </Stack>
          </CyberPanel>
        )}
        {!!data.contacts?.length && (
          <CyberPanel title="Контакты Ситилинка">
            {data.contacts.map((contact) => (
              <Stack key={contact.address} align="center">
                <Stack.Item grow>{contact.name}</Stack.Item>
                <Stack.Item className="CyberpunkPanel__Mono">{contact.address}</Stack.Item>
                <Stack.Item>
                  <CutButton icon="copy" onClick={() => copyToClipboard(contact.address)}>
                    Скопировать
                  </CutButton>
                </Stack.Item>
              </Stack>
            ))}
          </CyberPanel>
        )}
        {!!data.directDemons?.length && (
          <CyberPanel title="Демоны в нейроимпланте">
            {data.directDemons.map((demon, index) => (
              <Box key={index}>{demon.name} · {demon.memory} ед. памяти</Box>
            ))}
          </CyberPanel>
        )}
        <CyberPanel title="Добавить запись">
          <Stack vertical>
            <Stack.Item>
              <Stack>
                <Stack.Item width="160px">
                  <CyberpunkDropdown inlineMenu
                    selected={entryType}
                    options={entryTypes}
                    onSelected={setEntryType}
                  />
                </Stack.Item>
                <Stack.Item grow>
                  <Box className="CyberpunkPanel__Muted">
                    Добавьте собственную заметку или известный персонажу ключ.
                  </Box>
                </Stack.Item>
              </Stack>
            </Stack.Item>
            {entryType === 'note' ? (
              <>
                <Stack.Item>
                  <TextArea
                    height="70px"
                    fluid
                    placeholder="Текст заметки"
                    value={noteText}
                    onChange={setNoteText}
                  />
                </Stack.Item>
                <Stack.Item>
                  <CutButton
                    icon="plus"
                    disabled={!noteText}
                    onClick={() => {
                      act('add_note', { text: noteText });
                      setNoteText('');
                    }}
                  >
                    Добавить заметку
                  </CutButton>
                </Stack.Item>
              </>
            ) : (
              <>
                <Stack.Item>
                  <Stack>
                    <Stack.Item grow>
                      <Input
                        fluid
                        placeholder="Имя ключа"
                        value={keyName}
                        onChange={setKeyName}
                      />
                    </Stack.Item>
                    <Stack.Item grow>
                      <Input
                        fluid
                        placeholder="Владелец"
                        value={keyOwner}
                        onChange={setKeyOwner}
                      />
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
                <Stack.Item>
                  <Input
                    fluid
                    placeholder="Криптоключ из 20 символов"
                    value={keyCode}
                    onChange={setKeyCode}
                  />
                </Stack.Item>
                <Stack.Item>
                  <CutButton
                    icon="key"
                    disabled={keyCode.length !== 20}
                    onClick={() => {
                      act('add_key', {
                        name: keyName,
                        owner: keyOwner,
                        code: keyCode,
                      });
                      setKeyName('');
                      setKeyOwner('');
                      setKeyCode('');
                    }}
                  >
                    Добавить криптоключ
                  </CutButton>
                </Stack.Item>
              </>
            )}
          </Stack>
        </CyberPanel>

        <CyberPanel title={`Заметки (${notes.length})`}>
          {!notes.length ? (
            <Box className="CyberpunkPanel__Muted">Заметок нет.</Box>
          ) : (
            <Stack vertical>
              {notes.map((note, index) => (
                <Stack.Item key={index}>
                  <Box className="CyberpunkPanel__Card">{note.text}</Box>
                </Stack.Item>
              ))}
            </Stack>
          )}
        </CyberPanel>

        <CyberPanel title={`Криптоключи (${cryptokeys.length})`}>
          {!cryptokeys.length ? (
            <Box className="CyberpunkPanel__Muted">В памяти нет криптоключей.</Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell>Название</Table.Cell>
                <Table.Cell>Владелец</Table.Cell>
                <Table.Cell>Код</Table.Cell>
              </Table.Row>
              {cryptokeys.map((key, index) => (
                <Table.Row key={`${key.code}-${index}`}>
                  <Table.Cell>{key.name}</Table.Cell>
                  <Table.Cell>{key.owner}</Table.Cell>
                  <Table.Cell className="CyberpunkPanel__Mono">
                    {key.code}
                  </Table.Cell>
                </Table.Row>
              ))}
            </Table>
          )}
        </CyberPanel>

        <CyberPanel title={`Наблюдения (${identityMemories.length})`}>
          {!identityMemories.length ? (
            <Box className="CyberpunkPanel__Muted">Наблюдений нет.</Box>
          ) : (
            <Stack vertical>
              {identityMemories.map((identity, index) => (
                <Stack.Item key={`${identity.name}-${identity.last_seen_time}-${index}`}>
                  <Box className="CyberpunkPanel__Card">
                    <Stack vertical>
                      <Stack.Item>
                        <Stack>
                          <Stack.Item grow>
                            <Box bold>{identity.name}</Box>
                          </Stack.Item>
                          <Stack.Item className="CyberpunkPanel__Muted">
                            {identity.area} / {identity.last_seen}
                          </Stack.Item>
                        </Stack>
                      </Stack.Item>
                      <Stack.Item>
                        <Box>{identity.snapshot}</Box>
                      </Stack.Item>
                    </Stack>
                  </Box>
                </Stack.Item>
              ))}
            </Stack>
          )}
        </CyberPanel>

        <CyberPanel title={`События (${memories.length})`}>
          {!memories.length ? (
            <Box className="CyberpunkPanel__Muted">Событий нет.</Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell collapsing>Тип</Table.Cell>
                <Table.Cell>Название</Table.Cell>
              </Table.Row>
              {memories.map((memory, index) => (
                <Table.Row key={index}>
                  <Table.Cell collapsing>
                    <MemoryQuality quality={memory.quality} />
                  </Table.Cell>
                  <Table.Cell>{memory.name}</Table.Cell>
                </Table.Row>
              ))}
            </Table>
          )}
        </CyberPanel>
      </Window.Content>
    </Window>
  );
};
// CYBERPUNK BUILD - rebuild and delete before release
