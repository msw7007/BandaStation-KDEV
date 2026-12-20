import { useState } from 'react';
import { Box, Icon, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CharacterPreview } from './common/CharacterPreview';
import { NetworkHeader } from './common/CyberNetwork';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';
import {
  isProfileImage,
  ProfileTabs,
} from './PreferencesMenu/CharacterSetup/components/ProfileFields';

type Data = {
  profile?: false;
  character_name: string;
  obscured?: BooleanLike;
  assigned_map: string;
  flavor_text: string;
};

export const ExaminePanel = () => {
  const { data } = useBackend<Data | Profile>();
  if (data.profile) {
    return <CharacterProfile page={data} />;
  }
  const { character_name, obscured, assigned_map, flavor_text } = data;
  return (
    <Window title="Подробное описание" width={600} height={350} theme="ntos">
      <Window.Content>
        <Stack fill>
          <Stack.Item>
            <Section fill title="Превью персонажа">
              {!obscured && (
                <CharacterPreview id={assigned_map} height="100%" />
              )}
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Stack fill vertical>
              <Stack.Item grow>
                <Section
                  scrollable
                  fill
                  title={`${character_name}, описание:`}
                >
                  <Box
                    style={{
                      whiteSpace: 'pre-wrap',
                      wordBreak: 'break-word',
                      overflowWrap: 'break-word',
                    }}
                  >
                    {flavor_text}
                  </Box>
                </Section>
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

type Profile = {
  profile: true;
  character_name: string;
  obscured?: BooleanLike;
  tab: 'sfw' | 'nsfw';
  adult_allowed: BooleanLike;
  headshot?: string;
  arts?: string[];
  flavor_text?: string;
};

function Artwork(props: { src?: string; alt: string; empty: string }) {
  const { src, alt, empty } = props;
  const [failed, setFailed] = useState(false);
  if (!src || !isProfileImage(src) || failed) {
    return (
      <div className="ProfileView__placeholder">
        <Icon name={failed ? 'image' : 'images'} size={2} />
        {src ? 'Не удалось загрузить изображение' : empty}
      </div>
    );
  }
  return (
    <img
      src={src}
      alt={alt}
      onError={() => setFailed(true)}
      referrerPolicy="no-referrer"
      draggable={false}
    />
  );
}

function Gallery({ urls }: { urls: string[] }) {
  const [selection, setSelection] = useState(0);
  const count = urls.length;
  const index = selection < count ? selection : 0;
  return (
    <CyberPanel
      className="ProfileView__gallery"
      title="Арты"
      buttons={count > 1 && (
        <div className="CyberNet__row">
          <CutButton onClick={() => setSelection((index + count - 1) % count)}>
            ‹
          </CutButton>
          {index + 1} / {count}
          <CutButton onClick={() => setSelection((index + 1) % count)}>
            ›
          </CutButton>
        </div>
      )}
    >
      <div className="ProfileView__media">
        <Artwork
          key={urls[index]}
          src={urls[index]}
          alt={'Арт ' + (index + 1)}
          empty="Арты не добавлены"
        />
      </div>
      {count > 1 && (
        <div className="ProfileView__strip">
          {urls.map((src, i) => (
            <button
              key={src}
              type="button"
              aria-label={'Показать арт ' + (i + 1)}
              aria-pressed={index === i}
              onClick={() => setSelection(i)}
            >
              <Artwork src={src} alt="" empty="" />
              <span>{i + 1}</span>
            </button>
          ))}
        </div>
      )}
    </CyberPanel>
  );
}

function CharacterProfile({ page }: { page: Profile }) {
  const { act } = useBackend<Profile>();
  const { tab, character_name, headshot, flavor_text } = page;
  return (
    <Window title="Профиль персонажа" width={930} height={680}>
      <Window.Content fitted className="CyberpunkPanel StyleGuide CyberNet ProfileView">
        {page.obscured ? (
          <div className="ProfileView__placeholder">Лицо скрыто</div>
        ) : (
          <>
            <NetworkHeader
              title={character_name}
              subtitle="Брайт-Сити · Осмотр"
              icon="address-card"
            >
              <ProfileTabs
                tab={tab}
                adultAllowed={!!page.adult_allowed}
                onSelect={(next) => {
                  if (next !== tab) {
                    act('profile_tab', { tab: next });
                  }
                }}
              />
            </NetworkHeader>
            <div className="ProfileView__layout" key={tab}>
              <CyberPanel className="ProfileView__headshot" title="Хедшот">
                <div className="ProfileView__media">
                  <Artwork
                    key={headshot}
                    src={headshot}
                    alt="Хедшот"
                    empty="Хедшот не добавлен"
                  />
                </div>
              </CyberPanel>
              <CyberPanel title="Флавор" scrollable className="ProfileView__description">
                {flavor_text || <span className="CyberNet__hint">Описания пока нет.</span>}
              </CyberPanel>
              <Gallery urls={page.arts || []} />
            </div>
          </>
        )}
      </Window.Content>
    </Window>
  );
}
