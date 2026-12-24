import {
  Box,
  Button,
  Dimmer,
  Icon,
  Section,
  Stack,
  Tooltip,
} from 'tgui-core/components';
import { classes } from 'tgui-core/react';
import { useState } from 'react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { DesignBrowser } from './Fabrication/DesignBrowser';
import { MaterialAccessBar } from './Fabrication/MaterialAccessBar';
import { MaterialCostSequence } from './Fabrication/MaterialCostSequence';
import type { Design, FabricatorData, MaterialMap } from './Fabrication/Types';

export const Fabricator = (props) => {
  const { act, data } = useBackend<FabricatorData>();
  const { fabName, onHold, designs, busy, SHEET_MATERIAL_AMOUNT } = data;
  const [neural, setNeural] = useState(false);
  const [preferredBrand, setPreferredBrand] = useState('');
  const brands = data.partBrands ?? {};
  const offline = !!data.corporateRd && !data.corporateRdOnline;
  const neuralPrint = neural && !!data.neuralManufacturer;
  const partBrand = neuralPrint
    ? data.neuralManufacturer
    : brands[preferredBrand]
      ? preferredBrand
      : Object.keys(brands)[0];
  const print = (recipe: Design, amount: number | string) =>
    act('build', {
      ref: recipe.id,
      amount,
      neural: neuralPrint ? 1 : 0,
      partBrand,
    });
  // Reduce the material count array to a map of actually available materials.
  const availableMaterials: MaterialMap = {};

  for (const material of data.materials) {
    availableMaterials[material.name] = material.amount;
  }

  return (
    <Window title={fabName} width={800} height={600}>
      <Window.Content>
        <Stack vertical fill>
          {!!data.corporateRd && (
            <Stack.Item>
              <Section>
                <Stack align="center">
                  <Stack.Item grow>
                    {offline ? 'Сервер R&D недоступен' : 'Сервер R&D подключён'}
                  </Stack.Item>
                  <Stack.Item>
                    <Button.Checkbox
                      checked={neuralPrint}
                      disabled={!data.neuralManufacturer || !!busy}
                      tooltip="Печать через нейроинтерфейс занимает на 50% больше времени"
                      onClick={() => setNeural(!neural)}
                    >
                      Через нейроинтерфейс
                      {data.neuralManufacturer && brands[data.neuralManufacturer]
                        ? ` · ${brands[data.neuralManufacturer]}`
                        : ''}
                    </Button.Checkbox>
                  </Stack.Item>
                  {!!data.corporatePrintPaused && (
                    <Stack.Item>
                      <Button onClick={() => act('cancel_corporate_print')}>
                        Отменить оставшуюся печать
                      </Button>
                    </Stack.Item>
                  )}
                </Stack>
                {!!Object.keys(brands).length && (
                  <Stack align="center" mt={0.5}>
                    <Stack.Item>Марка деталей</Stack.Item>
                    {Object.entries(brands).map(([id, name]) => (
                      <Stack.Item key={id} grow>
                        <Button
                          fluid
                          textAlign="center"
                          selected={partBrand === id}
                          disabled={!!busy || neuralPrint}
                          tooltip="Только для сменных модулей. Заводские комплекты и именные детали сохраняют свою марку."
                          onClick={() => setPreferredBrand(id)}
                        >
                          {name}
                        </Button>
                      </Stack.Item>
                    ))}
                  </Stack>
                )}
              </Section>
            </Stack.Item>
          )}
          <Stack.Item grow>
            <DesignBrowser
              busy={!!busy}
              designs={offline ? [] : Object.values(designs)}
              availableMaterials={availableMaterials}
              buildRecipeElement={(design, availableMaterials) => (
                <Recipe
                  key={design.id}
                  design={design}
                  print={print}
                  partEffect={partBrand && design.partPreviews?.[partBrand]}
                  available={availableMaterials}
                  SHEET_MATERIAL_AMOUNT={SHEET_MATERIAL_AMOUNT}
                />
              )}
            />
          </Stack.Item>
          <Stack.Item>
            <Section>
              <MaterialAccessBar
                availableMaterials={data.materials ?? []}
                SHEET_MATERIAL_AMOUNT={SHEET_MATERIAL_AMOUNT}
                onEjectRequested={(material, amount) =>
                  act('remove_mat', { ref: material.ref, amount })
                }
              />
            </Section>
          </Stack.Item>
        </Stack>
        {!!onHold && (
          <Dimmer style={{ fontSize: '2em', textAlign: 'center' }}>
            Доступ к минералам ограничен. Обратитесь к квартирмейстеру.
          </Dimmer>
        )}
      </Window.Content>
    </Window>
  );
};

type Print = (recipe: Design, amount: number | string) => void;

type PrintButtonProps = {
  design: Design;
  print: Print;
  quantity: number;
  SHEET_MATERIAL_AMOUNT: number;
  available: MaterialMap;
};

const PrintButton = (props: PrintButtonProps) => {
  const { design, quantity, print, available, SHEET_MATERIAL_AMOUNT } = props;

  const canPrint = !Object.entries(design.cost).some(
    ([material, amount]) =>
      !available[material] || amount * quantity > (available[material] ?? 0),
  );

  return (
    <Tooltip
      content={
        <MaterialCostSequence
          design={design}
          amount={quantity}
          SHEET_MATERIAL_AMOUNT={SHEET_MATERIAL_AMOUNT}
          available={available}
        />
      }
    >
      <div
        className={classes([
          'FabricatorRecipe__Button',
          !canPrint && 'FabricatorRecipe__Button--disabled',
        ])}
        color={'transparent'}
        onClick={() => print(design, quantity)}
      >
        &times;{quantity}
      </div>
    </Tooltip>
  );
};

type CustomPrintProps = {
  design: Design;
  print: Print;
  available: MaterialMap;
};

const CustomPrint = (props: CustomPrintProps) => {
  const { design, available, print } = props;
  let maxMult = Object.entries(design.cost).reduce(
    (accumulator: number, [material, required]) => {
      return Math.min(accumulator, (available[material] || 0) / required);
    },
    Infinity,
  );
  maxMult = Math.min(Math.floor(maxMult), 50);
  const canPrint = maxMult > 0;

  return (
    <div
      className={classes([
        'FabricatorRecipe__Button',
        !canPrint && 'FabricatorRecipe__Button--disabled',
      ])}
    >
      <Button.Input
        buttonText={`[Макс: ${maxMult}]`}
        color="transparent"
        onCommit={(value) => print(design, value)}
      />
    </div>
  );
};

type RecipeProps = {
  design: Design;
  partEffect?: string;
  print: Print;
  available: MaterialMap;
  SHEET_MATERIAL_AMOUNT: number;
};

const Recipe = (props: RecipeProps) => {
  const { design, available, print, partEffect, SHEET_MATERIAL_AMOUNT } = props;

  const canPrint = !Object.entries(design.cost).some(
    ([material, amount]) =>
      !available[material] || amount > (available[material] ?? 0),
  );

  return (
    <div className="FabricatorRecipe">
      <Tooltip
        content={
          <>
            {design.desc}
            {partEffect && <Box color="cyan">{partEffect}</Box>}
          </>
        }
        position="right"
      >
        <div
          className={classes([
            'FabricatorRecipe__Button',
            'FabricatorRecipe__Button--icon',
            !canPrint && 'FabricatorRecipe__Button--disabled',
          ])}
        >
          <Icon name="question-circle" />
        </div>
      </Tooltip>
      <Tooltip
        content={
          <>
            {partEffect && <Box color="cyan">{partEffect}</Box>}
            <MaterialCostSequence
              design={design}
              amount={1}
              SHEET_MATERIAL_AMOUNT={SHEET_MATERIAL_AMOUNT}
              available={available}
            />
          </>
        }
      >
        <div
          className={classes([
            'FabricatorRecipe__Title',
            !canPrint && 'FabricatorRecipe__Title--disabled',
          ])}
          onClick={() => canPrint && print(design, 1)}
        >
          <div className="FabricatorRecipe__Icon">
            <Box
              width={'32px'}
              height={'32px'}
              className={classes(['design32x32', design.icon])}
            />
          </div>
          <div className="FabricatorRecipe__Label">{design.name}</div>
        </div>
      </Tooltip>
      <PrintButton
        design={design}
        print={print}
        quantity={5}
        available={available}
        SHEET_MATERIAL_AMOUNT={SHEET_MATERIAL_AMOUNT}
      />
      <PrintButton
        design={design}
        print={print}
        quantity={10}
        available={available}
        SHEET_MATERIAL_AMOUNT={SHEET_MATERIAL_AMOUNT}
      />
      <CustomPrint design={design} available={available} print={print} />
    </div>
  );
};
