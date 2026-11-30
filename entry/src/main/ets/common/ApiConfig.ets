import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';

/**
 * 密钥来源：项目内私有配置文件（已在 .gitignore 中，不会提交到仓库）
 *   entry/src/main/resources/rawfile/deepseek.config.json
 * 格式：{ "apiKey": "sk-xxxxxxxx" }
 *
 * 该文件缺失、内容损坏或 key 无效时，ApiConfig.ready() 返回 false，
 * 业务层自动降级为本地预设回复，不弹任何提示。
 */
const CONFIG_FILE: string = 'deepseek.config.json';

interface ConfigShape {
  apiKey: string;
}

export class ApiConfig {
  private static cached: string = '';
  private static loaded: boolean = false;

  /** 当前可用密钥（空串表示未配置/无效） */
  static key(): string {
    return ApiConfig.cached;
  }

  /** 是否具备联网条件 */
  static ready(): boolean {
    const k: string = ApiConfig.cached;
    return k.length > 20 && k.indexOf('sk-') === 0;
  }

  /** 读取配置文件；失败静默降级 */
  static async load(ctx: common.UIAbilityContext): Promise<string> {
    if (ApiConfig.loaded) {
      return ApiConfig.cached;
    }
    ApiConfig.loaded = true;
    try {
      const raw: Uint8Array = await ctx.resourceManager.getRawFileContent(CONFIG_FILE);
      const text: string = util.TextDecoder.create('utf-8').decodeToString(raw);
      const cfg: ConfigShape = JSON.parse(text) as ConfigShape;
      const k: string = cfg.apiKey.trim();
      ApiConfig.cached = (k.length > 20 && k.indexOf('sk-') === 0) ? k : '';
    } catch (err) {
      // 文件不存在或格式错误：静默降级，不提示用户
      ApiConfig.cached = '';
    }
    return ApiConfig.cached;
  }
}
