import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { textToSpeech } from '@kit.CoreSpeechKit';
import { display, promptAction } from '@kit.ArkUI';
import { AudioBus } from '../common/AudioBus';
import { BondStore } from '../common/BondStore';
import { ApiConfig } from '../common/ApiConfig';
import { AvatarStore, AvatarItem, PRESET_AVATARS } from '../common/AvatarStore';
import { image } from '@kit.ImageKit';

// 密钥安全：源码中不出现明文 API Key。
// 由 ApiConfig 从本地 rawfile/deepseek.local.json（已 gitignore）或 Preferences 读取；
// 未配置时 hasApiKey() 为 false，自动走本地回复，不发起网络请求。
const DEEPSEEK_URL: string = 'https://api.deepseek.com/chat/completions';
const DEEPSEEK_MODEL: string = 'deepseek-chat';

const PREF_NAME: string = 'heartbox_store';
const KEY_PROFILE: string = 'profile';

interface ChatMessage {
  role: string;
  text: string;
  hint: string;
  emotion: string;
}

interface PersonaItem {
  emoji: string;
  name: string;
  desc: string;
  identity: string;
  traits: string[];
  catchphrase: string;
  likes: string;
  custom: boolean;
}

interface ProfileData {
  nickname: string;
  age: string;
  job: string;
  hobby: string;
  mbti: string;
}

interface UserProfile {
  job: string;
  mbti: string;
  age: string;
  hobby: string;
}

interface DeepSeekMessage {
  role: string;
  content: string;
}

interface ChatPayload {
  model: string;
  messages: DeepSeekMessage[];
  stream: boolean;
}

interface DeepSeekChoice {
  message: DeepSeekMessage;
}

interface DeepSeekResponse {
  choices: DeepSeekChoice[];
}

interface HttpHeader {
  'Content-Type': string;
  'Authorization': string;
}

const DEFAULT_PERSONAS: PersonaItem[] = [
  {
    emoji: '🌸', name: '温柔知心', desc: '先抱抱你',
    identity: '你的树洞', traits: ['温柔', '治愈'], catchphrase: '我在呢，慢慢说。', likes: '', custom: false
  },
  {
    emoji: '🤖', name: '理性导师', desc: '一起想办法',
    identity: '你的军师', traits: ['理性'], catchphrase: '我们先拆解一下问题。', likes: '', custom: false
  },
  {
    emoji: '🐶', name: '搞笑搭子', desc: '陪你笑一场',
    identity: '你的冤种朋友', traits: ['中二'], catchphrase: '笑一笑，十年少！', likes: '', custom: false
  }
];

const AVATARS: string[] = ['👿', '🦄', '🐱', '🤖', '🧙‍♂️', '🧛‍♂️', '👑'];

const TRAITS: string[] = ['傲娇', '腹黑', '毒舌', '治愈', '理性', '高冷', '中二', '温柔'];

interface VoiceItem {
  name: string;
  emoji: string;
  pitch: number;
  speed: number;
}

const VOICES: VoiceItem[] = [
  { name: '少女', emoji: '🌸', pitch: 1.5, speed: 1.1 },
  { name: '正太', emoji: '🧒', pitch: 1.8, speed: 1.2 },
  { name: '御姐', emoji: '👠', pitch: 1.0, speed: 0.8 },
  { name: '大叔', emoji: '🧔', pitch: 0.6, speed: 0.7 }
];

const CLONE_PHRASES: string[] = ['紫色的狐狸吃香蕉', '太阳今天去火星出差', '猫正在教我写代码'];

const ENCOURAGE_TEXTS: string[] = [
  '今天辛苦啦，给你一朵小红花 🌺',
  '一切都会好起来的，相信自己 ✨',
  '深呼吸，没有什么过不去的 💨',
  '你真的很棒，不要否定自己 👍',
  '去吃点好吃的，犒劳一下自己吧 🍰',
  '天气很好，心情也要很好哦 ☀️',
  '如果觉得累了，就睡一觉吧 🛌',
  '别急，慢慢来，好戏都在烟火里 🎇',
  '生活明朗，万物可爱 🐱',
  '放轻松，宇宙会安排好一切的 🌌'
];

const PINYIN_KEYS: string[] = [
  'weishenme', 'zenme', 'shenme', 'mingtian', 'jintian', 'xianzai',
  'zaoshang', 'wanshang', 'gongzuo', 'pengyou', 'shuijiao', 'xiuxi',
  'haolei', 'nanguo', 'guake', 'zaoba', 'jiayou', 'xuexi', 'haishi', 'yijing',
  'hao', 'nan', 'hen', 'mang', 'xin', 'ku', 'lei', 'wo', 'ni', 'le', 'ma', 'ba', 'ne'
];

const PINYIN_VALUES: string[] = [
  '为什么', '怎么', '什么', '明天', '今天', '现在',
  '早上', '晚上', '工作', '朋友', '睡觉', '休息',
  '好累', '难过', '挂科', '早八', '加油', '学习', '还是', '已经',
  '好', '难', '很', '忙', '新', '苦', '累', '我', '你', '了', '吗', '吧', '呢'
];

const PERSONA_KEYS: string[] = [
  'bawang', 'wennuan', 'lixing', 'gaoxiao', 'lengmo', 'keai', 'danxin', 'yanxiao'
];

const PERSONA_VALUES: string[] = [
  '霸道总裁', '温柔知心', '理性导师', '搞笑搭子', '高冷学神', '可爱担当', '贴心暖宝', '毒舌损友'
];

function parsePersonaPinyin(input: string): string {
  const key: string = input.trim().toLowerCase().replace(/\s+/g, '');
  for (let i = 0; i < PERSONA_KEYS.length; i++) {
    if (PERSONA_KEYS[i] === key) {
      return PERSONA_VALUES[i];
    }
  }
  return input.trim();
}

@CustomDialog
struct EncourageDialog {
  controller?: CustomDialogController;
  @Link text: string;

  build() {
    Column() {
      Text('🎁 你的情绪盲盒')
        .fontSize(15)
        .fontColor('#6A5ACD')
        .margin({ top: 28 })

      Scroll() {
        Text(this.text)
          .fontSize(20)
          .fontColor('#2B2140')
          .fontWeight(FontWeight.Medium)
          .textAlign(TextAlign.Center)
          .lineHeight(32)
          .width('100%')
      }
      .constraintSize({ maxHeight: 220 })
      .margin({ top: 14, bottom: 22, left: 4, right: 4 })
      .scrollBar(BarState.Off)

      Button('收下鼓励')
        .width('80%')
        .height(46)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .backgroundColor('#6A5ACD')
        .borderRadius(23)
        .margin({ bottom: 24 })
        .onClick(() => {
          this.controller?.close();
        })
    }
    .width('82%')
    .backgroundColor('#F7F5FF')
    .borderRadius(28)
    .border({ width: 1, color: '#66FFFFFF' })
    .shadow({ radius: 40, color: '#59000000', offsetX: 0, offsetY: 18 })
  }
}

@CustomDialog
struct PersonaStudioDialog {
  controller?: CustomDialogController;
  @Link avatar: string;
  @Link assistantName: string;
  @Link identity: string;
  @Link traits: string[];
  @Link catchphrase: string;
  @Link likes: string;
  confirm: () => boolean = () => true;

  isTraitOn(t: string): boolean {
    return this.traits.indexOf(t) >= 0;
  }

  toggleTrait(t: string): void {
    const next: string[] = [];
    let removed: boolean = false;
    for (let i = 0; i < this.traits.length; i++) {
      if (this.traits[i] === t) {
        removed = true;
      } else {
        next.push(this.traits[i]);
      }
    }
    if (!removed) {
      next.push(t);
    }
    this.traits = next;
  }

  @Builder
  FieldTitle(t: string) {
    Text(t)
      .fontSize(12)
      .fontColor('#99FFFFFF')
      .width('100%')
      .margin({ top: 6 })
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('捏一个专属朋友')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
          Text('越细腻，TA 越像你心里那个人')
            .fontSize(11)
            .fontColor('#8CFFFFFF')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('✕')
          .fontSize(16)
          .fontColor('#99FFFFFF')
          .width(28)
          .height(28)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.controller?.close();
          })
      }
      .width('100%')
      .margin({ top: 22, bottom: 6 })

      Scroll() {
        Column({ space: 10 }) {
          this.FieldTitle('选择头像')
          Scroll() {
            Row({ space: 10 }) {
              ForEach(AVATARS, (item: string) => {
                Text(item)
                  .fontSize(20)
                  .width(44)
                  .height(44)
                  .textAlign(TextAlign.Center)
                  .borderRadius(22)
                  .backgroundColor(this.avatar === item ? '#4D6A5ACD' : '#1AFFFFFF')
                  .border({
                    width: this.avatar === item ? 2 : 1,
                    color: this.avatar === item ? '#C9B8FF' : '#33FFFFFF'
                  })
                  .onClick(() => {
                    this.avatar = item;
                  })
              }, (item: string) => item)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')

          this.FieldTitle('TA 的名字')
          TextInput({ text: this.assistantName, placeholder: '例如：小傲娇' })
            .width('100%')
            .height(44)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .placeholderColor('#66FFFFFF')
            .caretColor('#C9B8FF')
            .backgroundColor('#1AFFFFFF')
            .borderRadius(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .padding({ left: 14, right: 14 })
            .onChange((value: string) => {
              this.assistantName = value;
            })

          this.FieldTitle('身份 / 关系')
          TextInput({ text: this.identity, placeholder: '同班同学 / 虚拟管家 / 你的导师' })
            .width('100%')
            .height(44)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .placeholderColor('#66FFFFFF')
            .caretColor('#C9B8FF')
            .backgroundColor('#1AFFFFFF')
            .borderRadius(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .padding({ left: 14, right: 14 })
            .onChange((value: string) => {
              this.identity = value;
            })

          this.FieldTitle('性格特质（可多选）')
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(TRAITS, (item: string) => {
              Text(item)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.isTraitOn(item) ? '#FFFFFF' : '#CCFFFFFF')
                .padding({ left: 14, right: 14, top: 7, bottom: 7 })
                .margin({ right: 8, bottom: 8 })
                .borderRadius(15)
                .backgroundColor(this.isTraitOn(item) ? '#6A5ACD' : '#1AFFFFFF')
                .border({ width: 1, color: this.isTraitOn(item) ? '#C9B8FF' : '#33FFFFFF' })
                .onClick(() => {
                  this.toggleTrait(item);
                })
            }, (item: string) => item)
          }
          .width('100%')

          this.FieldTitle('专属口头禅')
          TextInput({ text: this.catchphrase, placeholder: '哼，才不是为了你才帮忙的呢' })
            .width('100%')
            .height(44)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .placeholderColor('#66FFFFFF')
            .caretColor('#C9B8FF')
            .backgroundColor('#1AFFFFFF')
            .borderRadius(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .padding({ left: 14, right: 14 })
            .onChange((value: string) => {
              this.catchphrase = value;
            })

          this.FieldTitle('特殊喜好 / 雷点')
          TextArea({ text: this.likes, placeholder: '喜欢甜食和猫，讨厌别人迟到' })
            .width('100%')
            .height(74)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .placeholderColor('#66FFFFFF')
            .caretColor('#C9B8FF')
            .backgroundColor('#1AFFFFFF')
            .borderRadius(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .padding(12)
            .onChange((value: string) => {
              this.likes = value;
            })
        }
        .width('100%')
        .padding({ bottom: 8 })
        .alignItems(HorizontalAlign.Start)
      }
      .constraintSize({ maxHeight: 430 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)

      Row({ space: 12 }) {
        Button('取消')
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .fontColor('#CCFFFFFF')
          .backgroundColor('#1AFFFFFF')
          .borderRadius(22)
          .border({ width: 1, color: '#33FFFFFF' })
          .onClick(() => {
            this.controller?.close();
          })

        Button('保存性格')
          .layoutWeight(1.4)
          .height(44)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor('#6A5ACD')
          .borderRadius(22)
          .shadow({ radius: 14, color: '#806A5ACD', offsetX: 0, offsetY: 4 })
          .onClick(() => {
            if (this.confirm()) {
              this.controller?.close();
            }
          })
      }
      .width('100%')
      .margin({ top: 12, bottom: 20 })
    }
    .width('92%')
    .padding({ left: 20, right: 20 })
    .backgroundColor('#F2141630')
    .borderRadius(28)
    .border({ width: 1, color: '#33FFFFFF' })
    .shadow({ radius: 40, color: '#99000000', offsetX: 0, offsetY: 20 })
    .backdropBlur(24)
  }
}

@CustomDialog
struct VoiceCloneDialog {
  controller?: CustomDialogController;
  @Link phrase: string;
  @State recording: boolean = false;

  startRecord(): void {
    if (this.recording) {
      return;
    }
    this.recording = true;
    setTimeout(() => {
      this.recording = false;
      try {
        this.getUIContext().getPromptAction().showToast({ message: '声纹比对成功，已获得声音使用授权！' });
      } catch (err) {
        console.error(`[HeartBox] clone toast failed: ${JSON.stringify(err)}`);
      }
      this.controller?.close();
    }, 3000);
  }

  build() {
    Column() {
      Text('🎙️ 声音克隆授权')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#2B2140')
        .margin({ top: 26 })

      Text('为了防止声音被滥用或诈骗，请朗读以下随机口令进行授权验证：')
        .fontSize(12)
        .lineHeight(20)
        .fontColor('#6A6A80')
        .width('100%')
        .margin({ top: 10, bottom: 14 })

      Text(this.phrase)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#6A5ACD')
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ top: 18, bottom: 18 })
        .backgroundColor('#EDEBFA')
        .borderRadius(16)
        .margin({ bottom: 20 })

      Row({ space: 12 }) {
        Button('取消')
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .fontColor('#5A5A6E')
          .backgroundColor('#EDEBFA')
          .borderRadius(22)
          .enabled(!this.recording)
          .onClick(() => {
            this.controller?.close();
          })

        Button(this.recording ? '正在录音... (3s)' : '开始录音')
          .layoutWeight(1.4)
          .height(44)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .backgroundColor(this.recording ? '#B39DDB' : '#6A5ACD')
          .borderRadius(22)
          .enabled(!this.recording)
          .onClick(() => {
            this.startRecord();
          })
      }
      .width('100%')
      .margin({ bottom: 24 })
    }
    .width('86%')
    .padding({ left: 20, right: 20 })
    .backgroundColor('#F7F5FF')
    .borderRadius(26)
    .border({ width: 1, color: '#66FFFFFF' })
    .shadow({ radius: 40, color: '#59000000', offsetX: 0, offsetY: 18 })
  }
}

/**
 * 沙箱图片：统一走 image.createImageSource → PixelMap，
 * 不使用 Image('file://...')，避免部分设备渲染空白。
 */
@Component
struct SandboxImage {
  @Prop @Watch('onPathChange') path: string = '';
  diameter: number = 34;
  onError: () => void = () => {
  };
  @State pixel: image.PixelMap | undefined = undefined;
  private started: boolean = false;

  aboutToAppear(): void {
    this.loadPixel();
  }

  onPathChange(): void {
    this.pixel = undefined;
    this.started = false;
    this.loadPixel();
  }

  async loadPixel(): Promise<void> {
    if (this.started || this.path.length === 0) {
      return;
    }
    this.started = true;
    try {
      const source: image.ImageSource = image.createImageSource(this.path);
      const pm: image.PixelMap = await source.createPixelMap();
      this.pixel = pm;
      source.release();
    } catch (err) {
      console.error(`[HeartBox] sandbox image failed: ${JSON.stringify(err)}`);
      this.onError();
    }
  }

  build() {
    if (this.pixel !== undefined) {
      Image(this.pixel)
        .width(this.diameter)
        .height(this.diameter)
        .borderRadius(this.diameter / 2)
        .objectFit(ImageFit.Cover)
        .backgroundColor('#33FFFFFF')
        .border({ width: 1, color: '#40FFFFFF' })
    } else {
      Text('🎨')
        .fontSize(this.diameter * 0.5)
        .width(this.diameter)
        .height(this.diameter)
        .textAlign(TextAlign.Center)
        .borderRadius(this.diameter / 2)
        .backgroundColor('#33FFFFFF')
        .border({ width: 1, color: '#40FFFFFF' })
    }
  }
}

@CustomDialog
struct AvatarPickerDialog {
  controller?: CustomDialogController;
  @Link presets: AvatarItem[];
  @Link drawn: AvatarItem[];
  onPick: (id: string) => void = () => {
  };

  build() {
    Column() {
      Text('选择陪伴你的形象')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#2B2140')
        .margin({ top: 24 })

      Text('这个形象会作为聊天对象的头像')
        .fontSize(11)
        .fontColor('#7A7A8C')
        .margin({ top: 6, bottom: 14 })

      Scroll() {
        Column({ space: 14 }) {
          Text('系统预设形象')
            .fontSize(12)
            .fontColor('#5A5A6E')
            .width('100%')

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(this.presets, (item: AvatarItem) => {
              Column() {
                if (item.res.length > 0) {
                  Image($rawfile(item.res))
                    .width(52)
                    .height(52)
                    .borderRadius(26)
                    .objectFit(ImageFit.Cover)
                    .backgroundColor('#EDEBFA')
                } else {
                  Text(item.emoji)
                    .fontSize(26)
                    .width(52)
                    .height(52)
                    .textAlign(TextAlign.Center)
                    .backgroundColor('#EDEBFA')
                    .borderRadius(26)
                }
                Text(item.name)
                  .fontSize(10)
                  .fontColor('#5A5A6E')
                  .margin({ top: 4 })
              }
              .width(64)
              .margin({ bottom: 10 })
              .onClick(() => {
                this.onPick(item.id);
                this.controller?.close();
              })
            }, (item: AvatarItem) => `preset_${item.id}`)
          }
          .width('100%')

          Row() {
            Text('我的手绘形象')
              .fontSize(12)
              .fontColor('#5A5A6E')
            Blank()
            Text('去画一个 ›')
              .fontSize(12)
              .fontColor('#6A5ACD')
              .onClick(() => {
                this.controller?.close();
                this.getUIContext().getRouter().pushUrl({ url: 'pages/DrawingBoard' });
              })
          }
          .width('100%')

          if (this.drawn.length === 0) {
            Text('还没有手绘形象，点右上角去画一个')
              .fontSize(11)
              .fontColor('#9A9AAF')
              .width('100%')
              .padding({ top: 16, bottom: 16 })
              .textAlign(TextAlign.Center)
              .backgroundColor('#F2F0FA')
              .borderRadius(12)
          } else {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
              ForEach(this.drawn, (item: AvatarItem) => {
                Column() {
                  SandboxImage({ path: item.path, diameter: 52 })
                  Text(item.name)
                    .fontSize(9)
                    .fontColor('#5A5A6E')
                    .margin({ top: 4 })
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width(56)
                    .textAlign(TextAlign.Center)
                }
                .width(64)
                .margin({ bottom: 10 })
                .onClick(() => {
                  this.onPick(item.id);
                  this.controller?.close();
                })
              }, (item: AvatarItem) => `drawn_${item.id}`)
            }
            .width('100%')
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .constraintSize({ maxHeight: 380 })
      .scrollBar(BarState.Off)

      Button('取消')
        .width('80%')
        .height(40)
        .fontSize(13)
        .fontColor('#5A5A6E')
        .backgroundColor('#EDEBFA')
        .borderRadius(20)
        .margin({ top: 12, bottom: 22 })
        .onClick(() => {
          this.controller?.close();
        })
    }
    .width('86%')
    .padding({ left: 18, right: 18 })
    .backgroundColor('#F7F5FF')
    .borderRadius(26)
    .border({ width: 1, color: '#66FFFFFF' })
  }
}

@Entry
@Component
struct Index {
  @StorageLink('userMbti') mbti: string = '';
  @StorageLink('userJob') job: string = '';
  @StorageLink('userNickname') nickname: string = '';
  @StorageLink('userAge') age: string = '';
  @StorageLink('userHobbies') hobbiesJson: string = '';
  @StorageLink('audioMuted') muted: boolean = false;
  @State apiReady: boolean = false;
  @StorageLink('bondLevel') bondLevel: number = 1;
  @StorageLink('bondExp') bondExp: number = 0;

  @State avatarEmoji: string = '🌼';
  @State avatarPath: string = '';
  @State avatarRes: string = '';
  @State presetList: AvatarItem[] = [];
  @State drawnList: AvatarItem[] = [];
  private pickerShown: boolean = false;
  private keyPromptSkip: boolean = false;

  private avatarCtrl: CustomDialogController = new CustomDialogController({
    builder: AvatarPickerDialog({
      presets: this.presetList,
      drawn: this.drawnList,
      onPick: (id: string) => {
        this.applyAvatar(id);
      }
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true
  });

  @State personas: PersonaItem[] = DEFAULT_PERSONAS.slice();
  @State selectedPersona: number = 0;
  @State inputText: string = '';
  @State messages: ChatMessage[] = [];
  @State currentText: string = '';
  @State breathScale: number = 1;
  @State isSending: boolean = false;
  @State careText: string = '';
  @State careLoading: boolean = true;
  @State currentVoice: string = '少女';
  @State clonePhrase: string = '';

  @State draftAvatar: string = '👿';
  @State draftAssistant: string = '';
  @State draftIdentity: string = '';
  @State draftTraits: string[] = [];
  @State draftCatchphrase: string = '';
  @State draftLikes: string = '';

  private timerId: number = -1;
  private pageScroller: Scroller = new Scroller();
  private careRequested: boolean = false;
  private ttsEngine: textToSpeech.TextToSpeechEngine | null = null;
  private flowerTimer: number = -1;

  @State flowerX: number[] = [];
  @State flowerY: number[] = [];
  @State flowerAlpha: number[] = [];
  @State flowerEmoji: string = '🌸';

  private dialogCtrl: CustomDialogController = new CustomDialogController({
    builder: EncourageDialog({ text: this.currentText }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true
  });

  private studioCtrl: CustomDialogController = new CustomDialogController({
    builder: PersonaStudioDialog({
      avatar: this.draftAvatar,
      assistantName: this.draftAssistant,
      identity: this.draftIdentity,
      traits: this.draftTraits,
      catchphrase: this.draftCatchphrase,
      likes: this.draftLikes,
      confirm: () => {
        return this.saveCustomPersona();
      }
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true
  });

  private cloneCtrl: CustomDialogController = new CustomDialogController({
    builder: VoiceCloneDialog({ phrase: this.clonePhrase }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true
  });

  aboutToAppear(): void {
    this.timerId = setInterval(() => {
      this.breathScale = this.breathScale === 1 ? 1.04 : 1;
    }, 1500);
    this.initTts();
  }

  onPageShow(): void {
    this.initAudio();
    this.syncBond();
    this.hydrateProfile();
    this.refreshAvatar();
    this.initApiKey();
    if (!this.careRequested) {
      this.careRequested = true;
      this.loadCareMessage();
    }
    if (!this.pickerShown && AvatarStore.bindingId(this.uiCtx()).length === 0) {
      this.pickerShown = true;
      this.openAvatarPicker();
    }
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    if (this.flowerTimer !== -1) {
      clearTimeout(this.flowerTimer);
      this.flowerTimer = -1;
    }
    if (this.ttsEngine !== null) {
      try {
        this.ttsEngine.shutdown();
      } catch (err) {
        console.error(`[HeartBox] tts shutdown failed: ${JSON.stringify(err)}`);
      }
      this.ttsEngine = null;
    }
  }

  hydrateProfile(): void {
    if (this.mbti.length > 0) {
      return;
    }
    try {
      const ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const raw: string = store.getSync(KEY_PROFILE, '') as string;
      if (raw.length === 0) {
        return;
      }
      const data: ProfileData = JSON.parse(raw) as ProfileData;
      AppStorage.setOrCreate<string>('userNickname', data.nickname);
      AppStorage.setOrCreate<string>('userAge', data.age);
      AppStorage.setOrCreate<string>('userJob', data.job);
      AppStorage.setOrCreate<string>('userMbti', data.mbti);
      if (this.hobbiesJson.length === 0) {
        AppStorage.setOrCreate<string>('userHobbies', JSON.stringify([data.hobby]));
      }
    } catch (err) {
      console.error(`[HeartBox] hydrateProfile failed: ${JSON.stringify(err)}`);
    }
  }

  toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      console.error(`[HeartBox] showToast failed: ${JSON.stringify(err)}`);
    }
  }

  uiCtx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  initAudio(): void {
    try {
      AudioBus.init(this.uiCtx());
      this.muted = AudioBus.isMuted();
    } catch (err) {
      console.error(`[HeartBox] audio init failed: ${JSON.stringify(err)}`);
    }
  }

  toggleMute(): void {
    const next: boolean = !this.muted;
    this.muted = next;
    try {
      AudioBus.setMuted(this.uiCtx(), next);
    } catch (err) {
      console.error(`[HeartBox] mute switch failed: ${JSON.stringify(err)}`);
    }
  }

  playTap(): void {
    try {
      AudioBus.playSfx(this.uiCtx(), 'tap');
    } catch (err) {
      console.error(`[HeartBox] sfx failed: ${JSON.stringify(err)}`);
    }
  }

  /** 读取当前会话绑定的形象；手绘文件被删会自动回退预设 */
  refreshAvatar(): void {
    try {
      const item: AvatarItem = AvatarStore.resolve(this.uiCtx());
      this.avatarEmoji = item.kind === 'draw' ? '🎨' : item.emoji;
      this.avatarPath = item.kind === 'draw' ? item.path : '';
      this.avatarRes = item.kind === 'draw' ? '' : item.res;
      this.presetList = PRESET_AVATARS;
      this.drawnList = AvatarStore.loadDrawn(this.uiCtx());
    } catch (err) {
      console.error(`[HeartBox] avatar refresh failed: ${JSON.stringify(err)}`);
    }
  }

  openAvatarPicker(): void {
    this.refreshAvatar();
    this.avatarCtrl.open();
  }

  applyAvatar(id: string): void {
    try {
      AvatarStore.bind(this.uiCtx(), id);
      this.refreshAvatar();
      this.toast('形象换好啦');
    } catch (err) {
      console.error(`[HeartBox] avatar bind failed: ${JSON.stringify(err)}`);
    }
  }

  /** 手绘/上传图片读取或解码失败 → 回退默认预设形象 */
  fallbackAvatar(): void {
    try {
      AvatarStore.bind(this.uiCtx(), AvatarStore.defaultPreset().id);
      this.refreshAvatar();
    } catch (err) {
      console.error(`[HeartBox] avatar fallback failed: ${JSON.stringify(err)}`);
    }
  }

  @Builder
  BubbleAvatar() {
    if (this.avatarPath.length > 0) {
      SandboxImage({
        path: this.avatarPath,
        diameter: 34,
        onError: () => {
          this.fallbackAvatar();
        }
      })
    } else if (this.avatarRes.length > 0) {
      Image($rawfile(this.avatarRes))
        .width(34)
        .height(34)
        .borderRadius(17)
        .objectFit(ImageFit.Cover)
        .border({ width: 1, color: '#40FFFFFF' })
    } else {
      Text(this.avatarEmoji)
        .fontSize(19)
        .width(34)
        .height(34)
        .textAlign(TextAlign.Center)
        .borderRadius(17)
        .backgroundColor('#33FFFFFF')
        .border({ width: 1, color: '#40FFFFFF' })
    }
  }

  syncBond(): void {
    try {
      const exp: number = BondStore.load(this.uiCtx());
      AppStorage.setOrCreate<number>('bondExp', exp);
      AppStorage.setOrCreate<number>('bondLevel', BondStore.levelOf(exp));
    } catch (err) {
      console.error(`[HeartBox] bond sync failed: ${JSON.stringify(err)}`);
    }
  }

  growBond(): void {
    try {
      const before: number = this.bondLevel;
      const exp: number = BondStore.addExp(this.uiCtx(), 1);
      const lv: number = BondStore.levelOf(exp);
      AppStorage.setOrCreate<number>('bondExp', exp);
      AppStorage.setOrCreate<number>('bondLevel', lv);
      if (lv > before) {
        this.toast(`你们的羁绊升到了 Lv.${lv}`);
        AudioBus.playSfx(this.uiCtx(), 'bloom');
      }
    } catch (err) {
      console.error(`[HeartBox] bond grow failed: ${JSON.stringify(err)}`);
    }
  }

  // ---------------- TTS ----------------

  async initTts(): Promise<void> {
    try {
      const params: textToSpeech.CreateEngineParams = {
        language: 'zh-CN',
        person: 0,
        online: 1
      };
      this.ttsEngine = await textToSpeech.createEngine(params);
    } catch (err) {
      this.ttsEngine = null;
      console.error(`[HeartBox] tts init failed: ${JSON.stringify(err)}`);
    }
  }

  currentVoiceItem(): VoiceItem {
    for (let i = 0; i < VOICES.length; i++) {
      if (VOICES[i].name === this.currentVoice) {
        return VOICES[i];
      }
    }
    return VOICES[0];
  }

  /** 去掉方括号语气标签与 Markdown 符号，TTS 只念干净正文 */
  sanitizeForTts(text: string): string {
    let s: string = text;
    s = s.replace(/\[[^\]]*\]/g, ' ');
    s = s.replace(/【[^】]*】/g, ' ');
    s = s.replace(/[（(][^）)]*[）)]/g, ' ');
    s = s.replace(/[*#`>_~|]/g, ' ');
    s = s.replace(/\s+/g, ' ');
    return s.trim();
  }

  /** 按标点切成短句，再把过短的合并，避免长句被 TTS 吞字 */
  splitForTts(text: string): string[] {
    const pieces: string[] = [];
    let buf: string = '';
    for (let i = 0; i < text.length; i++) {
      const ch: string = text.charAt(i);
      buf += ch;
      if ('，。！？；,.!?;'.indexOf(ch) >= 0) {
        if (buf.trim().length > 0) {
          pieces.push(buf.trim());
        }
        buf = '';
      }
    }
    if (buf.trim().length > 0) {
      pieces.push(buf.trim());
    }

    const merged: string[] = [];
    let cur: string = '';
    for (let i = 0; i < pieces.length; i++) {
      if (cur.length + pieces[i].length <= 24) {
        cur += pieces[i];
      } else {
        if (cur.length > 0) {
          merged.push(cur);
        }
        cur = pieces[i];
      }
    }
    if (cur.length > 0) {
      merged.push(cur);
    }
    return merged;
  }

  /** 逐句串行播放，句间留出间隔，避免一坨长文被引擎吞掉 */
  speakAt(parts: string[], index: number): void {
    if (index >= parts.length || this.ttsEngine === null) {
      return;
    }
    const voice: VoiceItem = this.currentVoiceItem();
    let speed: number = voice.speed * 0.9;
    if (speed < 0.7) {
      speed = 0.7;
    }
    try {
      const extra: Record<string, Object> = {
        'speed': speed,
        'pitch': voice.pitch,
        'volume': 1.0
      };
      const params: textToSpeech.SpeakParams = {
        requestId: `hb_${Date.now()}_${index}`,
        extraParams: extra
      };
      this.ttsEngine.speak(parts[index], params);
    } catch (err) {
      console.error(`[HeartBox] tts speak failed: ${JSON.stringify(err)}`);
      return;
    }
    const delay: number = Math.round(parts[index].length * 210 / speed) + 400;
    setTimeout(() => {
      this.speakAt(parts, index + 1);
    }, delay);
  }

  speak(text: string): void {
    if (this.ttsEngine === null) {
      return;
    }
    const clean: string = this.sanitizeForTts(text);
    if (clean.length === 0) {
      return;
    }
    this.speakAt(this.splitForTts(clean), 0);
  }

  scrollToBottom(): void {
    setTimeout(() => {
      try {
        this.pageScroller.scrollEdge(Edge.Bottom);
      } catch (err) {
        console.error(`[HeartBox] scroll failed: ${JSON.stringify(err)}`);
      }
    }, 160);
  }

  /**
   * 送花动画：从屏幕下方飘起一串花瓣再淡出。
   * 素材预留：就位后把 FlowerLayer 里的 Text 换成
   * Image($r('app.media.flower_petal')).objectFit(ImageFit.Contain)
   */
  startFlower(): void {
    if (this.flowerTimer !== -1) {
      clearTimeout(this.flowerTimer);
      this.flowerTimer = -1;
    }
    let w: number = 360;
    try {
      const d = display.getDefaultDisplaySync();
      w = this.getUIContext().px2vp(d.width);
    } catch (err) {
      console.error(`[HeartBox] display read failed: ${JSON.stringify(err)}`);
    }
    const emojis: string[] = ['🌸', '🌺', '🌷', '💐'];
    this.flowerEmoji = emojis[Math.floor(Math.random() * emojis.length)];

    const xs: number[] = [];
    const ys: number[] = [];
    const alphas: number[] = [];
    const count: number = 7;
    for (let i = 0; i < count; i++) {
      xs.push(16 + Math.random() * Math.max(40, w - 60));
      ys.push(0);
      alphas.push(1);
    }
    this.flowerX = xs;
    this.flowerY = ys;
    this.flowerAlpha = alphas;

    this.getUIContext().animateTo({ duration: 1800, curve: Curve.EaseOut }, () => {
      const ys2: number[] = [];
      const as2: number[] = [];
      for (let i = 0; i < count; i++) {
        ys2.push(-240 - Math.random() * 110);
        as2.push(0);
      }
      this.flowerY = ys2;
      this.flowerAlpha = as2;
    });

    this.flowerTimer = setTimeout(() => {
      this.flowerX = [];
      this.flowerY = [];
      this.flowerAlpha = [];
      this.flowerTimer = -1;
    }, 2100);
  }

  @Builder
  FlowerLayer() {
    Stack() {
      ForEach(this.flowerX, (x: number, index: number) => {
        Text(this.flowerEmoji)
          .fontSize(24)
          .position({ x: x, y: 460 })
          .translate({ y: this.flowerY[index] === undefined ? 0 : this.flowerY[index] })
          .opacity(this.flowerAlpha[index] === undefined ? 0 : this.flowerAlpha[index])
      }, (x: number, index: number) => `flower_${index}_${x}`)
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
  }

  /** 取回复开头的 [语气] 标签，取不到返回空串 */
  extractEmotion(text: string): string {
    const t: string = text.trim();
    if (t.startsWith('[')) {
      const end: number = t.indexOf(']', 1);
      return end > 0 && end <= 12 ? t.substring(1, end) : '';
    }
    if (t.startsWith('【')) {
      const end: number = t.indexOf('】', 1);
      return end > 0 && end <= 12 ? t.substring(1, end) : '';
    }
    return '';
  }

  /** 去掉开头的情绪标签，返回正文 */
  stripEmotion(text: string): string {
    const t: string = text.trim();
    if (t.startsWith('[')) {
      const end: number = t.indexOf(']');
      if (end > 0 && end <= 12) {
        return t.substring(end + 1).trim();
      }
    }
    if (t.startsWith('【')) {
      const end: number = t.indexOf('】');
      if (end > 0 && end <= 12) {
        return t.substring(end + 1).trim();
      }
    }
    return t;
  }

  // ---------------- 拼音预处理 ----------------

  normalizeInput(input: string): string {
    return input.toLowerCase().replace(/[\s,.!?~，。！？、；;：:]/g, '');
  }

  hobbiesText(): string {
    if (this.hobbiesJson.length === 0) {
      return '未填写';
    }
    try {
      const arr: string[] = JSON.parse(this.hobbiesJson) as string[];
      const valid: string[] = [];
      for (let i = 0; i < arr.length; i++) {
        if (arr[i].length > 0) {
          valid.push(arr[i]);
        }
      }
      return valid.length > 0 ? valid.join('、') : '未填写';
    } catch (err) {
      return '未填写';
    }
  }

  nowText(): string {
    const now: Date = new Date();
    const h: string = now.getHours().toString().padStart(2, '0');
    const mi: string = now.getMinutes().toString().padStart(2, '0');
    return `${now.getMonth() + 1}月${now.getDate()}日 ${h}:${mi}`;
  }

  profileLabel(): string {
    if (this.job.length === 0 && this.age.length === 0) {
      return '未设置画像';
    }
    const jobStr: string = this.job.length > 0 ? this.job : '身份未知';
    const ageStr: string = this.age.length > 0 ? `${this.age}岁` : '年龄未知';
    return `${jobStr} · ${ageStr}`;
  }

  currentProfile(): UserProfile {
    const hobbyStr: string = this.hobbiesText();
    return { job: this.job, mbti: this.mbti, age: this.age, hobby: hobbyStr };
  }

  currentPersona(): PersonaItem {
    return this.personas[this.selectedPersona];
  }

  // ---------------- 上下文消歧 ----------------

  isStudentLike(profile: UserProfile): boolean {
    if (profile.job === '学生') {
      return true;
    }
    if (profile.age.length === 0) {
      return false;
    }
    const n: number = Number(profile.age);
    return !Number.isNaN(n) && n > 0 && n < 25;
  }

  resolveKaoshi(profile: UserProfile): string {
    if (profile.job === '程序员') {
      return '技术考核';
    }
    if (profile.job === '医生') {
      return '职称评定';
    }
    if (this.isStudentLike(profile)) {
      return '高数考试';
    }
    return '考试';
  }

  resolveChifan(profile: UserProfile): string {
    if (profile.hobby.indexOf('美食') >= 0) {
      return '去探店吃大餐';
    }
    return '去食堂吃饭';
  }

  translatePinyin(norm: string, profile: UserProfile): string {
    if (norm.length === 0) {
      return norm;
    }
    let i: number = 0;
    let out: string = '';
    while (i < norm.length) {
      let bestLen: number = 0;
      let bestVal: string = '';

      if (norm.startsWith('kaoshi', i)) {
        bestLen = 6;
        bestVal = this.resolveKaoshi(profile);
      } else if (norm.startsWith('chifan', i)) {
        bestLen = 6;
        bestVal = this.resolveChifan(profile);
      }

      for (let k = 0; k < PINYIN_KEYS.length; k++) {
        const key: string = PINYIN_KEYS[k];
        if (key.length > bestLen && norm.startsWith(key, i)) {
          bestLen = key.length;
          bestVal = PINYIN_VALUES[k];
        }
      }

      if (bestLen === 0) {
        return norm;
      }
      out += bestVal;
      i += bestLen;
    }
    return out;
  }

  detectScenario(norm: string, translated: string): string {
    const tired: boolean = norm.indexOf('zaoba') >= 0 || norm.indexOf('lei') >= 0 ||
      translated.indexOf('早八') >= 0 || translated.indexOf('累') >= 0;
    if (tired) {
      return 'A';
    }
    const exam: boolean = norm.indexOf('kaoshi') >= 0 || norm.indexOf('guake') >= 0 ||
      norm.indexOf('nan') >= 0 || translated.indexOf('考试') >= 0 ||
      translated.indexOf('考核') >= 0 || translated.indexOf('评定') >= 0 ||
      translated.indexOf('挂科') >= 0 || translated.indexOf('难') >= 0;
    if (exam) {
      return 'B';
    }
    return 'C';
  }

  // ---------------- 本地兜底回复 ----------------

  generateReply(inputStr: string, item: PersonaItem, profile: UserProfile): string {
    const norm: string = this.normalizeInput(inputStr);
    const translated: string = this.translatePinyin(norm, profile);
    const scenario: string = this.detectScenario(norm, translated);
    const persona: string = item.name;

    let body: string = '';
    if (!item.custom) {
      if (scenario === 'A') {
        if (persona === '温柔知心') {
          body = '早八是真的难熬，先喝口热水缓缓，我陪着你。';
        } else if (persona === '理性导师') {
          body = '要不今晚早点睡？明早我喊你，别硬扛。';
        } else {
          body = '早八简直是反人类设计，能翘就翘，翘不了就摸鱼。';
        }
      } else if (scenario === 'B') {
        if (persona === '温柔知心') {
          body = '分数真说明不了什么，你已经很努力了，别跟自己较劲。';
        } else if (persona === '理性导师') {
          body = '要不我们一起看看错在哪？弄明白了下次就不栽了。';
        } else {
          body = '挂科而已，大学没挂过科才不完整呢，走，吃顿好的。';
        }
      } else {
        if (persona === '温柔知心') {
          body = '我在呢，你慢慢说，不着急。';
        } else if (persona === '理性导师') {
          body = '嗯…我好像没太听明白，你再多说两句？';
        } else {
          body = '啊这…我有点接不住了，换个说法再讲讲？';
        }
      }
    } else {
      let line: string = '';
      if (scenario === 'A') {
        line = '行了行了，别躺着了，起来动一动。';
      } else if (scenario === 'B') {
        line = '一次考试而已，天塌不下来，下次再来。';
      } else {
        line = '说吧，我听着呢。';
      }
      body = `（${persona}）${line}`;
      if (item.catchphrase.length > 0) {
        body += `\n「${item.catchphrase}」`;
      }
    }

    let memory: string = '';
    if (profile.job.length > 0) {
      memory = `你是${profile.job}`;
    }
    if (profile.mbti.length > 0) {
      memory = memory.length > 0 ? `${memory}，还是${profile.mbti}` : `你是${profile.mbti}`;
    }

    let tag: string = '[倾听]';
    if (!item.custom) {
      if (persona === '温柔知心') {
        tag = scenario === 'C' ? '[温柔]' : '[心疼]';
      } else if (persona === '理性导师') {
        tag = '[沉吟]';
      } else {
        tag = '[爆笑]';
      }
    } else if (scenario === 'A') {
      tag = '[嫌弃]';
    } else if (scenario === 'B') {
      tag = '[毒舌]';
    }

    return memory.length > 0 ? `${tag} ${body}\n（我还记得${memory}）` : `${tag} ${body}`;
  }

  // ---------------- 远程对话 ----------------

  /** 加载本地密钥（Preferences），完成后刷新界面状态 */
  initApiKey(): void {
    try {
      ApiConfig.load(this.uiCtx());
    } catch (err) {
      console.error(`[HeartBox] api config load failed: ${JSON.stringify(err)}`);
    }
    this.apiReady = ApiConfig.ready();
  }

  /** 未配置密钥时弹窗引导去设置页 */
  promptApiKey(): void {
    this.getUIContext().getPromptAction().showDialog({
      title: '还没填写 API Key',
      message: '在线回复需要你自己的 DeepSeek 密钥，去设置页粘贴即可（只保存在本机）',
      buttons: [
        { text: '去设置', color: '#6A5ACD' },
        { text: '先用本地回复', color: '#5A5A6E' }
      ]
    }).then((result: promptAction.ShowDialogSuccessResponse) => {
      if (result.index === 0) {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/ApiSettings' });
      } else {
        this.keyPromptSkip = true;
        this.onSend();
        this.keyPromptSkip = false;
      }
    }).catch((err: Error) => {
      console.error(`[HeartBox] dialog failed: ${err.message}`);
    });
  }

  /** 是否已配置可用的 DeepSeek 密钥（来自应用私有 Preferences） */
  hasApiKey(): boolean {
    return ApiConfig.ready();
  }

  async callDeepSeek(systemPrompt: string, userText: string): Promise<string> {
    const key: string = ApiConfig.key();
    if (key.length === 0) {
      return '';
    }
    const sysMsg: DeepSeekMessage = { role: 'system', content: systemPrompt };
    const userMsg: DeepSeekMessage = { role: 'user', content: userText };
    const payload: ChatPayload = {
      model: DEEPSEEK_MODEL,
      messages: [sysMsg, userMsg],
      stream: false
    };
    const headers: HttpHeader = {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${key}`
    };
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.POST,
      header: headers,
      extraData: JSON.stringify(payload),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 15000,
      readTimeout: 30000
    };

    const client: http.HttpRequest = http.createHttp();
    try {
      const resp: http.HttpResponse = await client.request(DEEPSEEK_URL, options);
      if (resp.responseCode !== 200) {
        console.error(`[HeartBox] deepseek http code ${resp.responseCode}`);
        return '';
      }
      const body: string = resp.result as string;
      const data: DeepSeekResponse = JSON.parse(body) as DeepSeekResponse;
      if (data.choices.length === 0) {
        return '';
      }
      const content: string = data.choices[0].message.content;
      return content === undefined ? '' : content.trim();
    } catch (err) {
      console.error(`[HeartBox] deepseek request failed: ${JSON.stringify(err)}`);
      return '';
    } finally {
      client.destroy();
    }
  }

  buildCustomPrompt(item: PersonaItem): string {
    const traitStr: string = item.traits.length > 0 ? item.traits.join('、') : '未指定';
    const cpStr: string = item.catchphrase.length > 0 ? item.catchphrase : '（无）';
    const idStr: string = item.identity.length > 0 ? item.identity : '陪伴者';

    let taste: string = '';
    const pref: string = item.likes.trim();
    const idx: number = pref.indexOf('讨厌');
    if (idx > 0) {
      const like: string = pref.substring(0, idx).replace(/[，,。；;\s]+$/, '');
      const hate: string = pref.substring(idx + 2).replace(/^[，,。；;\s]+/, '');
      taste = `记住你喜欢${like}，讨厌${hate}。`;
    } else if (pref.length > 0) {
      taste = `记住你的特殊偏好：${pref}。`;
    }

    return `你现在扮演一个极其细腻的角色。你的名字是${item.name}，你的身份是${idStr}，` +
      `你的性格特点是${traitStr}，你有一句专属口头禅是${cpStr}。${taste}` +
      `请完全沉浸在这个角色中，用符合该性格的语气简短地回复用户的倾诉。` +
      `每次回复必须以一个方括号情绪标签开头（如 [轻笑]、[叹气]、[激动]），标签不超过 4 个字，标签后直接跟正文。`;
  }

  systemPrompt(item: PersonaItem, profile: UserProfile): string {
    if (item.custom) {
      return this.buildCustomPrompt(item);
    }
    const jobStr: string = profile.job.length > 0 ? profile.job : '未填写';
    const ageStr: string = profile.age.length > 0 ? profile.age : '未填写';
    const mbtiStr: string = profile.mbti.length > 0 ? profile.mbti : '未填写';
    const hobbyStr: string = profile.hobby.length > 0 ? profile.hobby : '未填写';
    return '你是用户熟悉的老朋友，人设为「' + item.name + '」。' +
      '用户画像：职业 ' + jobStr + '，年龄 ' + ageStr + '，MBTI ' + mbtiStr + '，爱好 ' + hobbyStr + '。' +
      '请用中文回复，80 字以内，语气贴合人设，先共情再给建议，不要使用 Markdown 和列表符号。' +
      '每次回复必须以一个方括号情绪标签开头（如 [叹气]、[轻笑]、[激动]），标签不超过 4 个字，标签后直接跟正文。';
  }

  requestDeepSeek(userText: string, item: PersonaItem, profile: UserProfile): Promise<string> {
    if (!this.hasApiKey()) {
      return Promise.resolve('');
    }
    return this.callDeepSeek(this.systemPrompt(item, profile), userText);
  }

  // ---------------- 主动关怀 ----------------

  async loadCareMessage(): Promise<void> {
    this.careLoading = true;
    const timeStr: string = this.nowText();
    const jobRaw: string | undefined = AppStorage.get<string>('userJob');
    const jobStr: string = jobRaw !== undefined && jobRaw.length > 0 ? jobRaw : '未填写';
    const hobbyStr: string = this.hobbiesText();

    const prompt: string = `你是用户熟悉的朋友。现在是${timeStr}，用户是${jobStr}，爱好是${hobbyStr}。` +
      '请主动打招呼，并假装你刚查到相关资讯（比如爱好是音乐剧，就提一句汉密尔顿巡演），主动开启话题，40字以内。';

    let text: string = '';
    if (this.hasApiKey()) {
      try {
        text = await this.callDeepSeek('你是一位温柔体贴的老朋友，用中文回复，40字以内，不要使用 Markdown。', prompt);
      } catch (err) {
        text = '';
      }
    }

    if (text.length === 0) {
      const nickRaw: string | undefined = AppStorage.get<string>('userNickname');
      const nick: string = nickRaw !== undefined && nickRaw.length > 0 ? nickRaw : '你';
      const hobbyPart: string = hobbyStr !== '未填写' ? `，也别忘了${hobbyStr}` : '';
      text = `这会儿${timeStr}，${nick}，别太拼，记得吃饭${hobbyPart}。`;
    }

    this.careText = text;
    this.careLoading = false;
    this.speak(text);
  }

  finishReply(raw: string, item: PersonaItem, profile: UserProfile, aiText: string,
    usedPinyin: boolean, translated: string): void {
    const online: boolean = aiText.length > 0;
    const rawText: string = online ? aiText : this.generateReply(raw, item, profile);
    const emotion: string = this.extractEmotion(rawText);
    const body: string = this.stripEmotion(rawText);

    let hint: string = '';
    if (usedPinyin) {
      hint = `（结合你的[${this.profileLabel()}]画像，为你消歧：${translated}）`;
    }
    if (!online) {
      const offlineTip: string = '（这会儿没连上，先照老样子陪你）';
      hint = hint.length > 0 ? `${hint}\n${offlineTip}` : offlineTip;
    }

    const aiMsg: ChatMessage = { role: 'ai', text: body, hint: hint, emotion: emotion };
    this.messages.push(aiMsg);
    this.scrollToBottom();
    if (emotion === '心疼' || emotion === '温柔') {
      this.startFlower();
      try {
        AudioBus.playSfx(this.uiCtx(), 'bloom');
      } catch (err) {
        console.error(`[HeartBox] bloom sfx failed: ${JSON.stringify(err)}`);
      }
    }
    this.isSending = false;
    this.speak(body);
  }

  onSend(): void {
    const raw: string = this.inputText.trim();
    if (raw.length === 0) {
      this.toast('先说点什么吧，拼音也行～');
      return;
    }
    if (this.isSending) {
      this.toast('我还在打字，等一下下～');
      return;
    }
    if (!this.apiReady && !this.keyPromptSkip) {
      this.promptApiKey();
      return;
    }

    this.playTap();
    this.inputText = '';

    const profile: UserProfile = this.currentProfile();
    const item: PersonaItem = this.currentPersona();
    const norm: string = this.normalizeInput(raw);
    const translated: string = this.translatePinyin(norm, profile);
    const usedPinyin: boolean = translated !== norm;

    const userMsg: ChatMessage = { role: 'user', text: raw, hint: '', emotion: '' };
    this.messages.push(userMsg);
    this.scrollToBottom();
    this.growBond();

    this.isSending = true;
    this.requestDeepSeek(raw, item, profile).then((text: string) => {
      this.finishReply(raw, item, profile, text, usedPinyin, translated);
    }).catch(() => {
      this.finishReply(raw, item, profile, '', usedPinyin, translated);
    });
  }

  // ---------------- 捏人面板 ----------------

  openStudio(): void {
    this.draftAvatar = '👿';
    this.draftAssistant = '';
    this.draftIdentity = '';
    this.draftTraits = [];
    this.draftCatchphrase = '';
    this.draftLikes = '';
    this.studioCtrl.open();
  }

  saveCustomPersona(): boolean {
    const rawName: string = this.draftAssistant.trim();
    if (rawName.length === 0) {
      this.toast('先给 TA 起个名字吧');
      return false;
    }

    const name: string = parsePersonaPinyin(rawName);
    const identity: string = this.draftIdentity.trim();
    const traits: string[] = this.draftTraits.slice();

    for (let i = 0; i < this.personas.length; i++) {
      if (this.personas[i].name === name) {
        this.selectedPersona = i;
        return true;
      }
    }

    const item: PersonaItem = {
      emoji: this.draftAvatar,
      name: name,
      desc: identity.length > 0 ? identity : '自定义人格',
      identity: identity,
      traits: traits,
      catchphrase: this.draftCatchphrase.trim(),
      likes: this.draftLikes.trim(),
      custom: true
    };
    this.personas.push(item);
    this.selectedPersona = this.personas.length - 1;
    this.toast(`「${name}」已经在你身边了`);
    return true;
  }

  openBlindBox(): void {
    this.playTap();
    const index: number = Math.floor(Math.random() * ENCOURAGE_TEXTS.length);
    this.currentText = ENCOURAGE_TEXTS[index];
    this.dialogCtrl.open();
  }

  openClone(): void {
    const index: number = Math.floor(Math.random() * CLONE_PHRASES.length);
    this.clonePhrase = CLONE_PHRASES[index];
    this.cloneCtrl.open();
  }

  @Builder
  VoiceChip(v: VoiceItem) {
    Text(`${v.emoji} ${v.name}`)
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.currentVoice === v.name ? '#1A1B41' : '#E6FFFFFF')
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .borderRadius(15)
      .backgroundColor(this.currentVoice === v.name ? '#C9B8FF' : '#1AFFFFFF')
      .border({ width: 1, color: this.currentVoice === v.name ? '#C9B8FF' : '#33FFFFFF' })
      .onClick(() => {
        this.currentVoice = v.name;
      })
  }

  @Builder
  HeaderBar() {
    Row() {
      Column() {
        Text(this.nickname.length > 0 ? `Hi, ${this.nickname}` : 'Hi, 陌生人')
          .fontSize(20)
          .fontWeight(FontWeight.Bolder)
          .fontColor('#FFFFFF')
        Text(`Lv.${this.bondLevel} · 今天也要开心哦 ›`)
          .fontSize(12)
          .fontColor('#B3FFFFFF')
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .onClick(() => {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/Bond' });
      })

      Button() {
        Text('🎭').fontSize(16)
      }
      .width(42)
      .height(42)
      .borderRadius(21)
      .backgroundColor('#33FFFFFF')
      .backdropBlur(12)
      .border({ width: 1, color: '#40FFFFFF' })
      .onClick(() => {
        this.openAvatarPicker();
      })

      Button() {
        Text(this.muted ? '🔇' : '🔊').fontSize(16)
      }
      .width(42)
      .height(42)
      .borderRadius(21)
      .backgroundColor('#33FFFFFF')
      .backdropBlur(12)
      .border({ width: 1, color: '#40FFFFFF' })
      .onClick(() => {
        this.toggleMute();
      })

      Button() {
        Text('👤').fontSize(18)
      }
      .width(42)
      .height(42)
      .borderRadius(21)
      .backgroundColor('#33FFFFFF')
      .backdropBlur(12)
      .border({ width: 1, color: '#40FFFFFF' })
      .onClick(() => {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/Profile' });
      })

      Button() {
        Text('🫂').fontSize(18)
      }
      .width(42)
      .height(42)
      .borderRadius(21)
      .margin({ left: 10 })
      .backgroundColor('#33FFFFFF')
      .backdropBlur(12)
      .border({ width: 1, color: '#40FFFFFF' })
      .onClick(() => {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/Friends' });
      })
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 54, bottom: 12 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  MbtiCard() {
    Row() {
      Row() {
        Text('🧬').fontSize(20).margin({ right: 10 })
        Column() {
          Text('MBTI 人格')
            .fontSize(11)
            .fontColor('#99FFFFFF')
          Text(this.mbti.length > 0 ? `当前：${this.mbti}` : '去设置')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)
      }

      Blank()

      Text('›')
        .fontSize(24)
        .fontColor('#99FFFFFF')
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .borderRadius(20)
    .backgroundColor('#26FFFFFF')
    .backdropBlur(14)
    .border({ width: 1, color: '#33FFFFFF' })
    .onClick(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/Profile' });
    })
  }

  @Builder
  CareCard() {
    Column({ space: 8 }) {
      Row() {
        Text('💌 今天的惦记')
          .fontSize(12)
          .fontColor('#C9B8FF')
        Blank()
        if (this.careLoading) {
          Text('正在为你准备…')
            .fontSize(10)
            .fontColor('#8CFFFFFF')
        } else {
          Text(this.nowText())
            .fontSize(10)
            .fontColor('#66FFFFFF')
        }
      }
      .width('100%')

      Text(this.careText.length > 0 ? this.careText : '正在想怎么开口…')
        .fontSize(14)
        .lineHeight(22)
        .fontColor('#FFFFFF')
        .width('100%')
        .wordBreak(WordBreak.BREAK_ALL)
    }
    .width('100%')
    .padding(16)
    .borderRadius(20)
    .linearGradient({
      direction: GradientDirection.RightBottom,
      colors: [[0x336A5ACD, 0.0], [0x1AFF8FB1, 1.0]]
    })
    .backdropBlur(16)
    .border({ width: 1, color: '#40C9B8FF' })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  PetCard() {
    Row() {
      Text('🐾')
        .fontSize(26)

      Column({ space: 3 }) {
        Text('我的宠物')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
        Text('会爬会表情的小家伙，等你来养')
          .fontSize(11)
          .fontColor('#99FFFFFF')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 12 })

      Text('›')
        .fontSize(22)
        .fontColor('#99FFFFFF')
    }
    .width('100%')
    .padding(16)
    .borderRadius(20)
    .backgroundColor('#26FFFFFF')
    .backdropBlur(14)
    .border({ width: 1, color: '#33FFFFFF' })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/Pet' });
    })
  }

  @Builder
  AssistantCard() {
    Column({ space: 14 }) {
      Row() {
        Text('陪你说话的人')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Blank()
        Text(this.apiReady ? '在听你说' : '安静陪伴 · 点这里填 Key')
          .fontSize(11)
          .fontColor(this.apiReady ? '#8FE3B0' : '#FFD48A')
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/ApiSettings' });
          })
      }
      .width('100%')

      Scroll() {
        Row({ space: 12 }) {
          ForEach(this.personas, (item: PersonaItem, index: number) => {
            Column() {
              Text(item.emoji).fontSize(24)
              Text(item.name)
                .fontSize(13)
                .fontColor('#FFFFFF')
                .fontWeight(FontWeight.Medium)
                .margin({ top: 6 })
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(item.desc)
                .fontSize(10)
                .fontColor('#99FFFFFF')
                .margin({ top: 2 })
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width(104)
            .height(88)
            .padding({ left: 6, right: 6 })
            .justifyContent(FlexAlign.Center)
            .borderRadius(18)
            .backgroundColor(this.selectedPersona === index ? '#4D9C8CFF' : '#1AFFFFFF')
            .backdropBlur(12)
            .border({
              width: this.selectedPersona === index ? 1.5 : 1,
              color: this.selectedPersona === index ? '#C9B8FF' : '#33FFFFFF'
            })
            .onClick(() => {
              this.selectedPersona = index;
            })
          }, (item: PersonaItem, index: number) => `${index}_${item.name}`)

          Column() {
            Text('＋').fontSize(22).fontColor('#C9B8FF')
            Text('捏一个')
              .fontSize(11)
              .fontColor('#C9B8FF')
              .margin({ top: 4 })
          }
          .width(104)
          .height(88)
          .justifyContent(FlexAlign.Center)
          .borderRadius(18)
          .backgroundColor('#1AFFFFFF')
          .backdropBlur(12)
          .border({ width: 1, color: '#4DC9B8FF', style: BorderStyle.Dashed })
          .onClick(() => {
            this.openStudio();
          })
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      Row() {
        Text('音色')
          .fontSize(12)
          .fontColor('#99FFFFFF')
        Scroll() {
          Row({ space: 8 }) {
            ForEach(VOICES, (v: VoiceItem) => {
              this.VoiceChip(v)
            }, (v: VoiceItem) => v.name)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .margin({ left: 10 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Button() {
        Row({ space: 8 }) {
          Text('🎙️').fontSize(16)
          Text('克隆我的声音（需授权）')
            .fontSize(13)
            .fontColor('#C9B8FF')
        }
      }
      .width('100%')
      .height(42)
      .borderRadius(21)
      .backgroundColor('#1AFFFFFF')
      .border({ width: 1, color: '#4DC9B8FF', style: BorderStyle.Dashed })
      .onClick(() => {
        this.openClone();
      })

      TextArea({ text: this.inputText, placeholder: '打拼音也可以，例如：zaobahaolei' })
        .width('100%')
        .height(92)
        .fontSize(14)
        .fontColor('#FFFFFF')
        .placeholderColor('#80FFFFFF')
        .caretColor('#C9B8FF')
        .backgroundColor('#1AFFFFFF')
        .borderRadius(16)
        .border({ width: 1, color: '#26FFFFFF' })
        .onChange((value: string) => {
          this.inputText = value;
        })

      Text('提示：支持连续拼音输入（如 zaobahaolei），会自动断句识别。')
        .fontSize(11)
        .fontColor('#73FFFFFF')
        .width('100%')
        .margin({ top: -4 })

      Row({ space: 10 }) {
        Button(this.isSending ? '正在想…' : '发送')
          .layoutWeight(1)
          .height(44)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor(this.isSending ? '#4D6A5ACD' : '#6A5ACD')
          .borderRadius(22)
          .enabled(!this.isSending)
          .onClick(() => {
            this.onSend();
          })

        Button('试下连打')
          .height(44)
          .fontSize(12)
          .fontColor('#C9B8FF')
          .backgroundColor('#26FFFFFF')
          .borderRadius(22)
          .padding({ left: 12, right: 12 })
          .enabled(!this.isSending)
          .onClick(() => {
            this.inputText = 'zaobahaolei';
          })
      }
      .width('100%')

      if (this.messages.length > 0) {
        Column({ space: 14 }) {
          ForEach(this.messages, (msg: ChatMessage, index: number) => {
            Row({ space: 8 }) {
              if (msg.role === 'ai') {
                this.BubbleAvatar()
              }
              Column({ space: 4 }) {
                if (msg.emotion.length > 0) {
                  Text(`[${msg.emotion}]`)
                    .fontSize(11)
                    .fontColor('#9AA3B8')
                    .width('100%')
                    .wordBreak(WordBreak.BREAK_ALL)
                }
                if (msg.hint.length > 0) {
                  Text(msg.hint)
                    .fontSize(11)
                    .lineHeight(17)
                    .fontColor('#C9B8FF')
                    .width('100%')
                    .wordBreak(WordBreak.BREAK_ALL)
                }
                Text(msg.text)
                  .fontSize(14)
                  .lineHeight(22)
                  .fontColor('#FFFFFF')
                  .width('100%')
                  .wordBreak(WordBreak.BREAK_ALL)
              }
              .width('72%')
              .padding(12)
              .backgroundColor(msg.role === 'ai' ? '#2EFFFFFF' : '#596A5ACD')
              .borderRadius(14)
              .transition(TransitionEffect.OPACITY.animation({ duration: 260, curve: Curve.EaseOut }))
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .justifyContent(msg.role === 'ai' ? FlexAlign.Start : FlexAlign.End)
            .alignItems(VerticalAlign.Top)
          }, (msg: ChatMessage, index: number) => `${index}_${msg.role}`)
        }
        .width('100%')
        .clip(true)
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(24)
    .backgroundColor('#1FFFFFFF')
    .backdropBlur(18)
    .border({ width: 1, color: '#33FFFFFF' })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  BottomBar() {
    Row({ space: 12 }) {
      Button() {
        Row({ space: 6 }) {
          Text('📈').fontSize(16)
          Text('情绪图谱').fontSize(14).fontColor('#FFFFFF')
        }
      }
      .layoutWeight(1)
      .height(48)
      .borderRadius(24)
      .backgroundColor('#33FFFFFF')
      .backdropBlur(12)
      .border({ width: 1, color: '#40FFFFFF' })
      .onClick(() => {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/History' });
      })

      Button() {
        Row({ space: 6 }) {
          Text('🎁').fontSize(16)
          Text('情绪盲盒').fontSize(14).fontColor('#FFFFFF')
        }
      }
      .layoutWeight(1)
      .height(48)
      .borderRadius(24)
      .backgroundColor('#3D6A5ACD')
      .backdropBlur(12)
      .border({ width: 1, color: '#5CFFFFFF' })
      .scale({ x: this.breathScale, y: this.breathScale })
      .animation({ duration: 1500, curve: Curve.EaseInOut })
      .onClick(() => {
        this.openBlindBox();
      })
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 8, bottom: 26 })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        this.HeaderBar()

      Scroll(this.pageScroller) {
        Column({ space: 16 }) {
          this.MbtiCard()
          this.CareCard()
          this.PetCard()
          this.AssistantCard()
        }
        .width('100%')
        .padding({ left: 18, right: 18, top: 4, bottom: 16 })
        .alignItems(HorizontalAlign.Center)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)

      this.BottomBar()
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      direction: GradientDirection.Bottom,
      colors: [[0xFF1A1B41, 0.0], [0xFF4A3B52, 0.5], [0xFF2D1E3E, 1.0]]
    })

      this.FlowerLayer()
    }
    .width('100%')
    .height('100%')
  }
}
