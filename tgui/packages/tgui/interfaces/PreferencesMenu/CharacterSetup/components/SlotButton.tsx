import type { ReactNode } from 'react';
import { Icon } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

type SlotButtonProps = {
  label: string;
  icon?: string;
  itemIcon?: ReactNode;
  itemName?: string;
  state?: string;
  selected?: boolean;
  disabled?: boolean;
  warning?: string;
  onClick?: () => void;
};

export function SlotButton(props: SlotButtonProps) {
  const {
    disabled,
    icon,
    itemIcon,
    itemName,
    label,
    onClick,
    selected,
    state,
    warning,
  } = props;
  const occupiedLabel = itemName ? `${label}: ${itemName}` : undefined;

  return (
    <button
      className={classes([
        'SlotButton',
        selected && 'selected',
        warning && 'warning',
        itemName && 'SlotButton--occupied',
      ])}
      disabled={disabled}
      type="button"
      aria-pressed={selected}
      aria-label={occupiedLabel}
      title={warning || occupiedLabel}
      onClick={onClick}
    >
      {itemIcon || (!!icon && <Icon name={icon} />)}
      <span>{itemName || label}</span>
      {!!state && <small>{state}</small>}
    </button>
  );
}

