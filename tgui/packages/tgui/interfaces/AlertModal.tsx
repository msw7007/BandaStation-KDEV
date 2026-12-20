import { type KeyboardEvent, useState } from 'react';
import { Autofocus, Box, Section, Stack } from 'tgui-core/components';
import { isEscape, KEY } from 'tgui-core/keys';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { Loader } from './common/Loader';

type Data = {
  autofocus: BooleanLike;
  buttons: string[];
  large_buttons: BooleanLike;
  message: string;
  swapped_buttons: BooleanLike;
  timeout: number;
  title: string;
};

enum DIRECTION {
  Increment = 1,
  Decrement = -1,
}

export function AlertModal(props) {
  const { act, data } = useBackend<Data>();
  const {
    autofocus,
    buttons = [],
    large_buttons,
    message = '',
    swapped_buttons,
    timeout,
    title,
  } = data;

  // Stolen wholesale from fontcode
  function textWidth(text: string, font: string, fontsize: number) {
    // default font height is 12 in tgui
    font = `${fontsize}px ${font}`;
    const c = document.createElement('canvas');
    const ctx = c.getContext('2d') as CanvasRenderingContext2D;
    ctx.font = font;
    return ctx.measureText(text).width;
  }

  const [selected, setSelected] = useState(0);

  const windowWidth = 345 + (buttons.length > 2 ? 55 : 0);

  // Match the uppercase labels and equal-width actions of all input dialogs.
  const isVerbose = buttons.some(
    (button) =>
      textWidth(
        button.toUpperCase(),
        'Verdana, Geneva',
        large_buttons ? 14 : 12,
      ) >
      (windowWidth - 42) / buttons.length - 20,
  );
  const actionHeight = large_buttons ? 40 : 30;
  const windowHeight = Math.min(
    600,
    125 +
      (large_buttons ? 10 : 0) +
      (isVerbose ? actionHeight * (buttons.length - 1) : 0) +
      (message.length > 30 ? Math.ceil(message.length / 3) : 0),
  );

  /** Changes button selection, etc */
  function keyDownHandler(event: KeyboardEvent<HTMLDivElement>) {
    switch (event.key) {
      case KEY.Space:
      case KEY.Enter:
        if ((event.target as HTMLElement).closest('button')) return;
        event.preventDefault();
        if (buttons.length) act('choose', { choice: buttons[selected] });
        return;
      case KEY.Left:
        event.preventDefault();
        onKey(DIRECTION.Decrement);
        return;
      case KEY.Tab:
      case KEY.Right:
        event.preventDefault();
        onKey(DIRECTION.Increment);
        return;

      default:
        if (isEscape(event.key)) {
          act('cancel');
          return;
        }
    }
  }

  /** Manages iterating through the buttons */
  function onKey(direction: DIRECTION) {
    if (!buttons.length) return;
    const newIndex = (selected + direction + buttons.length) % buttons.length;
    setSelected(newIndex);
  }

  return (
    <Window height={windowHeight} title={title} width={windowWidth}>
      {!!timeout && <Loader value={timeout} />}
      <Window.Content onKeyDown={keyDownHandler}>
        <Section fill scrollable>
          <Stack fill vertical>
            <Stack.Item grow>
              <Box color="label" mb={0.5}>
                {message}
              </Box>
            </Stack.Item>
            <Stack.Item>
              {!!autofocus && <Autofocus />}
              <div
                className={
                  'StyleGuide CyberDialogActions' +
                  (large_buttons ? ' large' : '') +
                  (isVerbose ? ' vertical' : '')
                }
                style={{
                  flexDirection: isVerbose
                    ? swapped_buttons
                      ? 'column'
                      : 'column-reverse'
                    : swapped_buttons
                      ? 'row'
                      : 'row-reverse',
                }}
              >
                {buttons.map((button, index) => (
                  <button
                    type="button"
                    key={index}
                    className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
                    aria-pressed={selected === index}
                    onClick={() => act('choose', { choice: button })}
                  >
                    {button}
                  </button>
                ))}
              </div>
            </Stack.Item>
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
}
