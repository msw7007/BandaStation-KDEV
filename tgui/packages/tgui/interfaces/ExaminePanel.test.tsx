import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { ExaminePanel } from './ExaminePanel';
import { ProfileFields } from './PreferencesMenu/CharacterSetup/components/ProfileFields';

const original = store.get(gameDataAtom);
const first = 'https://i.postimg.cc/example/first.png';
const second = 'https://i.ibb.co/example/second.jpg';
const page = {
  profile: true,
  tab: 'sfw',
  character_name: 'Алекс',
  adult_allowed: true,
  headshot: first,
  arts: [first, second],
  flavor_text: 'Описание персонажа',
};

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, original);
});

it('loads a different profile page only after the reader chooses it', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, page);
    const view = render(<ExaminePanel />);
    expect(view.getByText('Описание персонажа')).toBeDefined();
    expect(view.getByAltText('Хедшот').getAttribute('src')).toBe(first);
    expect(view.getByAltText('Хедшот').getAttribute('referrerpolicy')).toBe('no-referrer');
    fireEvent.click(view.getByText('NSFW'));
    expect(act).toHaveBeenCalledWith('profile_tab', { tab: 'nsfw' });
    store.set(gameDataAtom, {
      ...page,
      tab: 'nsfw',
      headshot: '',
      arts: [],
      flavor_text: 'Другая вкладка',
    });
    view.rerender(<ExaminePanel />);
    expect(view.getByText('Другая вкладка')).toBeDefined();
    expect(view.queryByText('Описание персонажа')).toBeNull();
    expect(view.queryByAltText('Хедшот')).toBeNull();
    expect(view.queryByAltText('Арт 1')).toBeNull();
    fireEvent.click(view.getByText('SFW'));
    expect(act).toHaveBeenCalledWith('profile_tab', { tab: 'sfw' });
  } finally {
    act.mockRestore();
  }
});

it('switches art, recovers after a broken image and wraps to the first', () => {
  store.set(gameDataAtom, page);
  const view = render(<ExaminePanel />);
  fireEvent.error(view.getByAltText('Арт 1'));
  expect(view.getByText('Не удалось загрузить изображение')).toBeDefined();
  fireEvent.click(view.getByRole('button', { name: 'Показать арт 2' }));
  expect(view.getByAltText('Арт 2').getAttribute('src')).toBe(second);
  fireEvent.click(view.getByText('›'));
  expect(view.getByAltText('Арт 1').getAttribute('src')).toBe(first);
});

it('does not render image URLs or descriptions for a hidden face', () => {
  store.set(gameDataAtom, { ...page, obscured: true });
  const view = render(<ExaminePanel />);
  expect(view.queryByText('Описание персонажа')).toBeNull();
  expect(view.queryByAltText('Хедшот')).toBeNull();
  expect(view.queryByText('NSFW')).toBeNull();
});

it('ignores arbitrary URLs and disables the alternate page when unavailable', () => {
  store.set(gameDataAtom, {
    ...page,
    adult_allowed: false,
    arts: ['https://i.postimg.cc.invalid/path/art.jpg'],
    headshot: 'http://i.imgur.com/a.png',
  });
  const view = render(<ExaminePanel />);
  expect(view.queryByAltText('Хедшот')).toBeNull();
  expect(view.queryByAltText('Арт 1')).toBeNull();
  expect(view.getByText('NSFW').closest('button')?.disabled).toBe(true);
});

it('saves the six per-character fields independently, skipping invalid links', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, { character_preferences: { non_contextual: {} } });
    const view = render(<ProfileFields />);
    const type = (name: string, value: string) => {
      const el = view.getByLabelText(name);
      fireEvent.change(el, { target: { value } });
      fireEvent.blur(el);
    };
    type('Хедшот', 'https://i.imgur.com.invalid/a.png');
    expect(view.getByRole('alert')).toBeDefined();
    expect(act).not.toHaveBeenCalled();
    for (const adult of [false, true]) {
      if (adult) {
        fireEvent.click(view.getByText('NSFW'));
        expect((view.getByLabelText('Флавор') as HTMLTextAreaElement).value).toBe('');
      }
      type('Хедшот', first);
      type('Арты', first + '\n' + second);
      type('Флавор', 'Описание');
      for (const [preference, value] of [
        [adult ? 'nsfw_headshot' : 'profile_headshot', first],
        [adult ? 'nsfw_art' : 'profile_art', first + '\n' + second],
        [adult ? 'nsfw_flavor_text' : 'flavor_text', 'Описание'],
      ]) {
        expect(act).toHaveBeenCalledWith('set_preference', { preference, value });
      }
    }
  } finally {
    act.mockRestore();
  }
});

it('reads existing flavor text and keeps draft fields separate when changing slots', () => {
  store.set(gameDataAtom, {
    character_preferences: {
      non_contextual: {
        flavor_text: 'Старое описание',
        nsfw_flavor_text: 'Другой текст',
        profile_headshot: first,
      },
    },
  });
  const view = render(<ProfileFields key={1} />);
  expect(view.getByDisplayValue('Старое описание')).toBeDefined();
  expect(view.getByDisplayValue(first)).toBeDefined();
  expect(view.queryByDisplayValue('Другой текст')).toBeNull();
  expect(view.queryByRole('img')).toBeNull();
  fireEvent.click(view.getByText('NSFW'));
  expect(view.getByDisplayValue('Другой текст')).toBeDefined();
  store.set(gameDataAtom, { character_preferences: { non_contextual: {} } });
  view.rerender(<ProfileFields key={2} />);
  expect(view.queryByDisplayValue('Другой текст')).toBeNull();
  expect(view.getByText('SFW').closest('button')?.className).toContain('active');
});

it('allows deleting links and rejects galleries over six distinct images', () => {
  const act = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      character_preferences: { non_contextual: { profile_art: second } },
    });
    const view = render(<ProfileFields />);
    const art = view.getByLabelText('Арты');
    const links = Array.from({ length: 7 }, (_, i) => 'https://i.imgur.com/' + i + '.png');
    fireEvent.change(art, { target: { value: links.join('\n') } });
    fireEvent.blur(art);
    expect(view.getByRole('alert')).toBeDefined();
    expect(act).not.toHaveBeenCalled();
    fireEvent.change(art, { target: { value: '' } });
    fireEvent.blur(art);
    expect(act).toHaveBeenCalledWith('set_preference', { preference: 'profile_art', value: '' });
  } finally {
    act.mockRestore();
  }
});
