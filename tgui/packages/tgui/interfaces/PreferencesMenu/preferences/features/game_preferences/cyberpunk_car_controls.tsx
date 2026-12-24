import { CheckboxInput, type Feature, type FeatureToggle } from '../base';
import { FeatureDropdownInput } from '../dropdowns';

export const cyberpunk_car_controls: Feature<string> = {
  name: 'Управление машиной',
  category: 'Геймплей',
  component: FeatureDropdownInput,
};

export const cyberpunk_auto_overmap: FeatureToggle = {
  name: 'Автовыход на овермапу',
  category: 'Геймплей',
  description:
    'На краю города или зоны сразу переходить на овермапу. Если выключено, игра спросит подтверждение. В машине действует настройка водителя.',
  component: CheckboxInput,
};
