import { DmIcon, Icon, Image } from 'tgui-core/components';

import type { PreviewEquipmentItem } from '../../types';
import { SlotButton } from './SlotButton';

type EquipmentSlot = [id: string, label: string, icon: string];

const equipmentSlotGroups: Record<string, EquipmentSlot[]> = {
  top: [
    ['glasses', 'Глаза', 'glasses'],
    ['head', 'Голова', 'helmet-safety'],
    ['ears', 'Уши', 'headphones'],
    ['mask', 'Маска', 'mask'],
    ['back', 'Спина', 'user'],
    ['neck', 'Шея', 'link'],
  ],
  left: [
    ['shoulder_l', 'Левое плечо', 'bag-shopping'],
    ['hand_l', 'Левая рука', 'hand-paper'],
    ['pocket_l', 'Левый карман', 'box'],
  ],
  right: [
    ['shoulder_r', 'Правое плечо', 'bag-shopping'],
    ['hand_r', 'Правая рука', 'hand-rock'],
    ['pocket_r', 'Правый карман', 'box'],
  ],
  bottom: [
    ['suit', 'Жилет', 'vest'],
    ['uniform', 'Грудь', 'shirt'],
    ['belt', 'Пояс', 'toolbox'],
    ['pants', 'Штаны', 'person'],
    ['gloves', 'Руки', 'mitten'],
    ['shoes', 'Обувь', 'shoe-prints'],
  ],
  underwear: [
    ['bag', 'В сумку', 'briefcase'],
    ['undershirt', 'Майка', 'shirt'],
    ['underwear', 'Белье', 'person'],
    ['tights', 'Носки', 'socks'],
  ],
};

type LoadoutSlotGridProps = {
  selectedSlot?: string;
  items?: Record<string, PreviewEquipmentItem>;
  disabled?: boolean;
  onSelect?: (slot: string) => void;
};

export function LoadoutSlotGrid(props: LoadoutSlotGridProps) {
  const { disabled, items, onSelect, selectedSlot } = props;
  const renderSlot = ([id, label, icon]: EquipmentSlot) => {
    const item = items?.[id];
    return (
      <SlotButton
        key={id}
        disabled={disabled}
        icon={icon}
        label={label}
        selected={selectedSlot === id}
        itemName={item?.name}
        itemIcon={
          item &&
          (item.image ? (
            <Image
              height="30px"
              src={`data:image/png;base64,${item.image}`}
              width="30px"
            />
          ) : item.icon ? (
            <DmIcon
              fallback={<Icon name={icon} />}
              height="30px"
              icon={item.icon}
              icon_state={item.icon_state ?? ''}
              width="30px"
            />
          ) : undefined)
        }
        onClick={() => onSelect?.(id)}
      />
    );
  };

  return (
    <div className="LoadoutSlotGrid LoadoutSlotGrid--paperdoll">
      <div className="LoadoutSlotGrid__row LoadoutSlotGrid__row--top">
        {equipmentSlotGroups.top.map(renderSlot)}
      </div>
      <div className="LoadoutSlotGrid__middle">
        <div className="LoadoutSlotGrid__side LoadoutSlotGrid__side--left">
          {equipmentSlotGroups.left.map(renderSlot)}
        </div>
        <div className="LoadoutSlotGrid__side LoadoutSlotGrid__side--right">
          {equipmentSlotGroups.right.map(renderSlot)}
        </div>
      </div>
      <div className="LoadoutSlotGrid__row LoadoutSlotGrid__row--bottom">
        {equipmentSlotGroups.bottom.map(renderSlot)}
      </div>
      <div className="LoadoutSlotGrid__row LoadoutSlotGrid__row--underwear">
        {equipmentSlotGroups.underwear.map(renderSlot)}
      </div>
    </div>
  );
}
