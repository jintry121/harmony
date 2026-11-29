import { media } from '@kit.MediaKit';
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';

const PREF_NAME: string = 'heartbox_store';
const KEY_MUTED: string = 'audio_muted';
const AUDIO_DIR: string = 'audio';

/**
 * 音频总线：点击音效 / 循环 BGM / 全局静音。
 * 资源约定（文件后续手动放入，缺失时静默跳过，不会崩溃）：
 *   entry/src/main/resources/rawfile/audio/tap.wav
 *   entry/src/main/resources/rawfile/audio/bloom.wav
 *   entry/src/main/resources/rawfile/audio/bgm.wav
 */
export class AudioBus {
  private static bgmPlayer: media.AVPlayer | null = null;
  private static bgmTried: boolean = false;
  private static muted: boolean = false;
  private static inited: boolean = false;

  static init(ctx: common.UIAbilityContext): void {
    if (AudioBus.inited) {
      return;
    }
    AudioBus.inited = true;
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const saved: boolean = store.getSync(KEY_MUTED, false) as boolean;
      AudioBus.muted = saved;
      AppStorage.setOrCreate<boolean>('audioMuted', saved);
    } catch (err) {
      console.error(`[HeartBox] audio pref read failed: ${JSON.stringify(err)}`);
    }
    if (!AudioBus.muted) {
      AudioBus.startBgm(ctx);
    }
  }

  static isMuted(): boolean {
    return AudioBus.muted;
  }

  static setMuted(ctx: common.UIAbilityContext, muted: boolean): void {
    AudioBus.muted = muted;
    AppStorage.setOrCreate<boolean>('audioMuted', muted);
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_MUTED, muted);
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] audio pref write failed: ${JSON.stringify(err)}`);
    }
    if (muted) {
      AudioBus.stopBgm();
    } else {
      AudioBus.startBgm(ctx);
    }
  }

  static playSfx(ctx: common.UIAbilityContext, name: string): void {
    if (AudioBus.muted) {
      return;
    }
    AudioBus.runSfx(ctx, `${AUDIO_DIR}/${name}.wav`).catch((err: Error) => {
      console.error(`[HeartBox] sfx ${name} skipped: ${err.message}`);
    });
  }

  /**
   * 兼容 prepare()/play() 的两种实现：
   * - 新版返回 Promise，需要挂 catch 防止未处理拒绝；
   * - 旧版返回 void，此时 result 为 undefined，直接跳过。
   */
  private static guard(result: Object | undefined, tag: string): void {
    if (result === undefined || result === null) {
      return;
    }
    try {
      const p: Promise<void> = result as Promise<void>;
      if (typeof p.then === 'function') {
        p.then(() => {
        }).catch((err: BusinessError) => {
          console.error(`[HeartBox] ${tag} failed: ${err.message}`);
        });
      }
    } catch (err) {
      console.error(`[HeartBox] ${tag} guard error: ${JSON.stringify(err)}`);
    }
  }

  private static async runSfx(ctx: common.UIAbilityContext, path: string): Promise<void> {
    let player: media.AVPlayer | null = null;
    try {
      const fd = await ctx.resourceManager.getRawFd(path);
      player = await media.createAVPlayer();
      const p: media.AVPlayer = player;
      // 用 string 承接状态值：AVPlayerState 是字符串联合类型，
      // 不同 SDK 版本对其别名导出不一致，用 string 可稳定比较且不会类型不匹配
      p.on('stateChange', (state: string) => {
        if (state === 'initialized') {
          AudioBus.guard(p.prepare(), 'sfx prepare');
        } else if (state === 'prepared') {
          AudioBus.guard(p.play(), 'sfx play');
        } else if (state === 'completed') {
          p.release();
          ctx.resourceManager.closeRawFd(path).catch(() => {
          });
        }
      });
      p.on('error', (err: BusinessError) => {
        console.error(`[HeartBox] sfx error: ${err.message}`);
        p.release();
        ctx.resourceManager.closeRawFd(path).catch(() => {
        });
      });
      p.fdSrc = { fd: fd.fd, offset: fd.offset, length: fd.length };
    } catch (err) {
      if (player !== null) {
        player.release();
      }
      console.error(`[HeartBox] sfx open failed: ${JSON.stringify(err)}`);
      throw new Error('sfx playback failed');
    }
  }

  static startBgm(ctx: common.UIAbilityContext): void {
    if (AudioBus.bgmPlayer !== null || AudioBus.bgmTried) {
      return;
    }
    AudioBus.bgmTried = true;
    AudioBus.runBgm(ctx).catch((err: Error) => {
      console.error(`[HeartBox] bgm skipped: ${err.message}`);
    });
  }

  private static async runBgm(ctx: common.UIAbilityContext): Promise<void> {
    const path: string = `${AUDIO_DIR}/bgm.wav`;
    const fd = await ctx.resourceManager.getRawFd(path);
    const player: media.AVPlayer = await media.createAVPlayer();
    AudioBus.bgmPlayer = player;
    player.on('stateChange', (state: string) => {
      if (state === 'initialized') {
        AudioBus.guard(player.prepare(), 'bgm prepare');
      } else if (state === 'prepared') {
        player.loop = true;
        player.setVolume(0.15);
        AudioBus.guard(player.play(), 'bgm play');
      }
    });
    player.on('error', (err: BusinessError) => {
      console.error(`[HeartBox] bgm error: ${err.message}`);
      AudioBus.stopBgm();
      AudioBus.bgmTried = false;
    });
    player.fdSrc = { fd: fd.fd, offset: fd.offset, length: fd.length };
  }

  static stopBgm(): void {
    const p: media.AVPlayer | null = AudioBus.bgmPlayer;
    AudioBus.bgmPlayer = null;
    if (p === null) {
      return;
    }
    try {
      p.stop();
    } catch (err) {
      console.error(`[HeartBox] bgm stop failed: ${JSON.stringify(err)}`);
    }
    p.release();
  }

  static releaseAll(): void {
    AudioBus.stopBgm();
  }
}