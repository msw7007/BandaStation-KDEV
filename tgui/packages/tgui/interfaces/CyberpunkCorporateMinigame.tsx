import { NoticeBox } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { DrMario } from './CyberpunkCorporateMinigame/DrMario';
import { Finance } from './CyberpunkCorporateMinigame/Finance';
import { Minesweeper } from './CyberpunkCorporateMinigame/Minesweeper';
import { PapersPlease } from './CyberpunkCorporateMinigame/PapersPlease';
import { PipeMania } from './CyberpunkCorporateMinigame/PipeMania';
import { Research } from './CyberpunkCorporateMinigame/Research';
import { Robozzle } from './CyberpunkCorporateMinigame/Robozzle';
import { Sync } from './CyberpunkCorporateMinigame/Sync';
import { TripleTown } from './CyberpunkCorporateMinigame/TripleTown';
import type { CorporateMinigameData } from './CyberpunkCorporateMinigame/types';

const levels = ['Легко', 'Обычно', 'Сложно'];

export const CyberpunkCorporateMinigame = () => (
  <Window width={780} height={680} theme="cyberpunk">
    <Window.Content scrollable className="CyberpunkPanel StyleGuide">
      <ResearchSession />
    </Window.Content>
  </Window>
);

export const ResearchSession = () => {
  const { act, data } = useBackend<CorporateMinigameData>();
  const common = data.game === 'research';
  const seconds = data.cooldown || 0;

  return (
    <>
      <div className="StyleGuide__compactHeader">
        <div>
          <div className="StyleGuide__eyebrow">Исследования корпорации</div>
          <h1>{data.title}</h1>
        </div>
        <div className="StyleGuide__actionRow">
          <div className="StyleGuide__statusPill">
            {common
              ? `Отчётов · ${data.progress}`
              : `Прогресс · ${data.progress} / ${data.goal}`}
          </div>
          {!common && (
            <button
              type="button"
              className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
              onClick={() => act('restart_game')}
            >
              {data.completed ? 'Новая партия' : 'Сначала'}
            </button>
          )}
          <button
            type="button"
            className="StyleGuide__cutButton StyleGuide__cutButton--red-dark"
            onClick={() => act('PC_exit')}
          >
            Выйти
          </button>
        </div>
      </div>
      {common ? (
        <div style={{ color: '#67dfee', marginBottom: '8px' }}>
          +1 RP за отчёт · Без перерыва · Общие технологии
        </div>
      ) : (
        <div style={{ marginBottom: '10px' }}>
          {data.directions && (
            <div style={{ color: '#8defff', marginBottom: '8px' }}>
              Скидка до 35% · {data.directions.join(' / ')}
            </div>
          )}
          <div
            style={{
              display: 'grid',
              gridTemplateColumns: 'repeat(3, minmax(0, 1fr))',
              gap: '6px',
            }}
          >
            {data.rewards?.map((reward, i) => {
              const selected = data.difficulty === i + 1;
              return (
                <button
                  type="button"
                  key={levels[i]}
                  className={`StyleGuide__cutButton StyleGuide__cutButton--${selected ? 'red' : 'cyan'}-dark`}
                  aria-pressed={selected}
                  style={{ justifyContent: 'space-between', padding: '7px 12px' }}
                  onClick={() => !selected && act('set_difficulty', { difficulty: i + 1 })}
                >
                  <span>{levels[i]}</span>
                  <b>+{reward} RP</b>
                </button>
              );
            })}
          </div>
          <div style={{ marginTop: '6px', color: seconds ? '#ffd276' : '#9ebacb' }}>
            {seconds
              ? `Тренировка · До награды ${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`
              : 'После победы до следующей награды в этой игре пройдёт 5 минут.'}
            {' '}Смена сложности начнёт партию заново.
          </div>
        </div>
      )}
      {data.completed ? (
        <NoticeBox success={!!data.awarded}>{data.result}</NoticeBox>
      ) : (
        <GameBody game={data.game} />
      )}
    </>
  );
};

const GameBody = (props: { game: string }) => {
  switch (props.game) {
    case 'finance':
      return <Finance />;
    case 'sync':
      return <Sync />;
    case 'dr_mario':
      return <DrMario />;
    case 'triple_town':
      return <TripleTown />;
    case 'pipe_mania':
      return <PipeMania />;
    case 'robozzle':
      return <Robozzle />;
    case 'minesweeper':
      return <Minesweeper />;
    case 'research':
      return <Research />;
    case 'papers_please':
      return <PapersPlease />;
    default:
      return <NoticeBox>Задание недоступно.</NoticeBox>;
  }
};
