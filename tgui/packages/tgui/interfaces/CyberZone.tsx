import { useState } from 'react';
import { Stack } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

const policies = {
  public: ['Публичная', 'Свободный вход. Охрана реагирует на нарушения.'],
  guest: ['Гостевая', 'Мирным посетителям вход разрешён. Оружие нужно убрать.'],
  staff: ['Служебная', 'Вход по допуску или временному пропуску.'],
  secure: ['Режимная', 'Только постоянный допуск. Временные пропуска аннулируются.'],
} as const;

type Guest = { ref: string; name: string };
type Zone = {
  room: string;
  owner: string;
  level: number;
  policy: keyof typeof policies;
  manage: number;
  visitors: number;
  create: number;
  nearby: Guest[];
  active: (Guest & { issuer: string; left: string })[];
};

export function CyberZone() {
  const { data, act } = useBackend<Zone>();
  const [minutes, setMinutes] = useState(15);
  return (
    <Window width={630} height={510}>
      <Window.Content scrollable className="CyberpunkPanel StyleGuide CyberNet">
        <NetworkHeader
          icon="map-marker-alt"
          title={data.room}
          subtitle={`${data.owner} · Z${data.level}`}
        >
          {!!data.create && (
            <CutButton icon="plus" onClick={() => act('create')}>
              Создать зону
            </CutButton>
          )}
        </NetworkHeader>
        <Stack vertical>
          <CyberPanel title="Режим посещения">
            <Stack>
              {Object.entries(policies).map(([value, [title]]) => (
                <Stack.Item key={value} grow>
                  <CutButton
                    tone={data.policy === value ? 'cyan-light' : 'cyan-dark'}
                    disabled={!data.manage && value !== data.policy}
                    confirmContent={value === 'secure' && data.active.length ? 'Отозвать все?' : undefined}
                    onClick={() => data.manage && act('policy', { value })}
                  >
                    {title}
                  </CutButton>
                </Stack.Item>
              ))}
            </Stack>
            <p>{policies[data.policy][1]}</p>
          </CyberPanel>
          {!!data.visitors && data.policy !== 'secure' && (
            <>
              <CyberPanel title="Пропуск в эту зону" buttons={
                <Stack>
                  {[5, 15, 30].map((duration) => (
                    <CutButton key={duration} tone={duration === minutes ? 'cyan-light' : 'cyan-dark'}
                      onClick={() => setMinutes(duration)}>
                      {duration} мин
                    </CutButton>
                  ))}
                </Stack>
              }>
                {data.nearby.length === 0 && 'В пределах видимости нет посетителей.'}
                {data.nearby.map((guest) => (
                  <Stack key={guest.ref} align="center" mb={0.5}>
                    <Stack.Item grow>{guest.name}</Stack.Item>
                    <CutButton icon="id-card" onClick={() => act('issue', { ref: guest.ref, minutes })}>
                      {data.active.some((pass) => pass.ref === guest.ref) ? 'Обновить' : 'Выдать'}
                    </CutButton>
                  </Stack>
                ))}
              </CyberPanel>
              <CyberPanel title={`Действующие пропуска · ${data.active.length}`}>
                {data.active.map((pass) => (
                  <Stack key={pass.ref} align="center" mb={0.5}>
                    <Stack.Item grow>{pass.name} · выдал {pass.issuer}</Stack.Item>
                    <Stack.Item>{pass.left}</Stack.Item>
                    <CutButton tone="red-dark" onClick={() => act('revoke', { ref: pass.ref })}>
                      Отозвать
                    </CutButton>
                  </Stack>
                ))}
              </CyberPanel>
            </>
          )}
        </Stack>
      </Window.Content>
    </Window>
  );
}
