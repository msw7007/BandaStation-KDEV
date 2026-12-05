import { useState } from 'react';
import { Icon } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../../backend';

export type PickerRow = {
  id: string;
  label: string;
  detail?: string;
  type?: string;
  species?: string;
  role?: string;
  price?: number;
  amount?: number;
  itemRequirements?: {
    quality: BooleanLike;
    condition: BooleanLike;
    rarities: number[];
  };
  x?: number;
  y?: number;
  z?: number;
};

export const pickerKinds = {
  item_type: 'Тип предмета',
  item_map: 'Предмет на карте',
  inventory: 'Инвентарь',
  mob_map: 'Персонаж на карте',
  mob_type: 'Раса или вид',
  mob_role: 'Роль',
  machine_map: 'Машина на карте',
  area_map: 'Зона на карте',
  machine_type: 'Тип машины',
  market_import: 'Каталог закупок',
  market_export: 'Товары из инвентаря',
} as const;

export type PickerKind = keyof typeof pickerKinds;
type Search = {
  source: string;
  kind: PickerKind;
  query: string;
  offset: number;
  more: boolean;
  rows: PickerRow[];
};
const normalize = (value: string) =>
  value.toLocaleLowerCase().replace(/ё/g, 'е');

export function CyberpunkPicker(props: {
  source: string;
  selected?: string;
  placeholder?: string;
  kinds?: readonly PickerKind[];
  options?: PickerRow[];
  allowCustom?: boolean;
  onSelect: (row: PickerRow) => void;
}) {
  const { act, data } = useBackend<{ pickerSearch?: Search }>();
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [kind, setKind] = useState(props.kinds?.[0]);
  const [requested, setRequested] = useState<{
    query: string;
    offset: number;
  }>();
  const input = query.trim();
  const needsName = kind === 'item_map' || kind === 'item_type' || kind === 'machine_type';
  const search = data.pickerSearch;
  const response =
    search?.source === props.source &&
    search?.kind === kind &&
    search?.query === input &&
    requested?.offset === search?.offset
      ? search
      : undefined;
  const rows = props.options
    ? props.options.filter((row) =>
        normalize(row.label + ' ' + (row.detail || '')).includes(
          normalize(input),
        ),
      )
    : (response?.rows ?? []);

  const find = (offset: number, scope = kind) => {
    if (
      !scope ||
      ((scope === 'item_map' || scope === 'item_type' || scope === 'machine_type') && input.length < 2)
    ) {
      return;
    }
    setRequested({ query: input, offset });
    act('picker_search', {
      source: props.source,
      kind: scope,
      query: input,
      offset,
    });
  };
  const select = (row: PickerRow) => {
    props.onSelect(row);
    setOpen(false);
  };

  return (
    <div className="StyleGuide__dropdown">
      <button
        type="button"
        className="StyleGuide__dropdownControl"
        aria-expanded={open}
        title={props.selected || props.placeholder}
        onClick={() => {
          if (!open && !props.options) {
            find(0);
          }
          setOpen(!open);
        }}
      >
        <span
          style={{
            overflow: 'hidden',
            textOverflow: 'ellipsis',
            whiteSpace: 'nowrap',
          }}
        >
          {props.selected || props.placeholder || 'Выбрать'}
        </span>
        <Icon name="search" />
      </button>
      {open && (
        <div
          className="StyleGuide__dropdownMenu"
          style={{ position: 'static', width: '100%', minWidth: 0 }}
        >
          {props.kinds && props.kinds.length > 1 && (
            <div
              className="StyleGuide__textSwitch"
              style={{ flexWrap: 'wrap' }}
            >
              {props.kinds.map((scope) => (
                <button
                  type="button"
                  className={scope === kind ? 'active' : ''}
                  key={scope}
                  style={{ width: 'auto', whiteSpace: 'nowrap' }}
                  onClick={() => {
                    setKind(scope);
                    setRequested(undefined);
                    find(0, scope);
                  }}
                >
                  {pickerKinds[scope]}
                </button>
              ))}
            </div>
          )}
          <div style={{ display: 'flex', gap: '0.25rem', padding: '0.25rem' }}>
            <input
              className="StyleGuide__textInput"
              style={{ flex: 1, minWidth: 0 }}
              aria-label="Поиск по названию"
              placeholder="Название"
              value={query}
              maxLength={64}
              onChange={(event) => {
                setQuery(event.currentTarget.value);
                setRequested(undefined);
              }}
              onKeyDown={(event) => {
                if (event.key === 'Enter' && !props.options) {
                  find(0);
                }
              }}
            />
            {!props.options && (
              <button
                type="button"
                disabled={needsName && input.length < 2}
                style={{ width: 'auto', flexShrink: 0 }}
                onClick={() => find(0)}
              >
                Найти
              </button>
            )}
          </div>
          <div style={{ maxHeight: '12rem', overflowY: 'auto' }}>
            {rows.map((row) => (
              <button
                type="button"
                key={row.id}
                onClick={() => select(row)}
                title={row.detail}
                style={{ overflowWrap: 'anywhere' }}
              >
                {row.label}
                {!!row.detail && (
                  <small style={{ display: 'block', opacity: 0.8 }}>
                    {row.detail}
                  </small>
                )}
              </button>
            ))}
            {props.allowCustom &&
              input.length >= 2 &&
              !rows.some((row) => row.label === input) && (
                <button
                  type="button"
                  onClick={() => select({ id: input, label: input })}
                >
                  Использовать «{input}»
                </button>
              )}
          </div>
          {!rows.length &&
            (props.options || response || needsName || requested) && (
              <div style={{ padding: '0.25rem' }} aria-live="polite">
                {props.options || response
                  ? 'Ничего не найдено'
                  : needsName && input.length < 2
                    ? 'Введи хотя бы две буквы'
                    : requested?.query === input
                      ? 'Поиск…'
                      : ''}
              </div>
            )}
          {response && (response.more || response.offset > 0) && (
            <div style={{ display: 'flex', gap: '0.25rem' }}>
              <button
                type="button"
                disabled={response.offset === 0}
                onClick={() => find(Math.max(0, response.offset - 24))}
              >
                Назад
              </button>
              <button
                type="button"
                disabled={!response.more}
                onClick={() => find(response.offset + 24)}
              >
                Дальше
              </button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
