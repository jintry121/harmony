import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREF_NAME: string = 'heartbox_store';
/** 累计发送消息数（沿用旧键名，升级不清零） */
const KEY_COUNT: string = 'bond_exp';

export interface BondStage {
  level: number;
  title: string;
  need: number;
  desc: string;
}

/**
 * 6 级羁绊：纯文字成长，随聊天自动升级，无付费、无解锁、无素材。
 * need = 进入该等级所需的累计发送消息数。
 */
export const BOND_STAGES: BondStage[] = [
  { level: 1, title: '初识', need: 0, desc: '刚刚相遇，我们慢慢认识吧' },
  { level: 2, title: '熟络', need: 5, desc: '已经熟悉起来啦，愿意和我说更多心事' },
  { level: 3, title: '靠近', need: 15, desc: '越来越信任，你可以放心倾诉' },
  { level: 4, title: '交心', need: 30, desc: '我们已经足够亲近，可以聊一些私密、柔软的话题' },
  { level: 5, title: '相伴', need: 60, desc: '长久陪伴，习惯彼此的存在' },
  { level: 6, title: '同行', need: 100, desc: '长久同行，稳定的情绪陪伴' }
];

export class BondStore {
  /** 累计发送消息数 */
  static count: number = 0;

  static load(ctx: common.UIAbilityContext): number {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      BondStore.count = store.getSync(KEY_COUNT, 0) as number;
    } catch (err) {
      console.error(`[HeartBox] bond load failed: ${JSON.stringify(err)}`);
      BondStore.count = 0;
    }
    return BondStore.count;
  }

  /** 每发送一条消息 +1，并持久化 */
  static addExp(ctx: common.UIAbilityContext, delta: number): number {
    BondStore.count = BondStore.count + delta;
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_COUNT, BondStore.count);
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] bond save failed: ${JSON.stringify(err)}`);
    }
    return BondStore.count;
  }

  static levelOf(count: number): number {
    let lv: number = 1;
    for (let i = 0; i < BOND_STAGES.length; i++) {
      if (count >= BOND_STAGES[i].need) {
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

  /** Lv4 起进入「交心」语气：更温柔、适合倾诉 */
  static isGentle(level: number): boolean {
    return level >= 4;
  }
}
