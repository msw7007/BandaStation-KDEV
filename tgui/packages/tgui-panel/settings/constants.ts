/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

export const THEMES = ['cyberpunk', 'light', 'dark'] as const;

export const COLORS = {
  DARK: {
    BG_BASE: '#202020',
    BG_SECOND: '#151515',
    BUTTON: '#404040',
    TEXT: '#A6A6A6',
    TEXT_IMPORTANT: '#A6A6A6',
    BG_IMPORTANT: '#492020',
  },
  LIGHT: {
    BG_BASE: '#EEEEEE',
    BG_SECOND: '#FFFFFF',
    BUTTON: '#FFFFFF',
    TEXT: '#000000',
    TEXT_IMPORTANT: '#A6A6A6',
    BG_IMPORTANT: '#910707',
  },
  CYBERPUNK: {
    BG_BASE: '#04080c',
    BG_SECOND: '#071016',
    BUTTON: '#090d12',
    TEXT: '#ff334a',
    TEXT_IMPORTANT: '#ff334a',
    BG_IMPORTANT: '#160407',
  },
} as const;

export const SETTINGS_TABS = [
  {
    id: 'general',
    name: 'Общие',
    icon: 'sliders',
  },

  {
    id: 'textHighlight',
    name: 'Подсветка',
    icon: 'highlighter',
  },
  {
    id: 'chatPage',
    name: 'Вкладки',
    icon: 'comments',
  },
  {
    id: 'statPanel',
    name: 'Статус',
    icon: 'table',
  },
  {
    id: 'websocket',
    name: 'WebSocket',
    icon: 'plug',
  },
] as const;

export const FONTS_DISABLED = 'Default';

export const FONTS = [
  FONTS_DISABLED,
  'Verdana',
  'Arial',
  'Arial Black',
  'Comic Sans MS',
  'Impact',
  'Lucida Sans Unicode',
  'Tahoma',
  'Trebuchet MS',
  'Courier New',
  'Lucida Console',
] as const;

export const WARN_AFTER_HIGHLIGHT_AMT = 10;
