import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREF_NAME: string = 'heartbox_store';
const KEY_EXP: string = 'bond_exp';

export interface BondStage {
  level: number;
  title: string;
  need: number;
  reward: string;
  premium: boolean;
}

/** 只做「越聊越熟」的正向成长，没有任何掉级、消失、饥饿设定 */
export const BOND_STAGES: BondStage[] = [
  { level: 1, title: '初识', need: 0, reward: '基础形象「小猫」', premium: false },
  { level: 2, title: '熟络', need: 5, reward: '音效「轻声铃」', premium: false },
  { level: 3, title: '默契', need: 15, reward: '形象「小狐狸」', premium: false },
  { level: 4, title: '知己', need: 30, reward: '专属对话「深夜话题」', premium: false },
  { level: 5, title: '羁绊', need: 50, reward: '限定形象「星光猫」', premium: true },
  { level: 6, title: '同行', need: 80, reward: '限定音效「星河」', premium: true }
];

export class BondStore {
  static exp: number = 0;

  /** 从 Preferences 读取累计经验 */
  static load(ctx: common.UIAbilityContext): number {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      BondStore.exp = store.getSync(KEY_EXP, 0) as number;
    } catch (err) {
      console.error(`[HeartBox] bond load failed: ${JSON.stringify(err)}`);
    }
    return BondStore.exp;
  }

  /** 增加经验并落盘，返回最新累计值 */
  static addExp(ctx: common.UIAbilityContext, delta: number): number {
    BondStore.exp = BondStore.exp + delta;
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_EXP, BondStore.exp);
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] bond save failed: ${JSON.stringify(err)}`);
    }
    return BondStore.exp;
  }

  static levelOf(exp: number): number {
    let lv: number = 1;
    for (let i = 0; i < BOND_STAGES.length; i++) {
      if (exp >= BOND_STAGES[i].need) {
        lv = BOND_STAGES[i].level;
      }
    }
    return lv;
  }

  static stageOf(level: number): BondStage {
    for (let i = 0; i < BOND_STAGES.length; i++) {
      if (BOND_STAGES[i].level === level) {
        return BOND_STAGES[i];
      }
    }
    return BOND_STAGES[0];
  }

  /** 下一级所需经验，满级返回当前门槛 */
  static nextNeed(level: number): number {
    for (let i = 0; i < BOND_STAGES.length; i++) {
      if (BOND_STAGES[i].level === level + 1) {
        return BOND_STAGES[i].need;
      }
    }
    return BOND_STAGES[BOND_STAGES.length - 1].need;
  }

  /** 当前等级内的完成度 0~1 */
  static progress(exp: number): number {
    const lv: number = BondStore.levelOf(exp);
    const cur: number = BondStore.stageOf(lv).need;
    const next: number = BondStore.nextNeed(lv);
    if (next <= cur) {
      return 1;
    }
    return (exp - cur) / (next - cur);
  }
}
