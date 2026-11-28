import { useMemo, useState } from 'react';
import { useBackend } from 'tgui/backend';
import { CharacterPreview } from 'tgui/interfaces/common/CharacterPreview';
import { Button, Icon, Tooltip } from 'tgui-core/components';

import {
  type Personality,
  type PreferencesMenuData,
  type Quirk,
  RandomSetting,
} from '../../types';
import { useServerPrefs } from '../../useServerPrefs';
import { PreferenceList } from '../../CharacterPreferences/MainPage';
import { CyberSearch } from '../components/CyberInput';
import { CyberPanel, CyberSectionHeader } from '../components/CyberPanel';
import { QuirkCard } from '../components/QuirkCard';
import { getCharacterPreviewScale } from '../helpers';

function personalityIcon(personality: Personality) {
  const text = `${personality.name} ${(personality.groups || []).join(' ')}`.toLowerCase();
  if (/спорт|athlet|body/.test(text)) {
    return 'person-running';
  }
  if (/read|book|чита/.test(text)) {
    return 'book-open';
  }
  if (/food|gourmet|гурман/.test(text)) {
    return 'utensils';
  }
  if (/panic|fear|паник/.test(text)) {
    return 'triangle-exclamation';
  }
  return 'diamond';
}

function quirkValueClass(quirk: Quirk) {
  if (quirk.value < 0) {
    return 'cost-bad';
  }
  if (quirk.value > 0) {
    return 'cost-good';
  }
  return 'cost-mid';
}

function getCustomizationPreferences(
  quirk: Quirk,
  preferences: Record<string, unknown>,
) {
  if (!quirk.customizable || !quirk.customization_options?.length) {
    return {};
  }

  return Object.fromEntries(
    Object.entries(preferences).filter(([key]) =>
      quirk.customization_options?.includes(key),
    ),
  );
}

function PersonalityTooltip(props: { personality: Personality }) {
  const { personality } = props;
  return (
    <div className="CharacterSetup__personalityTooltip">
      <b>{personality.name}</b>
      <PersonalityEffects personality={personality} />
      <p>{personality.description || 'Описание черты пока не заполнено.'}</p>
    </div>
  );
}

function QuirkTooltip(props: { quirk: Quirk }) {
  const { quirk } = props;
  return (
    <div className="CharacterSetup__personalityTooltip">
      <b>{quirk.name}</b>
      <p>{quirk.description || 'Описание квирка пока не заполнено.'}</p>
      <em className={quirkValueClass(quirk)}>{quirk.value}</em>
    </div>
  );
}

function PersonalityEffects(props: { personality: Personality }) {
  const { personality } = props;
  return (
    <div className="CharacterSetup__selectedEffects">
      {!!personality.pos_gameplay_description && (
        <em className="good">+ {personality.pos_gameplay_description}</em>
      )}
      {!!personality.neg_gameplay_description && (
        <em className="bad">- {personality.neg_gameplay_description}</em>
      )}
      {!!personality.neut_gameplay_description && (
        <em className="neutral">В± {personality.neut_gameplay_description}</em>
      )}
    </div>
  );
}

export function CharacterTraitsTab() {
  const { act, data } = useBackend<PreferencesMenuData>();
  const serverData = useServerPrefs();
  const { previewScale, previewScaleX, previewScaleY } =
    getCharacterPreviewScale(data, serverData);
  const [personalitySearch, setPersonalitySearch] = useState('');
  const [quirkSearch, setQuirkSearch] = useState('');

  const selectedPersonalities = data.selected_personalities || [];
  const selectedQuirks = data.selected_quirks || [];
  const allPersonalities = serverData?.personality.personalities || [];
  const quirks = serverData?.quirks.quirk_info || {};
  const randomBodyEnabled =
    data.character_preferences.non_contextual.random_body !== RandomSetting.Disabled;

  const personalities = useMemo(() => {
    const query = personalitySearch.toLowerCase();
    return allPersonalities.filter((personality) =>
      [
        personality.name,
        personality.description,
        personality.pos_gameplay_description,
        personality.neg_gameplay_description,
        personality.neut_gameplay_description,
      ]
        .join(' ')
        .toLowerCase()
        .includes(query),
    );
  }, [allPersonalities, personalitySearch]);

  const quirkEntries = Object.entries(quirks).filter(([, quirk]) => {
    const query = quirkSearch.toLowerCase();
    return `${quirk.name} ${quirk.description}`.toLowerCase().includes(query);
  }).sort(([, firstQuirk], [, secondQuirk]) => {
    const valueDifference = firstQuirk.value - secondQuirk.value;
    if (valueDifference !== 0) {
      return valueDifference;
    }
    return firstQuirk.name.localeCompare(secondQuirk.name);
  });

  const selectedPersonalityDetails = selectedPersonalities
    .map((path) => allPersonalities.find((personality) => personality.path === path))
    .filter((personality): personality is Personality => !!personality);

  const maxPositive = serverData?.quirks.max_positive_quirks ?? 2;
  const positiveSelected = selectedQuirks.filter((key) => quirks[key]?.value > 0).length;
  let selectedQuirkCost = 0;
  for (const key of selectedQuirks) {
    selectedQuirkCost += quirks[key]?.value || 0;
  }
  const availableQuirkPoints = data.default_quirk_balance - selectedQuirkCost;

  function quirkRemovalReason(quirk: Quirk) {
    if (serverData?.quirks.points_enabled && availableQuirkPoints + quirk.value < 0) {
      return 'Сначала снимите положительную черту, чтобы хватило очков.';
    }
    return null;
  }

  function canAddQuirk(key: string) {
    const quirk = quirks[key];
    if (!quirk) {
      return 'Неизвестная черта.';
    }
    if (quirk.value > 0 && maxPositive !== -1 && positiveSelected >= maxPositive) {
      return `Лимит положительных квирков: ${maxPositive}.`;
    }
    if (serverData?.quirks.points_enabled && availableQuirkPoints - quirk.value < 0) {
      return 'Нужна отрицательная черта для баланса очков.';
    }
    if (data.species_disallowed_quirks.includes(quirk.name)) {
      return 'Несовместимо с выбранным видом.';
    }
    return null;
  }

  function canAddPersonality(personality: Personality) {
    if (
      data.max_personalities !== -1 &&
      selectedPersonalities.length >= data.max_personalities
    ) {
      return true;
    }
    const incompatibilities = serverData?.personality.personality_incompatibilities || {};
    for (const group of personality.groups || []) {
      const incompatible = incompatibilities[group] || [];
      if (selectedPersonalities.some((selected) => incompatible.includes(selected))) {
        return true;
      }
    }
    return false;
  }

  function getCustomizationRandomizations(preferences: Record<string, unknown>) {
    if (!randomBodyEnabled || !serverData) {
      return {};
    }

    return Object.fromEntries(
      Object.keys(preferences)
        .filter((key) => serverData.random.randomizable.includes(key))
        .map((key) => [
          key,
          data.character_preferences.randomization[key] || RandomSetting.Disabled,
        ]),
    );
  }

  return (
    <div className="CharacterSetup__layout CharacterSetup__traitsLayout">
      <CyberPanel
        className="CharacterSetup__traitsStore CharacterSetup__traitsStore--personalities"
        title="A. Личностные черты"
        buttons={
          <Button
            color="red"
            icon="rotate-left"
            tooltip="Сбросить личностные черты"
            onClick={() => act('clear_personalities')}
          />
        }
        scrollable
      >
        <div className="CharacterSetup__storeTools">
          <CyberSearch
            placeholder="Поиск черты..."
            value={personalitySearch}
            onChange={setPersonalitySearch}
          />
        </div>
        <div className="CharacterSetup__storeList">
          {personalities.map((personality) => {
            const selected = selectedPersonalities.includes(personality.path);
            const disabled = !selected && canAddPersonality(personality);
            return (
              <Tooltip
                key={personality.path}
                content={<PersonalityTooltip personality={personality} />}
                position="top"
              >
                <div
                  className={[
                    'CharacterSetup__personalityRow',
                    selected ? 'selected' : '',
                    disabled ? 'disabled' : '',
                  ].join(' ')}
                  role="button"
                  tabIndex={disabled ? -1 : 0}
                  onClick={() =>
                    !disabled && act('handle_personality', {
                      personality_type: personality.path,
                    })
                  }
                  onKeyDown={(event) => {
                    if (disabled || (event.key !== 'Enter' && event.key !== ' ')) {
                      return;
                    }
                    event.preventDefault();
                    act('handle_personality', {
                      personality_type: personality.path,
                    });
                  }}
                >
                  <Icon name={personalityIcon(personality)} />
                  <span>{personality.name}</span>
                </div>
              </Tooltip>
            );
          })}
        </div>
      </CyberPanel>

      <CyberPanel
        className="CharacterSetup__centerPanel CharacterSetup__traitsSummaryPanel"
        title="Сводка персонажа"
      >
        <div className="CharacterSetup__traitsSummary">
          <div className="CharacterSetup__traitsPreview">
            <CharacterPreview
              height="230px"
              id={data.character_preview_view}
              imageBase64={data.character_preview_icon}
              scale={previewScale}
              scaleX={previewScaleX}
              scaleY={previewScaleY}
              transparent
            />
          </div>
          <div className="CharacterSetup__traitsIdentity">
            <h2>{data.character_profiles[data.active_slot - 1] || 'Новый персонаж'}</h2>
            <span>Возраст: {String(data.character_preferences.non_contextual.age || '')}</span>
            <span>
              Персонализации: {selectedPersonalities.length}/
              {data.max_personalities === -1 ? '∞' : data.max_personalities}
            </span>
            <span>Квирки: {selectedQuirks.length}</span>
            <span>Положительные квирки: {positiveSelected}/{maxPositive}</span>
            <span>Баланс квирков: {availableQuirkPoints}</span>
          </div>
        </div>

        <div className="CharacterSetup__selectedStacks CharacterSetup__selectedStacks--detailed">
          <section>
            <CyberSectionHeader>Выбранные персонализации</CyberSectionHeader>
            <div className="CharacterSetup__selectedDetailList compact">
              {selectedPersonalityDetails.length ? (
                selectedPersonalityDetails.map((personality) => (
                  <Tooltip
                    key={personality.path}
                    content={<PersonalityTooltip personality={personality} />}
                    position="top"
                  >
                    <div className="CharacterSetup__selectedDetail compact">
                      <div className="CharacterSetup__selectedDetailHeader">
                        <Icon name={personalityIcon(personality)} />
                        <b>{personality.name}</b>
                        <button
                          onClick={() =>
                            act('handle_personality', {
                              personality_type: personality.path,
                            })
                          }
                        >
                          ×
                        </button>
                      </div>
                      <p className="CharacterSetup__selectedDescription">
                        {personality.description || 'Описание черты пока не заполнено.'}
                      </p>
                      <PersonalityEffects personality={personality} />
                    </div>
                  </Tooltip>
                ))
              ) : (
                <em className="CharacterSetup__empty">Пусто</em>
              )}
            </div>
          </section>

          <section>
            <CyberSectionHeader>Выбранные квирки</CyberSectionHeader>
            <div className="CharacterSetup__selectedDetailList compact">
              {selectedQuirks.length ? (
                selectedQuirks.map((key) => {
                  const quirk = quirks[key];
                  if (!quirk) {
                    return (
                      <div key={key} className="CharacterSetup__selectedDetail compact">
                        <div className="CharacterSetup__selectedDetailHeader">
                          <Icon name="question" />
                          <b>{key}</b>
                          <button onClick={() => act('remove_quirk', { quirk: key })}>
                            ×
                          </button>
                        </div>
                      </div>
                    );
                  }

                  const customizationPreferences = getCustomizationPreferences(
                    quirk,
                    data.character_preferences.manually_rendered_features,
                  );
                  const hasCustomization =
                    Object.entries(customizationPreferences).length > 0;
                  const removalReason = quirkRemovalReason(quirk);

                  return (
                    <div
                      key={key}
                      className={`CharacterSetup__selectedDetail compact ${quirkValueClass(quirk)}`}
                    >
                      <Tooltip content={<QuirkTooltip quirk={quirk} />} position="top">
                        <div className="CharacterSetup__selectedDetailHeader">
                          <Icon name={quirk.icon || 'diamond'} />
                          <b>{quirk.name}</b>
                          <span>{quirk.value}</span>
                          <button
                            disabled={!!removalReason}
                            title={removalReason || 'Снять квирк'}
                            onClick={() => act('remove_quirk', { quirk: quirk.name })}
                          >
                            ×
                          </button>
                        </div>
                      </Tooltip>
                      <p className="CharacterSetup__selectedDescription">
                        {quirk.description || 'Описание квирка пока не заполнено.'}
                      </p>
                      {hasCustomization && (
                        <div className="CharacterSetup__quirkCustomization">
                          <CyberSectionHeader>Настройки квирка</CyberSectionHeader>
                          <PreferenceList
                            preferences={customizationPreferences}
                            randomizations={getCustomizationRandomizations(
                              customizationPreferences,
                            )}
                          />
                        </div>
                      )}
                    </div>
                  );
                })
              ) : (
                <em className="CharacterSetup__empty">Пусто</em>
              )}
            </div>
          </section>
        </div>
      </CyberPanel>

      <CyberPanel
        className="CharacterSetup__traitsStore CharacterSetup__traitsStore--quirks"
        title="B. Квирки"
        scrollable
      >
        <div className="CharacterSetup__storeTools">
          <CyberSearch
            placeholder="Поиск квирка..."
            value={quirkSearch}
            onChange={setQuirkSearch}
          />
        </div>
        <div className="CharacterSetup__storeList">
          {quirkEntries.map(([key, quirk]) => {
            const selected = selectedQuirks.includes(key);
            const reason = selected ? quirkRemovalReason(quirk) : canAddQuirk(key);
            return (
              <QuirkCard
                key={key}
                quirkKey={key}
                quirk={quirk}
                selected={selected}
                disabled={!!reason}
                reason={reason || undefined}
                onClick={() =>
                  selected
                    ? act('remove_quirk', { quirk: quirk.name })
                    : act('give_quirk', { quirk: quirk.name })
                }
              />
            );
          })}
        </div>
      </CyberPanel>
    </div>
  );
}
