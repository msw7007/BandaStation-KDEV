import type { ReactNode } from 'react';
import { Icon } from 'tgui-core/components';

export function NetworkHeader(props: {
  icon: string;
  title: string;
  subtitle: string;
  children: ReactNode;
}) {
  return (
    <header className="StyleGuide__compactHeader">
      <div>
        <div className="StyleGuide__eyebrow">{props.subtitle}</div>
        <h1><Icon name={props.icon} /> {props.title}</h1>
      </div>
      <div className="CyberNet__row">{props.children}</div>
    </header>
  );
}

export function NetworkMeter(props: {
  label: string;
  value: number;
  max: number;
  danger?: boolean;
}) {
  const { label, value, max, danger } = props;
  const percent = max > 0 ? Math.min(100, Math.max(0, Math.round(100 * value / max))) : 0;
  return (
    <div className={'StyleGuide__thinProgress' + (danger ? ' CyberNet__danger' : '')}>
      <div className="StyleGuide__thinProgressMeta">
        <span>{label}</span>
        <span>{value} / {max}</span>
      </div>
      <div className="StyleGuide__thinProgressTrack">
        <div style={{ width: percent + '%' }} />
      </div>
    </div>
  );
}
