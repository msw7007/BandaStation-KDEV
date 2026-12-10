import { Tooltip } from 'tgui-core/components';

import type { CharacterSetupImplantMetrics } from '../../types';

export function ImplantMetrics({
  metrics,
}: {
  metrics?: CharacterSetupImplantMetrics;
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
            <div>Из общей нагрузки занимает лёд Н.О.С. {iceChromityPenalty}</div>
            <div>Предел хромированности {chromityMax}</div>
            {!!preview && <div>Расчёт для сохранённого набора</div>}
          </>
        }
        position="bottom"
      >
        <span>
          Хромированность {chromityUsed}({iceChromityPenalty})/{chromityMax}
        </span>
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
        <span>
          Перегрев {overheat}({overheatFloor})/{overheatLimit}
        </span>
      </Tooltip>
    </div>
  );
}
