import { useState } from 'react';
import { useBackend } from 'tgui/backend';

import type { PreferencesMenuData } from '../../types';
import { getPreferenceValue, setPreference } from '../helpers';
import { CyberSectionHeader } from './CyberPanel';
import { CyberTabs } from './CyberTabs';

import '../../../ExaminePanel.scss';

const hosts = [
  ['Postimages', 'https://postimages.org/'],
  ['ImgBB', 'https://imgbb.com/'],
  ['Imgur', 'https://imgur.com/upload'],
  ['Catbox', 'https://catbox.moe/'],
];

// Mirror cp13_profile_image_url. A pasted gallery page is not an image.
const directImage =
  /^https:\/\/(i\.imgur\.com|i\.ibb\.co|i\.postimg\.cc|files\.catbox\.moe)\/([a-z0-9_-]+\/)*[a-z0-9_-][a-z0-9_.%-]*\.(png|jpe?g|webp|gif)$/i;

export function isProfileImage(url: string) {
  return url.length <= 512 && directImage.test(url);
}

export function ProfileTabs(props: {
  tab: string;
  onSelect: (tab: string) => void;
  adultAllowed?: boolean;
}) {
  return (
    <div className="ProfileTabs">
      <CyberTabs
        activeTab={props.tab}
        onSelect={props.onSelect}
        tabs={[
          { id: 'sfw', label: 'SFW', icon: 'eye' },
          {
            id: 'nsfw',
            label: 'NSFW',
            icon: 'eye-slash',
            disabled: props.adultAllowed === false,
          },
        ]}
      />
    </div>
  );
}

function ProfileField(props: {
  name: string;
  label: string;
  placeholder: string;
  links?: number;
}) {
  const { name, label, placeholder, links } = props;
  const { act, data } = useBackend<PreferencesMenuData>();
  const saved = String(getPreferenceValue(data, name) ?? '');
  const [draft, setDraft] = useState<string>();
  const value = draft ?? saved;
  const urls = links
    ? [...new Set(value.split('\n').map((line) => line.trim()).filter(Boolean))]
    : [];
  const invalid = urls.findIndex((url) => !isProfileImage(url));
  const error = links && urls.length > links
    ? 'Максимум ссылок · ' + links
    : invalid >= 0
      ? 'Строка ' + (invalid + 1) + ' · нужна прямая ссылка с хостинга ниже'
      : '';
  const normalized = links ? urls.join('\n') : value;
  const limit = links ? links * 513 - 1 : 4095;

  function save() {
    if (!error && normalized !== saved) {
      setPreference(act, name, normalized);
    }
    if (!error) {
      setDraft(normalized);
    }
  }

  const field = {
    value,
    placeholder,
    maxLength: limit,
    'aria-label': label,
    'aria-invalid': !!error,
    onBlur: save,
  };

  return (
    <label className="ProfileFields__field">
      <span>
        {label}
        <small>{links ? urls.length + ' / ' + links : value.length + ' / ' + limit}</small>
      </span>
      {links === 1 ? (
        <input
          {...field}
          type="text"
          onChange={(event) => setDraft(event.currentTarget.value)}
          onKeyDown={(event) => {
            if (event.key === 'Enter') {
              event.currentTarget.blur();
            }
          }}
        />
      ) : (
        <textarea
          {...field}
          rows={links ? 3 : 13}
          onChange={(event) => setDraft(event.currentTarget.value)}
        />
      )}
      {!!error && <span role="alert">{error}</span>}
    </label>
  );
}

export function ProfileFields() {
  const { data } = useBackend<PreferencesMenuData>();
  const [tab, setTab] = useState('sfw');
  const adult = tab === 'nsfw';
  return (
    <div className="ProfileFields">
      <CyberSectionHeader>Профиль персонажа</CyberSectionHeader>
      <ProfileTabs tab={tab} onSelect={setTab} />
      <div key={tab}>
        <ProfileField
          name={adult ? 'nsfw_headshot' : 'profile_headshot'}
          label="Хедшот"
          placeholder="https://…/portrait.png"
          links={1}
        />
        <ProfileField
          name={adult ? 'nsfw_art' : 'profile_art'}
          label="Арты"
          placeholder="По одной ссылке на строку · PNG, JPG, WEBP или GIF"
          links={6 + 2 * Math.min(5, data.donator_level || 0)}
        />
        <div className="ProfileFields__hosts" title="Загрузите изображение и скопируйте прямую ссылку HTTPS">
          {hosts.map(([name, url]) => (
            <a key={name} href={url} rel="noreferrer" target="_blank">
              {name}
            </a>
          ))}
        </div>
        <ProfileField
          name={adult ? 'nsfw_flavor_text' : 'flavor_text'}
          label="Флавор"
          placeholder={adult ? 'Видно только во вкладке NSFW' : 'Что заметят при осмотре?'}
        />
      </div>
    </div>
  );
}
