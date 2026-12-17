import { useMemo } from 'react';
import {
  Box,
  ColorBox,
  Divider,
  Icon,
  Input,
  Section,
  Stack,
  TextArea,
} from 'tgui-core/components';
import {
  BinarySwitch,
  CutButton,
} from '../../tgui/interfaces/common/CyberpunkControls';
import { chatRenderer } from '../chat/renderer';
import { WARN_AFTER_HIGHLIGHT_AMT } from './constants';
import { useHighlights } from './use-highlights';

export function TextHighlightSettings(props) {
  const {
    highlights: { highlightSettings },
    addHighlight,
  } = useHighlights();

  return (
    <Section fill scrollable height="250px">
      <Stack vertical>
        {highlightSettings.map((id, i) => (
          <TextHighlightSetting
            key={i}
            id={id}
            mb={i + 1 === highlightSettings.length ? 0 : '10px'}
          />
        ))}
        <Stack.Item>
          <Box>
            <CutButton
              tone="cyan-dark"
              icon="plus"
              onClick={() => addHighlight()}
            >
              Добавить правило
            </CutButton>
            {highlightSettings.length >= WARN_AFTER_HIGHLIGHT_AMT && (
              <Box inline fontSize="0.9em" ml={1} color="red">
                <Icon mr={1} name="triangle-exclamation" />
                Слишком много правил могут замедлить чат.
              </Box>
            )}
          </Box>
        </Stack.Item>
      </Stack>
      <Divider />
      <Box>
        <CutButton icon="check" onClick={() => chatRenderer.rebuildChat()}>
          Применить
        </CutButton>
        <Box inline fontSize="0.9em" ml={1} color="label">
          Обновление чата может занять время.
        </Box>
      </Box>
    </Section>
  );
}

const oneCharacterRegex = /^(\[.*\]|\\.|.)$/;

function extractRegex(highlight: string): string | null {
  if (
    highlight.charAt(0) !== '/' ||
    highlight.charAt(highlight.length - 1) !== '/'
  ) {
    return null;
  }
  const expr = highlight.substring(1, highlight.length - 1);
  if (oneCharacterRegex.test(expr)) {
    return null;
  }
  return expr;
}

function TextHighlightSetting(props) {
  const { id, ...rest } = props;
  const {
    highlights: { highlightSettingById },
    updateHighlight,
    removeHighlight,
  } = useHighlights();
  const {
    enabled,
    highlightColor,
    highlightText,
    highlightWholeMessage,
    matchWord,
    matchCase,
  } = highlightSettingById[id];

  const highlightRegex = useMemo(
    () => extractRegex(highlightText),
    [highlightText],
  );

  const isRegexValid = useMemo(() => {
    if (!highlightRegex) return true;
    try {
      new RegExp(highlightRegex, 'g');
      return true;
    } catch {
      return false;
    }
  }, [highlightRegex]);

  return (
    <Stack.Item {...rest}>
      <Stack mb={1} color="label" align="baseline" wrap="wrap">
        <Stack.Item grow>
          <BinarySwitch
            checked={!!enabled}
            label="Вкл."
            onClick={() =>
              updateHighlight({
                id,
                enabled: !enabled,
              })
            }
          />
          <CutButton
            tone="red-dark"
            icon="times"
            onClick={() => removeHighlight(id)}
          >
            Удалить
          </CutButton>
        </Stack.Item>
        <Stack.Item>
          <BinarySwitch
            label="Вся строка"
            checked={!!highlightWholeMessage}
            tooltip="Выделять сообщение целиком"
            onClick={() =>
              updateHighlight({
                id,
                highlightWholeMessage: !highlightWholeMessage,
              })
            }
          />
        </Stack.Item>
        <Stack.Item>
          <BinarySwitch
            label="Точно"
            checked={!!matchWord}
            tooltip="Точное совпадение без знаков препинания. Отключается для регулярных выражений."
            disabled={!!highlightRegex}
            onClick={() =>
              updateHighlight({
                id,
                matchWord: !matchWord,
              })
            }
          />
        </Stack.Item>
        <Stack.Item>
          <BinarySwitch
            tooltip="Учитывать регистр букв"
            label="Регистр"
            checked={!!matchCase}
            onClick={() =>
              updateHighlight({
                id,
                matchCase: !matchCase,
              })
            }
          />
        </Stack.Item>
        <Stack.Item>
          <ColorBox mr={1} color={highlightColor} />
          <Input
            width="5em"
            monospace
            placeholder="#ffffff"
            value={highlightColor}
            onBlur={(value) =>
              updateHighlight({
                id,
                highlightColor: value,
              })
            }
          />
        </Stack.Item>
      </Stack>
      <TextArea
        fluid
        height="3em"
        value={highlightText}
        placeholder="Введите слова через запятую"
        style={{ border: isRegexValid ? '' : '1px solid red' }}
        onBlur={(value) =>
          updateHighlight({
            id: id,
            highlightText: value,
          })
        }
      />
    </Stack.Item>
  );
}
