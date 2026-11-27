import { Box, Button, Section } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Cell = {
  x: number;
  y: number;
  current: BooleanLike;
  city: BooleanLike;
  visited: BooleanLike;
  name?: string;
  direction?: number;
  marks: string[];
};

type Data = {
  cells: Cell[];
  mode: string;
};

export function CyberpunkOvermap() {
  const { act, data } = useBackend<Data>();
  const cells = data.cells || [];
  const knownMarks = cells.filter((cell) => cell.marks.length);

  return (
    <Window width={600} height={540}>
      <Window.Content scrollable>
        <Section title="Сектора" buttons={<Box color="label">{data.mode}</Box>}>
          <Box
            style={{
              display: 'grid',
              gridTemplateColumns: 'repeat(7, minmax(0, 1fr))',
              gap: '3px',
            }}
          >
            {cells.map((cell) => {
              const id = `${cell.x}, ${cell.y}`;
              const tooltip = [
                cell.name || 'Неизвестный сектор',
                ...cell.marks,
              ];
              return (
                <Button
                  key={id}
                  height="36px"
                  textAlign="center"
                  color={cell.city || cell.current ? 'average' : undefined}
                  selected={!!cell.current}
                  disabled={!cell.direction}
                  icon={
                    cell.city
                      ? 'city'
                      : cell.marks.length
                        ? 'broadcast-tower'
                        : undefined
                  }
                  tooltip={tooltip.join(' · ')}
                  onClick={() =>
                    act('travel', { direction: String(cell.direction) })
                  }
                >
                  {id}
                </Button>
              );
            })}
          </Box>
          <Box mt={1} color="label">
            Выберите соседний квадрат. За городом переход открыт у поста на
            соответствующей границе.
          </Box>
        </Section>
        {!!knownMarks.length && (
          <Section title="Радиомаяки">
            {knownMarks.map((cell) => (
              <Box key={`${cell.x},${cell.y}`}>
                ({cell.x}, {cell.y}) · {cell.marks.join(', ')}
              </Box>
            ))}
          </Section>
        )}
      </Window.Content>
    </Window>
  );
}
