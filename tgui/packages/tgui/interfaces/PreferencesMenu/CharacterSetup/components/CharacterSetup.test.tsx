import { expect, it, mock } from 'bun:test';
import { fireEvent, render } from '@testing-library/react';

import { CyberInput, CyberNumberInput } from './CyberInput';
import { LoadoutSlotGrid } from './LoadoutSlotGrid';
import { RoleGearPreview } from './RoleGearPreview';
import { SkillTree } from './SkillTree';

it('sends the full name once when the player confirms typing', () => {
  const onChange = mock();
  const { getByRole } = render(
    <CyberInput
      commitOnBlur
      label="Полное имя"
      value="Старое имя"
      onChange={onChange}
    />,
  );
  const input = getByRole('textbox');
  input.focus();
  fireEvent.change(input, { target: { value: 'К' } });
  fireEvent.change(input, { target: { value: 'Крис ' } });
  fireEvent.change(input, { target: { value: 'Крис Хейл' } });
  expect(onChange).not.toHaveBeenCalled();

  fireEvent.keyDown(input, { key: 'Enter' });
  expect(onChange).toHaveBeenCalledTimes(1);
  expect(onChange).toHaveBeenCalledWith('Крис Хейл');
});

it.each([
  { value: 1.15, bound: '+', inward: '-', outside: '1.2', expected: 1.125 },
  { value: 0.85, bound: '-', inward: '+', outside: '0.8', expected: 0.875 },
])('does not resend the current sprite size at $value', (testCase) => {
  const onChange = mock();
  const { getByRole, getByText } = render(
    <CyberNumberInput
      label="Размер спрайта"
      min={0.85}
      max={1.15}
      step={0.025}
      value={testCase.value}
      onChange={onChange}
    />,
  );
  const boundaryButton = getByText(testCase.bound, { selector: 'button' });
  expect(boundaryButton.hasAttribute('disabled')).toBe(true);
  fireEvent.click(boundaryButton);

  const input = getByRole('textbox');
  input.focus();
  fireEvent.change(input, { target: { value: testCase.outside } });
  expect(onChange).not.toHaveBeenCalled();

  fireEvent.click(getByText(testCase.inward, { selector: 'button' }));
  expect(onChange).toHaveBeenCalledTimes(1);
  expect(onChange).toHaveBeenCalledWith(testCase.expected);
});

it('shows the equipped item in a slot and still selects that slot', () => {
  const onSelect = mock();
  const { getByRole } = render(
    <LoadoutSlotGrid
      items={{ uniform: { name: 'Кимоно (Чёрное)', image: 'preview' } }}
      onSelect={onSelect}
    />,
  );
  const slot = getByRole('button', { name: 'Униформа: Кимоно (Чёрное)' });
  expect(slot.getAttribute('title')).toBe('Униформа: Кимоно (Чёрное)');
  expect(slot.querySelector('img')?.getAttribute('src')).toBe(
    'data:image/png;base64,preview',
  );
  fireEvent.click(slot);
  expect(onSelect).toHaveBeenCalledWith('uniform');
});

it('shows a role portrait as soon as the image is available', () => {
  const { container } = render(
    <RoleGearPreview
      job={{ department: 'City', description: 'City worker' }}
      previewImage="portrait"
      roleId="City Worker"
    />,
  );
  expect(
    container.querySelector('.RoleGearPreview__doll img')?.getAttribute('src'),
  ).toBe('data:image/png;base64,portrait');
});

it('shows the attribute cap that blocks further surgery points', () => {
  const { getByTitle } = render(
    <SkillTree
      attributes={{
        dexterity: { id: 'dexterity', name: 'Ловкость', description: '' },
      }}
      skills={[
        {
          id: 'surgery',
          name: 'Хирургия',
          title: 'Хирург',
          description: '',
          attribute_id: 'dexterity',
          kind: 'professional',
          point_pool: 'professional',
          max_character_level: 5,
          max_perk_rank: 4,
          requires_sequential_perks: false,
          perks: [],
        },
      ]}
      runtimeSkills={{
        surgery: {
          level: 2,
          spent_points: 0,
          bonus_points: 4,
          reached_attribute_limit: 4,
          perks: {},
          can_increase: false,
          can_decrease: true,
          editable: true,
        },
      }}
    />,
  );
  expect(getByTitle(/лимит характеристики «Ловкость» \(4\)/i)).toBeDefined();
});
