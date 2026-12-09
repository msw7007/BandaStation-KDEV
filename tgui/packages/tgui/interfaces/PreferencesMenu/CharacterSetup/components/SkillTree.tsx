import { Button } from 'tgui-core/components';

import type {
  CharacterSetupAttribute,
  CharacterSetupRuntimePerk,
  CharacterSetupRuntimeSkill,
  CharacterSetupSkill,
} from '../../types';
import { PerkNode } from './PerkNode';

type SkillTreeProps = {
  skills: CharacterSetupSkill[];
  runtimeSkills?: Record<string, CharacterSetupRuntimeSkill>;
  attributes?: Record<string, CharacterSetupAttribute>;
  attributeId?: string;
  attributeEditLocation?: string;
  className?: string;
  compact?: boolean;
  allowRefund?: boolean;
  onAdjustPerk?: (skillId: string, perkIndex: number, delta: number) => void;
  onAdjustSkillLevel?: (skillId: string, delta: number) => void;
};

function getRuntimePerk(
  runtime: CharacterSetupRuntimeSkill | undefined,
  perkIndex: number,
): CharacterSetupRuntimePerk {
  const rawPerk = runtime?.perks?.[String(perkIndex)];
  if (typeof rawPerk === 'number') {
    return {
      rank: rawPerk,
      can_increase: !!runtime?.editable,
      can_decrease: rawPerk > 0 && !!runtime?.editable,
    };
  }
  return {
    rank: rawPerk?.rank || 0,
    can_increase: !!rawPerk?.can_increase,
    can_decrease: !!rawPerk?.can_decrease,
  };
}

export function SkillTree(props: SkillTreeProps) {
  const {
    attributeId,
    allowRefund = true,
    attributeEditLocation = 'в «Биометрии»',
    attributes,
    className,
    compact,
    onAdjustPerk,
    onAdjustSkillLevel,
    runtimeSkills,
    skills,
  } = props;
  const shownSkills = attributeId
    ? skills.filter((skill) => skill.attribute_id === attributeId)
    : skills;

  return (
    <div
      className={['SkillTree', compact ? 'compact' : '', className || '']
        .filter(Boolean)
        .join(' ')}
    >
      {shownSkills.map((skill) => {
        const runtime = runtimeSkills?.[skill.id];
        const attributeName = attributes?.[skill.attribute_id]?.name;
        const attributeLimit = runtime?.reached_attribute_limit;
        const attributeLimitReason =
          attributeLimit != null && attributeName
            ? `Достигнут лимит характеристики «${attributeName}» (${attributeLimit}). Чтобы вложить больше очков, поднимите её ${attributeEditLocation}.`
            : undefined;
        const disabledReason = attributeLimitReason || runtime?.disabled_reason;
        const isWeaponSkill = skill.kind === 'weapon';
        const convertedExperience = runtime?.converted_experience || 0;
        const pendingExperience = runtime?.pending_experience || 0;
        const experienceGoal = runtime?.experience_goal || 100;
        const totalExperience = convertedExperience + pendingExperience;
        const experienceProgress = Math.min(
          100,
          Math.round((totalExperience / Math.max(experienceGoal, 1)) * 100),
        );
        const skillLevel = runtime?.level || 0;
        const weaponDamageBonus = Math.round(
          (skill.weapon_damage_bonus_per_level || 0) * skillLevel * 100,
        );
        const weaponCooldownBonus = Math.round(
          (skill.weapon_cooldown_reduction_per_level || 0) * skillLevel * 100,
        );
        const branchTooltip = isWeaponSkill
          ? [
              disabledReason,
              `Суммарный бонус: +${weaponDamageBonus}% урона, -${weaponCooldownBonus}% отката.`,
            ]
              .filter(Boolean)
              .join('\n')
          : disabledReason;
        return (
          <div
            key={skill.id}
            className="SkillTree__branch"
            title={branchTooltip}
          >
            <header>
              <b>{skill.name}</b>
              {!isWeaponSkill && (
                <span>
                  {skillLevel}/{skill.max_character_level}
                </span>
              )}
            </header>
            <div className="SkillTree__xp">
              <div className="SkillTree__xpTrack">
                <span style={{ width: `${experienceProgress}%` }} />
              </div>
              <small>
                XP {Math.round(totalExperience)}/{experienceGoal}
              </small>
            </div>
            {skill.perks.length ? (
              <div className="SkillTree__perks">
                {skill.perks.map((perk) => {
                  const runtimePerk = getRuntimePerk(runtime, perk.index);
                  const rank = runtimePerk.rank;
                  const locked =
                    !runtimePerk.can_increase && !runtimePerk.can_decrease;
                  const disabled = !runtime?.editable || !onAdjustPerk;
                  return (
                    <PerkNode
                      key={perk.index}
                      disabled={disabled}
                        disabledReason={
                          runtimePerk.can_increase ? undefined : disabledReason
                        }
                      locked={locked}
                      name={perk.name}
                      description={perk.description}
                      rankDescriptions={perk.rank_descriptions}
                      maxRank={perk.max_rank}
                      rank={rank}
                      skillKind={skill.kind}
                      onClick={() => {
                        if (runtimePerk.can_increase) {
                          onAdjustPerk?.(skill.id, perk.index, 1);
                        }
                      }}
                      onContextMenu={(event) => {
                        event.preventDefault();
                        if (runtimePerk.can_decrease) {
                          onAdjustPerk?.(skill.id, perk.index, -1);
                        }
                      }}
                    />
                  );
                })}
              </div>
            ) : isWeaponSkill ? (
              <div className="SkillTree__weapon">
                <div className="SkillTree__weaponTrack">
                  <span
                    style={{
                      width: `${Math.round(
                        (skillLevel / Math.max(skill.max_character_level, 1)) *
                          100,
                      )}%`,
                    }}
                  />
                </div>
                <b className="SkillTree__weaponLevel">
                  {allowRefund && (
                    <Button
                      icon="minus"
                      disabled={
                        !runtime?.editable ||
                        !onAdjustSkillLevel ||
                        !runtime?.can_decrease ||
                        skillLevel <= 0
                      }
                      onClick={() => onAdjustSkillLevel?.(skill.id, -1)}
                    />
                  )}
                  <span>
                    {skillLevel}/{skill.max_character_level}
                  </span>
                  <Button
                    icon="plus"
                    disabled={
                      !runtime?.editable ||
                      !onAdjustSkillLevel ||
                      !runtime?.can_increase ||
                      skillLevel >= skill.max_character_level
                    }
                    onClick={() => onAdjustSkillLevel?.(skill.id, 1)}
                  />
                </b>
              </div>
            ) : (
              <div className="SkillTree__missing">
                <span>Нет описанных перков</span>
                <small>TODO: заполнить perk_definitions для {skill.id}</small>
              </div>
            )}
          </div>
        );
      })}
    </div>
  );
}
