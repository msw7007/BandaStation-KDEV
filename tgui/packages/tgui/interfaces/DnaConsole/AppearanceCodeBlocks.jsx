const identityGroups = {
  'Лицо и тело': {
    gender: 'Пол',
    skin_tone: 'Тон кожи',
    height: 'Рост',
    left_eye_color: 'Цвет левого глаза',
    right_eye_color: 'Цвет правого глаза',
  },
  'Волосы': {
    hair_style: 'Причёска',
    hair_color: 'Цвет волос',
    hair_gradient: 'Рисунок окрашивания',
    hair_gradient_color: 'Цвет окрашивания',
  },
  'Борода и усы': {
    facial_style: 'Форма бороды и усов',
    facial_color: 'Цвет бороды и усов',
    facial_gradient: 'Рисунок окрашивания',
    facial_gradient_color: 'Цвет окрашивания',
  },
};

const featureGroups = {
  'Окраска, уши и хвосты': {
    mutant_color: 'Основная окраска',
    ethereal_color: 'Цвет эфирного свечения',
    ears: 'Форма ушей',
    tail: 'Кошачий хвост',
    tail_fish: 'Рыбий хвост',
  },
  'Унатхи': {
    tail_lizard: 'Форма хвоста',
    snout: 'Форма морды',
    lizard_marking: 'Рисунок чешуи',
    horn: 'Рога',
    frill: 'Гребни',
    spine: 'Шипы на спине',
  },
  'Мотыльки': {
    moth_wing: 'Форма крыльев',
    moth_antenna: 'Форма усиков',
    moth_marking: 'Рисунок тела',
  },
  'Растительные и грибные виды': {
    mush_cap: 'Грибная шляпка',
    pod_hair: 'Форма растительной причёски',
  },
  'Вульпканины': {
    vulpkanin_head_markings: 'Рисунок на голове',
    vulpkanin_head_markings_color: 'Цвет рисунка на голове',
    vulpkanin_chest_markings: 'Рисунок на груди',
    vulpkanin_limb_markings: 'Рисунок на конечностях',
    vulpkanin_body_markings_color: 'Цвет рисунка на теле',
    vulpkanin_tail: 'Форма хвоста',
    vulpkanin_tail_markings: 'Рисунок на хвосте',
    vulpkanin_tail_markings_color: 'Цвет рисунка на хвосте',
    vulpkanin_facial_hair: 'Шерсть на морде',
    vulpkanin_facial_hair_color: 'Цвет шерсти на морде',
  },
  'Таяраны': {
    tajaran_head_markings: 'Рисунок на голове',
    tajaran_head_markings_color: 'Цвет рисунка на голове',
    tajaran_chest_markings: 'Рисунок на груди',
    tajaran_limb_markings: 'Рисунок на конечностях',
    tajaran_body_markings_color: 'Цвет рисунка на теле',
    tajaran_tail: 'Форма хвоста',
    tajaran_tail_markings: 'Рисунок на хвосте',
    tajaran_tail_markings_color: 'Цвет рисунка на хвосте',
    tajaran_facial_hair: 'Шерсть на морде',
    tajaran_facial_hair_color: 'Цвет шерсти на морде',
  },
  'Скреллы': {
    skrell_head_tentacle: 'Форма головных щупалец',
    skrell_tentacle_ornament: 'Украшения щупалец',
    skrell_cloth_wrap: 'Вид повязки щупалец',
    skrell_cloth_wrap_toggle: 'Наличие повязки',
    skrell_cloth_wrap_color: 'Цвет повязки',
  },
};

export const AppearanceCodeBlocks = ({ code, layout, type, renderSymbol }) => {
  const blocks = new Map(layout.map((block) => [block.id, block]));
  const labels = type === 'uf' ? featureGroups : identityGroups;
  const groups = Object.entries(labels).map(([title, entries]) => ({
    title,
    blocks: Object.entries(entries).flatMap(([id, label]) => {
      const block = blocks.get(id);
      blocks.delete(id);
      return block ? [{ ...block, label }] : [];
    }),
  }));
  if (blocks.size) {
    groups.push({
      title: 'Другие признаки',
      blocks: [...blocks.values()].map((block) => ({
        ...block,
        label: block.id.replaceAll('_', ' '),
      })),
    });
  }

  return groups
    .filter((group) => group.blocks.length)
    .map(({ title, blocks }) => (
      <div key={title} className="DnaConsole__codeGroup">
        <div className="DnaConsole__codeGroupTitle">{title}</div>
        <div className="DnaConsole__codeGrid">
          {blocks.map(({ id, label, start, length }) => (
            <div
              key={id}
              role="group"
              aria-label={label}
              className="DnaConsole__codeBlock"
            >
              <div className="DnaConsole__codeLabel">{label}</div>
              <div className="DnaConsole__codeDigits">
                {Array.from(
                  code.slice(start - 1, start - 1 + length),
                  (_, offset) => renderSymbol(start - 1 + offset, label),
                )}
              </div>
            </div>
          ))}
        </div>
      </div>
    ));
};
