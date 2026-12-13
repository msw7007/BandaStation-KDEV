import { type SyntheticEvent, useState } from 'react';
import { Box, Button, Input, Section, Stack, Tabs } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { encyclopediaBlock } from './Codex/articles';
import { MarkdownRenderer } from './MarkdownViewer';
import { KeybindingsPage } from './PreferencesMenu/GamePreferences/KeybindingsPage';

type CodexSection = {
  id?: string;
  title: string;
  body: string;
};

type CodexItem = {
  id: string;
  title: string;
  sections: CodexSection[];
};

type CodexBlock = {
  id: string;
  title: string;
  items: CodexItem[];
};

type CodexData = {
  blocks: CodexBlock[];
  keybindings: Record<string, string[]>;
};

function escapedKeyLabel(keys: string[] | undefined) {
  const label =
    keys
      ?.filter((key) => key && key !== 'Unbound' && key !== 'Пусто')
      .map((key) => key.replace(/(Alt|Ctrl|Shift)(?=.)/g, '$1+'))
      .join(' / ') || 'Не назначено';
  return label
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');
}

export const Codex = () => {
  const { data } = useBackend<CodexData>();
  const [controlsOpen, setControlsOpen] = useState(false);
  const [focusedBinding, setFocusedBinding] = useState<string>();
  const [query, setQuery] = useState('');
  const needle = query.trim().toLowerCase();
  const allBlocks: CodexBlock[] = [encyclopediaBlock, ...(data.blocks ?? [])];
  const blocks = allBlocks
    .map((block) => ({
      ...block,
      items: block.items.filter(
        (item) =>
          !needle ||
          [
            block.title,
            item.title,
            ...item.sections.flatMap(({ title, body }) => [title, body]),
          ].some((text) => text.toLowerCase().includes(needle)),
      ),
    }))
    .filter((block) => block.items.length > 0);
  const [selectedBlockId, setSelectedBlockId] = useState(encyclopediaBlock.id);
  const selectedBlock =
    blocks.find((block) => block.id === selectedBlockId) ?? blocks[0];
  const [selectedItemId, setSelectedItemId] = useState(
    encyclopediaBlock.items[0]?.id,
  );
  const selectedItem =
    selectedBlock?.items.find((item) => item.id === selectedItemId) ||
    selectedBlock?.items[0];
  const [chosenSectionIndex, setChosenSectionIndex] = useState<number>();
  const matchingSectionIndex = needle
    ? selectedItem?.sections.findIndex(({ title, body }) =>
        [title, body].some((text) => text.toLowerCase().includes(needle)),
      )
    : undefined;
  const selectedSectionIndex =
    chosenSectionIndex ?? Math.max(0, matchingSectionIndex ?? 0);
  const selectedSection =
    selectedItem?.sections[selectedSectionIndex] || selectedItem?.sections[0];
  const article = selectedSection?.body.replace(
    /\{\{key:([\w ]+)\}\}/g,
    (_, binding: string) =>
      `<code data-codex-key="${binding}" role="button" tabindex="0" title="Настроить клавишу"><u>${escapedKeyLabel(data.keybindings?.[binding])}</u></code>`,
  );

  const openArticleKey = (event: SyntheticEvent) => {
    const binding = (event.target as Element).closest<HTMLElement>(
      '[data-codex-key]',
    )?.dataset.codexKey;
    if (binding) {
      event.preventDefault();
      setFocusedBinding(binding);
      setControlsOpen(true);
    }
  };

  const selectBlock = (block: CodexBlock) => {
    setSelectedBlockId(block.id);
    setSelectedItemId(block.items[0]?.id);
    setChosenSectionIndex(undefined);
  };

  const selectItem = (item: CodexItem) => {
    setSelectedItemId(item.id);
    setChosenSectionIndex(undefined);
  };

  return (
    <Window title="КОДЕКС" width={920} height={640}>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Tabs>
              <Tabs.Tab
                selected={!controlsOpen}
                onClick={() => setControlsOpen(false)}
              >
                Статьи
              </Tabs.Tab>
              <Tabs.Tab
                selected={controlsOpen}
                onClick={() => {
                  setFocusedBinding(undefined);
                  setControlsOpen(true);
                }}
              >
                Управление
              </Tabs.Tab>
            </Tabs>
          </Stack.Item>
          {controlsOpen ? (
            <Stack.Item grow>
              <KeybindingsPage
                key={focusedBinding}
                focusedBinding={focusedBinding}
              />
            </Stack.Item>
          ) : (
            <>
              <Stack.Item>
                <Input
                  fluid
                  placeholder="Поиск по статьям Кодекса"
                  value={query}
                  onChange={(value) => {
                    setQuery(value);
                    setChosenSectionIndex(undefined);
                  }}
                />
              </Stack.Item>
              <Stack.Item grow>
                <Stack fill>
                  <Stack.Item width="160px">
                    <Section fill scrollable>
                      <Stack vertical>
                        {blocks.map((block) => (
                          <Stack.Item key={block.id}>
                            <Button
                              fluid
                              selected={block.id === selectedBlock?.id}
                              onClick={() => selectBlock(block)}
                            >
                              {block.title}
                            </Button>
                          </Stack.Item>
                        ))}
                      </Stack>
                    </Section>
                  </Stack.Item>
                  <Stack.Item width="185px">
                    <Section fill scrollable title={selectedBlock?.title}>
                      <Stack vertical>
                        {selectedBlock?.items.map((item) => (
                          <Stack.Item key={item.id}>
                            <Button
                              fluid
                              selected={item.id === selectedItem?.id}
                              onClick={() => selectItem(item)}
                            >
                              {item.title}
                            </Button>
                          </Stack.Item>
                        ))}
                      </Stack>
                    </Section>
                  </Stack.Item>
                  <Stack.Item grow>
                    <Section
                      fill
                      scrollable
                      title={selectedItem?.title || 'Раздел не выбран'}
                    >
                      {selectedSection && article ? (
                        <>
                          {selectedSection.title !== selectedItem?.title && (
                            <Box bold fontSize={1.25} mb={1}>
                              {selectedSection.title}
                            </Box>
                          )}
                          <Box
                            onClick={openArticleKey}
                            onKeyDown={(event) => {
                              if (event.key === 'Enter' || event.key === ' ') {
                                openArticleKey(event);
                              }
                            }}
                          >
                            <MarkdownRenderer content={article} />
                          </Box>
                        </>
                      ) : (
                        <Box color="label">
                          По этому запросу ничего не найдено.
                        </Box>
                      )}
                    </Section>
                  </Stack.Item>
                  {(selectedItem?.sections.length ?? 0) > 1 && (
                    <Stack.Item width="190px">
                      <Section title="Темы" fill scrollable>
                        <Stack vertical>
                          {selectedItem?.sections.map((section, index) => (
                            <Stack.Item key={section.id ?? section.title}>
                              <Button
                                fluid
                                selected={index === selectedSectionIndex}
                                onClick={() => setChosenSectionIndex(index)}
                              >
                                {section.title}
                              </Button>
                            </Stack.Item>
                          ))}
                        </Stack>
                      </Section>
                    </Stack.Item>
                  )}
                </Stack>
              </Stack.Item>
            </>
          )}
        </Stack>
      </Window.Content>
    </Window>
  );
};
