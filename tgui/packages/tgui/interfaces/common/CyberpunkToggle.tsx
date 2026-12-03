export function CyberpunkToggle(props: {
  label: string;
  checked: boolean;
  disabled?: boolean;
  onClick: () => void;
}) {
  const { label, checked, disabled, onClick } = props;
  return (
    <button
      type="button"
      className={checked ? 'StyleGuide__switch active' : 'StyleGuide__switch'}
      role="checkbox"
      aria-checked={checked}
      disabled={disabled}
      onClick={onClick}
    >
      <span>{label}</span>
      <span className="StyleGuide__switchMark" aria-hidden="true" />
    </button>
  );
}
