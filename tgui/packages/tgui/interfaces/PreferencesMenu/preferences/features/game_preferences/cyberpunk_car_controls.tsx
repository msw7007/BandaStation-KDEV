import type { Feature } from '../base';
import { FeatureDropdownInput } from '../dropdowns';

export const cyberpunk_car_controls: Feature<string> = {
  name: 'Управление машиной',
  category: 'Геймплей',
  component: FeatureDropdownInput,
};
