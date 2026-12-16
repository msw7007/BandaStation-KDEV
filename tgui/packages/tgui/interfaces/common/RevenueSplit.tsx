import { Box, Stack } from 'tgui-core/components';

export function RevenueSplit(props: {
  limit: number;
  share: number;
  onChange: (value: number) => void;
}) {
  const { limit, share, onChange } = props;
  return (
    <Box my={1}>
      <Stack justify="space-between">
        <Stack.Item>Предприятие · {100 - share}%</Stack.Item>
        <Stack.Item color="cyan">Сотрудник · {share}%</Stack.Item>
      </Stack>
      <input
        type="range"
        aria-label="Доля сотрудника"
        min={0}
        max={100}
        value={share}
        disabled={!limit}
        style={{ width: '100%', accentColor: '#00d4ed' }}
        onChange={(event) =>
          onChange(Math.min(limit, Number(event.currentTarget.value)))
        }
      />
    </Box>
  );
}
