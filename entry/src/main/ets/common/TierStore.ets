import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREF_NAME: string = 'heartbox_store';
const KEY_TIER: string = 'tier_id';

/** 充值档位定义：免费 / 进阶 / 创作 */
export interface TierInfo {
  id: number;
  name: string;
  price: string;
  desc: string;
  maxTemplates: number; // 可用线稿模板数量（不含空白画布）
  maxAvatars: number;   // 可保存手绘形象数量
}

export const TIERS: TierInfo[] = [
  {
    id: 0, name: '免费档', price: '¥0',
    desc: '模板①可爱萌系少女、模板②清冷风少年 · 最多 3 张手绘',
    maxTemplates: 2, maxAvatars: 3
  },
  {
    id: 1, name: '进阶档', price: '¥12',
    desc: '解锁模板③元气阳光男孩、模板④温柔御姐 · 最多 10 张手绘',
    maxTemplates: 4, maxAvatars: 10
  },
  {
    id: 2, name: '创作档', price: '¥28',
    desc: '全部 4 套线稿 · 最多 50 张手绘',
    maxTemplates: 4, maxAvatars: 50
  }
];

/**
 * 档位状态：保存在本地 Preferences，真实支付未接入。
 * 接入支付时把 setTier 改成支付成功回调即可。
 */
export class TierStore {
  static current: number = 0;

  static load(ctx: common.UIAbilityContext): number {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      TierStore.current = store.getSync(KEY_TIER, 0) as number;
    } catch (err) {
      console.error(`[HeartBox] tier load failed: ${JSON.stringify(err)}`);
      TierStore.current = 0;
    }
    return TierStore.current;
  }

  static tier(): TierInfo {
    for (let i = 0; i < TIERS.length; i++) {
      if (TIERS[i].id === TierStore.current) {
        return TIERS[i];
      }
    }
    return TIERS[0];
  }

  static setTier(ctx: common.UIAbilityContext, id: number): void {
    TierStore.current = id;
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_TIER, id);
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] tier save failed: ${JSON.stringify(err)}`);
    }
  }

  static maxTemplates(): number {
    return TierStore.tier().maxTemplates;
  }

  static maxAvatars(): number {
    return TierStore.tier().maxAvatars;
  }

  static tierName(): string {
    return TierStore.tier().name;
  }
}
