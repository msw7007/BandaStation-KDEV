import { Tooltip } from 'tgui-core/components';

import type { CharacterSetupImplantMetrics } from '../../types';

function gauge(label: string, value: number, limit: number) {
  const ratio = limit > 0 ? Math.max(0, Math.min(1, value / limit)) : 0;
  return (
    <span className={ratio >= 1 ? 'ImplantGauge atLimit' : 'ImplantGauge'}>
      {label}
      <b>{value} / {limit}</b>
      <i aria-hidden="true"><i style={{ width: `${ratio * 100}%` }} /></i>
    </span>
  );
}

export function ImplantMetrics({
  metrics,
  gauges,
}: {
  metrics?: CharacterSetupImplantMetrics;
  gauges?: boolean;
}) {
  if (!metrics) {
    return null;
  }

  const {
    chromityUsed,
    iceChromityPenalty,
    chromityMax,
    overheat,
    overheatFloor,
    overheatLimit,
    preview,
  } = metrics;

  return (
    <div className="CharacterSetup__metrics">
      <Tooltip
        content={
          <>
            <div>Общая нагрузка {chromityUsed}</div>
            <div>Импланты {chromityUsed - iceChromityPenalty}</div>
            <div>Лёд Н.О.С. {iceChromityPenalty}</div>
            <div>Предел хромированности {chromityMax}</div>
            {!!preview && <div>Расчёт для сохранённого набора</div>}
          </>
        }
        position="bottom"
      >
        {gauges ? gauge('Хромированность', chromityUsed, chromityMax) : (
          <span>
            Хромированность {chromityUsed}({iceChromityPenalty})/{chromityMax}
          </span>
        )}
      </Tooltip>
      <Tooltip
        content={
          <>
            <div>Текущий перегрев {overheat}</div>
            <div>Минимальный перегрев {overheatFloor}</div>
            <div>Порог перегрузки {overheatLimit}</div>
            {!!preview && <div>Расчёт на момент появления</div>}
          </>
        }
        position="bottom"
      >
        {gauges ? gauge('Перегрев', overheat, overheatLimit) : (
          <span>
            Перегрев {overheat}({overheatFloor})/{overheatLimit}
          </span>
        )}
      </Tooltip>
    </div>
  );
}
