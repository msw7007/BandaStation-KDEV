import { type ReactNode, useState } from 'react';
import { Box, Icon, Section } from 'tgui-core/components';
import { formatMoney } from 'tgui-core/format';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../../backend';
import { CutButton } from './CyberpunkControls';

type Tab = {
  label: string;
  icon: string;
  content: ReactNode;
};

// Keep visited forms mounted, including their drafts and individual scroll positions.
// The parent keys the whole group by property ID so forms never cross addresses.
export function PropertyTabs({ tabs }: { tabs: Tab[] }) {
  const [active, setActive] = useState(0);
  const [visited, setVisited] = useState([0]);
  const selected = tabs[active] ? active : 0;
  return (
    <div className="PropertyTerminal__tabs">
      {tabs.length > 1 && (
        <div className="StyleGuide__topTabSwitch">
          {tabs.map(({ icon, label }, index) => (
            <button
              type="button"
              key={label}
              aria-pressed={selected === index}
              className={selected === index ? 'active' : ''}
              onClick={() => {
                if (!visited.includes(index)) {
                  setVisited([...visited, index]);
                }
                setActive(index);
              }}
            >
              <Icon name={icon} />
              {label}
            </button>
          ))}
        </div>
      )}
      {tabs.map(({ label, content }, index) =>
        visited.includes(index) ? (
          <div
            key={label}
            hidden={selected !== index}
            className="PropertyTerminal__page"
          >
            {content}
          </div>
        ) : null,
      )}
    </div>
  );
}

export function PropertyHeader(props: {
  title: string;
  area?: string;
  accountName?: string;
  accountBalance: number;
  hasNeural: BooleanLike;
  icon: string;
}) {
  return (
    <div className="StyleGuide__compactHeader">
      <div>
        <div className="StyleGuide__eyebrow">{props.area}</div>
        <h1 title={props.title}>
          <Icon name={props.icon} /> {props.title}
        </h1>
      </div>
      <div className="PropertyTerminal__account">
        <b>{props.accountName || 'Счёт не найден'}</b>
        {!!props.accountName && (
          <> · Личные {formatMoney(props.accountBalance)} кр.</>
        )}
        <div
          className={
            props.hasNeural ? 'StyleGuide__textGood' : 'StyleGuide__textBad'
          }
        >
          Нейроинтерфейс {props.hasNeural ? 'подключён' : 'отключён'}
        </div>
      </div>
    </div>
  );
}

export function PropertyDirectory(props: {
  entries: { id: number; name: string }[];
  selected?: number;
  title: string;
  children?: ReactNode;
}) {
  const { act } = useBackend();
  return (
    <>
      {props.entries.length > 0 && (
        <Section title={props.title}>
          <div className="StyleGuide__actionRow">
            {props.entries.map(({ id, name }) => (
              <CutButton
                key={id}
                tone={props.selected === id ? 'cyan-light' : 'cyan-dark'}
                disabled={props.selected === id}
                icon={props.selected === id ? 'check' : 'arrow-right'}
                onClick={() => act('select', { id })}
              >
                №{id} · {name}
              </CutButton>
            ))}
          </div>
        </Section>
      )}
      {props.children}
    </>
  );
}

export function PropertyHistory({ history }: { history?: string[] }) {
  return (
    <Section title="История">
      {history?.length ? (
        history.map((line, index) => (
          <div className="PropertyTerminal__entry" key={index}>
            {line}
          </div>
        ))
      ) : (
        <Box className="CyberpunkPanel__Muted">Записей пока нет.</Box>
      )}
    </Section>
  );
}
