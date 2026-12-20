import { useRef, useState } from 'react';
import { Icon } from 'tgui-core/components';

export function CyberpunkDropdown(props: {
  options: (string | { value: string; displayText: string })[];
  selected: string;
  displayText?: string;
  className?: string;
  inlineMenu?: boolean;
  filterable?: boolean;
  onSelected: (value: string) => void;
}) {
  const [open, setOpen] = useState(false);
  const control = useRef<HTMLButtonElement>(null);
  const [query, setQuery] = useState('');
  const options = props.options.map((option) =>
    typeof option === 'string'
      ? { value: option, displayText: option }
      : option,
  );
  const label =
    props.displayText ??
    options.find((item) => item.value === props.selected)?.displayText ??
    props.selected;
  const filter = query.trim().toLowerCase().replaceAll('ё', 'е');
  const visible = filter
    ? options.filter(({ displayText }) =>
        displayText.toLowerCase().replaceAll('ё', 'е').includes(filter),
      )
    : options;

  function close() {
    setOpen(false);
    setQuery('');
  }

  function choose(value: string) {
    props.onSelected(value);
    close();
    control.current?.focus();
  }

  return (
    <div
      className={['StyleGuide__dropdown', props.className]
        .filter(Boolean)
        .join(' ')}
      onMouseDown={(event) => event.stopPropagation()}
      onBlur={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) close();
      }}
      onKeyDown={(event) => {
        if (open && event.key === 'Escape') {
          event.stopPropagation();
          close();
          control.current?.focus();
        }
      }}
    >
      <button
        type="button"
        className="StyleGuide__dropdownControl"
        ref={control}
        aria-expanded={open}
        onClick={() => (open ? close() : setOpen(true))}
      >
        <span
          title={label}
          style={{
            minWidth: 0,
            overflow: 'hidden',
            textOverflow: 'ellipsis',
            whiteSpace: 'nowrap',
          }}
        >
          {label || '-'}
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
          {props.filterable && (
            <input
              autoFocus
              className="StyleGuide__textInput"
              placeholder="Поиск по названию"
              value={query}
              onChange={(event) => setQuery(event.currentTarget.value)}
              onKeyDown={(event) => {
                if (event.key === 'Enter') {
                  event.preventDefault();
                  event.stopPropagation();
                  if (visible.length) choose(visible[0].value);
                }
              }}
            />
          )}
          {!visible.length && <span>Совпадений нет.</span>}
          {visible.map(({ value, displayText }) => (
            <button
              type="button"
              key={value}
              className={props.selected === value ? 'selected' : ''}
              onClick={() => choose(value)}
            >
              {displayText}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
