import { Box, Button, Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { roboRobot, roboStar } from './assetData';
import { pillColor } from './colors';
import type { CorporateMinigameData } from './types';

export const Robozzle = () => {
  const { act, data } = useBackend<CorporateMinigameData>();
  const commands = ['forward', 'left', 'right'];
  const conditions = ['red', 'green', 'blue'];
  const colors: Record<string, string> = {
    red: 'Красный',
    green: 'Зелёный',
    blue: 'Синий',
  };
  const directionLabel: Record<string, string> = {
    north: 'север',
    east: 'восток',
    south: 'юг',
    west: 'запад',
  };
  const commandLabel: Record<string, string> = {
    forward: 'Вперёд',
    left: 'Влево',
    right: 'Вправо',
  };

  return (
    <div style={{ display: 'flex', gap: '0.75rem', alignItems: 'flex-start' }}>
      <div className="StyleGuide__blockShell" style={{ width: '365px' }}>
        <div className="StyleGuide__blockTitle">Программа</div>
        <div className="StyleGuide__trapezoidNote">
          Соберите все звёзды. Команда срабатывает на клетке указанного цвета.
          Робот поворачивается на месте или идёт вперёд на одну клетку. Каждый
          запуск начинается внизу слева, лицом на север.
        </div>
        {conditions.map((condition) => (
          <Stack key={condition} mb={0.5} align="center">
            <Stack.Item width={5}>{colors[condition]}</Stack.Item>
            {commands.map((command) => (
              <Stack.Item key={`${condition}-${command}`}>
                <Button
                  icon="plus"
                  disabled={(data.program?.length ?? 0) >= 12}
                  onClick={() => act('robo_add', { command, condition })}
                >
                  {commandLabel[command]}
                </Button>
              </Stack.Item>
            ))}
          </Stack>
        ))}
        <Stack mt={1}>
          <Stack.Item grow>
            <Box color="label">
              Команды · {data.program?.length ?? 0} / 12
            </Box>
            {data.program?.map((entry, index) => {
              const [condition, command] = entry.split(':');
              return (
                <Box key={index}>
                  {index + 1}. {colors[condition]} · {commandLabel[command]}
                </Box>
              );
            })}
          </Stack.Item>
          <Stack.Item>
            <Button icon="trash" onClick={() => act('robo_clear')} />
          </Stack.Item>
          <Stack.Item>
            <Button icon="play" color="good" onClick={() => act('robo_run')} />
          </Stack.Item>
        </Stack>
      </div>
      <div className="StyleGuide__blockShell" style={{ width: '280px' }}>
        <div className="StyleGuide__blockTitle">
          Направление · {directionLabel[data.robot?.direction ?? 'north']}
        </div>
        {[0, 1, 2, 3, 4].map((y) => (
          <Stack key={y} mb={0.25}>
            {[0, 1, 2, 3, 4].map((x) => {
              const robot = data.robot?.x === x && data.robot?.y === y;
              const star = data.stars?.[`${x},${y}`];
              return (
                <Stack.Item key={`${x}-${y}`}>
                  <Box
                    width="46px"
                    height="46px"
                    textAlign="center"
                    backgroundColor={pillColor(data.tiles?.[y]?.[x] || '')}
                    style={{ position: 'relative', border: '1px solid #14c6ee' }}
                  >
                    {star && <img alt="" src={roboStar} style={{ width: '24px', height: '24px', marginTop: '10px' }} />}
                    {robot && (
                      <img
                        alt=""
                        src={roboRobot}
                        style={{ width: '34px', height: '34px', position: 'absolute', left: '6px', top: '6px' }}
                      />
                    )}
                  </Box>
                </Stack.Item>
              );
            })}
          </Stack>
        ))}
      </div>
    </div>
  );
};
