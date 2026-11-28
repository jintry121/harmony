import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREF_NAME: string = 'heartbox_store';
const KEY_PROFILE: string = 'profile';

interface FriendPost {
  avatar: string;
  name: string;
  time: string;
  event: string;
  mood: string;
}

const FRIEND_POSTS: FriendPost[] = [
  {
    avatar: '🐰',
    name: '小鹿',
    time: '10 分钟前',
    event: '早八差点迟到，一路狂奔到教室，结果老师说今天调课。',
    mood: '😮‍💨 惊魂未定'
  },
  {
    avatar: '🐧',
    name: '阿泽',
    time: '1 小时前',
    event: '项目终于上线了，虽然熬到凌晨三点，但看到数据跑起来那一刻值了。',
    mood: '🤩 成就感爆棚'
  },
  {
    avatar: '🐻',
    name: '圆圆',
    time: '3 小时前',
    event: '一个人去吃了火锅，服务员还送了一份小甜品。',
    mood: '😊 温柔的小确幸'
  }
];

@Entry
@Component
struct Friends {
  @StorageLink('userHideMoments') hideMoments: boolean = false;

  aboutToAppear(): void {
    // 冷启动时从 Preferences 恢复隐私开关
    try {
      const ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const raw: string = store.getSync(KEY_PROFILE, '') as string;
      if (raw.length > 0) {
        const data: Record<string, Object> = JSON.parse(raw) as Record<string, Object>;
        const hide: Object | undefined = data.hideMoments;
        if (typeof hide === 'boolean') {
          this.hideMoments = hide as boolean;
        }
      }
    } catch (err) {
      console.error(`[HeartBox] loadPrivacy failed: ${JSON.stringify(err)}`);
    }
  }

  visiblePosts(): FriendPost[] {
    if (!this.hideMoments) {
      return FRIEND_POSTS;
    }
    const list: FriendPost[] = [];
    for (let i = 1; i < FRIEND_POSTS.length; i++) {
      list.push(FRIEND_POSTS[i]);
    }
    return list;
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

        Text('好友心情墙')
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

      Text(this.hideMoments ? '已为你隐藏第一条动态（隐私设置已开启）' : '看看朋友们今天过得怎么样')
        .fontSize(12)
        .fontColor(this.hideMoments ? '#C9B8FF' : '#8CFFFFFF')
        .width('100%')
        .padding({ left: 18, right: 18 })
        .margin({ bottom: 14 })

      List({ space: 14 }) {
        ForEach(this.visiblePosts(), (item: FriendPost, index: number) => {
          ListItem() {
            Column() {
              Row() {
                Text(item.avatar)
                  .fontSize(26)
                  .width(48)
                  .height(48)
                  .textAlign(TextAlign.Center)
                  .backgroundColor('#33FFFFFF')
                  .borderRadius(24)

                Column() {
                  Text(item.name)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#FFFFFF')
                  Text(item.time)
                    .fontSize(11)
                    .fontColor('#80FFFFFF')
                    .margin({ top: 3 })
                }
                .alignItems(HorizontalAlign.Start)
                .margin({ left: 12 })
                .layoutWeight(1)

                Text(item.mood)
                  .fontSize(12)
                  .fontColor('#FFFFFF')
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                  .backgroundColor('#33FFFFFF')
                  .borderRadius(12)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)

              Text(item.event)
                .fontSize(14)
                .lineHeight(23)
                .fontColor('#E6FFFFFF')
                .width('100%')
                .margin({ top: 14 })
            }
            .width('100%')
            .padding(16)
            .borderRadius(22)
            .backgroundColor('#26FFFFFF')
            .backdropBlur(16)
            .border({ width: 1, color: '#33FFFFFF' })
            .alignItems(HorizontalAlign.Start)
          }
        }, (item: FriendPost, index: number) => `${index}_${item.name}`)
      }
      .width('90%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      Button('返回首页')
        .width(150)
        .height(45)
        .fontSize(15)
        .fontColor('#FFFFFF')
        .backgroundColor('#33FFFFFF')
        .backdropBlur(10)
        .borderRadius(22)
        .border({ width: 1, color: '#40FFFFFF' })
        .margin({ top: 16, bottom: 34 })
        .onClick(() => {
          this.getUIContext().getRouter().back();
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
