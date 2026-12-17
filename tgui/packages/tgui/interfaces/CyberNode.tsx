import { useState } from 'react';

import { Icon } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { NetworkHeader, NetworkMeter } from './common/CyberNetwork';
import { CutButton } from './common/CyberpunkControls';
import { CyberPanel, CyberSectionHeader } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type CyberNodeObject = {
  ref: string;
  name: string;
  category: string;
  status: string;
  critical_ice: boolean;
  access: boolean;
  can_breach_ice: boolean;
  can_attack: boolean;
  service?: {
    operational: boolean;
    powered: boolean;
    integrity: number | null;
    alarm: boolean;
    breaker?: boolean;
    nightshift?: boolean;
    charge?: number | null;
  };
  permissions: Record<string, boolean>;
  extracted: boolean;
  reserve: number;
  max_reserve: number;
  protection_integrity: number;
  functions: string[];
};

type CyberNodeData = {
  node_name: string;
  area: string;
  objects_count: number;
  net_data: number;
  extracted: boolean;
  has_access: boolean;
  connected: boolean;
  combat_mode: boolean;
  protection_integrity: number;
  is_trace: boolean;
  can_ice: boolean;
  protection: {
    reserve: number;
    max_reserve: number;
    breached: boolean;
    alarm: boolean;
  };
  objects: CyberNodeObject[];
};

const deviceStatus: Record<string, string> = {
  broken: 'Сломано',
  'no power': 'Нет питания',
  emp: 'ЭМИ',
  online: 'В сети',
  active: 'Активно',
};

  const actionDefinitions = [
    {
      functionId: 'interface',
      action: 'open_ui',
      label: 'Открыть интерфейс',
    },
    {
      functionId: 'shutdown',
      action: 'shutdown',
      label: 'Отключить · ≤10%',
      danger: true,
    },
    {
      functionId: 'emp_activate',
      action: 'emp_activate',
      label: 'ЭМИ · ≤40%',
      danger: true,
    },
    {
      functionId: 'emag_activate',
      action: 'emag_activate',
      label: 'ЭМАГ · ≤70%',
      danger: true,
    },
    {
      functionId: 'door_toggle',
      action: 'door_toggle',
      label: 'Открыть / закрыть дверь',
    },
    {
      functionId: 'bolt_toggle',
      action: 'bolt_toggle',
      label: 'Засовы · ключ или ≤40%',
      danger: true,
    },
    {
      functionId: 'electrify_toggle',
      action: 'electrify_toggle',
      label: 'Напряжение · ключ или ≤40%',
      danger: true,
    },
    {
      functionId: 'camera_inspect',
      action: 'camera_inspect',
      label: 'Диагностика камеры',
    },
    {
      functionId: 'camera_rotate',
      action: 'camera_rotate',
      label: 'Повернуть камеру',
    },
    {
      functionId: 'panel_toggle',
      action: 'panel_toggle',
      label: 'Сервисная панель',
    },
    {
      functionId: 'power_toggle',
      action: 'power_toggle',
      label: 'Питание',
      danger: true,
    },
    {
      functionId: 'contraband_toggle',
      action: 'contraband_toggle',
      label: 'Скрытые товары',
    },
    {
      functionId: 'apc_breaker_toggle',
      action: 'apc_breaker_toggle',
      label: 'Рубильник',
      danger: true,
    },
    {
      functionId: 'apc_nightshift_toggle',
      action: 'apc_nightshift_toggle',
      label: 'Ночной режим',
    },
    {
      functionId: 'turret_power_toggle',
      action: 'turret_power_toggle',
      label: 'Питание турелей',
      danger: true,
    },
    {
      functionId: 'turret_lethal_toggle',
      action: 'turret_lethal_toggle',
      label: 'Режим турелей',
      danger: true,
    },
    {
      functionId: 'turret_silicon_toggle',
      action: 'turret_silicon_toggle',
      label: 'Выбор целей',
      danger: true,
    },
    {
      functionId: 'light_toggle',
      action: 'light_toggle',
      label: 'Переключить свет',
    },
    {
      functionId: 'device_toggle',
      action: 'device_toggle',
      label: 'Приостановить / возобновить расчёты',
    },
];

const categories: Record<string, string> = {
  door: 'Дверь', computer: 'Компьютер', camera: 'Камера', vending: 'Автомат',
  power: 'Питание', alarm: 'Сигнализация', server: 'Сервер', neural: 'Нейроинтерфейс',
  implant: 'Имплант', machine: 'Оборудование', object: 'Объект',
};

// Only advertise missing commands from the common set or this device family.
// The server supplies actual capabilities and access independently.
const familyCommands: Record<string, string[]> = {
  door: ['door_toggle', 'bolt_toggle', 'electrify_toggle'],
  camera: ['camera_inspect', 'camera_rotate'],
  vending: ['contraband_toggle', 'electrify_toggle'],
  power: ['apc_breaker_toggle', 'apc_nightshift_toggle'],
};

function DeviceCommands({ device }: { device: CyberNodeObject }) {
  const { act } = useBackend<CyberNodeData>();
  const commands = actionDefinitions.filter(({ functionId }) =>
    device.functions?.includes(functionId) ||
    functionId === 'interface' ||
    (device.category !== 'neural' && (
      ['shutdown', 'emp_activate', 'emag_activate'].includes(functionId) ||
      familyCommands[device.category]?.includes(functionId)
    ))
  );
  return (
    <div className="CyberNet__commands">
      {commands.map(({ action, functionId, label, danger }) => {
        const supported = !!device.functions?.includes(functionId);
        const enabled = supported && !!device.permissions?.[action];
        const title = action === 'panel_toggle' && device.service ? 'Закрыть панель' : label;
        const unavailable = functionId === 'interface'
          ? 'У цели нет доступного удалённого интерфейса.'
          : 'Устройство не поддерживает эту команду.';
        return (
          <div key={action} className={enabled ? '' : supported ? 'CyberNet__locked' : 'CyberNet__missing'}>
            <CutButton
              icon={enabled ? undefined : supported ? 'lock' : 'ban'}
              tone={danger ? 'red-dark' : 'cyan-dark'}
              disabled={!enabled}
              tooltip={enabled ? undefined : supported ? 'Доступ закрыт. Проверьте права и прочность ЛЬДа.' : unavailable}
              onClick={enabled ? () => act(action, {target_ref: device.ref}) : undefined}
            >
              {supported ? title : title.split(' · ')[0]}
              {!supported && <small>Нет функции</small>}
            </CutButton>
          </div>
        );
      })}
    </div>
  );
}

export const CyberNode = () => {
  const { act, data } = useBackend<CyberNodeData>();
  const [selectedRef, setSelectedRef] = useState<string>();
  const objects = data.objects || [];
  const trace = !!data.is_trace;
  const device = selectedRef && !trace
    ? objects.find((object) => object.ref === selectedRef)
    : objects[0];
  const ice = data.protection;
  const name = data.node_name?.replace(/^(?:node|trace)\s*:\s*/i, '') || data.area;
  const status = (object: CyberNodeObject) => deviceStatus[object.status] || object.status;
  const title = trace ? 'Сетевой след' : 'Сетевой узел';

  return (
    <Window title={title} width={trace ? 590 : 890} height={610}>
      <Window.Content fitted className="CyberpunkPanel StyleGuide CyberNet">
        <NetworkHeader
          icon={trace ? 'fingerprint' : 'network-wired'}
          title={name || title}
          subtitle={(trace ? 'TRACE' : 'NODE') + (data.area && data.area !== name ? ` · ${data.area}` : '')}
        >
          {!!ice?.alarm && <strong className="CyberNet__danger"><Icon name="bell" /> Тревога</strong>}
          <CutButton icon="rotate" onClick={() => act('refresh')}>Обновить</CutButton>
        </NetworkHeader>
        <div className="CyberNet__connection">
          <div className="CyberNet__pair">
            <NetworkMeter
              label={`ЛЁД · ${ice?.breached ? 'снят' : `${data.protection_integrity || 0}%`}`}
              value={ice?.reserve || 0}
              max={ice?.max_reserve || 0}
              danger={!!ice?.breached}
            />
            <div className="CyberNet__readout">
              <strong><Icon name={data.has_access ? 'unlock' : 'lock'} /> {data.has_access ? 'Есть доступ' : 'Нет доступа'}</strong>
              <span>Данные · {data.extracted ? 'получены' : data.net_data || 0}</span>
            </div>
          </div>
          <div className="CyberNet__actions">
            <CutButton icon={data.connected ? 'link' : 'plug'} disabled={data.connected} onClick={() => act('connect')}>
              {data.connected ? 'Подключено' : 'Подключиться'}
            </CutButton>
            <CutButton icon="download" disabled={!data.connected} onClick={() => act('extract')}>Забрать данные</CutButton>
            {!trace && !!ice && !ice.breached && <>
              <CutButton icon="bolt" tone="red-dark" onClick={() => act('attack')}>Атаковать узел</CutButton>
              {!!data.can_ice && <CutButton icon="snowflake" onClick={() => act('ice')}>Взломать ЛЁД узла</CutButton>}
            </>}
          </div>
        </div>
        <div className={`CyberNet__workspace ${trace ? 'CyberNet__trace' : 'CyberNet__node'}`}>
          {!trace && (
            <CyberPanel title={`Устройства · ${objects.length}`} scrollable>
              {objects.map((object) => (
                <button key={object.ref}
                  className="CyberNet__device"
                  aria-pressed={object.ref === device?.ref}
                  onClick={() => setSelectedRef(object.ref)}>
                  <span><b>{object.name}</b>
                    <small>{categories[object.category] || 'Устройство'} · {status(object)}</small>
                  </span>
                  <span><Icon name={object.access ? 'unlock' : 'lock'} /> {object.protection_integrity}%</span>
                </button>
              ))}
              {!objects.length && <div className="CyberNet__hint">Устройств в узле нет.</div>}
            </CyberPanel>
          )}
          {device ? (
            <CyberPanel key={device.ref} scrollable
              title={trace && device.name === name ? categories[device.category] || 'Устройство' : device.name}
              subtitle={(!trace ? `${categories[device.category] || 'Устройство'} · ` : '') + status(device)}
              buttons={!!device.critical_ice && <><Icon name="snowflake" /> ЛЁД</>}
            >
              {!trace && <div className="CyberNet__pair">
                <NetworkMeter label={`ЛЁД · ${device.protection_integrity}%`} value={device.reserve} max={device.max_reserve} danger={device.protection_integrity <= 10} />
                <div className="CyberNet__readout">
                  <strong>{device.access ? 'Есть доступ' : 'Нет доступа'}</strong>
                  <span>Данные · {device.extracted ? 'получены' : 'на месте'}</span>
                </div>
              </div>}
              {(!!device.can_attack || !!device.can_breach_ice) && <div className="CyberNet__actions">
                {!!device.can_attack && <CutButton icon="bolt" tone="red-dark" onClick={() => act('attack_object', {target_ref: device.ref})}>Атаковать устройство</CutButton>}
                {!!device.can_breach_ice && <CutButton icon="snowflake" onClick={() => act('ice_object', {target_ref: device.ref})}>Взломать ЛЁД устройства</CutButton>}
              </div>}
              {device.service && (
                <div className="CyberNet__card">
                  <CyberSectionHeader>Сервисная панель</CyberSectionHeader>
                  <div>
                    {device.service.operational ? 'В работе' : 'Остановлено'}
                    {device.service.powered ? ' · Под питанием' : ' · Нет питания'}
                    {device.service.alarm && ' · Установлен триггер тревоги'}
                  </div>
                  {device.service.integrity != null && (
                    <NetworkMeter label="Состояние корпуса" value={device.service.integrity} max={100} danger={device.service.integrity < 30} />
                  )}
                  {device.service.breaker != null && (
                    <div>
                      Рубильник {device.service.breaker ? 'включён' : 'выключен'}
                      {device.service.nightshift ? ' · Ночной режим' : ' · Дневной режим'}
                      {device.service.charge == null ? ' · Нет батареи' : ` · Заряд ${device.service.charge}%`}
                    </div>
                  )}
                </div>
              )}
              <CyberSectionHeader>Команды</CyberSectionHeader>
              <DeviceCommands device={device} />
            </CyberPanel>
          ) : (
            <CyberPanel title="Соединение">
              {objects.length ? 'Устройство отключилось. Выберите другое.' : 'Нет связи с устройствами.'}
            </CyberPanel>
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
