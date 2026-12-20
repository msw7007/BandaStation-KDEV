import {
  Box,
  Button,
  LabeledList,
  Stack,
  Table,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';
import { CutButton } from './common/CyberpunkControls';

type Technology = {
  id: string;
  name: string;
  tier: number;
  description: string;
};

type TechnologyKey = {
  sourceCorporationId: string;
  sourceCorporationName: string;
  technologyId: string;
  technologyName: string;
  keyCode: string;
  createdBy: string;
};

type Data = {
  serverName: string;
  manufacturer: string;
  status: string;
  working: boolean;
  canReset: boolean;
  corporation?: {
    id: string;
    name: string;
    technologies: Technology[];
  };
  disk?: {
    name: string;
    technologyKeys: TechnologyKey[];
    netData: number;
  };
};

export const CyberpunkCorporateResearchServer = () => {
  const { act, data } = useBackend<Data>();
  const { corporation, disk } = data;
  const technologies = corporation?.technologies || [];
  const technologyKeys = disk?.technologyKeys || [];

  return (
    <Window title="Архив исследований" width={760} height={620}>
      <Window.Content scrollable className="CyberpunkPanel StyleGuide CyberRecords">
        <CyberPanel
          title={data.serverName || 'Сервер исследований'}
          buttons={
            !!data.canReset && (
              <CutButton
                icon="shield-halved"
                tone="red-dark"
                confirmContent="Подтвердить смену ключа"
                onClick={() => act('reset_ice')}
              >
                Сменить криптоключ и перезапустить ЛЁД
              </CutButton>
            )
          }
        >
          <LabeledList>
            <LabeledList.Item label="Производитель">
              {data.manufacturer || 'Независимый'}
            </LabeledList.Item>
            <LabeledList.Item label="Статус">{data.status}</LabeledList.Item>
            <LabeledList.Item label="Корпорация">
              {corporation?.name || 'Нет архива'}
            </LabeledList.Item>
            <LabeledList.Item label="Носитель">
              {disk
                ? `${disk.name} (${technologyKeys.length} ключей)`
                : 'не подключён'}
            </LabeledList.Item>
          </LabeledList>
        </CyberPanel>

        <CyberPanel title="Открытые технологии">
          {!technologies.length ? (
            <Box className="CyberpunkPanel__Muted">
              В архиве нет открытых технологий.
            </Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell>Узел</Table.Cell>
                <Table.Cell collapsing>Уровень</Table.Cell>
                <Table.Cell>Описание</Table.Cell>
                <Table.Cell collapsing>Скачать</Table.Cell>
              </Table.Row>
              {technologies.map((technology) => (
                <Table.Row key={technology.id}>
                  <Table.Cell>
                    <Box className="CyberpunkPanel__Title">
                      {technology.name}
                    </Box>
                    <Box className="CyberpunkPanel__Mono CyberpunkPanel__Small">
                      {technology.id}
                    </Box>
                  </Table.Cell>
                  <Table.Cell>T{technology.tier}</Table.Cell>
                  <Table.Cell>{technology.description}</Table.Cell>
                  <Table.Cell>
                    <Stack>
                      <Stack.Item>
                        <Button
                          icon="brain"
                          onClick={() =>
                            act('download_memory', {
                              technology_id: technology.id,
                            })
                          }
                        >
                          В память
                        </Button>
                      </Stack.Item>
                      <Stack.Item>
                        <Button
                          icon="floppy-disk"
                          disabled={!disk}
                          onClick={() =>
                            act('download_disk', {
                              technology_id: technology.id,
                            })
                          }
                        >
                          На диск
                        </Button>
                      </Stack.Item>
                    </Stack>
                  </Table.Cell>
                </Table.Row>
              ))}
            </Table>
          )}
        </CyberPanel>

        <CyberPanel
          title="Ключи на носителе"
          buttons={
            disk ? (
              <Button icon="eject" onClick={() => act('eject_disk')}>
                Извлечь
              </Button>
            ) : undefined
          }
        >
          {!disk ? (
            <Box className="CyberpunkPanel__Muted">
              Вставьте диск для чтения или записи ключей технологий.
            </Box>
          ) : !technologyKeys.length ? (
            <Box className="CyberpunkPanel__Muted">
              На диске нет ключей технологий.
            </Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell>Ключ</Table.Cell>
                <Table.Cell>Источник</Table.Cell>
                <Table.Cell collapsing>Код</Table.Cell>
                <Table.Cell collapsing>Действие</Table.Cell>
              </Table.Row>
              {technologyKeys.map((key) => (
                <Table.Row key={key.keyCode}>
                  <Table.Cell>{key.technologyName}</Table.Cell>
                  <Table.Cell>{key.sourceCorporationName}</Table.Cell>
                  <Table.Cell>
                    <Box className="CyberpunkPanel__Mono">{key.keyCode}</Box>
                  </Table.Cell>
                  <Table.Cell>
                    <Button
                      icon="upload"
                      onClick={() =>
                        act('upload_disk_key', {
                          key_code: key.keyCode,
                        })
                      }
                    >
                      Загрузить
                    </Button>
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
