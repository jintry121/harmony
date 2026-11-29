import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AudioBus } from '../common/AudioBus';

const PREF_NAME: string = 'heartbox_store';
const KEY_RECORDS: string = 'mood_records';

interface MoodItem {
  name: string;
  score: number;
  cat: string;
  dog: string;
  c1: string;
  c2: string;
}

interface MoodRecord {
  time: string;
  mood: string;
  score: number;
  icon: string;
}

const MOODS: MoodItem[] = [
  { name: '狂喜', score: 90, cat: '😻', dog: '🐶', c1: '#FF8FB1', c2: '#FFB86B' },
  { name: '开心', score: 80, cat: '😸', dog: '🐕', c1: '#FFD86B', c2: '#FF9F43' },
  { name: '期待', score: 70, cat: '😽', dog: '🦮', c1: '#7BD389', c2: '#38B6A0' },
  { name: '平静', score: 60, cat: '😺', dog: '🐩', c1: '#8FB8FF', c2: '#6A8CFF' },
  { name: '疲惫', score: 40, cat: '😼', dog: '🐶', c1: '#9AA7C7', c2: '#7C8AA8' },
  { name: '焦虑', score: 30, cat: '🙀', dog: '🐕', c1: '#C39BD3', c2: '#8E7CC3' },
  { name: '委屈', score: 20, cat: '😿', dog: '🦮', c1: '#9BC7E4', c2: '#6A9EC7' },
  { name: '愤怒', score: 10, cat: '😾', dog: '🐩', c1: '#FF7B7B', c2: '#D9534F' }
];

@Entry
@Component
struct CheckIn {
  @State theme: number = 0;
  @State selected: number = -1;
  @State showSuccess: boolean = false;
  @State successScale: number = 0.7;

  toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      console.error(`[HeartBox] showToast failed: ${JSON.stringify(err)}`);
    }
  }

  iconOf(m: MoodItem): string {
    if (this.theme === 0) {
      return m.cat;
    }
    if (this.theme === 1) {
      return m.dog;
    }
    return '';
  }

  save(): void {
    if (this.selected < 0) {
      this.toast('先选一个此刻的心情吧');
      return;
    }
    const m: MoodItem = MOODS[this.selected];
    const now: Date = new Date();
    const timeStr: string = `${now.getMonth() + 1}月${now.getDate()}日 ` +
      `${now.getHours()}:${now.getMinutes().toString().padStart(2, '0')}`;

    const record: MoodRecord = {
      time: timeStr,
      mood: m.name,
      score: m.score,
      icon: this.iconOf(m)
    };

    try {
      const ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const raw: string = store.getSync(KEY_RECORDS, '[]') as string;
      const list: MoodRecord[] = JSON.parse(raw) as MoodRecord[];
      list.push(record);
      store.putSync(KEY_RECORDS, JSON.stringify(list));
      store.flush();
      try {
        AudioBus.playSfx(this.getUIContext().getHostContext() as common.UIAbilityContext, 'tap');
      } catch (err) {
        console.error(`[HeartBox] sfx failed: ${JSON.stringify(err)}`);
      }
      this.showSuccess = true;
      this.getUIContext().animateTo({ duration: 420, curve: Curve.EaseOut }, () => {
        this.successScale = 1;
      });
      setTimeout(() => {
        this.getUIContext().getRouter().back();
      }, 1300);
    } catch (err) {
      console.error(`[HeartBox] saveMood failed: ${JSON.stringify(err)}`);
      this.toast('保存失败，请稍后重试');
    }
  }

  @Builder
  ThemeButton(index: number, emoji: string, label: string) {
    Column() {
      Text(emoji).fontSize(18)
      Text(label).fontSize(10).fontColor(this.theme === index ? '#FFFFFF' : '#99FFFFFF').margin({ top: 2 })
    }
    .width(64)
    .height(52)
    .justifyContent(FlexAlign.Center)
    .borderRadius(16)
    .backgroundColor(this.theme === index ? '#4D6A5ACD' : '#1AFFFFFF')
    .border({ width: 1, color: this.theme === index ? '#C9B8FF' : '#33FFFFFF' })
    .onClick(() => {
      this.theme = index;
    })
  }

  @Builder
  MoodCard(index: number) {
    Column() {
      if (this.theme === 2) {
        Column()
          .width(46)
          .height(46)
          .borderRadius(14)
          .linearGradient({
            direction: GradientDirection.RightBottom,
            colors: [[MOODS[index].c1, 0.0], [MOODS[index].c2, 1.0]]
          })
      } else {
        Text(this.iconOf(MOODS[index]))
          .fontSize(30)
          .height(46)
      }

      Text(MOODS[index].name)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .margin({ top: 6 })

      Text(`${MOODS[index].score}`)
        .fontSize(10)
        .fontColor('#99FFFFFF')
        .margin({ top: 2 })
    }
    .width('23.5%')
    .height(104)
    .justifyContent(FlexAlign.Center)
    .borderRadius(18)
    .backgroundColor(this.selected === index ? '#4D6A5ACD' : '#1AFFFFFF')
    .border({ width: this.selected === index ? 1.5 : 1, color: this.selected === index ? '#C9B8FF' : '#33FFFFFF' })
    .shadow({ radius: this.selected === index ? 18 : 0, color: '#B36A5ACD', offsetX: 0, offsetY: 6 })
    .scale({ x: this.selected === index ? 1.08 : 1, y: this.selected === index ? 1.08 : 1 })
    .animation({ duration: 220, curve: Curve.EaseOut })
    .onClick(() => {
      this.selected = index;
    })
  }

  @Builder
  SuccessLayer() {
    if (this.showSuccess) {
      Column() {
        Column() {
          // 素材预留：圆形插画就位后替换为 Image($r('app.media.checkin_success')).objectFit(ImageFit.Contain)
          Text('🌸')
            .fontSize(44)
          Text('记下啦')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .margin({ top: 10 })
          Text('今天的心情，我收好了')
            .fontSize(12)
            .fontColor('#B3FFFFFF')
            .margin({ top: 6 })
        }
        .padding({ left: 34, right: 34, top: 26, bottom: 26 })
        .borderRadius(26)
        .backgroundColor('#CC1A1B41')
        .backdropBlur(20)
        .border({ width: 1, color: '#33FFFFFF' })
        .scale({ x: this.successScale, y: this.successScale })
        .opacity(this.successScale)
        .shadow({ radius: 30, color: '#66000000', offsetX: 0, offsetY: 12 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#59000000')
      .hitTestBehavior(HitTestMode.Block)
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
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

        Text('心情打卡')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank().width(38)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 52, bottom: 10 })
      .alignItems(VerticalAlign.Center)

      Text('今天心情怎么样？')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ top: 6 })

      Text('选一个最接近的，它会进入你的情绪图谱')
        .fontSize(12)
        .fontColor('#8CFFFFFF')
        .margin({ top: 6, bottom: 16 })

      Row({ space: 10 }) {
        this.ThemeButton(0, '🐱', '猫咪')
        this.ThemeButton(1, '🐶', '修狗')
        this.ThemeButton(2, '✨', '极简')
      }
      .margin({ bottom: 22 })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(MOODS, (item: MoodItem, index: number) => {
          this.MoodCard(index)
        }, (item: MoodItem, index: number) => `${item.name}_${index}`)
      }
      .width('90%')

      Blank()

      Button(this.selected >= 0 ? `记录「${MOODS[this.selected].name}」` : '请选择一种心情')
        .width('86%')
        .height(48)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .backgroundColor(this.selected >= 0 ? '#6A5ACD' : '#33FFFFFF')
        .borderRadius(24)
        .enabled(this.selected >= 0)
        .margin({ bottom: 34 })
        .onClick(() => {
          this.save();
        })
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      direction: GradientDirection.Bottom,
      colors: [[0xFF1A1B41, 0.0], [0xFF4A3B52, 0.55], [0xFF2D1E3E, 1.0]]
    })
    .alignItems(HorizontalAlign.Center)

      this.SuccessLayer()
    }
    .width('100%')
    .height('100%')
  }
}
