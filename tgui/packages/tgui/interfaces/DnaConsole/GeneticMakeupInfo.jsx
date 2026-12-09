import { LabeledList, Section } from 'tgui-core/components';

export const GeneticMakeupInfo = (props) => {
  const makeup = props.makeup ?? {};

  return (
    <Section title="Данные ДНК">
      <LabeledList>
        <LabeledList.Item label="Имя">
          {makeup.name || '—'}
        </LabeledList.Item>
        <LabeledList.Item label="Группа крови">
          {makeup.blood_type || '—'}
        </LabeledList.Item>
        <LabeledList.Item label="Генетическая подпись">
          {makeup.UE || '—'}
        </LabeledList.Item>
        <LabeledList.Item label="Код внешности">
          {makeup.UI || '—'}
        </LabeledList.Item>
        <LabeledList.Item label="Видовые признаки">
          {makeup.UF || '—'}
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};
