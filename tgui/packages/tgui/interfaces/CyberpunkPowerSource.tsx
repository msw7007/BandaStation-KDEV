import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  NumberInput,
  ProgressBar,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { CyberPanel } from './PreferencesMenu/CharacterSetup/components/CyberPanel';

type Data = {
  name: string;
  kind: string;
  active: BooleanLike;
  anchored: BooleanLike;
  connected: BooleanLike;
  can_generate: BooleanLike;
  output: string;
  base_output: string;
  power_output: number;
  heat: number;
  heat_ratio: number;
  safe_heat: number;
  critical_heat: number;
  wear: number;
  wear_ratio: number;
  max_wear: number;
  integrity: number;
  max_integrity: number;
  integrity_ratio: number;
  corp: string;
  technology: string | null;
  special: SpecialData;
};

type RodData = {
  index: number;
  integrity: number;
  integrity_ratio: number;
  rating: number;
  depth: number;
};

type SpecialData = {
  kind?: string;
  authorized?: BooleanLike;
  authorized_by?: string | null;
  credits_per_tick?: number;
  corporation?: string;
  corporation_id?: string;
  provider?: string;
  provider_id?: string;
  reserve_kj?: number;
  reserve_limit_kj?: number;
  customer_account_id?: number | null;
  available_business?: string | null;
  payer_business?: string | null;
  supplier_account_id?: string | null;
  purchase_price_per_kj?: number;
  can_clear_supplier?: BooleanLike;
  estimated_price?: number;
  subscription_enabled?: BooleanLike;
  subscription_price?: number;
  subscription_minutes?: number;
  subscription_remaining?: number;
  can_manage_account?: BooleanLike;
  input_level?: string;
  wheels?: number;
  max_wheels?: number;
  shaft_rating?: number;
  motor_rating?: number;
  rotation?: number;
  rotation_ratio?: number;
  max_rotation?: number;
  hot_units?: number;
  cold_units?: number;
  max_units?: number;
  hot_ratio?: number;
  cold_ratio?: number;
  hot_temperature?: number;
  cold_temperature?: number;
  delta?: number;
  fuel?: number;
  max_fuel?: number;
  fuel_ratio?: number;
  reaction_rate?: number;
  meltdown_started?: BooleanLike;
  rods?: RodData[];
  instability?: number;
  instability_ratio?: number;
  biomass?: number;
  max_biomass?: number;
  biomass_ratio?: number;
  portal_size?: number;
  portal_ratio?: number;
  containment?: number;
  containment_ratio?: number;
};

type ActFn = (action: string, params?: Record<string, unknown>) => void;

const corpOptions = [
  ['benn', 'Benn'],
  ['ryaznov', 'Ryaznov'],
  ['starlight', 'Starlight'],
  ['government', 'Government'],
];

const barRanges = {
  good: [-Infinity, 0.5],
  average: [0.5, 0.8],
  bad: [0.8, Infinity],
} as const;

const inverseBarRanges = {
  bad: [-Infinity, 0.25],
  average: [0.25, 0.55],
  good: [0.55, Infinity],
} as const;

export const CyberpunkPowerSource = (props) => {
  const { act, data } = useBackend<Data>();
  const {
    active,
    anchored,
    connected,
    can_generate,
    output,
    base_output,
    power_output,
    heat,
    heat_ratio,
    safe_heat,
    critical_heat,
    wear,
    wear_ratio,
    max_wear,
    integrity,
    max_integrity,
    integrity_ratio,
    corp,
    technology,
    special = {},
  } = data;

  return (
    <Window width={760} height={560}>
      <Window.Content scrollable className="CyberpunkPanel StyleGuide CyberRecords">
        {!anchored && <NoticeBox color="average">Устройство не закреплено.</NoticeBox>}
        {!connected && <NoticeBox danger>Нет подключения к электросети.</NoticeBox>}
        <Stack>
          <Stack.Item width="46%">
            <CyberPanel
              title="Энергия"
              buttons={
                <Button
                  icon={active ? 'power-off' : 'power-off'}
                  selected={active}
                  disabled={
                    !anchored ||
                    (special.kind === 'corporate_collector' &&
                      !special.can_manage_account)
                  }
                  onClick={() => act('toggle')}
                >
                  {active ? 'Включено' : 'Выключено'}
                </Button>
              }
            >
              <LabeledList>
                <LabeledList.Item label="Состояние">
                  <Box color={can_generate ? 'good' : 'bad'}>
                    {can_generate ? 'готово' : 'заблокировано'}
                  </Box>
                </LabeledList.Item>
                <LabeledList.Item label="Мощность">
                  {output}
                </LabeledList.Item>
                <LabeledList.Item label="Базовая мощность">
                  {base_output}
                </LabeledList.Item>
                <LabeledList.Item label="Коэффициент">
                  <Button icon="minus" onClick={() => act('adjust_output', { delta: -0.25 })} />
                  <NumberInput
                    animated
                    value={power_output}
                    minValue={0.25}
                    maxValue={4}
                    step={0.25}
                    width="58px"
                    onChange={(value) => act('set_output', { value })}
                  />
                  <Button icon="plus" onClick={() => act('adjust_output', { delta: 0.25 })} />
                </LabeledList.Item>
                <LabeledList.Item label="Производитель">{corp}</LabeledList.Item>
                <LabeledList.Item label="Технология">
                  {technology || 'базовая'}
                </LabeledList.Item>
              </LabeledList>
            </CyberPanel>
            <CyberPanel title="Диагностика">
              <LabeledList>
                <LabeledList.Item label={`Нагрев (${heat} °C)`}>
                  <ProgressBar value={heat_ratio} ranges={barRanges} />
                  <Box color="label" mt={0.5}>
                    safe {safe_heat} C / critical {critical_heat} C
                  </Box>
                </LabeledList.Item>
                <LabeledList.Item label={`Износ (${wear}/${max_wear})`}>
                  <ProgressBar value={wear_ratio} ranges={barRanges} />
                </LabeledList.Item>
                <LabeledList.Item label={`Прочность (${integrity}/${max_integrity})`}>
                  <ProgressBar value={integrity_ratio} ranges={inverseBarRanges} />
                </LabeledList.Item>
              </LabeledList>
            </CyberPanel>
          </Stack.Item>
          <Stack.Item grow>
            <SpecialPanel special={special} act={act} />
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const SpecialPanel = ({
  special,
  act,
}: {
  special: SpecialData;
  act: ActFn;
}) => {
  switch (special.kind) {
    case 'government_import':
      return (
        <CyberPanel title="Городская сеть">
          <LabeledList>
            <LabeledList.Item label="Авторизация">
              {special.authorized ? special.authorized_by || 'есть' : 'нет'}
            </LabeledList.Item>
            <LabeledList.Item label="Оплата">
              {special.credits_per_tick} cr/tick
            </LabeledList.Item>
          </LabeledList>
          <Button icon="id-card" color="bad" onClick={() => act('clear_auth')}>
            Сбросить авторизацию
          </Button>
        </CyberPanel>
      );
    case 'corporate_uplink':
      return (
        <CyberPanel title="Связь с корпорацией">
          <CorporationSelector
            selected={special.corporation_id}
            action="set_corporation"
            act={act}
          />
          <LabeledList>
            <LabeledList.Item label="Резерв">
              {special.reserve_kj}/{special.reserve_limit_kj} kJ
            </LabeledList.Item>
            <LabeledList.Item label="Вход">
              <Button icon="minus" onClick={() => act('adjust_input', { delta: -5000 })} />
              {special.input_level}
              <Button icon="plus" onClick={() => act('adjust_input', { delta: 5000 })} />
            </LabeledList.Item>
            <LabeledList.Item label="Тариф выкупа">
              {special.purchase_price_per_kj} кр. / кДж
            </LabeledList.Item>
            <LabeledList.Item label="Счёт для выплат">
              {special.supplier_account_id ||
                'Приложите ID. Пока энергия передаётся без выплаты.'}
            </LabeledList.Item>
          </LabeledList>
          {!!special.supplier_account_id && (
            <Button
              icon="unlink"
              disabled={!special.can_clear_supplier}
              onClick={() => act('clear_supplier')}
            >
              Отвязать счёт
            </Button>
          )}
        </CyberPanel>
      );
    case 'corporate_collector':
      return (
        <CyberPanel title="Коллектор энергии">
          {special.subscription_enabled ||
          special.subscription_remaining ||
          (special.customer_account_id && !special.can_manage_account) ? (
            <Box>{special.provider}</Box>
          ) : (
            <CorporationSelector
              selected={special.provider_id}
              action="set_provider"
              act={act}
            />
          )}
          <LabeledList>
            <LabeledList.Item label="Резерв">
              {special.reserve_kj}/{special.reserve_limit_kj} kJ
            </LabeledList.Item>
            <LabeledList.Item label="Плательщик">
              {special.payer_business ||
                (special.customer_account_id ? 'Личный счёт' : 'Не выбран')}
              {!!special.customer_account_id && ` №${special.customer_account_id}`}
            </LabeledList.Item>
            {!!special.subscription_enabled ? (
              <LabeledList.Item label="До продления">
                {special.subscription_remaining || 0} с
              </LabeledList.Item>
            ) : (
              <LabeledList.Item label="Тариф за такт">
                {special.estimated_price || 0} кр.
              </LabeledList.Item>
            )}
          </LabeledList>
          <Box my={1}>
            <Button
              icon="user"
              selected={!!special.customer_account_id && !special.payer_business}
              disabled={!!special.customer_account_id && !special.can_manage_account}
              onClick={() => act('link_personal')}
            >
              Личный счёт
            </Button>
            {!!special.available_business && (
              <Button
                icon="building"
                selected={!!special.payer_business}
                disabled={!!special.customer_account_id && !special.can_manage_account}
                onClick={() => act('link_business')}
              >
                {special.available_business}
              </Button>
            )}
          </Box>
          <Button
            icon="repeat"
            selected={!!special.subscription_enabled}
            disabled={!special.can_manage_account}
            tooltip="Списание при запуске и при каждом продлении. Смена тарифа останавливает подачу."
            onClick={() => act('toggle_subscription')}
          >
            Подписка · {special.subscription_price} кр. /{' '}
            {special.subscription_minutes} мин
          </Button>
          <Button
            icon="unlink"
            color="bad"
            disabled={!special.can_manage_account}
            onClick={() => act('clear_account')}
          >
            Отвязать счёт
          </Button>
        </CyberPanel>
      );
    case 'kinetic':
      return (
        <CyberPanel title="Кинетический привод">
          <LabeledList>
            <LabeledList.Item label="Колёса">
              {special.wheels}/{special.max_wheels}
            </LabeledList.Item>
            <LabeledList.Item label="Вал">{special.shaft_rating}</LabeledList.Item>
            <LabeledList.Item label="Двигатель">{special.motor_rating}</LabeledList.Item>
            <LabeledList.Item label={`Вращение (${special.rotation}/${special.max_rotation})`}>
              <ProgressBar value={special.rotation_ratio || 0} ranges={inverseBarRanges} />
            </LabeledList.Item>
          </LabeledList>
          <Button icon="rotate-right" onClick={() => act('spin_up')}>
            Ручная раскрутка
          </Button>
        </CyberPanel>
      );
    case 'chemical_teg':
      return (
        <CyberPanel title="Химический ТЭГ">
          <LabeledList>
            <LabeledList.Item label={`Горячий контур (${special.hot_units}/${special.max_units})`}>
              <ProgressBar value={special.hot_ratio || 0} ranges={inverseBarRanges} />
            </LabeledList.Item>
            <LabeledList.Item label={`Холодный контур (${special.cold_units}/${special.max_units})`}>
              <ProgressBar value={special.cold_ratio || 0} ranges={inverseBarRanges} />
            </LabeledList.Item>
            <LabeledList.Item label="Температура">
              {special.hot_temperature} C / {special.cold_temperature} C
            </LabeledList.Item>
            <LabeledList.Item label="Перепад">{special.delta} K</LabeledList.Item>
          </LabeledList>
          <Button icon="trash" onClick={() => act('purge_hot')}>
            Слить горячий контур
          </Button>
          <Button icon="trash" onClick={() => act('purge_cold')}>
            Слить холодный контур
          </Button>
          <Button icon="biohazard" color="bad" onClick={() => act('purge_all')}>
            Слить оба контура
          </Button>
        </CyberPanel>
      );
    case 'gasoline':
      return (
        <CyberPanel title="Бензогенератор">
          <LabeledList>
            <LabeledList.Item label={`Топливо (${special.fuel}/${special.max_fuel})`}>
              <ProgressBar value={special.fuel_ratio || 0} ranges={inverseBarRanges} />
            </LabeledList.Item>
          </LabeledList>
          <Button icon="trash" color="bad" onClick={() => act('purge_fuel')}>
            Слить топливо
          </Button>
        </CyberPanel>
      );
    case 'nuclear':
      return (
        <CyberPanel title="Ядерный блок">
          <LabeledList>
            <LabeledList.Item label={`Топливо (${special.fuel}/${special.max_fuel})`}>
              <ProgressBar value={special.fuel_ratio || 0} ranges={inverseBarRanges} />
            </LabeledList.Item>
            <LabeledList.Item label="Скорость реакции">
              <Button icon="minus" onClick={() => act('adjust_reaction_rate', { delta: -0.25 })} />
              <NumberInput
                animated
                value={special.reaction_rate || 1}
                minValue={0.25}
                maxValue={3}
                step={0.25}
                width="58px"
                onChange={(value) => act('set_reaction_rate', { value })}
              />
              <Button icon="plus" onClick={() => act('adjust_reaction_rate', { delta: 0.25 })} />
            </LabeledList.Item>
          </LabeledList>
          <Box mt={1}>
            {(special.rods || []).map((rod) => (
              <Box key={rod.index} mb={1}>
                <Box bold>
                  Rod #{rod.index} x{rod.rating} depth {rod.depth}
                </Box>
                <ProgressBar value={rod.integrity_ratio} ranges={inverseBarRanges} />
                <Button mt={0.5} onClick={() => act('set_rod_depth', { slot: rod.index, depth: 0 })}>
                  0
                </Button>
                <Button mt={0.5} onClick={() => act('set_rod_depth', { slot: rod.index, depth: 1 })}>
                  1
                </Button>
                <Button mt={0.5} onClick={() => act('set_rod_depth', { slot: rod.index, depth: 2 })}>
                  2
                </Button>
                <Button mt={0.5} onClick={() => act('set_rod_depth', { slot: rod.index, depth: 3 })}>
                  3
                </Button>
              </Box>
            ))}
          </Box>
          <Button icon="warning" color="bad" onClick={() => act('scram')}>
            SCRAM
          </Button>
        </CyberPanel>
      );
    case 'cold_fusion':
      return (
        <CyberPanel title="Холодный синтез">
          <LabeledList>
            <LabeledList.Item label={`Нестабильность (${special.instability})`}>
              <ProgressBar value={special.instability_ratio || 0} ranges={barRanges} />
            </LabeledList.Item>
          </LabeledList>
          <Button icon="snowflake" onClick={() => act('stabilize')}>
            Стабилизировать
          </Button>
        </CyberPanel>
      );
    case 'bioreactor':
      return (
        <CyberPanel title="Биореактор">
          <LabeledList>
            <LabeledList.Item label={`Биомасса (${special.biomass}/${special.max_biomass})`}>
              <ProgressBar value={special.biomass_ratio || 0} ranges={inverseBarRanges} />
            </LabeledList.Item>
          </LabeledList>
          <Button icon="trash" color="bad" onClick={() => act('purge_biomass')}>
            Сбросить биомассу
          </Button>
        </CyberPanel>
      );
    case 'energy_portal':
      return (
        <CyberPanel title="Энергопортал">
          <LabeledList>
            <LabeledList.Item label={`Размер портала (${special.portal_size})`}>
              <ProgressBar value={special.portal_ratio || 0} ranges={barRanges} />
            </LabeledList.Item>
            <LabeledList.Item label={`Сдерживание (${special.containment})`}>
              <ProgressBar value={special.containment_ratio || 0} ranges={inverseBarRanges} />
            </LabeledList.Item>
          </LabeledList>
          <Button icon="compress" onClick={() => act('tighten_containment')}>
            Усилить сдерживание
          </Button>
        </CyberPanel>
      );
    default:
      return <CyberPanel title="Реактор">Дополнительного управления нет.</CyberPanel>;
  }
};

const CorporationSelector = ({
  selected,
  action,
  act,
}: {
  selected?: string;
  action: 'set_provider' | 'set_corporation';
  act: ActFn;
}) => (
  <Box mb={1}>
    {corpOptions.map(([id, label]) => (
      <Button
        key={id}
        selected={selected === id}
        onClick={() => act(action, { [action === 'set_provider' ? 'provider' : 'corporation']: id })}
      >
        {label}
      </Button>
    ))}
  </Box>
);
