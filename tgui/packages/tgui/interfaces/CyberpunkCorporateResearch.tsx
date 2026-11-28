import { useState } from 'react';
import { Box, Button, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  type CorporateResearch,
  CorporateTechnologyWeb,
  ForeignTechnologyPanel,
} from './NtosCorporations';

export const CyberpunkCorporateResearch = () => {
  const { act, data } = useBackend<{
    corporation: CorporateResearch;
    disk?: {
      name: string;
      blank: BooleanLike;
      technologyKeys: {
        keyCode: string;
        technologyName: string;
        sourceCorporationId: string;
        sourceCorporationName: string;
      }[];
    };
    writingDisk: BooleanLike;
  }>();
  const { corporation, disk, writingDisk } = data;
  const [activeView, setActiveView] = useState('available');

  if (!corporation) {
    return null;
  }

  return (
    <Window title={`${corporation.name} R&D`} width={820} height={620}>
      <Window.Content scrollable className="CyberpunkPanel StyleGuide CorporateInterface">
        <Section
          title="Диск данных"
          buttons={
            disk && (
              <Button icon="eject" onClick={() => act('eject_corporate_disk')}>
                Извлечь
              </Button>
            )
          }
        >
          <Box>
            {!disk
              ? 'Вставьте пустой диск для записи ключа.'
              : writingDisk
                ? 'Идёт запись. Извлечение диска прервёт её.'
                : disk.blank
                  ? `${disk.name} · готов к записи`
                  : disk.name}
          </Box>
          {disk?.technologyKeys.map((key) => (
            <Stack key={key.keyCode} mt={0.5} align="center">
              <Stack.Item grow>
                {key.technologyName} · {key.sourceCorporationName}
              </Stack.Item>
              <Button
                icon="upload"
                disabled={
                  !corporation.canManage ||
                  key.sourceCorporationId === corporation.id
                }
                onClick={() => act('import_corporate_disk', { key_code: key.keyCode })}
              >
                Импортировать ключ
              </Button>
            </Stack>
          ))}
        </Section>
        <div className="CorporateInterface__tabGrid">
          <div className="StyleGuide__blockShell CorporateInterface__wide">
            <div className="StyleGuide__blockTitle">Технологические узлы</div>
            <CorporateTechnologyWeb
              corporation={corporation}
              activeView={activeView}
              setActiveView={setActiveView}
              diskTransfer={{
                canWrite: !!corporation.canManage && !!disk?.blank && !writingDisk,
                download: (technologyId) =>
                  act('download_corporate_disk', { technology_id: technologyId }),
              }}
            />
          </div>
          <ForeignTechnologyPanel corporation={corporation} />
        </div>
      </Window.Content>
    </Window>
  );
};
