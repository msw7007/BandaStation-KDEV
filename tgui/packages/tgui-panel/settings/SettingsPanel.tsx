/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

import { Icon } from 'tgui-core/components';
import { ChatPageSettings } from '../chat/ChatPageSettings';
import { SETTINGS_TABS } from './constants';
import { SettingsGeneral } from './SettingsGeneral';
import { SettingsStatPanel } from './SettingsStatPanel';
import { SettingsWebsocket } from './SettingsWebsocket';
import { TextHighlightSettings } from './TextHighlight';
import { useSettings } from './use-settings';

export function SettingsPanel(props) {
  const {
    settings: { view },
    updateSettings,
  } = useSettings();
  const { activeTab } = view;

  return (
    <div className="CyberSettings StyleGuide">
      <nav className="StyleGuide__topTabs" aria-label="Настройки чата">
        {SETTINGS_TABS.map((tab) => (
          <button
            key={tab.id}
            type="button"
            aria-pressed={tab.id === activeTab}
            className={tab.id === activeTab ? 'active' : ''}
            onClick={() =>
              updateSettings({ view: { ...view, activeTab: tab.id } })
            }
          >
            <Icon name={tab.icon} /> {tab.name}
          </button>
        ))}
      </nav>
      <div>
        {activeTab === 'general' && <SettingsGeneral />}
        {activeTab === 'chatPage' && <ChatPageSettings />}
        {activeTab === 'textHighlight' && <TextHighlightSettings />}
        {activeTab === 'statPanel' && <SettingsStatPanel />}
        {activeTab === 'websocket' && <SettingsWebsocket />}
      </div>
    </div>
  );
}
