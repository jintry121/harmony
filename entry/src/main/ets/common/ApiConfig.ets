import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

const PREF_NAME: string = 'heartbox_store';
const KEY_API: string = 'deepseek_api_key';

/**
 * 密钥管理器：只使用应用私有存储（Preferences）。
 * - 不在源码硬编码
 * - 不读 rawfile（避免打包进 HAP 被解包）
 * - 用户首次使用时在「API 设置页」自行粘贴保存
 */
export class ApiConfig {
  private static cached: string = '';
  private static loaded: boolean = false;

  /** 当前内存中的密钥（可能是空串） */
  static key(): string {
    return ApiConfig.cached;
  }

  /** 是否已配置可用密钥 */
  static ready(): boolean {
    const k: string = ApiConfig.cached;
    return k.length > 20 && k.indexOf('sk-') === 0;
  }

  /** 从 Preferences 读取 */
  static load(ctx: common.UIAbilityContext): string {
    if (ApiConfig.loaded) {
      return ApiConfig.cached;
    }
    ApiConfig.loaded = true;
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const saved: string = store.getSync(KEY_API, '') as string;
      ApiConfig.cached = ApiConfig.normalize(saved);
    } catch (err) {
      console.error(`[HeartBox] api key load failed: ${JSON.stringify(err)}`);
      ApiConfig.cached = '';
    }
    return ApiConfig.cached;
  }

  /** 保存到 Preferences，成功返回 true */
  static save(ctx: common.UIAbilityContext, rawKey: string): boolean {
    const key: string = ApiConfig.normalize(rawKey);
    if (!ApiConfig.isValid(key)) {
      return false;
    }
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_API, key);
      store.flush();
      ApiConfig.cached = key;
      ApiConfig.loaded = true;
      return true;
    } catch (err) {
      console.error(`[HeartBox] api key save failed: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /** 清除已保存的密钥 */
  static clear(ctx: common.UIAbilityContext): void {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.deleteSync(KEY_API);
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] api key clear failed: ${JSON.stringify(err)}`);
    }
    ApiConfig.cached = '';
    ApiConfig.loaded = true;
  }

  /** 打码展示，例如 sk-e3a...705f */
  static masked(): string {
    const k: string = ApiConfig.cached;
    if (k.length <= 12) {
      return '';
    }
    return `${k.substring(0, 6)}...${k.substring(k.length - 4)}`;
  }

  private static normalize(raw: string): string {
    return raw === undefined || raw === null ? '' : raw.trim();
  }

  private static isValid(key: string): boolean {
    return key.length > 20 && key.indexOf('sk-') === 0;
  }
}
