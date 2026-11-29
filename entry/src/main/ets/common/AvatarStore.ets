import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';

const PREF_NAME: string = 'heartbox_store';
const KEY_DRAWN: string = 'drawn_avatars';
const KEY_BIND: string = 'session_avatar_id';

/** 形象来源：preset = 系统预设，draw = 用户手绘 */
export interface AvatarItem {
  id: string;
  kind: string;
  name: string;
  path: string;   // 手绘形象为沙箱绝对路径，预设为空
  emoji: string;  // 无图资源时的兜底展示
  res: string;    // 预设形象的 rawfile 相对路径，手绘为空
}

/** 系统预设：4 张吉卜力风格头像（rawfile/avatar_parts 下） */
export const PRESET_AVATARS: AvatarItem[] = [
  {
    id: 'preset_ghibli_1', kind: 'preset', name: '温柔少女', path: '', emoji: '🌼',
    res: 'avatar_parts/free_ghibli_1.png'
  },
  {
    id: 'preset_ghibli_2', kind: 'preset', name: '清爽少年', path: '', emoji: '☁️',
    res: 'avatar_parts/free_ghibli_2.png'
  },
  {
    id: 'preset_ghibli_3', kind: 'preset', name: '夕阳少女', path: '', emoji: '🌇',
    res: 'avatar_parts/premium_ghibli_1.png'
  },
  {
    id: 'preset_ghibli_4', kind: 'preset', name: '雨后少年', path: '', emoji: '🌧️',
    res: 'avatar_parts/premium_ghibli_2.png'
  }
];

/**
 * 形象仓库：
 * - 预设形象是常量；
 * - 手绘形象保存在沙箱，元数据存 Preferences；
 * - 会话绑定只记 id，图片文件被删时自动回退到默认预设。
 */
export class AvatarStore {
  static drawn: AvatarItem[] = [];

  static loadDrawn(ctx: common.UIAbilityContext): AvatarItem[] {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const raw: string = store.getSync(KEY_DRAWN, '[]') as string;
      AvatarStore.drawn = JSON.parse(raw) as AvatarItem[];
    } catch (err) {
      console.error(`[HeartBox] avatar load failed: ${JSON.stringify(err)}`);
      AvatarStore.drawn = [];
    }
    return AvatarStore.drawn;
  }

  static all(ctx: common.UIAbilityContext): AvatarItem[] {
    const list: AvatarItem[] = [];
    for (let i = 0; i < PRESET_AVATARS.length; i++) {
      list.push(PRESET_AVATARS[i]);
    }
    const drawn: AvatarItem[] = AvatarStore.loadDrawn(ctx);
    for (let i = 0; i < drawn.length; i++) {
      list.push(drawn[i]);
    }
    return list;
  }

  /** 新增手绘形象，数量上限由调用方按档位校验 */
  static addDrawn(ctx: common.UIAbilityContext, item: AvatarItem): void {
    const list: AvatarItem[] = AvatarStore.loadDrawn(ctx);
    list.push(item);
    AvatarStore.drawn = list;
    AvatarStore.saveDrawn(ctx);
  }

  static removeDrawn(ctx: common.UIAbilityContext, id: string): void {
    const list: AvatarItem[] = AvatarStore.loadDrawn(ctx);
    const next: AvatarItem[] = [];
    for (let i = 0; i < list.length; i++) {
      if (list[i].id !== id) {
        next.push(list[i]);
      }
    }
    AvatarStore.drawn = next;
    AvatarStore.saveDrawn(ctx);
  }

  private static saveDrawn(ctx: common.UIAbilityContext): void {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_DRAWN, JSON.stringify(AvatarStore.drawn));
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] avatar save failed: ${JSON.stringify(err)}`);
    }
  }

  /** 绑定到当前会话 */
  static bind(ctx: common.UIAbilityContext, id: string): void {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_BIND, id);
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] avatar bind failed: ${JSON.stringify(err)}`);
    }
  }

  static bindingId(ctx: common.UIAbilityContext): string {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      return store.getSync(KEY_BIND, '') as string;
    } catch (err) {
      console.error(`[HeartBox] avatar bind read failed: ${JSON.stringify(err)}`);
      return '';
    }
  }

  static fileExists(path: string): boolean {
    if (path.length === 0) {
      return false;
    }
    try {
      return fileIo.accessSync(path);
    } catch (err) {
      return false;
    }
  }

  static defaultPreset(): AvatarItem {
    return PRESET_AVATARS[0];
  }

  /**
   * 解析当前会话形象：
   * 未绑定 → 默认预设；绑定的是手绘但文件被删 → 回退并改写绑定。
   */
  static resolve(ctx: common.UIAbilityContext): AvatarItem {
    const id: string = AvatarStore.bindingId(ctx);
    if (id.length === 0) {
      return AvatarStore.defaultPreset();
    }
    const list: AvatarItem[] = AvatarStore.all(ctx);
    for (let i = 0; i < list.length; i++) {
      if (list[i].id !== id) {
        continue;
      }
      const item: AvatarItem = list[i];
      if (item.kind === 'draw' && !AvatarStore.fileExists(item.path)) {
        AvatarStore.bind(ctx, AvatarStore.defaultPreset().id);
        return AvatarStore.defaultPreset();
      }
      return item;
    }
    return AvatarStore.defaultPreset();
  }
}
