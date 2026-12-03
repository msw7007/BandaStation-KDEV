import { useState } from 'react';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  CyberpunkPicker as Picker,
  type PickerKind,
  type PickerRow,
  pickerKinds,
} from './common/CyberpunkPicker';

export const CyberpunkPicker = () => {
  const { data } = useBackend<{ kind: PickerKind }>();
  const [selected, setSelected] = useState<PickerRow>();
  return (
    <Window width={460} height={390}>
      <Window.Content scrollable className="StyleGuide">
        <div>
          <div className="StyleGuide__blockShell">
            <div className="StyleGuide__blockTitle">
              {pickerKinds[data.kind]}
            </div>
            <Picker
              source="ic"
              selected={selected?.label}
              kinds={[data.kind]}
              onSelect={setSelected}
            />
            {selected?.detail && (
              <div style={{ padding: '0.5rem' }}>{selected.detail}</div>
            )}
          </div>
        </div>
      </Window.Content>
    </Window>
  );
};
