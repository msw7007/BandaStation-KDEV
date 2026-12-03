import { expect, it, mock } from 'bun:test';
import { render } from '@testing-library/react';

import { sharedAtom, store } from '../../events/store';
import { DesignBrowser } from './DesignBrowser';
import type { Design } from './Types';

it('searches original names only within the selected design category', () => {
  const designs: Design[] = [
    {
      id: 'armor',
      name: 'Модульный жилет',
      original_name: 'Modular Vest',
      categories: ['/Снаряжение/Броня'],
      desc: '',
      cost: {},
      icon: '',
    },
    {
      id: 'board',
      name: 'Плата управления',
      original_name: 'Control Board',
      categories: ['/Платы экзоскостюмов'],
      desc: '',
      cost: {},
      icon: '',
    },
  ];
  const recipe = mock((_design: Design) => null);
  const browser = () => (
    <DesignBrowser designs={designs} buildRecipeElement={recipe} />
  );
  const previous = store.get(sharedAtom);
  try {
    store.set(sharedAtom, {
      selected_category: 'Платы экзоскостюмов',
      search_text: ' vest ',
    });
    const view = render(browser());
    expect(view.getByText('В этой категории ничего не найдено.')).toBeDefined();
    expect(recipe).not.toHaveBeenCalled();

    store.set(sharedAtom, { selected_category: 'Снаряжение', search_text: ' vest ' });
    view.rerender(browser());
    expect(recipe.mock.calls.map(([design]) => design.id)).toEqual(['armor']);
    view.unmount();
  } finally {
    store.set(sharedAtom, previous);
  }
});
