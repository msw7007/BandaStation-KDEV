// CYBERPUNK BUILD - rebuild and delete before release
import { useState } from 'react';
import { Box, Input, LabeledList, Section } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { CutButton } from './common/CyberpunkControls';
import { PropertyHeader, PropertyTabs } from './common/PropertyTerminal';

type Apartment = {
  id: number;
  name: string;
  owner: string;
  savedObjects: number;
  savedAt?: string;
  loadedThisRound: BooleanLike;
  restorePending: BooleanLike;
  canSaveLoad: BooleanLike;
  canRestore: BooleanLike;
};

type Data = {
  accountName?: string;
  accountBalance: number;
  hasNeural: BooleanLike;
  terminalArea?: string;
  terminalApartmentArea: BooleanLike;
  canBindHere: BooleanLike;
  apartment?: Apartment;
  canImport?: BooleanLike;
};

export const NtosApartmentTerminal = () => {
  const { data } = useBackend<Data>();
  const { apartment, hasNeural } = data;
  return (
    <NtosWindow width={600} height={390}>
      <NtosWindow.Content
        fitted
        scrollable
        className="CyberpunkPanel StyleGuide PropertyTerminal"
      >
        <PropertyHeader
          icon="house"
          title={
            apartment?.name === `${apartment?.owner}'s apartment`
              ? `Квартира «${apartment.owner}»`
              : apartment?.name || 'Терминал квартиры'
          }
          area={data.terminalArea}
          accountName={data.accountName}
          accountBalance={data.accountBalance ?? 0}
          hasNeural={hasNeural}
        />
        {apartment ? (
          <PropertyTabs
            key={apartment.id}
            tabs={[
              {
                label: 'Обзор',
                icon: 'house',
                content: (
                  <Section title="Регистрация квартиры">
                    <LabeledList>
                      <LabeledList.Item label="Владелец">
                        {apartment.owner}
                      </LabeledList.Item>
                      <LabeledList.Item label="Городской архив">
                        {apartment.restorePending
                          ? 'Опись готова к восстановлению'
                          : apartment.loadedThisRound
                            ? 'Обстановка восстановлена'
                            : apartment.savedAt
                              ? 'Опись сохранена'
                              : 'Описи по этому адресу пока нет'}
                      </LabeledList.Item>
                    </LabeledList>
                    <Box mt={1} className="CyberpunkPanel__Muted">
                      {!hasNeural
                        ? 'Для работы с архивом подключи нейроинтерфейс.'
                        : apartment.restorePending || data.canImport
                          ? 'Открой «Обстановку», чтобы восстановить квартиру по описи.'
                          : 'После перестановки мебели обнови опись в разделе «Обстановка».'}
                    </Box>
                  </Section>
                ),
              },
              {
                label: 'Обстановка',
                icon: 'couch',
                content: <Furnishings apartment={apartment} />,
              },
            ]}
          />
        ) : (
          <ApartmentRegistration />
        )}
      </NtosWindow.Content>
    </NtosWindow>
  );
};

function ApartmentRegistration() {
  const { act, data } = useBackend<Data>();
  const [name, setName] = useState('');
  return (
    <Section title="Регистрация квартиры">
      {data.canBindHere ? (
        <>
          <Input
            fluid
            placeholder="Название квартиры"
            value={name}
            onChange={setName}
          />
          <Box mt={1}>
            <CutButton
              icon="file-signature"
              disabled={!data.hasNeural}
              onClick={() => act('create', { name })}
            >
              Зарегистрировать квартиру
            </CutButton>
          </Box>
          {!data.hasNeural && (
            <Box mt={1}>Подключи нейроинтерфейс для регистрации.</Box>
          )}
        </>
      ) : data.terminalApartmentArea ? (
        'Квартира уже занята. Доступ есть только у владельца.'
      ) : (
        'По этому адресу нет жилого помещения.'
      )}
    </Section>
  );
}

function Furnishings({ apartment }: { apartment: Apartment }) {
  const { act, data } = useBackend<Data>();
  const { id, restorePending, savedAt, savedObjects } = apartment;

  return (
    <Section title="Городской архив">
      <Box mb={1}>
        {!data.hasNeural
          ? 'Для работы с архивом подключи нейроинтерфейс.'
          : restorePending
            ? `Предметов в описи — ${savedObjects}. Восстановление заменит нынешнюю планировку и обстановку.`
            : data.canImport
              ? 'Можно вернуть обстановку по архивной описи или сохранить нынешнюю.'
              : savedAt
                ? `Предметов в описи — ${savedObjects}. После перестановки мебели сохрани изменения.`
                : 'Сохрани планировку, мебель и оборудование квартиры.'}
      </Box>
      <div className="StyleGuide__actionRow">
        {restorePending ? (
          <CutButton
            icon="rotate-left"
            disabled={!apartment.canRestore}
            confirmContent="Заменить обстановку?"
            onClick={() => act('load', { id })}
          >
            Восстановить обстановку
          </CutButton>
        ) : (
          <>
            {!!data.canImport && (
              <CutButton
                icon="box-archive"
                onClick={() => act('move_property', { id })}
              >
                Выбрать опись
              </CutButton>
            )}
            <CutButton
              icon="save"
              disabled={!apartment.canSaveLoad}
              onClick={() => act('save', { id })}
            >
              Сохранить обстановку
            </CutButton>
          </>
        )}
      </div>
    </Section>
  );
}
