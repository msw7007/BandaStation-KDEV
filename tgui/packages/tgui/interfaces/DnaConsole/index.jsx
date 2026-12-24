import { useState } from 'react';
import {
  Box,
  Button,
  Dimmer,
  Icon,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { CharacterPreview } from '../common/CharacterPreview';
import { CyberpunkDropdown } from '../common/CyberpunkDropdown';
import {
  CyberColorButton,
  CyberNumberInput,
} from '../PreferencesMenu/CharacterSetup/components/CyberInput';
import { CyberPanel } from '../PreferencesMenu/CharacterSetup/components/CyberPanel';
import { CyberTabs } from '../PreferencesMenu/CharacterSetup/components/CyberTabs';
import {
  CONSOLE_MODE_ENZYMES,
  CONSOLE_MODE_FEATURES,
  CONSOLE_MODE_SEQUENCER,
  CONSOLE_MODE_STORAGE,
  STORAGE_MODE_CONSOLE,
} from './constants';
import { DnaConsoleEnzymes, GeneticMakeupBuffers } from './DnaConsoleEnzymes';
import { DnaConsoleSequencer } from './DnaConsoleSequencer';
import { DnaConsoleStorage } from './DnaConsoleStorage';
import { DnaScanner } from './DnaScanner';

export const DnaConsole = (props) => {
  const { data } = useBackend();
  const { isPulsing, timeToPulse, subjectUNI, subjectUF } = data;
  const previousMode = data.view.consoleMode;
  const legacyFeatures = !!data.cityGenes && previousMode === CONSOLE_MODE_FEATURES;
  const consoleMode = legacyFeatures ? 'city_appearance' : previousMode;

  return (
    <Window
      title={
        data.cityGenes
          ? data.bennBoard
            ? 'Секвенсор Бэнь'
            : 'Генный секвенсор'
          : 'DNA Console'
      }
      theme={data.cityGenes ? 'cyberpunk' : undefined}
      width={data.cityGenes ? 840 : 539}
      height={710}
    >
      {!!isPulsing && (
        <Dimmer fontSize="14px" textAlign="center">
          <Icon mr={1} name="spinner" spin />
          Импульс...
          <Box mt={1} />
          {timeToPulse}s
        </Dimmer>
      )}
      <Window.Content
        className={
          data.cityGenes ? 'DnaConsole CyberpunkPanel StyleGuide' : undefined
        }
        scrollable
      >
        <Stack fill vertical>
          <Stack.Item>
            <DnaScanner />
          </Stack.Item>
          <Stack.Item>
            <DnaConsoleCommands consoleMode={consoleMode} />
          </Stack.Item>
          <Stack.Item grow>
            {consoleMode === 'city_genetics' && !!data.cityGenes && (
              <CityGenetics />
            )}
            {consoleMode === 'city_appearance' && !!data.cityGenes && (
              <CityAppearance initialTab={legacyFeatures ? 'features' : 'editor'} />
            )}
            {consoleMode === CONSOLE_MODE_STORAGE && <DnaConsoleStorage />}
            {consoleMode === CONSOLE_MODE_SEQUENCER && <DnaConsoleSequencer />}
            {consoleMode === CONSOLE_MODE_ENZYMES &&
              (data.cityGenes ? (
                <GeneticMakeupBuffers />
              ) : (
                <DnaConsoleEnzymes
                  subjectBlock={subjectUNI}
                  type="ui"
                  name="Unique Enzymes"
                />
              ))}
            {consoleMode === CONSOLE_MODE_FEATURES && (
              <DnaConsoleEnzymes
                subjectBlock={subjectUF}
                type="uf"
                name="Unique Features"
              />
            )}
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const DnaConsoleCommands = (props) => {
  const { data, act } = useBackend();
  const { hasDisk, isInjectorReady, injectorSeconds } = data;
  const { consoleMode } = props;

  const ejectDisk = () => {
    act('eject_disk');
    act('set_view', { storageMode: STORAGE_MODE_CONSOLE });
  };

  if (data.cityGenes) {
    return (
      <Stack className="DnaConsole__navigation" align="center" wrap>
        <Stack.Item grow>
          <CyberTabs
            tabs={CITY_CONSOLE_TABS.map((tab) => ({
              ...tab,
              disabled:
                tab.id === CONSOLE_MODE_SEQUENCER && !data.isViableSubject,
            }))}
            activeTab={consoleMode}
            onSelect={(mode) => act('set_view', { consoleMode: mode })}
          />
        </Stack.Item>
        {!!hasDisk && (
          <Stack.Item>
            <Button icon="eject" content="Извлечь диск" onClick={ejectDisk} />
          </Stack.Item>
        )}
      </Stack>
    );
  }

  return (
    <Section
      title="DNA Console"
      buttons={
        !isInjectorReady && (
          <Box lineHeight="20px" color="label">
            Injector on cooldown ({injectorSeconds}s)
          </Box>
        )
      }
    >
      <LabeledList>
        <LabeledList.Item label="Mode">
          <Button
            content="Storage"
            selected={consoleMode === CONSOLE_MODE_STORAGE}
            onClick={() =>
              act('set_view', {
                consoleMode: CONSOLE_MODE_STORAGE,
              })
            }
          />
          <Button
            content="Sequencer"
            disabled={!data.isViableSubject}
            selected={consoleMode === CONSOLE_MODE_SEQUENCER}
            onClick={() =>
              act('set_view', {
                consoleMode: CONSOLE_MODE_SEQUENCER,
              })
            }
          />
          <Button
            content="Enzymes"
            selected={consoleMode === CONSOLE_MODE_ENZYMES}
            onClick={() =>
              act('set_view', {
                consoleMode: CONSOLE_MODE_ENZYMES,
              })
            }
          />
          <Button
            content="Features"
            selected={consoleMode === CONSOLE_MODE_FEATURES}
            onClick={() =>
              act('set_view', {
                consoleMode: CONSOLE_MODE_FEATURES,
              })
            }
          />
        </LabeledList.Item>
        {!!hasDisk && (
          <LabeledList.Item label="Disk">
            <Button
              icon="eject"
              content="Eject"
              onClick={ejectDisk}
            />
          </LabeledList.Item>
        )}
      </LabeledList>
    </Section>
  );
};

const CITY_CONSOLE_TABS = [
  { id: 'city_genetics', label: 'Каталог', icon: 'dna' },
  { id: 'city_appearance', label: 'Внешность', icon: 'user' },
  { id: CONSOLE_MODE_STORAGE, label: 'Хранилище', icon: 'floppy-disk' },
  { id: CONSOLE_MODE_SEQUENCER, label: 'Секвенсор', icon: 'microscope' },
  { id: CONSOLE_MODE_ENZYMES, label: 'Образцы ДНК', icon: 'vial' },
];

const SPRITE_FIELDS = [
  ['sprite_size', 'Размер'],
  ['sprite_height', 'Высота'],
  ['sprite_width', 'Ширина'],
];

const APPEARANCE_TABS = [
  { id: 'editor', label: 'Редактор' },
  { id: 'identity', label: 'Код внешности' },
  { id: 'features', label: 'Видовые признаки' },
  { id: 'genome', label: 'Геном' },
];

const CityAppearance = ({ initialTab }) => {
  const { data } = useBackend();
  const [tab, setTab] = useState(initialTab);
  const isFeatureCode = tab === 'features';
  const subjectBlock = isFeatureCode ? data.subjectUF : data.subjectUNI;
  const layout = isFeatureCode
    ? data.cityFeatureCodeLayout ?? []
    : data.cityAppearanceCodeLayout?.ui;

  return (
    <Stack vertical>
      <Stack.Item>
        <CyberTabs tabs={APPEARANCE_TABS} activeTab={tab} onSelect={setTab} />
      </Stack.Item>
      <Stack.Item>
        {tab === 'editor' ? (
          <CityAppearanceEditor />
        ) : tab === 'genome' ? (
          <CityGenome patient={data.cityAppearance} />
        ) : !data.isViableSubject || !subjectBlock ? (
          <NoticeBox>Поместите пациента в сканер и закройте его.</NoticeBox>
        ) : isFeatureCode && !layout.length ? (
          <NoticeBox>У текущего вида нет редактируемых видовых признаков.</NoticeBox>
        ) : (
          <DnaConsoleEnzymes
            subjectBlock={subjectBlock}
            type={isFeatureCode ? 'uf' : 'ui'}
            name={isFeatureCode ? 'Код видовых признаков' : 'Код внешности пациента'}
            layout={layout}
            showBuffers={false}
          />
        )}
      </Stack.Item>
    </Stack>
  );
};

// Native DNA and up to six distinct donor species.
const GENOME_COLORS = [
  '#58d5fd', '#ffba54', '#de8efa', '#69e99e', '#ff777e', '#a1afff', '#ecec73',
];

const CityGenome = ({ patient }) => {
  const { act } = useBackend();
  if (!patient?.genome) {
    return <NoticeBox>Поместите пациента в сканер и закройте его.</NoticeBox>;
  }
  const {
    segments,
    remaining,
    target,
    penalty,
    reason,
    graftLoad = 0,
    grafts = [],
  } = patient.genome;
  const active = remaining !== null && remaining !== undefined;
  const result = segments.find((part) => part.id === target);

  return (
    <Section title="Состав генома">
      <div className="DnaConsole__genomeBar" aria-hidden="true">
        {segments.map(({ id, share }, index) => (
          <span
            key={id}
            style={{ width: `${share}%`, backgroundColor: GENOME_COLORS[index] }}
          />
        ))}
      </div>
      <div className="DnaConsole__genomeLegend">
        {segments.map(({ id, name, share }, index) => (
          <div key={id}>
            <b style={{ color: GENOME_COLORS[index] }}>{share}%</b> {name}
            {id === patient.speciesId && ' (свой)'}
          </div>
        ))}
      </div>
      <Box color="label" mb={1}>
        Основа 20% · кожа 25% · сердце и лёгкие по 15% · печень и желудок
        по 10% · глаза 5%. Каждые 5% чужого генома снижают человечность на 1.
      </Box>
      <Box mb={1}>
        Потеря человечности от пересадок — {penalty}. Чужой геном даёт{' '}
        {penalty - graftLoad}, органы — {graftLoad}.
      </Box>
      {grafts.length > 0 && (
        <Box mb={1} color="label">
          {grafts.map(({ name, load }) => `${name} (−${load})`).join(' · ')}
        </Box>
      )}
      {reason ? (
        <NoticeBox>{reason}</NoticeBox>
      ) : (
        <>
          <Box bold mb={0.5}>Результат облучения — {result?.name}</Box>
          <Box color="average" mb={1}>
            Процедура болезненна. Открытие камеры, потеря питания или замена
            органа прервут облучение.
          </Box>
        </>
      )}
      {active ? (
        <Button
          color="bad"
          icon="stop"
          content={`Прервать облучение · осталось ${remaining} с`}
          onClick={() => act('city_genome_stop', { patient: patient.patient })}
        />
      ) : (
        <Button
          icon="dna"
          content="Начать облучение · 30 с"
          disabled={!result || !!reason}
          onClick={() =>
            act('city_genome_start', {
              patient: patient.patient,
              sourceSpecies: patient.speciesId,
              target,
            })
          }
        />
      )}
    </Section>
  );
};

const CityAppearanceEditor = () => {
  const { data, act } = useBackend();
  const appearance = data.cityAppearance;
  if (!appearance) {
    return <NoticeBox>Поместите пациента в сканер и закройте его.</NoticeBox>;
  }
  const edit = (field, value) =>
    act('city_appearance', { patient: appearance.patient, field, value });

  const styles = [
    ['hair', 'Причёска', appearance.hairStyles],
    ['facial', 'Борода и усы', appearance.facialStyles],
    ['skin', 'Тон кожи', appearance.skinTones],
  ];
  const colors = [
    ['hairColor', 'Цвет волос', appearance.hairStyles],
    ['facialColor', 'Цвет бороды и усов', appearance.facialStyles],
    ['leftEye', 'Левый глаз', true],
    ['rightEye', 'Правый глаз', true],
  ];
  const scales = appearance.scales;
  const size = scales?.sprite_size?.value ?? 1;

  return (
    <Stack align="start">
      <Stack.Item basis="32%">
        <CyberPanel
          title={appearance.name}
          buttons={
            <>
              <Button
                icon="rotate-left"
                tooltip="Повернуть влево"
                onClick={() => edit('rotate', 90)}
              />
              <Button
                icon="rotate-right"
                tooltip="Повернуть вправо"
                onClick={() => edit('rotate', -90)}
              />
            </>
          }
        >
          <Stack className="DnaConsole__portrait" justify="center">
            <CharacterPreview
              id=""
              height="182px"
              width="182px"
              scale={0.75 * size}
              scaleX={scales?.sprite_width?.value ?? 1}
              scaleY={scales?.sprite_height?.value ?? 1}
              imageBase64={appearance.preview}
            />
          </Stack>
          {SPRITE_FIELDS.map(([field, label]) => {
            const scale = scales?.[field];
            if (!scale) {
              return null;
            }
            return (
              <CyberNumberInput
                key={field}
                label={label}
                {...scale}
                onChange={(value) => edit(field, value)}
              />
            );
          })}
        </CyberPanel>
      </Stack.Item>
      <Stack.Item grow>
        <CyberPanel title="Черты внешности">
          {styles.map(([field, label, choices]) => {
            const options = Array.isArray(choices)
              ? choices
                  .filter((choice) => typeof choice === 'string' && choice)
                  .map((value) => ({ value, displayText: value }))
              : [];
            if (!options.length) {
              return null;
            }
            return (
              <div className="DnaConsole__appearanceField" key={field}>
                <span>{label}</span>
                <CyberpunkDropdown
                  displayText={appearance[field]}
                  inlineMenu
                  options={options}
                  selected={appearance[field]}
                  onSelected={(value) => edit(field, value)}
                />
              </div>
            );
          })}
          {colors.map(
            ([field, label, available]) =>
              !!available && (
                <CyberColorButton
                  key={field}
                  label={label}
                  icon="eye-dropper"
                  color={appearance[field]}
                  onClick={() => edit(field)}
                />
              ),
          )}
        </CyberPanel>
      </Stack.Item>
    </Stack>
  );
};

const CITY_GENE_TABS = [
  { id: 'positive', label: 'Положительные', tiers: [1, 2] },
  { id: 'negative', label: 'Отрицательные', tiers: [3] },
  { id: 'complications', label: 'Осложнения', tiers: [4] },
  { id: 'rare', label: 'Редкие', tiers: [5] },
];

const CITY_GENETIC_ATTRIBUTES = {
  strength: 'Сила',
  dexterity: 'Ловкость',
  perception: 'Восприятие',
  intelligence: 'Интеллект',
  spirit: 'Дух',
  charisma: 'Харизма',
};

const CityGenetics = () => {
  const { data, act } = useBackend();
  const [group, setGroup] = useState(CITY_GENE_TABS[0].id);
  const [selection, setSelection] = useState('');
  const { tiers } = CITY_GENE_TABS.find((tab) => tab.id === group);
  const entries = data.cityGenes.filter((entry) => tiers.includes(entry.tier));
  const chosen = entries.find((entry) => entry.id === selection) || entries[0];
  const controlTier = data.cityControlTiers?.find((tier) => tiers.includes(tier));

  return (
    <Stack vertical>
      <Stack.Item>
        <CyberPanel
          title="Открытые мутации"
          buttons={
            <Button
              icon="microscope"
              content="Диагностика пациента"
              disabled={!data.isViableSubject}
              onClick={() => act('city_analyze')}
            />
          }
        >
          {!!data.bennBoard && !data.bennAccess && (
            <NoticeBox>
              Для закрытых процедур нужен ключ специалиста Бэнь.
            </NoticeBox>
          )}
          <CyberTabs tabs={CITY_GENE_TABS} activeTab={group} onSelect={setGroup} />
          {!!controlTier && (
            <Box mt={1}>
              <Button
                icon="flask"
                content="Распознать контрольный образец"
                disabled={!data.isInjectorReady}
                onClick={() => act('city_control', { tier: controlTier })}
              />
            </Box>
          )}
          {!entries.length && (
            <NoticeBox mt={1}>
              Пока нет открытых мутаций. Проведите диагностику пациента или
              расшифруйте блок в секвенсоре.
            </NoticeBox>
          )}
          {!!chosen && (
            <Stack mt={1}>
              <Stack.Item basis="36%" className="DnaConsole__entryList">
                {entries.map((entry) => (
                  <Button
                    fluid
                    key={entry.id}
                    content={entry.name}
                    icon={entry.active ? 'dna' : undefined}
                    selected={chosen?.id === entry.id}
                    onClick={() => setSelection(entry.id)}
                  />
                ))}
              </Stack.Item>
              <Stack.Item grow>
                <Section title={chosen.name}>
                  <Box mb={1}>{chosen.description}</Box>
                  <Box color="label" mb={1}>
                    Нагрузка на стабильность {chosen.load}
                  </Box>
                  {!!chosen.archived && !data.isInjectorReady && (
                    <Box color="label" mb={1}>
                      Инъектор на перезарядке.
                    </Box>
                  )}
                  <Stack wrap>
                    <Stack.Item>
                      <Button
                        icon="save"
                        content="В архив"
                        disabled={!chosen.archivable}
                        onClick={() => act('city_archive', { id: chosen.id })}
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <Button
                        icon="syringe"
                        content="Выдать дозу"
                        disabled={!chosen.printable || !data.isInjectorReady}
                        onClick={() => act('city_dose', { id: chosen.id })}
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <Button
                        icon="ban"
                        content="Подавить"
                        disabled={!chosen.active}
                        onClick={() => act('city_suppress', { id: chosen.id })}
                      />
                    </Stack.Item>
                    {!!chosen.editable && (
                      <Stack.Item>
                        <Button
                          icon="dna"
                          content="Внести пациенту"
                          disabled={!chosen.printable || !data.isInjectorReady}
                          onClick={() => act('city_write', { id: chosen.id })}
                        />
                      </Stack.Item>
                    )}
                  </Stack>
                  {!!chosen.editable && (
                    <Box mt={1} color="label">
                      Риск осложнений зависит от навыка анализа.
                    </Box>
                  )}
                </Section>
              </Stack.Item>
            </Stack>
          )}
        </CyberPanel>
      </Stack.Item>
      {!!data.bennAccess && (
        <Stack.Item>
          <Section title="Временная коррекция характеристик">
            <Box mb={1}>
              Успех даёт +2, осложнение даёт −1 на пять минут. Проверки этой
              характеристики в это время не дают опыта.
            </Box>
            {Object.entries(CITY_GENETIC_ATTRIBUTES).map(([id, label]) => (
              <Button
                key={id}
                content={label}
                disabled={!data.isViableSubject || !data.isInjectorReady}
                onClick={() => act('city_attribute', { id })}
              />
            ))}
          </Section>
        </Stack.Item>
      )}
    </Stack>
  );
};
