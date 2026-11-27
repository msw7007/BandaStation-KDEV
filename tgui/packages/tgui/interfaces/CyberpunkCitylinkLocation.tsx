import { Box, Icon, Section } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  person: string;
  mapImage?: string;
  position: {
    x: number;
    y: number;
    mapX?: number;
    mapY?: number;
    sizeX: number;
    sizeY: number;
    label: string;
  };
};

export function CyberpunkCitylinkLocation() {
  const { data } = useBackend<Data>();
  const { mapImage, person, position } = data;
  return (
    <Window width={365} height={365}>
      <Window.Content>
        {position && (
          <Section title={person}>
            <Box mb={1} color="label">
              {position.label} · ({position.x}, {position.y})
            </Box>
            <Box
              height="245px"
              style={{
                position: 'relative',
                border: '1px solid #365b69',
                backgroundColor: '#111d27',
                backgroundImage: mapImage
                  ? `url(data:image/png;base64,${mapImage})`
                  : 'linear-gradient(#28404d 1px, transparent 1px), linear-gradient(90deg, #28404d 1px, transparent 1px)',
                backgroundSize: mapImage ? '100% 100%' : '10% 10%',
                imageRendering: 'pixelated',
              }}
            >
              <Box
                color="average"
                style={{
                  position: 'absolute',
                  left:
                    (100 * ((position.mapX ?? position.x) - 0.5)) /
                      position.sizeX +
                    '%',
                  bottom:
                    (100 * ((position.mapY ?? position.y) - 0.5)) /
                      position.sizeY +
                    '%',
                  transform: 'translate(-50%, 50%)',
                }}
              >
                <Icon name="map-marker-alt" size={1.5} />
              </Box>
            </Box>
          </Section>
        )}
      </Window.Content>
    </Window>
  );
}
