import { Button, Tooltip } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { type Job, JobPriority, type RoleNewcomer } from '../../types';

const priorityText: Record<number, string> = {
  [JobPriority.Low]: 'Низкий',
  [JobPriority.Medium]: 'Средний',
  [JobPriority.High]: 'Высокий',
};

const roleNameText: Record<string, string> = {
  'City Worker': 'Житель',
  'Council Member': 'Член совета',
  'Government Officer': 'Правительство',
  'Police Officer': 'Офицер полиции',
  'Benn Agent': 'Агент Бэнь',
  'Ryaznov Agent': 'Агент Рязнов',
  'Starlight Agent': 'Агент Старлайт',
  'Benn Ripper Specialist': 'Специалист Бэнь',
  'Ryaznov Engineering Specialist': 'Инженер Рязнов',
  'Starlight Logistics Specialist': 'Мастер Старлайт',
  'Benn Representative': 'Глава представительства Бэнь',
  'Ryaznov Representative': 'Глава представительства Рязнов',
  'Starlight Representative': 'Глава представительства Старлайт',
  Mercenary: 'Наемник',
  Netrunner: 'Нетраннер',
  'Criminal Contractor': 'Серый подрядчик',
};

const roleClassText: Record<string, string> = {
  agent: 'Корпоративный агент',
  council: 'Совет города',
  government: 'Правительство',
  mercenary: 'Наемная работа',
  netrunner: 'Сетевая роль',
  officer: 'Силовая структура',
  special_response: 'Спецподразделение',
  specialist: 'Профильный специалист',
};

const corporationText: Record<string, string> = {
  benn: 'Бэнь',
  ryaznov: 'Рязнов',
  starlight: 'Старлайт',
};

type RoleCardProps = {
  id: string;
  job: Job;
  selected?: boolean;
  priority?: JobPriority;
  disabled?: boolean;
  setupActive?: boolean;
  newcomer?: RoleNewcomer;
  displayName?: string;
  onNewcomerChange?: (active: boolean) => void;
  onSelect?: () => void;
  onSetup?: () => void;
  onPriority?: (priority: JobPriority | null) => void;
};

export function roleDisplayName(id: string) {
  return roleNameText[id] || id;
}

export function RoleCard(props: RoleCardProps) {
  const {
    disabled,
    displayName,
    id,
    job,
    newcomer,
    onNewcomerChange,
    onPriority,
    onSelect,
    onSetup,
    priority,
    selected,
    setupActive,
  } = props;
  const cyberRole = job.cyberpunk_role;
  const roleClass = cyberRole?.role_class
    ? roleClassText[cyberRole.role_class] || cyberRole.role_class
    : 'Городская роль';
  const roleGroup = cyberRole?.corporation
    ? corporationText[cyberRole.corporation] || cyberRole.corporation
    : cyberRole?.group || job.department;
  const tooltip = (
    <div className="RoleCard__tooltip">
      <strong>{displayName || roleDisplayName(id)}</strong>
      <span>{job.description || 'Описание роли пока не заполнено.'}</span>
      <dl>
        <dt>Направление</dt>
        <dd>{roleGroup}</dd>
        <dt>Ожидание</dt>
        <dd>{roleClass}</dd>
        {!!job.supervisors && (
          <>
            <dt>Кому подчиняется</dt>
            <dd>{job.supervisors}</dd>
          </>
        )}
      </dl>
      {!!cyberRole?.tasks?.length && (
        <ul>
          {cyberRole.tasks.map((task) => (
            <li key={task}>{task}</li>
          ))}
        </ul>
      )}
    </div>
  );

  return (
    <div className={classes(['RoleCard', selected && 'selected'])}>
      <div className="RoleCard__top">
        <Tooltip content={tooltip} position="top">
          <button
            aria-disabled={disabled}
            className="RoleCard__main"
            onClick={() => {
              if (!disabled) {
                onSelect?.();
              }
            }}
          >
            <b>{displayName || roleDisplayName(id)}</b>
            <span>{roleClass}</span>
            {!!priority && <em>{priorityText[priority]}</em>}
          </button>
        </Tooltip>
        <div className="RoleCard__actions">
          <Button
            className="RoleCard__points"
            compact
            icon="sliders"
            color={setupActive ? 'red' : undefined}
            {...{
              role: 'button',
              'aria-pressed': !!setupActive,
              'aria-disabled': !!disabled,
            }}
            disabled={disabled}
            onClick={onSetup}
          >
            Очки
          </Button>
          {!!newcomer && (
            <Button.Checkbox
              className="RoleCard__newcomer"
              compact
              {...{
                role: 'checkbox',
                'aria-label': 'Новенький',
                'aria-checked': !!newcomer.active,
                'aria-disabled': !!disabled || newcomer.state !== 'optional',
              }}
              checked={!!newcomer.active}
              disabled={disabled || newcomer.state !== 'optional'}
              tooltip={
                newcomer.state === 'required'
                  ? 'Новенький. Можно снять после 10 часов на этой роли.'
                  : newcomer.state === 'expired'
                    ? 'Новенький. Отключено после 100 часов на этой роли.'
                    : 'Новенький. Отображать звание новичка.'
              }
              onClick={() => onNewcomerChange?.(!newcomer.active)}
            />
          )}
        </div>
      </div>
      {!!onPriority && (
        <div className="RoleCard__priority">
          <button
            className={classes([
              'RoleCard__priorityButton',
              priority === JobPriority.Low && 'selected',
            ])}
            onClick={() => onPriority(JobPriority.Low)}
          >
            Низкий
          </button>
          <button
            className={classes([
              'RoleCard__priorityButton',
              priority === JobPriority.Medium && 'selected',
            ])}
            onClick={() => onPriority(JobPriority.Medium)}
          >
            Средний
          </button>
          <button
            className={classes([
              'RoleCard__priorityButton',
              priority === JobPriority.High && 'selected',
            ])}
            onClick={() => onPriority(JobPriority.High)}
          >
            Высокий
          </button>
          <button
            className={classes([
              'RoleCard__priorityButton',
              !priority && 'selected',
            ])}
            onClick={() => onPriority(null)}
          >
            Отк.
          </button>
        </div>
      )}
    </div>
  );
}
