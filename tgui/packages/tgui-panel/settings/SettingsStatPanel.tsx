import {
  LabeledList,
  NoticeBox,
  Section,
  Slider,
  Stack,
} from 'tgui-core/components';
import { toFixed } from 'tgui-core/math';
import {
  BinarySwitch,
  CutButton,
} from '../../tgui/interfaces/common/CyberpunkControls';
import { useSettings } from './use-settings';

const tabViews = {
  default: 'Обычные',
  classic: 'Классика',
  scrollable: 'Прокрутка',
};

function LinkedToChat() {
  return <NoticeBox>Используется размер шрифта чата.</NoticeBox>;
}

export function SettingsStatPanel(props) {
  const { settings, updateSettings } = useSettings();
  const { statLinked, statFontSize, statTabsStyle } = settings;

  return (
    <Section fill>
      <Stack fill vertical>
        <Stack.Item>
          <LabeledList>
            <LabeledList.Item label="Вкладки" verticalAlign="middle">
              {Object.entries(tabViews).map(([view, label]) => (
                <CutButton
                  key={view}
                  tone={statTabsStyle === view ? 'cyan-light' : 'cyan-dark'}
                  onClick={() => updateSettings({ statTabsStyle: view })}
                >
                  {label}
                </CutButton>
              ))}
            </LabeledList.Item>
            <LabeledList.Item label="Размер шрифта">
              <Stack.Item grow>
                {statLinked ? (
                  <LinkedToChat />
                ) : (
                  <Slider
                    width="100%"
                    step={1}
                    stepPixelSize={20}
                    minValue={8}
                    maxValue={32}
                    value={statFontSize}
                    unit="px"
                    format={(value) => toFixed(value)}
                    onChange={(e, value) =>
                      updateSettings({ statFontSize: value })
                    }
                  />
                )}
              </Stack.Item>
            </LabeledList.Item>
          </LabeledList>
        </Stack.Item>
        <Stack.Divider mt={2.5} />
        <Stack.Item textAlign="center">
          <BinarySwitch
            checked={!!statLinked}
            label="Использовать шрифт чата"
            onClick={() => updateSettings({ statLinked: !statLinked })}
          />
        </Stack.Item>
      </Stack>
    </Section>
  );
}
