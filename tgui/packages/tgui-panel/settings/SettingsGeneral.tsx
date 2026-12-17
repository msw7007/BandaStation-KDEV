import { useState } from 'react';
import {
  Button,
  Collapsible,
  Divider,
  Input,
  LabeledList,
  Section,
  Slider,
  Stack,
} from 'tgui-core/components';
import { toFixed } from 'tgui-core/math';
import { CutButton } from '../../tgui/interfaces/common/CyberpunkControls';
import { chatRenderer } from '../chat/renderer';
import { FONTS, THEMES } from './constants';
import { resetPaneSplitters, setEditPaneSplitters } from './scaling';
import { exportChatSettings, importChatSettings } from './settingsImExport';
import { useSettings } from './use-settings';

const themeNames = { cyberpunk: 'Киберпанк', light: 'Светлая', dark: 'Тёмная' };

export function SettingsGeneral(props) {
  const { settings, updateSettings } = useSettings();
  const [freeFont, setFreeFont] = useState(false);

  const [editingPanes, setEditingPanes] = useState(false);

  return (
    <Section>
      <LabeledList>
        <LabeledList.Item label="Тема">
          {THEMES.map((THEME) => (
            <CutButton
              key={THEME}
              tone={settings.theme === THEME ? 'cyan-light' : 'cyan-dark'}
              onClick={() =>
                updateSettings({
                  theme: THEME,
                })
              }
            >
              {themeNames[THEME]}
            </CutButton>
          ))}
        </LabeledList.Item>
        <LabeledList.Item label="Панели">
          <Stack>
            <Stack.Item>
              <CutButton
                onClick={() =>
                  setEditingPanes((val) => {
                    setEditPaneSplitters(!val);
                    return !val;
                  })
                }
                tone={editingPanes ? 'cyan-light' : 'cyan-dark'}
                icon={editingPanes ? 'save' : undefined}
              >
                {editingPanes ? 'Готово' : 'Изменить размеры'}
              </CutButton>
            </Stack.Item>
            <Stack.Item>
              <CutButton
                onClick={resetPaneSplitters}
                icon="refresh"
                tone="red-dark"
              >
                Сбросить
              </CutButton>
            </Stack.Item>
          </Stack>
        </LabeledList.Item>
        <LabeledList.Item label="Шрифт">
          <Stack.Item>
            {!freeFont ? (
              <Collapsible
                title={settings.fontFamily}
                width="100%"
                buttons={
                  <CutButton
                    icon={freeFont ? 'lock-open' : 'lock'}
                    tone={freeFont ? 'cyan-light' : 'cyan-dark'}
                    onClick={() => {
                      setFreeFont(!freeFont);
                    }}
                  >
                    Свой шрифт
                  </CutButton>
                }
              >
                {FONTS.map((FONT) => (
                  <Button
                    key={FONT}
                    fontFamily={FONT}
                    selected={settings.fontFamily === FONT}
                    className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                    onClick={() =>
                      updateSettings({
                        fontFamily: FONT,
                      })
                    }
                  >
                    {FONT}
                  </Button>
                ))}
              </Collapsible>
            ) : (
              <Stack>
                <Input
                  fluid
                  value={settings.fontFamily}
                  onBlur={(value) =>
                    updateSettings({
                      fontFamily: value,
                    })
                  }
                />
                <CutButton
                  icon={freeFont ? 'lock-open' : 'lock'}
                  tone={freeFont ? 'cyan-light' : 'cyan-dark'}
                  onClick={() => {
                    setFreeFont(!freeFont);
                  }}
                >
                  Свой шрифт
                </CutButton>
              </Stack>
            )}
          </Stack.Item>
        </LabeledList.Item>
        <LabeledList.Item label="Размер шрифта" verticalAlign="middle">
          <Stack textAlign="center">
            <Stack.Item grow>
              <Slider
                width="100%"
                step={1}
                stepPixelSize={20}
                minValue={8}
                maxValue={32}
                value={settings.fontSize}
                unit="px"
                format={(value) => toFixed(value)}
                onChange={(e, value) => updateSettings({ fontSize: value })}
              />
            </Stack.Item>
          </Stack>
        </LabeledList.Item>
        <LabeledList.Item label="Интервал">
          <Slider
            width="100%"
            step={0.01}
            minValue={0.8}
            maxValue={5}
            value={settings.lineHeight}
            format={(value) => toFixed(value, 2)}
            onChange={(e, value) =>
              updateSettings({
                lineHeight: value,
              })
            }
          />
        </LabeledList.Item>
      </LabeledList>
      <Divider />
      <div className="CyberSettings__actions">
        <CutButton
          icon="file-export"
          tooltip="Сохранить настройки чата в файл"
          onClick={exportChatSettings}
        >
          Экспорт
        </CutButton>
        <Button.File
          className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
          accept=".json"
          tooltip="Загрузить настройки чата из файла"
          icon="file-import"
          onSelectFiles={importChatSettings}
        >
          Импорт
        </Button.File>
        <CutButton
          icon="save"
          tooltip="Сохранить сообщения этой вкладки в HTML"
          onClick={() => chatRenderer.saveToDisk()}
        >
          Сохранить чат
        </CutButton>
        <CutButton
          icon="trash"
          tone="red-dark"
          confirmContent="Точно очистить?"
          onClick={() => chatRenderer.clearChat()}
        >
          Очистить чат
        </CutButton>
      </div>
    </Section>
  );
}
