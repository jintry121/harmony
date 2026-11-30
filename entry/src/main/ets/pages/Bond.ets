import { common } from '@kit.AbilityKit';
import { BondStore, BondStage } from '../common/BondStore';

/**
 * 成长足迹：纯文字页面。
 * 只展示三项：当前羁绊等级、累计发送消息数、该等级的羁绊描述。
 * 无付费、无解锁、无图片、无音效、无主题。
 */
@Entry
@Component
struct Bond {
  @State level: number = 1;
  @State title: string = '初识';
  @State count: number = 0;
  @State desc: string = '刚刚相遇，我们慢慢认识吧';

  onPageShow(): void {
    this.refresh();
  }

  ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  refresh(): void {
    const n: number = BondStore.load(this.ctx());
    const lv: number = BondStore.levelOf(n);
    const stage: BondStage = BondStore.stageOf(lv);
    this.count = n;
    this.level = lv;
    this.title = stage.title;
    this.desc = stage.desc;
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

        Text('成长足迹')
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

      Column({ space: 26 }) {
        Column({ space: 8 }) {
          Text(`Lv.${this.level}`)
            .fontSize(44)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
          Text(this.title)
            .fontSize(16)
            .fontColor('#C9B8FF')
        }
        .width('100%')
        .padding({ top: 40, bottom: 34 })
        .borderRadius(22)
        .backgroundColor('#1FFFFFFF')
        .border({ width: 1, color: '#26FFFFFF' })

        Column({ space: 6 }) {
          Text('累计发送')
            .fontSize(12)
            .fontColor('#8CFFFFFF')
          Text(`${this.count} 条消息`)
            .fontSize(26)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
        }
        .width('100%')
        .padding(22)
        .borderRadius(18)
        .backgroundColor('#1AFFFFFF')
        .border({ width: 1, color: '#26FFFFFF' })

        Column({ space: 8 }) {
          Text('此刻的我们')
            .fontSize(12)
            .fontColor('#8CFFFFFF')
          Text(this.desc)
            .fontSize(15)
            .lineHeight(26)
            .fontColor('#FFFFFF')
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .padding(22)
        .borderRadius(18)
        .backgroundColor('#1AFFFFFF')
        .border({ width: 1, color: '#26FFFFFF' })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 10 })
      .alignItems(HorizontalAlign.Center)

      Blank()
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      direction: GradientDirection.Bottom,
      colors: [[0xFF1A1B41, 0.0], [0xFF4A3B52, 0.5], [0xFF2D1E3E, 1.0]]
    })
    .alignItems(HorizontalAlign.Center)
  }
}
