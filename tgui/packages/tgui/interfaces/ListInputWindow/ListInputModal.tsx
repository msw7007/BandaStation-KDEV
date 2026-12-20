import { useEffect, useRef, useState } from 'react';
import { CutButton } from '../common/CyberpunkControls';
import { InputButtons } from '../common/InputButtons';
import { CyberPanel } from '../PreferencesMenu/CharacterSetup/components/CyberPanel';
import { ChoiceList } from './ChoiceList';

type ListInputModalProps = {
  items: string[];
  default_item: string;
  message: string;
  on_selected: (entry: string) => void;
  on_cancel: () => void;
};

export const ListInputModal = (props: ListInputModalProps) => {
  const { items, default_item, message, on_selected, on_cancel } = props;
  const [selected, setSelected] = useState(
    Math.max(0, items.indexOf(default_item)),
  );
  const [search, setSearch] = useState(items.length > 9);
  const [query, setQuery] = useState('');
  const panel = useRef<HTMLDivElement>(null);
  const input = useRef<HTMLInputElement>(null);
  const filter = query.toLowerCase();
  const visible = filter
    ? items.filter((item) => item.toLowerCase().includes(filter))
    : items;
  const current = visible[selected];

  useEffect(() => {
    const row = panel.current?.querySelector<HTMLButtonElement>(
      '[aria-selected="true"]',
    );
    row?.scrollIntoView({ block: 'nearest' });
    if (search) {
      input.current?.focus();
    } else {
      (row ?? panel.current)?.focus();
    }
  }, [selected, search, query]);

  const submit = () => {
    if (current !== undefined) on_selected(current);
  };

  return (
    <div
      className="CyberListInput__body"
      ref={panel}
      tabIndex={-1}
      onKeyDown={(event) => {
        const { key } = event;
        if (key === 'Escape') {
          event.preventDefault();
          on_cancel();
          return;
        }
        if (key === 'ArrowDown' || key === 'ArrowUp') {
          event.preventDefault();
          const count = visible.length;
          if (count)
            setSelected(
              (selected + (key === 'ArrowDown' ? 1 : -1) + count) % count,
            );
          return;
        }
        if (
          key === 'Enter' &&
          !(event.target as HTMLElement).closest('.StyleGuide__cutButton')
        ) {
          event.preventDefault();
          submit();
          return;
        }
        if (
          key.length !== 1 ||
          event.altKey ||
          event.ctrlKey ||
          event.metaKey ||
          event.target === input.current ||
          key === ' '
        )
          return;
        event.preventDefault();
        if (search) {
          input.current?.focus();
          setQuery(query + key);
          setSelected(0);
        } else {
          const index = items.findIndex((item) =>
            item.toLowerCase().startsWith(key.toLowerCase()),
          );
          if (index >= 0) setSelected(index);
        }
      }}
    >
      <CyberPanel
        title={message || 'Выбор'}
        buttons={
          <CutButton
            icon={search ? 'font' : 'magnifying-glass'}
            tooltip={search ? 'Выбор по первой букве' : 'Поиск по списку'}
            onClick={() => {
              setSelected(Math.max(0, items.indexOf(current)));
              setQuery('');
              setSearch(!search);
            }}
          >
            {search ? 'А–Я' : 'Поиск'}
          </CutButton>
        }
      >
        {search && (
          <input
            ref={input}
            className="CyberShop__search"
            placeholder="Найти в списке"
            autoComplete="off"
            spellCheck={false}
            value={query}
            onChange={(event) => {
              setQuery(event.currentTarget.value);
              setSelected(0);
            }}
          />
        )}
        <ChoiceList
          items={visible}
          selected={selected}
          onSelect={setSelected}
          onConfirm={on_selected}
        />
      </CyberPanel>
      <InputButtons
        input={current}
        disabled={current === undefined}
        on_cancel={on_cancel}
        on_submit={submit}
      />
    </div>
  );
};
