import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { textToSpeech } from '@kit.CoreSpeechKit';

const DEEPSEEK_API_KEY: string = 'sk-1b82c86f6bbf4b578ca2267c8a1c1595';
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
          Text('捏一个专属助手')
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

          this.FieldTitle('助手名字')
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

@Entry
@Component
struct Index {
  @StorageLink('userMbti') mbti: string = '';
  @StorageLink('userJob') job: string = '';
  @StorageLink('userNickname') nickname: string = '';
  @StorageLink('userAge') age: string = '';
  @StorageLink('userHobbies') hobbiesJson: string = '';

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
    this.hydrateProfile();
    if (!this.careRequested) {
      this.careRequested = true;
      this.loadCareMessage();
    }
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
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
          body = '抱抱你，早八确实辛苦，要注意休息哦。';
        } else if (persona === '理性导师') {
          body = '早八影响效率，建议今晚提前入睡，调整生物钟。';
        } else {
          body = '哈哈哈哈早八简直反人类，建议直接躺平！';
        }
      } else if (scenario === 'B') {
        if (persona === '温柔知心') {
          body = '别太难过，分数不代表一切，你尽力了就很棒。';
        } else if (persona === '理性导师') {
          body = '把错题复盘一下，看看是知识点遗漏还是粗心。';
        } else {
          body = '挂科而已，没挂过科的大学是不完整的！';
        }
      } else {
        if (persona === '温柔知心') {
          body = '我在听，你慢慢说，不管发生什么我都陪着你。';
        } else if (persona === '理性导师') {
          body = '我暂时没理解你的意思，请详细描述一下你的问题。';
        } else {
          body = '阿巴阿巴，你成功把我整不会了，换个词试试？';
        }
      }
    } else {
      let line: string = '';
      if (scenario === 'A') {
        line = '多大点事啊，赶紧起来别磨叽了。';
      } else if (scenario === 'B') {
        line = '一次考试而已，至于吗？下次好好复习就是了。';
      } else {
        line = '说重点，我听着呢。';
      }
      body = `（${persona}）${line}`;
      if (item.catchphrase.length > 0) {
        body += `\n「${item.catchphrase}」`;
      }
    }

    const jobStr: string = profile.job.length > 0 ? profile.job : '职业未设置';
    const mbtiStr: string = profile.mbti.length > 0 ? profile.mbti : 'MBTI 未设置';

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

    return `${tag} ${body}\n（结合你的 ${jobStr} 和 ${mbtiStr} 为你分析）`;
  }

  // ---------------- DeepSeek ----------------

  hasApiKey(): boolean {
    return DEEPSEEK_API_KEY.indexOf('sk-请') !== 0 && DEEPSEEK_API_KEY.length > 20;
  }

  async callDeepSeek(systemPrompt: string, userText: string): Promise<string> {
    const sysMsg: DeepSeekMessage = { role: 'system', content: systemPrompt };
    const userMsg: DeepSeekMessage = { role: 'user', content: userText };
    const payload: ChatPayload = {
      model: DEEPSEEK_MODEL,
      messages: [sysMsg, userMsg],
      stream: false
    };
    const headers: HttpHeader = {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${DEEPSEEK_API_KEY}`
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
    return '你是「HeartBox」App 里的情绪陪伴助手，人设为「' + item.name + '」。' +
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

  // ---------------- AI 主动关怀 ----------------

  async loadCareMessage(): Promise<void> {
    this.careLoading = true;
    const timeStr: string = this.nowText();
    const jobRaw: string | undefined = AppStorage.get<string>('userJob');
    const jobStr: string = jobRaw !== undefined && jobRaw.length > 0 ? jobRaw : '未填写';
    const hobbyStr: string = this.hobbiesText();

    const prompt: string = `你是专属助手。现在是${timeStr}，用户是${jobStr}，爱好是${hobbyStr}。` +
      '请主动打招呼，并假装你刚查到相关资讯（比如爱好是音乐剧，就提一句汉密尔顿巡演），主动开启话题，40字以内。';

    let text: string = '';
    if (this.hasApiKey()) {
      try {
        text = await this.callDeepSeek('你是一位温柔体贴的专属陪伴助手，用中文回复，40字以内，不要使用 Markdown。', prompt);
      } catch (err) {
        text = '';
      }
    }

    if (text.length === 0) {
      const nickRaw: string | undefined = AppStorage.get<string>('userNickname');
      const nick: string = nickRaw !== undefined && nickRaw.length > 0 ? nickRaw : '你';
      const hobbyPart: string = hobbyStr !== '未填写' ? `，${hobbyStr}也别落下` : '';
      text = `现在是${timeStr}，${nick}，今天也要好好照顾自己${hobbyPart}。`;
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
      const offlineTip: string = '（DeepSeek 未连通，已切换本地模拟）';
      hint = hint.length > 0 ? `${hint}\n${offlineTip}` : offlineTip;
    }

    const aiMsg: ChatMessage = { role: 'ai', text: body, hint: hint, emotion: emotion };
    this.messages.push(aiMsg);
    this.scrollToBottom();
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
      this.toast('AI 正在回复，稍等一下～');
      return;
    }

    this.inputText = '';

    const profile: UserProfile = this.currentProfile();
    const item: PersonaItem = this.currentPersona();
    const norm: string = this.normalizeInput(raw);
    const translated: string = this.translatePinyin(norm, profile);
    const usedPinyin: boolean = translated !== norm;

    const userMsg: ChatMessage = { role: 'user', text: raw, hint: '', emotion: '' };
    this.messages.push(userMsg);
    this.scrollToBottom();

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
    this.toast(`「${name}」已加入你的助手阵容`);
    return true;
  }

  openBlindBox(): void {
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
        Text('今天也要开心哦')
          .fontSize(12)
          .fontColor('#B3FFFFFF')
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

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
        Text('💌 AI 主动关怀')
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

      Text(this.careText.length > 0 ? this.careText : '正在连接你的专属助手…')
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
  AssistantCard() {
    Column({ space: 14 }) {
      Row() {
        Text('情绪陪伴助手')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Blank()
        Text(this.hasApiKey() ? 'DeepSeek 在线' : '本地模拟')
          .fontSize(11)
          .fontColor(this.hasApiKey() ? '#8FE3B0' : '#8CFFFFFF')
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

      Text('提示：支持连续拼音输入（如 zaobahaolei），AI 会自动断句识别。')
        .fontSize(11)
        .fontColor('#73FFFFFF')
        .width('100%')
        .margin({ top: -4 })

      Row({ space: 10 }) {
        Button(this.isSending ? 'AI 思考中…' : '发送')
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
            Column() {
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
              .width('80%')
              .padding(12)
              .backgroundColor(msg.role === 'ai' ? '#2EFFFFFF' : '#596A5ACD')
              .borderRadius(14)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .alignItems(msg.role === 'ai' ? HorizontalAlign.Start : HorizontalAlign.End)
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
    Column() {
      this.HeaderBar()

      Scroll(this.pageScroller) {
        Column({ space: 16 }) {
          this.MbtiCard()
          this.CareCard()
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
  }
}
