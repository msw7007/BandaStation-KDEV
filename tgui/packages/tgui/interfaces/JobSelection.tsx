import { Icon, Tooltip } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { DEPARTMENTS_RU, JOBS_RU, ReverseJobsRu } from '../bandastation/ru_jobs';
import { Window } from '../layouts';
import { NetworkHeader } from './common/CyberNetwork';
import { CutButton } from './common/CyberpunkControls';
import { JOB2ICON } from './common/JobToIcon';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

import './JobSelection.scss';

type Job = {
  custom_title?: string;
  unavailable_reason?: string | null;
  open_slots: number | '∞';
  used_slots: number;
  prioritized: BooleanLike;
};

type JobInfo = {
  command: BooleanLike;
  description: string;
};

type Data = {
  departments_static: Record<string, {
    color: string;
    jobs: Record<string, JobInfo>;
  }>;
  departments: Record<string, {
    jobs: Record<string, Job>;
    open_slots: number | '∞';
  }>;
  shuttle_status?: string;
  round_duration: string;
};

const departmentIcons: Record<string, string> = {
  Свободные: 'users',
  Правительство: 'landmark',
  Бэнь: 'dna',
  Рязнов: 'gears',
  'Транс Трэвел': 'truck-fast',
  Старлайт: 'star-of-life',
  'Хо Ши': 'microchip',
  Блэкрок: 'shield-halved',
};

function JobEntry(props: { name: string; job: Job; info?: JobInfo }) {
  const { act } = useBackend<Data>();
  const { name, job, info } = props;
  const baseName = JOBS_RU[name] || name;
  const customTitle = job.custom_title?.trim();
  const normalizedTitle = customTitle?.toLowerCase();
  const label =
    normalizedTitle &&
    normalizedTitle !== baseName.toLowerCase() &&
    normalizedTitle !== name.toLowerCase()
      ? `${baseName} (${customTitle})`
      : baseName;
  const blocked = !!job.unavailable_reason;
  const priority = !blocked && !!job.prioritized;
  const jobIcon = JOB2ICON[ReverseJobsRu(name)];
  const icon = blocked ? 'lock' : info?.command ? 'star' : jobIcon || 'user';

  return (
    <Tooltip
      position="top"
      content={job.unavailable_reason || (
        <>
          {priority && <b>Приоритетный набор. </b>}
          {info?.description || label}
        </>
      )}
    >
      <button
        type="button"
        className={'JobSelection__job' + (priority ? ' priority' : '')}
        aria-disabled={blocked}
        onClick={() => {
          if (!blocked) {
            act('select_job', { job: name });
          }
        }}
      >
        <Icon name={icon} />
        <span className="JobSelection__name">
          {info?.command ? <b>{label}</b> : label}
        </span>
        {priority && <span className="JobSelection__priority">Приоритет</span>}
        <span className="JobSelection__slots">
          {job.used_slots} / {job.open_slots}
        </span>
        <Icon name="chevron-right" />
      </button>
    </Tooltip>
  );
}

export function JobSelection() {
  const { act, data } = useBackend<Data>();
  if (!data?.departments_static || !data.departments) {
    return null;
  }

  // The live list determines which jobs still exist. Static data supplies labels and descriptions.
  const groups = Object.entries(data.departments).filter(
    ([, group]) => Object.keys(group.jobs).length,
  );
  const { shuttle_status, round_duration } = data;

  return (
    <Window width={960} height={shuttle_status ? 632 : 596}>
      <Window.Content fitted className="CyberpunkPanel StyleGuide CyberNet JobSelection">
        <NetworkHeader
          icon="clock"
          title={'Раунд идёт ' + round_duration}
          subtitle="Брайт-Сити · Выбор профессии"
        >
          <CutButton
            icon="dice"
            onClick={() => act('select_job', { job: 'Random' })}
            tooltip="Предложить случайную профессию. Выбор можно повторить или отменить."
          >
            Случайная профессия
          </CutButton>
        </NetworkHeader>
        {!!shuttle_status && (
          <div className="JobSelection__notice" role="status">
            <Icon name="triangle-exclamation" /> {shuttle_status}
          </div>
        )}
        {!groups.length && <div className="CyberNet__hint">Нет доступных профессий.</div>}
        <div className="JobSelection__groups">
          {groups.map(([key, group]) => {
            const info = data.departments_static[key];
            const name = DEPARTMENTS_RU[key] || key;
            return (
              <CyberPanel
                key={key}
                title={
                  <span className="JobSelection__group" style={{ color: info?.color }}>
                    <Icon name={departmentIcons[name] || 'building'} />
                    {name}
                  </span>
                }
                buttons={
                  <span className="JobSelection__free">
                    Свободно <b>{group.open_slots}</b>
                  </span>
                }
              >
                {Object.entries(group.jobs).map(([jobName, job]) => (
                  <JobEntry
                    key={jobName}
                    name={jobName}
                    job={job}
                    info={info?.jobs[jobName]}
                  />
                ))}
              </CyberPanel>
            );
          })}
        </div>
      </Window.Content>
    </Window>
  );
}
