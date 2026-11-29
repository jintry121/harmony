import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import {
  PetTemplate,
  PetState,
  TEMPLATES,
  EXPRESSIONS,
  ACTIONS,
  PREF_NAME,
  KEY_PROFILE,
  loadUnlocks,
  saveUnlocks,
  loadPetState,
  savePetState,
  findTemplate,
  moodBandOf,
  moodLineFor,
  expNeed,
  updatePetCards
} from '../model/PetModel';

const KEY_RECORDS: string = 'mood_records';

interface MoodRecord {
  time: string;
  mood: string;
  score: number;
  icon: string;
}

interface ProfileRaw {
  nickname?: string;
  job?: string;
  mbti?: string;
}

@Entry
@Component
struct Pet {
  @State templateId: string = 'fish_blue';
  @State petName: string = '小蓝';
  @State level: number = 1;
  @State exp: number = 0;
  @State hunger: number = 80;
  @State affection: number = 10;
  @State unlocked: string[] = [];
  @State expression: string = 'calm';
  @State bubble: string = '';
  @State bubbleVisible: boolean = false;
  @State posX: number = 60;
  @State posY: number = 140;
  @State facing: number = 1;
  @State rotation: number = 0;
  @State squashY: number = 1;
  @State areaW: number = 360;
  @State areaH: number = 420;
  @State showTemplates: boolean = false;
  @State hint: string = '记忆：正在读取今天的情绪…';
  @State moodBand: string = 'neutral';
  @State previewMode: boolean = false;

  private walkTimer: number = -1;
  private idleTimer: number = -1;
  private bubbleTimer: number = -1;
  private dragStartX: number = 0;
  private dragStartY: number = 0;
  private dragging: boolean = false;
  private profileJob: string = '';
  private profileMbti: string = '';
  private nick: string = '';
  private moodName: string = '';
  private ownedTemplateId: string = 'fish_blue';

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  aboutToAppear(): void {
    this.loadAll();
    this.scheduleWalk();
    this.scheduleIdle();
  }

  onPageShow(): void {
    this.unlocked = loadUnlocks(this.ctx());
  }

  aboutToDisappear(): void {
    this.stopTimers();
  }

  // ---------------- 数据加载 ----------------

  loadAll(): void {
    const ctx: common.UIAbilityContext = this.ctx();
    const state: PetState = loadPetState(ctx);
    this.templateId = state.templateId;
    this.petName = state.petName;
    this.level = state.level;
    this.exp = state.exp;
    this.hunger = state.hunger;
    this.affection = state.affection;
    this.unlocked = loadUnlocks(ctx);
    this.ownedTemplateId = state.templateId;
    let known: boolean = false;
    for (let i = 0; i < TEMPLATES.length; i++) {
      if (TEMPLATES[i].id === state.templateId) {
        known = true;
      }
    }
    if (!known) {
      this.templateId = 'fish_blue';
      this.ownedTemplateId = 'fish_blue';
    }
    this.previewMode = false;
    this.loadProfile(ctx);
    this.loadMood(ctx);
    updatePetCards(ctx);
    const bandLine: string = moodLineFor(this.moodBand, this.nick, this.profileJob,
      this.profileMbti, this.moodNameForBubble());
    this.showBubble(bandLine, 4200);
  }

  loadProfile(ctx: common.UIAbilityContext): void {
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const raw: string = store.getSync(KEY_PROFILE, '') as string;
      if (raw.length > 0) {
        const p: ProfileRaw = JSON.parse(raw) as ProfileRaw;
        if (p.nickname !== undefined) {
          this.nick = p.nickname;
        }
        if (p.job !== undefined) {
          this.profileJob = p.job;
        }
        if (p.mbti !== undefined) {
          this.profileMbti = p.mbti;
        }
      }
    } catch (err) {
      console.error(`[Pet] loadProfile failed: ${JSON.stringify(err)}`);
    }
    if (this.nick.length === 0) {
      const nickRaw: string | undefined = AppStorage.get<string>('userNickname');
      this.nick = nickRaw === undefined ? '' : nickRaw;
    }
    if (this.profileJob.length === 0) {
      const jobRaw: string | undefined = AppStorage.get<string>('userJob');
      this.profileJob = jobRaw === undefined ? '' : jobRaw;
    }
    if (this.profileMbti.length === 0) {
      const mbtiRaw: string | undefined = AppStorage.get<string>('userMbti');
      this.profileMbti = mbtiRaw === undefined ? '' : mbtiRaw;
    }
  }

  loadMood(ctx: common.UIAbilityContext): void {
    let score: number = 60;
    let mood: string = '';
    let todayCount: number = 0;
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const raw: string = store.getSync(KEY_RECORDS, '[]') as string;
      const list: MoodRecord[] = JSON.parse(raw) as MoodRecord[];
      if (list.length > 0) {
        const last: MoodRecord = list[list.length - 1];
        score = last.score;
        mood = last.mood;
      }
      const now: Date = new Date();
      const prefix: string = `${now.getMonth() + 1}月${now.getDate()}日`;
      for (let i = 0; i < list.length; i++) {
        if (list[i].time.indexOf(prefix) === 0) {
          todayCount += 1;
        }
      }
    } catch (err) {
      console.error(`[Pet] loadMood failed: ${JSON.stringify(err)}`);
    }
    this.moodBand = moodBandOf(score);
    this.expression = this.bandExpression(this.moodBand);
    this.moodName = mood;
    if (mood.length > 0) {
      this.hint = `记忆：今天「${mood}」（${score} 分）`;
      if (todayCount > 1) {
        this.hint += ` · 打卡 ${todayCount} 次`;
      }
    } else {
      this.hint = '记忆：今天还没有心情打卡';
    }
  }

  moodNameForBubble(): string {
    if (this.moodName.length > 0) {
      return this.moodName;
    }
    return '日常';
  }

  bandExpression(band: string): string {
    if (band === 'happy') {
      return 'happy';
    }
    if (band === 'sad') {
      return 'sad';
    }
    return 'calm';
  }

  private unlockedActions(): string[] {
    const result: string[] = [];
    for (let i = 0; i < ACTIONS.length; i++) {
      const id: string = ACTIONS[i].id;
      if (id === 'walk') {
        continue;
      }
      if (ACTIONS[i].free || this.isUnlocked(id)) {
        result.push(id);
      }
    }
    return result;
  }

  private isUnlocked(id: string): boolean {
    return this.unlocked.indexOf(id) >= 0;
  }

  // ---------------- 定时与移动 ----------------

  scheduleWalk(): void {
    this.walkTimer = setTimeout(() => {
      if (!this.dragging) {
        this.randomWalk();
      }
      this.scheduleWalk();
    }, 3500 + Math.random() * 3000);
  }

  scheduleIdle(): void {
    this.idleTimer = setTimeout(() => {
      if (!this.dragging) {
        const actions: string[] = this.unlockedActions();
        if (actions.length > 0) {
          this.runAction(actions[Math.floor(Math.random() * actions.length)]);
        }
      }
      this.scheduleIdle();
    }, 6000 + Math.random() * 5000);
  }

  stopTimers(): void {
    if (this.walkTimer !== -1) {
      clearTimeout(this.walkTimer);
      this.walkTimer = -1;
    }
    if (this.idleTimer !== -1) {
      clearTimeout(this.idleTimer);
      this.idleTimer = -1;
    }
    if (this.bubbleTimer !== -1) {
      clearTimeout(this.bubbleTimer);
      this.bubbleTimer = -1;
    }
  }

  clampX(v: number): number {
    const maxX: number = Math.max(6, this.areaW - 206);
    return Math.min(Math.max(v, 6), maxX);
  }

  clampY(v: number): number {
    const maxY: number = Math.max(80, this.areaH - 210);
    return Math.min(Math.max(v, 80), maxY);
  }

  randomWalk(): void {
    const tx: number = 6 + Math.random() * Math.max(1, this.areaW - 212);
    const ty: number = 80 + Math.random() * Math.max(1, this.areaH - 300);
    this.walkTo(this.clampX(tx), this.clampY(ty));
  }

  walkTo(tx: number, ty: number): void {
    this.facing = tx >= this.posX ? 1 : -1;
    this.getUIContext().animateTo({ duration: 900 + Math.random() * 700, curve: Curve.EaseInOut }, () => {
      this.posX = tx;
      this.posY = ty;
    });
  }

  runAction(id: string): void {
    if (id === 'jump' || id === 'confetti') {
      if (id === 'confetti') {
        this.showBubble('🎉✨', 1800);
      }
      const baseY: number = this.posY;
      this.getUIContext().animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
        this.posY = Math.max(40, baseY - 30);
      });
      setTimeout(() => {
        this.getUIContext().animateTo({ duration: 260, curve: Curve.EaseIn }, () => {
          this.posY = baseY;
          this.squashY = 0.9;
        });
        setTimeout(() => {
          this.getUIContext().animateTo({ duration: 140, curve: Curve.Linear }, () => {
            this.squashY = 1;
          });
        }, 160);
      }, 240);
      return;
    }
    if (id === 'spin') {
      this.getUIContext().animateTo({ duration: 700, curve: Curve.EaseInOut }, () => {
        this.rotation = 360;
      });
      setTimeout(() => {
        this.rotation = 0;
      }, 760);
      return;
    }
    if (id === 'roll') {
      const startX: number = this.posX;
      this.getUIContext().animateTo({ duration: 900, curve: Curve.EaseInOut }, () => {
        this.rotation = 720;
        this.posX = this.clampX(startX + (Math.random() > 0.5 ? 90 : -90));
      });
      setTimeout(() => {
        this.rotation = 0;
      }, 960);
      return;
    }
    if (id === 'sleep') {
      if (this.isUnlocked('sleepy') || this.isFreeExpression('sleepy')) {
        this.expression = 'sleepy';
      }
      this.showBubble('Zzz…', 2600);
      setTimeout(() => {
        this.expression = this.bandExpression(this.moodBand);
      }, 2700);
      return;
    }
  }

  isFreeExpression(id: string): boolean {
    for (let i = 0; i < EXPRESSIONS.length; i++) {
      if (EXPRESSIONS[i].id === id) {
        return EXPRESSIONS[i].free;
      }
    }
    return false;
  }

  setExpression(id: string): void {
    if (this.isFreeExpression(id) || this.isUnlocked(id)) {
      this.expression = id;
    }
  }

  // ---------------- 交互 ----------------

  showBubble(text: string, ms: number = 2600): void {
    if (text.length === 0) {
      return;
    }
    this.bubble = text;
    this.bubbleVisible = true;
    if (this.bubbleTimer !== -1) {
      clearTimeout(this.bubbleTimer);
    }
    this.bubbleTimer = setTimeout(() => {
      this.bubbleVisible = false;
    }, ms);
  }

  showToast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      console.error(`[Pet] showToast failed: ${JSON.stringify(err)}`);
    }
  }

  poke(): void {
    const lines: string[] = ['嘿嘿～', '别戳啦！', '在呢在呢。', '好痒哦～', '再戳就要生气啦！'];
    this.showBubble(lines[Math.floor(Math.random() * lines.length)], 2200);
    this.setExpression(Math.random() > 0.5 ? 'happy' : 'calm');
    this.affection += 2;
    if (this.affection > 100) {
      this.affection = 100;
    }
    this.persist();
  }

  feed(): void {
    this.hunger = 100;
    this.exp += 20;
    this.affection += 5;
    if (this.affection > 100) {
      this.affection = 100;
    }
    this.showBubble('好好吃！', 2000);
    while (this.exp >= expNeed(this.level)) {
      this.exp -= expNeed(this.level);
      this.level += 1;
      this.showBubble(`升级啦！Lv.${this.level}`, 2600);
    }
    this.persist();
  }

  persist(): void {
    const state: PetState = {
      templateId: this.ownedTemplateId,
      petName: this.petName,
      level: this.level,
      exp: this.exp,
      hunger: this.hunger,
      affection: this.affection
    };
    savePetState(this.ctx(), state);
    updatePetCards(this.ctx());
  }

  selectTemplate(t: PetTemplate): void {
    if (t.free || this.isUnlocked(t.id)) {
      this.templateId = t.id;
      this.ownedTemplateId = t.id;
      this.previewMode = false;
      this.showBubble(`换成了「${t.name}」`, 2000);
      this.persist();
      return;
    }
    this.templateId = t.id;
    this.previewMode = true;
    this.showBubble(`预览「${t.name}」 ${t.price}`, 2600);
  }

  unlockCurrentTemplate(): void {
    const t: PetTemplate = this.currentTemplate();
    if (t.free || this.isUnlocked(t.id)) {
      this.previewMode = false;
      this.templateId = this.ownedTemplateId;
      return;
    }
    this.unlocked.push(t.id);
    saveUnlocks(this.ctx(), this.unlocked);
    this.ownedTemplateId = t.id;
    this.previewMode = false;
    this.persist();
    this.showBubble(`已解锁「${t.name}」（演示）`, 2600);
  }

  exitPreview(): void {
    if (!this.previewMode) {
      return;
    }
    this.previewMode = false;
    this.templateId = this.ownedTemplateId;
  }

  openShop(): void {
    this.getUIContext().getRouter().pushUrl({ url: 'pages/PetShop' });
  }

  // ---------------- 构建 ----------------

  currentTemplate(): PetTemplate {
    return findTemplate(this.templateId);
  }

  petStyle(): string {
    return 'soft';
  }

  bodyRes(): Resource {
    switch (this.templateId) {
      case 'cat_mochi':
        return $r('app.media.pet_body_cat');
      case 'slime_mint':
        return $r('app.media.pet_body_slime');
      case 'shiba':
        return $r('app.media.pet_body_shiba');
      case 'rabbit':
        return $r('app.media.pet_body_rabbit');
      case 'penguin':
        return $r('app.media.pet_body_penguin');
      case 'panda':
        return $r('app.media.pet_body_panda');
      case 'dino':
        return $r('app.media.pet_body_dino');
      default:
        return $r('app.media.pet_body_fish');
    }
  }

  eyesRes(): Resource {
    const style: string = this.petStyle();
    if (style === 'soft') {
      switch (this.expression) {
        case 'happy':
          return $r('app.media.pet_eyes_soft_happy');
        case 'sad':
          return $r('app.media.pet_eyes_soft_sad');
        case 'sleepy':
          return $r('app.media.pet_eyes_soft_sleepy');
        case 'surprised':
          return $r('app.media.pet_eyes_soft_surprised');
        case 'angry':
          return $r('app.media.pet_eyes_soft_angry');
        default:
          return $r('app.media.pet_eyes_soft_calm');
      }
    }
    if (style === 'thick') {
      switch (this.expression) {
        case 'happy':
          return $r('app.media.pet_eyes_thick_happy');
        case 'sad':
          return $r('app.media.pet_eyes_thick_sad');
        case 'sleepy':
          return $r('app.media.pet_eyes_thick_sleepy');
        case 'surprised':
          return $r('app.media.pet_eyes_thick_surprised');
        case 'angry':
          return $r('app.media.pet_eyes_thick_angry');
        default:
          return $r('app.media.pet_eyes_thick_calm');
      }
    }
    switch (this.expression) {
      case 'happy':
        return $r('app.media.pet_eyes_happy');
      case 'sad':
        return $r('app.media.pet_eyes_sad');
      case 'sleepy':
        return $r('app.media.pet_eyes_sleepy');
      case 'surprised':
        return $r('app.media.pet_eyes_surprised');
      case 'angry':
        return $r('app.media.pet_eyes_angry');
      default:
        return $r('app.media.pet_eyes_calm');
    }
  }


  mouthRes(): Resource {
    const style: string = this.petStyle();
    if (style === 'soft') {
      switch (this.expression) {
        case 'happy':
          return $r('app.media.pet_mouth_soft_happy');
        case 'sad':
          return $r('app.media.pet_mouth_soft_sad');
        case 'sleepy':
          return $r('app.media.pet_mouth_soft_sleepy');
        case 'surprised':
          return $r('app.media.pet_mouth_soft_surprised');
        case 'angry':
          return $r('app.media.pet_mouth_soft_angry');
        default:
          return $r('app.media.pet_mouth_soft_calm');
      }
    }
    if (style === 'thick') {
      switch (this.expression) {
        case 'happy':
          return $r('app.media.pet_mouth_thick_happy');
        case 'sad':
          return $r('app.media.pet_mouth_thick_sad');
        case 'sleepy':
          return $r('app.media.pet_mouth_thick_sleepy');
        case 'surprised':
          return $r('app.media.pet_mouth_thick_surprised');
        case 'angry':
          return $r('app.media.pet_mouth_thick_angry');
        default:
          return $r('app.media.pet_mouth_thick_calm');
      }
    }
    switch (this.expression) {
      case 'happy':
        return $r('app.media.pet_mouth_happy');
      case 'sad':
        return $r('app.media.pet_mouth_sad');
      case 'sleepy':
        return $r('app.media.pet_mouth_sleepy');
      case 'surprised':
        return $r('app.media.pet_mouth_surprised');
      case 'angry':
        return $r('app.media.pet_mouth_angry');
      default:
        return $r('app.media.pet_mouth_calm');
    }
  }


  @Builder
  TopBar() {
    Row() {
      Button('‹')
        .width(38)
        .height(38)
        .fontSize(20)
        .fontColor('#FFFFFF')
        .backgroundColor('#26FFFFFF')
        .borderRadius(19)
        .onClick(() => {
          this.getUIContext().getRouter().back();
        })

      Text('我的宠物')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .layoutWeight(1)
        .textAlign(TextAlign.Center)

      Button('🛒')
        .width(38)
        .height(38)
        .fontSize(16)
        .backgroundColor('#26FFFFFF')
        .borderRadius(19)
        .onClick(() => {
          this.openShop();
        })
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 54, bottom: 8 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  StatChip(label: string, value: string, color: string) {
    Column() {
      Text(value)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      Text(label)
        .fontSize(9)
        .fontColor('#8CFFFFFF')
        .margin({ top: 2 })
    }
    .width(66)
    .padding({ top: 8, bottom: 8 })
    .borderRadius(14)
    .backgroundColor('#1FFFFFFF')
    .border({ width: 1, color: '#26FFFFFF' })
  }

  @Builder
  StatusPanel() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        this.StatChip('等级', `Lv.${this.level}`, '#C9B8FF')
        this.StatChip('经验', `${this.exp}/${expNeed(this.level)}`, '#9FE8C8')
        this.StatChip('饥饿', `${this.hunger}`, '#FFD86B')
        this.StatChip('亲密', `${this.affection}`, '#FF9FB2')
      }
      .width('100%')

      Text(this.hint)
        .fontSize(11)
        .fontColor('#8CFFFFFF')
        .width('100%')



      if (this.previewMode) {
        Row({ space: 8 }) {
          Text(`预览中：${this.currentTemplate().name} ${this.currentTemplate().price}`)
            .fontSize(11)
            .fontColor('#FFD86B')
          Blank()
          Button('退出预览')
            .height(28)
            .fontSize(11)
            .fontColor('#FFFFFF')
            .backgroundColor('#26FFFFFF')
            .borderRadius(14)
            .onClick(() => {
              this.exitPreview();
            })
          Button(`解锁 ${this.currentTemplate().price}`)
            .height(28)
            .fontSize(11)
            .fontColor('#2B2140')
            .backgroundColor('#FFD86B')
            .borderRadius(14)
            .onClick(() => {
              this.unlockCurrentTemplate();
            })
        }
        .width('100%')
        .padding({ left: 10, right: 10 })
        .borderRadius(12)
        .backgroundColor('#1AFFD86B')
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 6 })
  }

  @Builder
  BubbleLayer() {
    Column() {
      if (this.bubbleVisible) {
        Text(this.bubble)
          .fontSize(12)
          .fontColor('#2B2140')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor('#F2F7F5FF')
          .borderRadius(14)
          .maxLines(3)
          .margin({ bottom: 6 })
      }
    }
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  PetEyes() {
    Stack() {
      if (this.expression === 'sleepy') {
        Row()
          .width(16)
          .height(3)
          .borderRadius(2)
          .backgroundColor('#2B2140')
          .offset({ x: -26, y: -8 })

        Row()
          .width(16)
          .height(3)
          .borderRadius(2)
          .backgroundColor('#2B2140')
          .offset({ x: 26, y: -8 })
      } else if (this.expression === 'surprised') {
        Column().width(28).height(28).borderRadius(14).backgroundColor('#FFFFFF').offset({ x: -28, y: -10 })
        Column().width(28).height(28).borderRadius(14).backgroundColor('#FFFFFF').offset({ x: 28, y: -10 })
        Column().width(10).height(10).borderRadius(5).backgroundColor('#2B2140').offset({ x: -24, y: -6 })
        Column().width(10).height(10).borderRadius(5).backgroundColor('#2B2140').offset({ x: 24, y: -6 })
      } else if (this.expression === 'angry') {
        Column().width(22).height(22).borderRadius(11).backgroundColor('#FFFFFF').offset({ x: -26, y: -8 })
        Column().width(22).height(22).borderRadius(11).backgroundColor('#FFFFFF').offset({ x: 26, y: -8 })
        Column().width(8).height(8).borderRadius(4).backgroundColor('#2B2140').offset({ x: -24, y: -4 })
        Column().width(8).height(8).borderRadius(4).backgroundColor('#2B2140').offset({ x: 24, y: -4 })
        Row()
          .width(20)
          .height(3)
          .borderRadius(2)
          .backgroundColor('#2B2140')
          .rotate({ angle: 18 })
          .offset({ x: -28, y: -22 })
        Row()
          .width(20)
          .height(3)
          .borderRadius(2)
          .backgroundColor('#2B2140')
          .rotate({ angle: -18 })
          .offset({ x: 28, y: -22 })
      } else {
        Column().width(24).height(24).borderRadius(12).backgroundColor('#FFFFFF').offset({ x: -26, y: -8 })
        Column().width(24).height(24).borderRadius(12).backgroundColor('#FFFFFF').offset({ x: 26, y: -8 })
        Column().width(9).height(9).borderRadius(4).backgroundColor('#2B2140').offset({ x: -22, y: -4 })
        Column().width(9).height(9).borderRadius(4).backgroundColor('#2B2140').offset({ x: 22, y: -4 })
        Column().width(4).height(4).borderRadius(2).backgroundColor('#FFFFFF').offset({ x: -18, y: -7 })
        Column().width(4).height(4).borderRadius(2).backgroundColor('#FFFFFF').offset({ x: 18, y: -7 })
        if (this.expression === 'sad') {
          Column().width(8).height(12).borderRadius(4).backgroundColor('#7EC8E3').offset({ x: -26, y: 10 })
        }
      }
    }
    .width(120)
    .height(40)
  }

  @Builder
  PetMouth() {
    Stack() {
      if (this.expression === 'sad') {
        Path()
          .width(20)
          .height(10)
          .commands('M0 8 Q 10 -2 20 8')
          .stroke('#2B2140')
          .strokeWidth(3)
      } else if (this.expression === 'surprised') {
        Column().width(10).height(10).borderRadius(5).backgroundColor('#2B2140')
      } else if (this.expression === 'angry') {
        Row()
          .width(18)
          .height(3)
          .borderRadius(2)
          .backgroundColor('#2B2140')
      } else if (this.expression === 'sleepy') {
        Text('💤')
          .fontSize(16)
          .offset({ x: 26, y: -26 })
        Path()
          .width(14)
          .height(8)
          .commands('M0 4 Q 7 0 14 4')
          .stroke('#2B2140')
          .strokeWidth(3)
      } else {
        Path()
          .width(20)
          .height(10)
          .commands('M0 0 Q 10 12 20 0')
          .stroke('#2B2140')
          .strokeWidth(3)
      }
    }
    .width(40)
    .height(16)
    .offset({ y: 16 })
  }

  @Builder
  PetBody() {
    Stack() {
      Image(this.bodyRes())
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Contain)

      Image(this.eyesRes())
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Contain)

      if (this.templateId !== 'penguin') {
        Image(this.mouthRes())
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
      }
    }
    .width(200)
    .height(200)
    .scale({ x: this.facing, y: this.squashY })
    .rotate({ angle: this.rotation })
    .onClick(() => {
      this.poke();
    })
    .gesture(
      PanGesture()
        .onActionStart(() => {
          this.dragStartX = this.posX;
          this.dragStartY = this.posY;
          this.dragging = true;
        })
        .onActionUpdate((event: GestureEvent) => {
          this.posX = this.clampX(this.dragStartX + event.offsetX);
          this.posY = this.clampY(this.dragStartY + event.offsetY);
        })
        .onActionEnd(() => {
          this.dragging = false;
          this.getUIContext().animateTo({ duration: 120, curve: Curve.EaseOut }, () => {
            this.squashY = 0.9;
          });
          setTimeout(() => {
            this.getUIContext().animateTo({ duration: 160, curve: Curve.EaseOut }, () => {
              this.squashY = 1;
            });
          }, 140);
          this.showBubble('放我下来啦～', 2000);
        })
    )
  }


  @Builder
  PetLayer() {
    Column() {
      this.BubbleLayer()
      this.PetBody()
    }
    .alignItems(HorizontalAlign.Center)
    .position({ x: this.posX, y: this.posY })
  }

  @Builder
  Decor() {
    Stack() {
      Column()
        .width(240)
        .height(240)
        .borderRadius(120)
        .backgroundColor('#6A5ACD')
        .opacity(0.22)
        .offset({ x: -90, y: -70 })

      Column()
        .width(160)
        .height(160)
        .borderRadius(80)
        .backgroundColor('#FF8FB1')
        .opacity(0.14)
        .offset({ x: this.areaW - 140, y: -40 })

      Column()
        .width('100%')
        .height(1)
        .backgroundColor('#26FFFFFF')
        .position({ x: 0, y: this.areaH - 16 })
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  TemplateCard(t: PetTemplate) {
    Column() {
      Text(t.emoji)
        .fontSize(24)
      Text(t.name)
        .fontSize(10)
        .fontColor('#FFFFFF')
        .margin({ top: 4 })
        .maxLines(1)
      Text(t.free ? '免费' : (this.isUnlocked(t.id) ? '已解锁' : t.price))
        .fontSize(9)
        .fontColor(t.free || this.isUnlocked(t.id) ? '#9FE8C8' : '#FFD86B')
        .margin({ top: 3 })
    }
    .width(74)
    .height(74)
    .justifyContent(FlexAlign.Center)
    .borderRadius(16)
    .backgroundColor(this.templateId === t.id ? '#4D6A5ACD' : '#1AFFFFFF')
    .border({ width: this.templateId === t.id ? 1.5 : 1, color: this.templateId === t.id ? '#C9B8FF' : '#33FFFFFF' })
    .onClick(() => {
      this.selectTemplate(t);
    })
  }

  @Builder
  BottomPanel() {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        Button('🍚 喂食')
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#4D6A5ACD')
          .borderRadius(22)
          .onClick(() => {
            this.feed();
          })

        Button('👆 戳一戳')
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#26FFFFFF')
          .borderRadius(22)
          .onClick(() => {
            this.poke();
          })

        Button('👕 换形象')
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#26FFFFFF')
          .borderRadius(22)
          .onClick(() => {
            this.showTemplates = !this.showTemplates;
          })
      }
      .width('100%')

      if (this.showTemplates) {
        Scroll() {
          Row({ space: 8 }) {
            ForEach(TEMPLATES, (t: PetTemplate) => {
              this.TemplateCard(t)
            }, (t: PetTemplate) => t.id)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 26 })
  }

  build() {
    Column() {
      this.TopBar()
      this.StatusPanel()

      Stack({ alignContent: Alignment.TopStart }) {
        this.Decor()
        this.PetLayer()
      }
      .layoutWeight(1)
      .width('100%')
      .onAreaChange((oldValue: Area, newValue: Area) => {
        const w: number = newValue.width as number;
        const h: number = newValue.height as number;
        if (w > 0) {
          this.areaW = w;
        }
        if (h > 0) {
          this.areaH = h;
        }
        this.posX = this.clampX(this.posX);
        this.posY = this.clampY(this.posY);
      })

      this.BottomPanel()
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      direction: GradientDirection.Bottom,
      colors: [[0xFF1A1B41, 0.0], [0xFF4A3B52, 0.55], [0xFF2D1E3E, 1.0]]
    })
  }
}
