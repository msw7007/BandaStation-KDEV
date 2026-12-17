import { useState } from 'react';
import { Box, Icon, Section } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { decodeHtmlEntities } from 'tgui-core/string';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { BinarySwitch, CutButton } from './common/CyberpunkControls';
import { RevenueSplit } from './common/RevenueSplit';

type Register = {
  merchant?: string;
  tips: BooleanLike;
  canEdit: BooleanLike;
  limit: number;
  share: number;
  available_logos: string[];
  force_fee: number;
  max_fee: number;
  name: string;
  owner: string;
  shop_logo: string;
  user?: { name: string; balance: number };
};

export function HoloPay() {
  const { data, act } = useBackend<Register>();
  const [editing, edit] = useState(!!data.canEdit);
  const { merchant, owner, user, force_fee, shop_logo } = data;
  return (
    <Window
      width={390}
      height={editing && data.canEdit ? 490 : 360}
      title="HoloPay"
    >
      <Window.Content className="CyberpunkPanel StyleGuide HoloPay" scrollable>
        {editing && data.canEdit ? (
          <Setup close={() => edit(false)} />
        ) : (
          <Section
            title={merchant || owner}
            buttons={
              !!data.canEdit && (
                <CutButton icon="cog" onClick={() => edit(true)}>
                  Настроить
                </CutButton>
              )
            }
          >
            <Box textAlign="center" my={2}>
              <Icon name={shop_logo} size={3} color="cyan" />
              <Box bold fontSize="18px" mt={1}>
                {decodeHtmlEntities(data.name)}
              </Box>
              {!!merchant && <Box color="label">Кассир · {owner}</Box>}
              <Box my={1} fontSize="20px" color="cyan">
                {force_fee ? `${force_fee} кр.` : 'Свободная сумма'}
              </Box>
              {user
                ? `${user.name} · ${user.balance} кр.`
                : 'Приложите карту или чип'}
              {!data.canEdit && (
                <Box mt={1}>
                  <CutButton
                    icon="coins"
                    disabled={!user || user.balance < force_fee}
                    confirmContent={
                      force_fee ? 'Подтвердить оплату' : undefined
                    }
                    onClick={() => act('pay', { fee: force_fee })}
                  >
                    Оплатить
                  </CutButton>
                  {!!data.tips && (
                    <CutButton
                      icon="heart"
                      disabled={!user}
                      onClick={() => act('tip', { fee: force_fee })}
                    >
                      Чаевые кассиру
                    </CutButton>
                  )}
                </Box>
              )}
            </Box>
          </Section>
        )}
      </Window.Content>
    </Window>
  );
}

function Setup({ close }: { close: () => void }) {
  const { data, act } = useBackend<Register>();
  const [name, rename] = useState(decodeHtmlEntities(data.name));
  const [logo, setLogo] = useState(data.shop_logo);
  const [fee, setFee] = useState(data.force_fee);
  const [tips, setTips] = useState(!!data.tips);
  const [share, setShare] = useState(data.share || 0);
  return (
    <Section title={data.merchant || data.owner}>
      <Box mb={0.5}>Вывеска</Box>
      <input
        className="StyleGuide__textInput"
        aria-label="Вывеска"
        maxLength={42}
        value={name}
        onChange={(e) => rename(e.currentTarget.value)}
      />
      <Box my={1}>Значок кассы</Box>
      <div className="HoloPay__logos">
        {data.available_logos.map((symbol) => (
          <button
            key={symbol}
            type="button"
            aria-label={symbol}
            aria-pressed={logo === symbol}
            className={
              logo === symbol
                ? 'StyleGuide__cutButton StyleGuide__cutButton--cyan-light'
                : 'StyleGuide__cutButton StyleGuide__cutButton--cyan-dark'
            }
            onClick={() => setLogo(symbol)}
          >
            <Icon name={symbol} />
          </button>
        ))}
      </div>
      <Box my={1}>Цена, кр. · 0 для свободной суммы</Box>
      <input
        className="StyleGuide__textInput"
        aria-label="Цена"
        type="number"
        min={0}
        max={data.max_fee}
        value={fee}
        onChange={(e) => setFee(Number(e.currentTarget.value))}
      />
      {!!data.merchant && (
        <>
          <RevenueSplit limit={data.limit} share={share} onChange={setShare} />
          <Box color="label" mb={1}>
            Ваша доля от продаж до {data.limit}%
          </Box>
          <BinarySwitch
            label="Принимать личные чаевые"
            checked={tips}
            onClick={() => setTips(!tips)}
          />
        </>
      )}
      <Box mt={2} className="HoloPay__actions">
        <CutButton
          icon="check"
          disabled={
            name.trim().length < 3 ||
            !Number.isInteger(fee) ||
            fee < 0 ||
            fee > data.max_fee ||
            share > data.limit
          }
          onClick={() => {
            act('configure', { name, logo, fee, share, tips: tips ? 1 : 0 });
            close();
          }}
        >
          Сохранить
        </CutButton>
        <CutButton tone="red-dark" onClick={close}>
          Отмена
        </CutButton>
      </Box>
    </Section>
  );
}
