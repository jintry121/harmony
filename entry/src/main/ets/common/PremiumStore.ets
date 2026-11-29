import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREF_NAME: string = 'heartbox_store';
const KEY_UNLOCKED: string = 'premium_unlocked';

export interface PremiumItem {
  id: string;
  name: string;
  desc: string;
  price: string;
  tag: string;
}

/** 阶梯增值内容：基础陪伴永久免费，这些只是「想更近一点」的加购项 */
export const PREMIUM_ITEMS: PremiumItem[] = [
  { id: 'persona_moon', name: '专属人设「月光」', desc: '只在夜里出现的温柔声音', price: '¥12', tag: '人气' },
  { id: 'theme_star', name: '限定主题「星河」', desc: '深空渐变与星光粒子', price: '¥18', tag: '限定' },
  { id: 'report_deep', name: '深度情绪复盘', desc: '一周情绪画像与相处建议', price: '¥6', tag: '月度' }
];

/**
 * 本地解锁状态：演示版本不接真实支付，只记录「已解锁」用于打通链路。
 * 真实接入时把 unlock() 换成支付成功回调即可。
 */
export class PremiumStore {
  static unlocked: string[] = [];

  static load(ctx: common.UIAbilityContext): string[] {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const raw: string = store.getSync(KEY_UNLOCKED, '[]') as string;
      PremiumStore.unlocked = JSON.parse(raw) as string[];
    } catch (err) {
      console.error(`[HeartBox] premium load failed: ${JSON.stringify(err)}`);
      PremiumStore.unlocked = [];
    }
    return PremiumStore.unlocked;
  }

  static isUnlocked(id: string): boolean {
    return PremiumStore.unlocked.indexOf(id) >= 0;
  }

  static unlock(ctx: common.UIAbilityContext, id: string): void {
    if (PremiumStore.isUnlocked(id)) {
      return;
    }
    PremiumStore.unlocked = PremiumStore.unlocked.concat([id]);
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_UNLOCKED, JSON.stringify(PremiumStore.unlocked));
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] premium save failed: ${JSON.stringify(err)}`);
    }
  }
}
