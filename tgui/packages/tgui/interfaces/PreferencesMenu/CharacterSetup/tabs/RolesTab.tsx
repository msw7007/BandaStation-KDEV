import { binaryInsertWith } from 'common/collections';
import { Fragment, useEffect, useMemo, useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Button } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import {
  type Antagonist,
  Category,
  CYBERPUNK_ANTAGONIST_KEYS,
} from '../../antagonists/base';
import type { Job, PreferencesMenuData, ServerData } from '../../types';
import { useServerPrefs } from '../../useServerPrefs';
import { CyberInput, CyberPointControl } from '../components/CyberInput';
import { CyberPanel, CyberSectionHeader } from '../components/CyberPanel';
import { RoleCard, roleDisplayName } from '../components/RoleCard';
import { RoleGearPreview } from '../components/RoleGearPreview';
import { SkillTree } from '../components/SkillTree';
import { attributeOrder, getCharacterPreviewScale } from '../helpers';

const requireAntag = require.context(
  '../../antagonists/antagonists',
  false,
  /.ts$/,
);

const antagsByCategory = new Map<Category, Antagonist[]>();

const roleFilters = [
  ['all', 'Все'],
  ['city', 'Городские'],
  ['corporate', 'Корпорация'],
] as const;

function binaryInsertAntag(collection: Antagonist[], value: Antagonist) {
  return binaryInsertWith(collection, value, (antag) => {
    return `${antag.priority}_${antag.name}`;
  });
}

for (const antagKey of requireAntag.keys()) {
  const antag = requireAntag<{
    default?: Antagonist;
  }>(antagKey).default;

  if (!antag) {
    continue;
  }
  if (!CYBERPUNK_ANTAGONIST_KEYS.has(antag.key)) {
    continue;
  }

  antagsByCategory.set(
    antag.category,
    binaryInsertAntag(antagsByCategory.get(antag.category) || [], antag),
  );
}

function getJobsForFilter(
  serverData: ServerData | undefined,
  filter: string,
) {
  const allJobs = serverData?.jobs.jobs || {};
  return Object.fromEntries(
    Object.entries(allJobs).filter(([, job]) => {
      const standalone = !!job.cyberpunk_role?.standalone;
      if (job.cyberpunk_role?.role_class === 'netrunner') {
        return false;
      }
      if (!standalone) {
        return false;
      }
      if (filter === 'all') {
        return true;
      }
      if (serverData?.jobs.role_menu_groups?.length) {
        return job.department === filter;
      }
      const group = job.cyberpunk_role?.group || 'city';
      if (filter === 'city') {
        return group === 'city' || group === 'mercenary';
      }
      return group === filter;
    }),
  );
}

function firstJobId(jobs: Record<string, Job>) {
  return Object.keys(jobs)[0];
}

type RoleSetupPanelProps = {
  roleId?: string;
  job?: Job;
};

function RoleSetupPanel(props: RoleSetupPanelProps) {
  const { act, data } = useBackend<PreferencesMenuData>();
  const serverData = useServerPrefs();
  const { job, roleId } = props;
  const setup = roleId ? data.character_role_setups?.[roleId] : undefined;
  const newcomer = roleId ? data.character_role_newcomers?.[roleId] : undefined;
  const [titleDraft, setTitleDraft] = useState('');
  const [selectedAttribute, setSelectedAttribute] =
    useState<(typeof attributeOrder)[number]>('strength');

  useEffect(() => {
    setTitleDraft(setup?.custom_title || '');
  }, [roleId, setup?.custom_title]);

  if (!roleId || !job || !setup) {
    return (
      <div className="CharacterSetup__localNote">Загрузка настроек роли…</div>
    );
  }

  const attributeDefs = serverData?.character_setup?.attributes || {};
  const rolePhysicalSkills = serverData?.character_setup?.physical_skills || [];
  const adjustAttribute = (attribute: string, delta: number) =>
    act('adjust_role_attribute', { job: roleId, attribute, delta });

  const adjustPerk = (skillId: string, perkIndex: number, delta: number) =>
    act('adjust_role_perk', {
      job: roleId,
      skill: skillId,
      perk_index: perkIndex,
      delta,
    });

  const adjustSkillLevel = (skillId: string, delta: number) =>
    act('adjust_role_skill_level', {
      job: roleId,
      skill: skillId,
      delta,
    });

  const saveTitle = () =>
    act('set_role_custom_title', {
      job: roleId,
      title: titleDraft,
    });

  return (
    <div className="CharacterSetup__roleSetup">
      <div className="CharacterSetup__roleSetupHeader">
        <div>
          <b>{newcomer?.title || roleDisplayName(roleId)}</b>
          <span>Распределение для этой роли</span>
        </div>
        <div className="CharacterSetup__roleSetupPools">
          <span>Характеристики {setup.attribute_points}</span>
          {!!setup.professional_skill_points_max && (
            <span>
              Профа: {setup.professional_skill_points}/
              {setup.professional_skill_points_max}
            </span>
          )}
          {!!setup.weapon_skill_points_max && (
            <span>
              Оружие: {setup.weapon_skill_points}/
              {setup.weapon_skill_points_max}
            </span>
          )}
        </div>
      </div>

      <div className="CharacterSetup__rolePresetActions">
        {!!newcomer && (
          <span>
            {Math.floor(newcomer.minutes / 60)} ч {newcomer.minutes % 60} мин на
            роли
          </span>
        )}
        <Button
          icon="rotate-left"
          disabled={!setup.has_allocation}
          onClick={() => act('reset_role_allocation', { job: roleId })}
        >
          По биометрике
        </Button>
      </div>

      {setup.can_rename ? (
        <div className="CharacterSetup__roleTitle">
          <CyberInput
            icon="id-card"
            label="Название"
            placeholder={roleId}
            value={titleDraft}
            onChange={setTitleDraft}
          />
          <div className="CharacterSetup__roleTitleActions">
            <Button icon="check" onClick={saveTitle}>
              Сохранить
            </Button>
            <Button
              icon="rotate-left"
              disabled={!setup.custom_title && !titleDraft}
              onClick={() => {
                setTitleDraft('');
                act('set_role_custom_title', {
                  job: roleId,
                  title: '',
                });
              }}
            >
              Сбросить
            </Button>
          </div>
        </div>
      ) : null}

      <CyberSectionHeader>Характеристики</CyberSectionHeader>
      <div className="CharacterSetup__localNote">
        Кнопка «−» возвращает очко в запас этой роли. Чтобы снизить
        характеристику ниже вложенных в неё навыков, сначала верните их очки.
      </div>
      <div className="CharacterSetup__roleAttributes">
        {attributeOrder.map((attributeId) => {
          const attribute = attributeDefs[attributeId];
          const runtime = setup.attributes[attributeId];
          const selected = selectedAttribute === attributeId;
          return (
            <div
              key={attributeId}
              className={classes([
                'CharacterSetup__attribute',
                selected && 'active',
              ])}
            >
              <CyberPointControl
                label={attribute?.name || attributeId}
                value={runtime?.value ?? 5}
                selected={selected}
                onSelect={() => setSelectedAttribute(attributeId)}
                minusDisabled={!runtime?.can_decrease}
                plusDisabled={!runtime?.can_increase}
                onMinus={() => adjustAttribute(attributeId, -1)}
                onPlus={() => adjustAttribute(attributeId, 1)}
              />
            </div>
          );
        })}
      </div>
      {!!rolePhysicalSkills.length && (
        <>
          <CyberSectionHeader>
            Развитие ·{' '}
            {attributeDefs[selectedAttribute]?.name || selectedAttribute}
          </CyberSectionHeader>
          <div className="CharacterSetup__localNote">
            Правый клик по перку возвращает его ранг.
          </div>
          <SkillTree
            className="SkillTree--physical"
            compact
            attributeId={selectedAttribute}
            attributeEditLocation="в настройках роли"
            attributes={attributeDefs}
            runtimeSkills={setup.skills}
            skills={rolePhysicalSkills}
            onAdjustPerk={adjustPerk}
          />
        </>
      )}

      {!!setup.professional_skill_points_max && (
        <>
          <CyberSectionHeader>Профессиональные навыки</CyberSectionHeader>
          <SkillTree
            className="SkillTree--professional"
            compact
            attributeEditLocation="в настройках роли"
            attributes={attributeDefs}
            runtimeSkills={setup.skills}
            skills={serverData?.character_setup?.professional_skills || []}
            onAdjustPerk={adjustPerk}
          />
        </>
      )}

      {!!setup.weapon_skill_points_max && (
        <>
          <CyberSectionHeader>Боевые / оружейные навыки</CyberSectionHeader>
          <SkillTree
            compact
            runtimeSkills={setup.skills}
            skills={serverData?.character_setup?.weapon_skills || []}
            onAdjustSkillLevel={adjustSkillLevel}
          />
        </>
      )}
    </div>
  );
}

export function RolesTab() {
  const { act, data } = useBackend<PreferencesMenuData>();
  const serverData = useServerPrefs();
  const [roleFilter, setRoleFilter] = useState('all');
  const [setupMode, setSetupMode] = useState(false);
  const jobs = useMemo(
    () => getJobsForFilter(serverData, roleFilter),
    [serverData, roleFilter],
  );
  const jobEntries = Object.entries(jobs);
  const menuGroups = serverData?.jobs.role_menu_groups;
  const filters = menuGroups?.length
    ? [['all', 'Все'] as const, ...menuGroups.map((name) => [name, name] as const)]
    : roleFilters;
  const visibleGroups = menuGroups?.length
    ? menuGroups
        .map((name) => ({
          name,
          color: serverData?.jobs.departments[name]?.color,
          entries: jobEntries.filter(([, job]) => job.department === name),
        }))
        .filter(({ entries }) => entries.length > 0)
    : [{ name: '', color: undefined, entries: jobEntries }];
  const fallbackRole = firstJobId(jobs);
  const [selectedRole, setSelectedRole] = useState<string | undefined>();
  const [selectedAntags, setSelectedAntags] = useState(
    () => new Set(data.selected_antags),
  );
  const visibleRole =
    selectedRole && jobs[selectedRole] ? selectedRole : fallbackRole;
  const antags = [
    ...(antagsByCategory.get(Category.Roundstart) || []),
    ...(antagsByCategory.get(Category.Midround) || []),
    ...(antagsByCategory.get(Category.Latejoin) || []),
  ];

  function selectRoleFilter(nextFilter: string) {
    setRoleFilter(nextFilter);
    setSelectedRole(undefined);
    setSetupMode(false);
  }

  useEffect(() => {
    setSelectedAntags(new Set(data.selected_antags));
  }, [data.selected_antags]);

  useEffect(() => {
    if (visibleRole) {
      act('set_role_preview_job', { job: visibleRole });
    }
  }, [act, visibleRole]);

  useEffect(() => {
    return () => {
      act('set_role_preview_job', {
        clear: true,
      });
    };
  }, [act]);

  return (
    <div className="CharacterSetup__layout">
      <CyberPanel title="A. Предпочтения ролей" scrollable>
        <CyberSectionHeader>Фильтр ролей</CyberSectionHeader>
        <div className="CharacterSetup__textSwitch CharacterSetup__textSwitch--roleFilter">
          {filters.map(([id, label]) => (
            <button
              key={id}
              type="button"
              className={roleFilter === id ? 'active' : ''}
              aria-pressed={roleFilter === id}
              title={label}
              onClick={() => selectRoleFilter(id)}
            >
              <span>{label}</span>
            </button>
          ))}
        </div>

        <CyberSectionHeader>Профессии</CyberSectionHeader>
        <div className="CharacterSetup__roleList">
          {visibleGroups.map(({ name, color, entries }) => (
            <Fragment key={name}>
              {name && roleFilter === 'all' && (
                <CyberSectionHeader>
                  <span style={{ color }}>{name}</span>
                </CyberSectionHeader>
              )}
              {entries.map(([jobId, job]) => (
                <RoleCard
                  key={jobId}
                  id={jobId}
                  job={job}
                  groupColor={color}
                  selected={visibleRole === jobId}
                  priority={data.job_preferences[jobId]}
                  setupActive={setupMode && visibleRole === jobId}
                  newcomer={data.character_role_newcomers?.[jobId]}
                  displayName={data.character_role_newcomers?.[jobId]?.title}
                  onNewcomerChange={(active) =>
                    act('set_role_newcomer', { job: jobId, active: active ? 1 : 0 })
                  }
                  onSelect={() => {
                    setSelectedRole(jobId);
                    setSetupMode(false);
                  }}
                  onSetup={() => {
                    setSelectedRole(jobId);
                    setSetupMode(!setupMode || visibleRole !== jobId);
                  }}
                  onPriority={(priority) =>
                    act('set_job_preference', {
                      job: jobId,
                      level: priority,
                    })
                  }
                />
              ))}
            </Fragment>
          ))}
        </div>
      </CyberPanel>

      <CyberPanel
        className="CharacterSetup__centerPanel"
        title={setupMode ? 'Очки выбранной роли' : 'Превью выбранной роли'}
      >
        {!setupMode && (
          <RoleGearPreview
            previewImage={data.character_preview_icon}
            previewId={data.character_preview_view}
            {...getCharacterPreviewScale(data, serverData)}
            roleId={visibleRole}
            displayName={data.character_role_newcomers?.[visibleRole]?.title}
            job={jobs[visibleRole]}
          />
        )}
        {setupMode && (
          <RoleSetupPanel roleId={visibleRole} job={jobs[visibleRole]} />
        )}
      </CyberPanel>

      <CyberPanel title="B. Антагонисты" scrollable>
        <div className="CharacterSetup__antagGrid">
          {antags.map((antag) => {
            const selected = selectedAntags.has(antag.key);
            const banned = data.antag_bans?.includes(antag.key);
            const daysLeft = data.antag_days_left?.[antag.key] || 0;
            const disabled = !!banned || daysLeft > 0;
            return (
              <button
                key={antag.key}
                className={classes([
                  'CharacterSetup__antag',
                  selected && 'selected',
                  disabled && 'disabled',
                  !selected && !disabled && 'available',
                ])}
                aria-disabled={disabled}
                title={
                  banned
                    ? `Бан на ${antag.name}`
                    : daysLeft > 0
                      ? `Доступно через ${daysLeft} дней`
                      : antag.description.join('\n')
                }
                onClick={() => {
                  if (disabled) {
                    return;
                  }
                  const nextAntags = new Set(selectedAntags);
                  if (selected) {
                    nextAntags.delete(antag.key);
                  } else {
                    nextAntags.add(antag.key);
                  }
                  setSelectedAntags(nextAntags);
                  act('set_antags', {
                    antags: [antag.key],
                    toggled: !selected,
                  });
                }}
              >
                <span className={classes(['antagonists96x96', antag.key])} />
                <b>{antag.name}</b>
              </button>
            );
          })}
        </div>
        <div className="CharacterSetup__localNote">
          Эти настройки отражают готовность игрока. Итоговый выбор зависит от
          раунда, правил сервера и storyteller/event logic.
        </div>
      </CyberPanel>
    </div>
  );
}
