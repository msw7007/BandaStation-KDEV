import { useState } from 'react';
import { Icon, Stack } from 'tgui-core/components';
import { exhaustiveCheck } from 'tgui-core/exhaustive';

import { GamePreferencesSelectedPage } from '../types';
import { GamePreferencesPage } from './GamePreferencesPage';
import { KeybindingsPage } from './KeybindingsPage';

type Props = {
  startingPage?: GamePreferencesSelectedPage;
};

export function GamePreferenceWindow(props: Props) {
  const [currentPage, setCurrentPage] = useState(
    props.startingPage ?? GamePreferencesSelectedPage.Settings,
  );

  let pageContents;
  switch (currentPage) {
    case GamePreferencesSelectedPage.Keybindings:
      pageContents = <KeybindingsPage />;
      break;
    case GamePreferencesSelectedPage.Settings:
      pageContents = <GamePreferencesPage />;
      break;
    default:
      exhaustiveCheck(currentPage);
  }

  return (
    <Stack fill vertical className="CyberpunkPanel StyleGuide GameSettings">
      <Stack.Item>
        <nav className="StyleGuide__topTabs" aria-label="Настройки игры">
          {[
            {
              id: GamePreferencesSelectedPage.Settings,
              icon: 'sliders',
              name: 'Настройки',
            },
            {
              id: GamePreferencesSelectedPage.Keybindings,
              icon: 'keyboard',
              name: 'Управление',
            },
          ].map(({ id, icon, name }) => (
            <button
              type="button"
              key={id}
              className={id === currentPage ? 'active' : ''}
              aria-pressed={id === currentPage}
              onClick={() => setCurrentPage(id)}
            >
              <Icon name={icon} />
              {name}
            </button>
          ))}
        </nav>
      </Stack.Item>
      <Stack.Item grow>{pageContents}</Stack.Item>
    </Stack>
  );
}
