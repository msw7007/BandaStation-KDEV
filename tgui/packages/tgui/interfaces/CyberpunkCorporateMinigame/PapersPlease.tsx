import { Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import type { CorporateMinigameData } from './types';

export const PapersPlease = () => {
  const { act, data } = useBackend<CorporateMinigameData>();
  const paper = data.paper;

  return (
    <div className="StyleGuide__blockShell">
      <div className="StyleGuide__blockTitle">Проверка сделок</div>
      <div className="StyleGuide__trapezoidNote">
        Откажите при нестабильном профиле или спросе ниже 50%. В остальных
        случаях примите сделку, если цена в пределах бюджета. Если цена выше
        бюджета, измените её.
      </div>
      {paper && (
        <>
          <div className="StyleGuide__definitionGrid">
            <span>Товар</span>
            <b>{paper.product}</b>
            <span>Предложение</span>
            <b>{paper.price} кр.</b>
            <span>Бюджет клиента</span>
            <b>{paper.budget} кр.</b>
            <span>Спрос</span>
            <b>{paper.demand}%</b>
            <span>Психопрофиль</span>
            <b>{paper.profile}</b>
          </div>
          <Stack mt={1}>
            <Stack.Item grow>
              <button
                type="button"
                className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                onClick={() => act('paper_decide', { decision: 'approve' })}
              >
                Принять
              </button>
            </Stack.Item>
            <Stack.Item grow>
              <button
                type="button"
                className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                onClick={() => act('paper_decide', { decision: 'adjust' })}
              >
                Изменить цену
              </button>
            </Stack.Item>
            <Stack.Item grow>
              <button
                type="button"
                className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
                onClick={() => act('paper_decide', { decision: 'reject' })}
              >
                Отказать
              </button>
            </Stack.Item>
          </Stack>
        </>
      )}
    </div>
  );
};
