import {
  Box,
  Button,
  Collapsible,
  Dimmer,
  Divider,
  Icon,
  LabeledList,
  NumberInput,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { AppearanceCodeBlocks } from './AppearanceCodeBlocks';
import { PULSE_DURATION_MAX, PULSE_STRENGTH_MAX } from './constants';
import { GeneticMakeupInfo } from './GeneticMakeupInfo';

const GeneticMakeupBufferInfo = (props) => {
  const { index, makeup } = props;
  const { act, data } = useBackend();
  const {
    isViableSubject,
    subjectBlockReason,
    hasDisk,
    diskReadOnly,
    isInjectorReady,
  } = data;
  // Type of the action for applying makeup
  const ACTION_MAKEUP_APPLY = isViableSubject ? 'makeup_apply' : 'makeup_delay';
  if (!makeup) {
    return <Box color="average">Буфер пуст.</Box>;
  }
  return (
    <>
      <GeneticMakeupInfo makeup={makeup} />
      <Divider />
      <Box bold color="label" mb={1}>
        Действия с образцом ДНК
      </Box>
      <LabeledList>
        <LabeledList.Item label="Имя и группа крови">
          <Button
            icon="syringe"
            disabled={!isInjectorReady}
            content="Печать"
            onClick={() =>
              act('makeup_injector', {
                index,
                type: 'ue',
              })
            }
          />
          <Button
            icon="exchange-alt"
            disabled={!!subjectBlockReason}
            tooltip={subjectBlockReason}
            onClick={() =>
              act(ACTION_MAKEUP_APPLY, {
                index,
                type: 'ue',
              })
            }
          >
            Перенести
            {!isViableSubject && ' (отложено)'}
          </Button>
        </LabeledList.Item>
        <LabeledList.Item label="Внешность">
          <Button
            icon="syringe"
            disabled={!isInjectorReady}
            content="Печать"
            onClick={() =>
              act('makeup_injector', {
                index,
                type: 'ui',
              })
            }
          />
          <Button
            icon="exchange-alt"
            disabled={!!subjectBlockReason}
            tooltip={subjectBlockReason}
            onClick={() =>
              act(ACTION_MAKEUP_APPLY, {
                index,
                type: 'ui',
              })
            }
          >
            Перенести
            {!isViableSubject && ' (отложено)'}
          </Button>
        </LabeledList.Item>
        <LabeledList.Item label="Видовые признаки">
          <Button
            icon="syringe"
            disabled={!isInjectorReady}
            content="Печать"
            onClick={() =>
              act('makeup_injector', {
                index,
                type: 'uf',
              })
            }
          />
          <Button
            icon="exchange-alt"
            disabled={!!subjectBlockReason}
            tooltip={subjectBlockReason}
            onClick={() =>
              act(ACTION_MAKEUP_APPLY, {
                index,
                type: 'uf',
              })
            }
          >
            Перенести
            {!isViableSubject && ' (отложено)'}
          </Button>
        </LabeledList.Item>
        <LabeledList.Item label="Весь образец">
          <Button
            icon="syringe"
            disabled={!isInjectorReady}
            content="Печать"
            onClick={() =>
              act('makeup_injector', {
                index,
                type: 'mixed',
              })
            }
          />
          <Button
            icon="exchange-alt"
            disabled={!!subjectBlockReason}
            tooltip={subjectBlockReason}
            onClick={() =>
              act(ACTION_MAKEUP_APPLY, {
                index,
                type: 'mixed',
              })
            }
          >
            Перенести
            {!isViableSubject && ' (отложено)'}
          </Button>
        </LabeledList.Item>
        <LabeledList.Item>
          <Button
            icon="save"
            disabled={!hasDisk || diskReadOnly}
            content="Сохранить на диск"
            onClick={() =>
              act('save_makeup_disk', {
                index,
              })
            }
          />
        </LabeledList.Item>
      </LabeledList>
    </>
  );
};

export const GeneticMakeupBuffers = () => {
  const { data, act } = useBackend();
  const {
    diskHasMakeup,
    geneticMakeupCooldown,
    hasDisk,
    isViableSubject,
    makeupCapacity = 3,
    makeupStorage = [],
  } = data;
  const elements = [];
  for (let i = 1; i <= makeupCapacity; i++) {
    const makeup = makeupStorage[i];
    const element = (
      <Collapsible
        key={i}
        title={makeup ? makeup.label || makeup.name : `Буфер ${i}`}
        buttons={
          <>
            {!!(hasDisk && diskHasMakeup) && (
              <Button
                mr={1}
                disabled={!hasDisk || !diskHasMakeup}
                content="Загрузить с диска"
                onClick={() =>
                  act('load_makeup_disk', {
                    index: i,
                  })
                }
              />
            )}
            <Button
              disabled={!isViableSubject}
              content="Сохранить"
              onClick={() =>
                act('save_makeup_console', {
                  index: i,
                })
              }
            />
            <Button
              ml={1}
              icon="times"
              color="red"
              disabled={!makeup}
              onClick={() =>
                act('del_makeup_console', {
                  index: i,
                })
              }
            />
          </>
        }
      >
        <GeneticMakeupBufferInfo index={i} makeup={makeup} />
      </Collapsible>
    );
    elements.push(element);
  }
  return (
    <Section title="Буферы ДНК">
      {!!geneticMakeupCooldown && (
        <Dimmer fontSize="14px" textAlign="center">
          <Icon mr={1} name="spinner" spin />
          До готовности переноса ДНК
          <Box mt={1} />
          {geneticMakeupCooldown}s
        </Dimmer>
      )}
      {elements}
    </Section>
  );
};

const PulseEmitterProbs = () => {
  const { data } = useBackend();
  const { stdDevAcc, stdDevStr } = data;
  return (
    <Section title="Вероятности" minHeight="100%">
      <LabeledList>
        <LabeledList.Item label="В цель" textAlign="right">
          {stdDevAcc}
        </LabeledList.Item>
        <LabeledList.Item label={`Сдвиг до ±${stdDevStr}`} textAlign="right">
          68 %
        </LabeledList.Item>
        <LabeledList.Item
          label={`Сдвиг до ±${stdDevStr * 2}`}
          textAlign="right"
        >
          95 %
        </LabeledList.Item>
      </LabeledList>
      <Box color="label" mt={0.5}>
        «В цель» — шанс изменить нажатый символ. «Сдвиг» — оценка изменения его
        значения.
      </Box>
    </Section>
  );
};

const PulseBoard = (props) => {
  const { act } = useBackend();
  const { subjectBlock, type, name, layout } = props;
  const code = typeof subjectBlock === 'string' ? subjectBlock : '';
  const description =
    type === 'uf'
      ? 'Кодирует видимые особенности вида, например уши, хвост или окраску.'
      : 'Кодирует внешность пациента, включая тон кожи, причёску и цвет глаз.';
  const renderSymbol = (index, label) => {
    const char = code.charAt(index);
    const target = `Символ ${index + 1} (${char})`;
    const tooltip = label ? `${label} · ${target}` : target;
    return (
      <Button
        fluid={!label}
        key={index}
        textAlign="center"
        content={char}
        role="button"
        aria-label={tooltip}
        tooltip={tooltip}
        onClick={() =>
          act('makeup_pulse', {
            index: index + 1,
            type: type,
          })
        }
      />
    );
  };
  const legacyColumns = [];
  if (!layout?.length) {
    for (let index = 0; index < code.length; index += 3) {
      legacyColumns.push(
        <Box key={index} inline width="22px" mx="1px">
          {Array.from(code.slice(index, index + 3), (_, offset) =>
            renderSymbol(index + offset),
          )}
        </Box>,
      );
    }
  }
  return (
    <Section title={name} minHeight="100%" position="relative">
      <Box color="label" mb={0.5}>
        {description}
      </Box>
      {code ? (
        <>
          <Box color="average" mb={1}>
            Клик запускает импульс. Он изменит значение одного символа и может
            попасть в соседний.
          </Box>
          {layout?.length ? (
            <AppearanceCodeBlocks
              code={code}
              layout={layout}
              type={type}
              renderSymbol={renderSymbol}
            />
          ) : (
            <Box mx="-1px">{legacyColumns}</Box>
          )}
        </>
      ) : (
        <Box>Поместите пациента в сканер и закройте его.</Box>
      )}
    </Section>
  );
};

const PulseSettings = () => {
  const { data, act } = useBackend();
  const { pulseStrength, pulseDuration } = data;
  return (
    <Section title="Излучатель" minHeight="100%">
      <LabeledList>
        <LabeledList.Item label="Мощность">
          <NumberInput
            animated
            tickWhileDragging
            width="32px"
            step={1}
            stepPixelSize={10}
            value={pulseStrength}
            minValue={1}
            maxValue={PULSE_STRENGTH_MAX}
            onChange={(value) =>
              act('set_pulse_strength', {
                val: value,
              })
            }
          />
        </LabeledList.Item>
        <LabeledList.Item label="Длительность">
          <NumberInput
            animated
            tickWhileDragging
            width="32px"
            step={1}
            stepPixelSize={10}
            value={pulseDuration}
            minValue={1}
            maxValue={PULSE_DURATION_MAX}
            onChange={(value) =>
              act('set_pulse_duration', {
                val: value,
              })
            }
          />
        </LabeledList.Item>
      </LabeledList>
      <Box color="label" mt={0.5}>
        Выше мощность — больше разброс значения. Дольше импульс — точнее
        попадание в символ.
      </Box>
    </Section>
  );
};

export const DnaConsoleEnzymes = (props) => {
  const { data } = useBackend();
  const { isScannerConnected } = data;
  const { subjectBlock, type, name, layout, showBuffers = true } = props;
  const grouped = !!layout?.length;
  if (!isScannerConnected) {
    return <Section color="bad">Сканер ДНК не подключён.</Section>;
  }
  return (
    <>
      <Stack mb={1}>
        <Stack.Item>
          <Stack vertical={grouped}>
            <Stack.Item width="155px">
              <PulseSettings />
            </Stack.Item>
            <Stack.Item width={grouped ? '155px' : '140px'}>
              <PulseEmitterProbs />
            </Stack.Item>
          </Stack>
        </Stack.Item>
        <Stack.Item grow={1} basis={0}>
          <PulseBoard
            subjectBlock={subjectBlock}
            type={type}
            name={name}
            layout={layout}
          />
        </Stack.Item>
      </Stack>
      {showBuffers && <GeneticMakeupBuffers />}
    </>
  );
};
