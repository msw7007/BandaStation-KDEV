import { useState } from 'react';
import { Icon } from 'tgui-core/components';

export function CyberpunkDropdown(props: {
  options: { value: string; displayText: string }[];
  selected: string;
  displayText: string;
  className?: string;
  inlineMenu?: boolean;
  onSelected: (value: string) => void;
}) {
  const [open, setOpen] = useState(false);

  return (
    <div
      className={['StyleGuide__dropdown', props.className]
        .filter(Boolean)
        .join(' ')}
      onMouseDown={(event) => event.stopPropagation()}
    >
      <button
        type="button"
        className="StyleGuide__dropdownControl"
        aria-expanded={open}
        onClick={() => setOpen(!open)}
      >
        <span
          title={props.displayText}
          style={{
            minWidth: 0,
            overflow: 'hidden',
            textOverflow: 'ellipsis',
            whiteSpace: 'nowrap',
          }}
        >
          {props.displayText || '-'}
        </span>
        <Icon name={open ? 'angle-up' : 'angle-down'} />
      </button>
      {open && (
        <div
          className="StyleGuide__dropdownMenu"
          style={
            props.inlineMenu
              ? {
                  position: 'static',
                  marginTop: '0.1rem',
                  maxHeight: '12rem',
                  overflowY: 'auto',
                }
              : undefined
          }
        >
          {props.options.map((option) => (
            <button
              key={option.value}
              type="button"
              className={props.selected === option.value ? 'selected' : ''}
              onClick={() => {
                props.onSelected(option.value);
                setOpen(false);
              }}
            >
              {option.displayText}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
