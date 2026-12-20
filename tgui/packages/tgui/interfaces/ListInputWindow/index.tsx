import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { Loader } from '../common/Loader';
import { ListInputModal } from './ListInputModal';

type ListInputData = {
  init_value: string;
  items: string[];
  large_buttons: boolean;
  message: string;
  timeout: number;
  title: string;
};

export const ListInputWindow = () => {
  const { act, data } = useBackend<ListInputData>();
  const {
    items = [],
    message = '',
    init_value,
    large_buttons,
    timeout,
    title,
  } = data;
  const height = Math.min(
    540,
    350 + Math.ceil((message?.length || 0) / 3) + (large_buttons ? 10 : 0),
  );

  return (
    <Window title={title} width={410} height={height}>
      {!!timeout && <Loader value={timeout} />}
      <Window.Content
        fitted
        className="CyberpunkPanel StyleGuide CyberNet CyberListInput"
      >
        <ListInputModal
          items={items}
          default_item={init_value}
          message={message}
          on_selected={(entry) => act('submit', { entry })}
          on_cancel={() => act('cancel')}
        />
      </Window.Content>
    </Window>
  );
};
