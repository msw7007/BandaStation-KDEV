/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

import {
  Button,
  Collapsible,
  Divider,
  Input,
  Section,
  Stack,
} from 'tgui-core/components';
import {
  BinarySwitch,
  CutButton,
} from '../../tgui/interfaces/common/CyberpunkControls';
import { MESSAGE_TYPES } from './constants';
import { useChatPages } from './use-chat-pages';

export function ChatPageSettings(props) {
  const {
    page,
    moveChatLeft,
    moveChatRight,
    updateChatPage,
    removeChatPage,
    toggleAcceptedType,
  } = useChatPages();

  return (
    <Section>
      <Stack align="center">
        {!page.isMain && (
          <Stack.Item>
            <Button
              color="blue"
              icon="angles-left"
              tooltip="Переместить вкладку влево"
              onClick={moveChatLeft}
            />
          </Stack.Item>
        )}
        <Stack.Item grow ml={0.5}>
          <Input
            fluid
            value={page.name}
            onBlur={(value) =>
              updateChatPage({
                name: value,
              })
            }
          />
        </Stack.Item>
        {!page.isMain && (
          <Stack.Item ml={0.5}>
            <Button
              color="blue"
              icon="angles-right"
              tooltip="Переместить вкладку вправо"
              onClick={moveChatRight}
            />
          </Stack.Item>
        )}
        <Stack.Item>
          <BinarySwitch
            checked={!!page.hideUnreadCount}
            label="Без счётчика"
            tooltip="Скрыть число непрочитанных сообщений"
            onClick={() =>
              updateChatPage({
                hideUnreadCount: !page.hideUnreadCount,
              })
            }
          />
        </Stack.Item>
        {!page.isMain && (
          <Stack.Item>
            <CutButton tone="red-dark" icon="times" onClick={removeChatPage}>
              Удалить
            </CutButton>
          </Stack.Item>
        )}
      </Stack>
      <Divider />
      <Section title="Сообщения на вкладке">
        {MESSAGE_TYPES.filter(
          (typeDef) => !typeDef.important && !typeDef.admin,
        ).map((typeDef) => (
          <BinarySwitch
            key={typeDef.type}
            label={typeDef.name}
            checked={!!page.acceptedTypes[typeDef.type]}
            onClick={() => toggleAcceptedType(typeDef.type)}
          />
        ))}
        <Collapsible mt={1} color="transparent" title="Администрация">
          {MESSAGE_TYPES.filter(
            (typeDef) => !typeDef.important && typeDef.admin,
          ).map((typeDef) => (
            <BinarySwitch
              key={typeDef.type}
              label={typeDef.name}
              checked={!!page.acceptedTypes[typeDef.type]}
              onClick={() => toggleAcceptedType(typeDef.type)}
            />
          ))}
        </Collapsible>
      </Section>
    </Section>
  );
}
