import { type ReactNode, useEffect, useState } from 'react';
import { Icon, Tooltip } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

type CutButtonTone = 'cyan-dark' | 'cyan-light' | 'red-dark' | 'red-light';

type ControlProps = {
  disabled?: BooleanLike;
  tooltip?: string;
  onClick?: () => void;
};

export function CutButton(
  props: ControlProps & {
    children: ReactNode;
    icon?: string;
    tone?: CutButtonTone;
    confirmContent?: string;
  },
) {
  const [confirming, setConfirming] = useState(false);
  useEffect(() => {
    if (!confirming) return;
    const timeout = setTimeout(() => setConfirming(false), 4000);
    return () => clearTimeout(timeout);
  }, [confirming]);

  const tone = confirming ? 'red-light' : props.tone || 'cyan-dark';
  const button = (
    <button
      type="button"
      className={`StyleGuide__cutButton StyleGuide__cutButton--${tone}`}
      disabled={!!props.disabled}
      onBlur={() => setConfirming(false)}
      onClick={() => {
        if (props.confirmContent && !confirming) {
          setConfirming(true);
          return;
        }
        setConfirming(false);
        props.onClick?.();
      }}
    >
      {!!props.icon && <Icon name={props.icon} />}
      <span>{confirming ? props.confirmContent : props.children}</span>
    </button>
  );
  return props.tooltip ? (
    <Tooltip content={props.tooltip}>{button}</Tooltip>
  ) : (
    button
  );
}

export function BinarySwitch(
  props: ControlProps & {
    label: string;
    detail?: ReactNode;
    checked: boolean;
    variant?: 'compact' | 'tabs';
  },
) {
  const button = (
    <button
      type="button"
      role="switch"
      aria-checked={props.checked}
      className={[
        'StyleGuide__switch',
        props.checked && 'active',
        props.variant === 'tabs' && 'StyleGuide__switch--tabs',
      ]
        .filter(Boolean)
        .join(' ')}
      disabled={!!props.disabled}
      onClick={props.onClick}
    >
      <span>{props.label}</span>
      {props.detail}
      <span className="StyleGuide__switchMark" />
    </button>
  );
  return props.tooltip ? (
    <Tooltip content={props.tooltip}>{button}</Tooltip>
  ) : (
    button
  );
}
