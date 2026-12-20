import { useBackend } from '../../backend';
import { CutButton } from './CyberpunkControls';

type InputButtonsData = {
  large_buttons: boolean;
  swapped_buttons: boolean;
};

type InputButtonsProps = {
  input: string | number | string[] | [string, number][];
} & Partial<{
  on_submit: () => void;
  on_cancel: () => void;
  message: string;
  /** Disables the submit button */
  disabled: boolean;
}>;

export const InputButtons = (props: InputButtonsProps) => {
  const { act, data } = useBackend<InputButtonsData>();
  const { large_buttons, swapped_buttons } = data;
  const { input, message, on_submit, on_cancel, disabled } = props;

  return (
    <div
      className={`StyleGuide CyberDialogActions${large_buttons ? ' large' : ''}`}
      style={{ flexDirection: swapped_buttons ? 'row-reverse' : 'row' }}
    >
      <CutButton
        icon="xmark"
        tone="red-dark"
        onClick={on_cancel ?? (() => act('cancel'))}
      >
        Отмена
      </CutButton>
      {!large_buttons && message && <span>{message}</span>}
      <CutButton
        icon="check"
        disabled={disabled}
        onClick={on_submit ?? (() => act('submit', { entry: input }))}
        tooltip={large_buttons ? message : undefined}
      >
        Готово
      </CutButton>
    </div>
  );
};
