import { Icon } from 'tgui-core/components';

type ChoiceListProps = {
  items: string[];
  selected: number;
  onSelect: (index: number) => void;
  onConfirm?: (item: string) => void;
};

export function ChoiceList(props: ChoiceListProps) {
  const { items, selected, onSelect, onConfirm } = props;

  return (
    <div className="StyleGuide__dropdownMenu CyberChoices" role="listbox">
      {items.length === 0 && (
        <div className="CyberNet__hint">Ничего не найдено</div>
      )}
      {items.map((item, index) => (
        <button
          key={index}
          type="button"
          role="option"
          aria-selected={index === selected}
          className={index === selected ? 'selected' : ''}
          tabIndex={index === selected ? 0 : -1}
          onClick={() => onSelect(index)}
          onDoubleClick={onConfirm && (() => onConfirm(item))}
        >
          <span>{item}</span>
          {index === selected && <Icon name="check" />}
        </button>
      ))}
    </div>
  );
}
