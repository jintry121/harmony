import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREF_NAME: string = 'heartbox_store';
const KEY_PROFILE: string = 'profile';

const JOB_TAGS: string[] = ['学生', '程序员', '设计师', '医生', '销售', '自由职业', '自媒体', '工程师'];

const HOBBY_TAGS: string[] = ['打游戏', '看番', '听歌', '运动', '美食', '旅游', '追剧', '摄影', '健身', '看书'];

const MBTI_OPTIONS: string[] = [
  'INFP', 'INFJ', 'INTP', 'INTJ',
  'ENFP', 'ENFJ', 'ENTP', 'ENTJ',
  'ISFP', 'ISFJ', 'ISTP', 'ISTJ',
  'ESFP', 'ESFJ', 'ESTP', 'ESTJ'
];

interface ProfileData {
  nickname: string;
  age: string;
  job: string;
  hobbies: string[];
  mbti: string;
  hideMoments: boolean;
}

@Entry
@Component
struct Profile {
  @State nickname: string = '';
  @State age: string = '';
  @State job: string = '';
  @State mbti: string = '';
  @State hobbies: string[] = [];
  @State hideMoments: boolean = false;
  @State customHobby: string = '';
  @State selectedJobTag: string = '';

  aboutToAppear(): void {
    this.nickname = AppStorage.get<string>('userNickname') ?? '';
    this.age = AppStorage.get<string>('userAge') ?? '';
    this.job = AppStorage.get<string>('userJob') ?? '';
    this.mbti = AppStorage.get<string>('userMbti') ?? '';

    const hide: boolean | undefined = AppStorage.get<boolean>('userHideMoments');
    this.hideMoments = hide === undefined ? false : hide;

    const raw: string | undefined = AppStorage.get<string>('userHobbies');
    if (raw !== undefined && raw.length > 0) {
      try {
        this.hobbies = JSON.parse(raw) as string[];
      } catch (err) {
        this.hobbies = [];
      }
    } else {
      const legacy: string | undefined = AppStorage.get<string>('userHobby');
      this.hobbies = legacy !== undefined && legacy.length > 0 ? [legacy] : [];
    }

    this.selectedJobTag = JOB_TAGS.indexOf(this.job) >= 0 ? this.job : '';
  }

  toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      console.error(`[HeartBox] showToast failed: ${JSON.stringify(err)}`);
    }
  }

  isHobbyOn(tag: string): boolean {
    return this.hobbies.indexOf(tag) >= 0;
  }

  toggleHobby(tag: string): void {
    const next: string[] = [];
    let removed: boolean = false;
    for (let i = 0; i < this.hobbies.length; i++) {
      if (this.hobbies[i] === tag) {
        removed = true;
      } else {
        next.push(this.hobbies[i]);
      }
    }
    if (!removed) {
      next.push(tag);
    }
    this.hobbies = next;
  }

  addCustomHobby(): void {
    const v: string = this.customHobby.trim();
    if (v.length === 0) {
      return;
    }
    if (this.hobbies.indexOf(v) >= 0) {
      this.toast('这个爱好已经加过啦');
      this.customHobby = '';
      return;
    }
    this.hobbies = this.hobbies.concat([v]);
    this.customHobby = '';
  }

  pickJobTag(tag: string): void {
    this.job = tag;
    this.selectedJobTag = tag;
  }

  save(): void {
    const nick: string = this.nickname.trim();
    if (nick.length === 0) {
      this.toast('先给自己起个昵称吧');
      return;
    }
    if (this.mbti.length === 0) {
      this.toast('选一个 MBTI 类型吧');
      return;
    }

    const ageStr: string = this.age.trim();
    const jobStr: string = this.job.trim();
    const hobbies: string[] = this.hobbies.slice();
    const hobbiesJson: string = JSON.stringify(hobbies);

    AppStorage.setOrCreate<string>('userNickname', nick);
    AppStorage.setOrCreate<string>('userAge', ageStr);
    AppStorage.setOrCreate<string>('userJob', jobStr);
    AppStorage.setOrCreate<string>('userMbti', this.mbti);
    AppStorage.setOrCreate<string>('userHobbies', hobbiesJson);
    AppStorage.setOrCreate<string>('userHobby', hobbies.length > 0 ? hobbies[0] : '');
    AppStorage.setOrCreate<boolean>('userHideMoments', this.hideMoments);

    const data: ProfileData = {
      nickname: nick,
      age: ageStr,
      job: jobStr,
      hobbies: hobbies,
      mbti: this.mbti,
      hideMoments: this.hideMoments
    };

    try {
      const ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      store.putSync(KEY_PROFILE, JSON.stringify(data));
      store.flush();
    } catch (err) {
      console.error(`[HeartBox] saveProfile failed: ${JSON.stringify(err)}`);
    }

    this.toast('档案已保存');
    this.getUIContext().getRouter().back();
  }

  @Builder
  FieldLabel(text: string) {
    Text(text)
      .fontSize(12)
      .fontColor('#99FFFFFF')
      .width('100%')
      .margin({ bottom: 8, top: 18 })
  }

  @Builder
  JobChip(tag: string) {
    Text(tag)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.selectedJobTag === tag ? '#FFFFFF' : '#D9FFFFFF')
      .padding({ left: 14, right: 14, top: 7, bottom: 7 })
      .margin({ right: 8, bottom: 8 })
      .borderRadius(16)
      .backgroundColor(this.selectedJobTag === tag ? '#6A5ACD' : '#26FFFFFF')
      .border({ width: 1, color: this.selectedJobTag === tag ? '#C9B8FF' : '#3DFFFFFF' })
      .onClick(() => {
        this.pickJobTag(tag);
      })
  }

  @Builder
  HobbyChip(tag: string) {
    Text(tag)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.isHobbyOn(tag) ? '#FFFFFF' : '#D9FFFFFF')
      .padding({ left: 14, right: 14, top: 7, bottom: 7 })
      .margin({ right: 8, bottom: 8 })
      .borderRadius(16)
      .backgroundColor(this.isHobbyOn(tag) ? '#6A5ACD' : '#26FFFFFF')
      .border({ width: 1, color: this.isHobbyOn(tag) ? '#C9B8FF' : '#3DFFFFFF' })
      .onClick(() => {
        this.toggleHobby(tag);
      })
  }

  @Builder
  MbtiChip(item: string) {
    Text(item)
      .fontSize(14)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.mbti === item ? '#FFFFFF' : '#CCFFFFFF')
      .width('23.5%')
      .height(38)
      .textAlign(TextAlign.Center)
      .borderRadius(19)
      .backgroundColor(this.mbti === item ? '#6A5ACD' : '#1FFFFFFF')
      .border({ width: this.mbti === item ? 1.5 : 1, color: this.mbti === item ? '#C9B8FF' : '#33FFFFFF' })
      .shadow({ radius: this.mbti === item ? 12 : 0, color: '#996A5ACD', offsetX: 0, offsetY: 4 })
      .onClick(() => {
        this.mbti = item;
      })
  }

  build() {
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

        Text('完善我的档案')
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

      Scroll() {
        Column() {
          Text('这些信息只保存在本地，用来让陪伴更懂你。')
            .fontSize(12)
            .fontColor('#8CFFFFFF')
            .width('100%')
            .margin({ top: 6 })

          this.FieldLabel('昵称')
          TextInput({ text: this.nickname, placeholder: '怎么称呼你？' })
            .width('100%')
            .height(46)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .placeholderColor('#66FFFFFF')
            .caretColor('#C9B8FF')
            .backgroundColor('#1AFFFFFF')
            .borderRadius(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .padding({ left: 14, right: 14 })
            .onChange((value: string) => {
              this.nickname = value;
            })

          this.FieldLabel('年龄')
          TextInput({ text: this.age, placeholder: '18' })
            .type(InputType.Number)
            .width('100%')
            .height(46)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .placeholderColor('#66FFFFFF')
            .caretColor('#C9B8FF')
            .backgroundColor('#1AFFFFFF')
            .borderRadius(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .padding({ left: 14, right: 14 })
            .onChange((value: string) => {
              this.age = value;
            })

          this.FieldLabel('职业')
          TextInput({ text: this.job, placeholder: '学生 / 设计师 / 程序员…' })
            .width('100%')
            .height(46)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .placeholderColor('#66FFFFFF')
            .caretColor('#C9B8FF')
            .backgroundColor('#1AFFFFFF')
            .borderRadius(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .padding({ left: 14, right: 14 })
            .onChange((value: string) => {
              this.job = value;
              this.selectedJobTag = '';
            })

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(JOB_TAGS, (tag: string) => {
              this.JobChip(tag)
            }, (tag: string) => tag)
          }
          .width('100%')
          .margin({ top: 10 })

          this.FieldLabel('兴趣爱好（可多选）')
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(HOBBY_TAGS, (tag: string) => {
              this.HobbyChip(tag)
            }, (tag: string) => tag)
          }
          .width('100%')

          Row({ space: 8 }) {
            TextInput({ text: this.customHobby, placeholder: '自定义一个爱好…' })
              .layoutWeight(1)
              .height(40)
              .fontSize(13)
              .fontColor('#FFFFFF')
              .placeholderColor('#66FFFFFF')
              .caretColor('#C9B8FF')
              .backgroundColor('#1AFFFFFF')
              .borderRadius(12)
              .border({ width: 1, color: '#26FFFFFF' })
              .padding({ left: 12, right: 12 })
              .onChange((value: string) => {
                this.customHobby = value;
              })

            Button('添加')
              .width(64)
              .height(40)
              .fontSize(13)
              .fontColor('#FFFFFF')
              .backgroundColor('#3D6A5ACD')
              .borderRadius(12)
              .border({ width: 1, color: '#4DC9B8FF' })
              .onClick(() => {
                this.addCustomHobby();
              })
          }
          .width('100%')
          .margin({ top: 4 })

          if (this.hobbies.length > 0) {
            Text(`已选 ${this.hobbies.length} 项：${this.hobbies.join('、')}`)
              .fontSize(11)
              .fontColor('#C9B8FF')
              .width('100%')
              .margin({ top: 10 })
          }

          this.FieldLabel('MBTI 人格')
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            ForEach(MBTI_OPTIONS, (item: string) => {
              this.MbtiChip(item)
            }, (item: string) => item)
          }
          .width('100%')

          this.FieldLabel('隐私设置')
          Row() {
            Column() {
              Text('在好友墙隐藏我的动态')
                .fontSize(14)
                .fontColor('#FFFFFF')
              Text('开启后，好友墙不会展示你的第一条动态')
                .fontSize(11)
                .fontColor('#73FFFFFF')
                .margin({ top: 3 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Toggle({ type: ToggleType.Switch, isOn: this.hideMoments })
              .selectedColor('#6A5ACD')
              .switchPointColor('#FFFFFF')
              .onChange((isOn: boolean) => {
                this.hideMoments = isOn;
              })
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 12, bottom: 12 })
          .backgroundColor('#1AFFFFFF')
          .borderRadius(14)
          .border({ width: 1, color: '#26FFFFFF' })
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding({ left: 18, right: 18, bottom: 20 })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)

      Button('保存档案')
        .width('86%')
        .height(48)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .backgroundColor('#6A5ACD')
        .borderRadius(24)
        .shadow({ radius: 16, color: '#806A5ACD', offsetX: 0, offsetY: 6 })
        .margin({ top: 6, bottom: 30 })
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
  }
}
