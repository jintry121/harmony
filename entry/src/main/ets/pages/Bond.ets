import { common } from '@kit.AbilityKit';
import { BondStore, BOND_STAGES, BondStage } from '../common/BondStore';
import { PremiumStore, PREMIUM_ITEMS, PremiumItem } from '../common/PremiumStore';

@CustomDialog
struct PaywallDialog {
  controller?: CustomDialogController;
  @Link itemName: string;
  @Link itemDesc: string;
  @Link itemPrice: string;
  confirm: () => void = () => {
  };

  build() {
    Column() {
      Text('解锁这份小心意')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#2B2140')
        .margin({ top: 26 })

      Text(this.itemName)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#6A5ACD')
        .margin({ top: 14 })

      Text(this.itemDesc)
        .fontSize(12)
        .lineHeight(20)
        .fontColor('#6A6A80')
        .textAlign(TextAlign.Center)
        .margin({ top: 6, left: 6, right: 6 })

      Row() {
        Text(this.itemPrice)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#2B2140')
        Text(' 一次性')
          .fontSize(11)
          .fontColor('#9A9AAF')
      }
      .margin({ top: 16 })

      Text('演示版本不会真实扣费，仅打通解锁流程')
        .fontSize(10)
        .fontColor('#B0B0C0')
        .margin({ top: 8, bottom: 18 })

      Row({ space: 12 }) {
        Button('再想想')
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .fontColor('#5A5A6E')
          .backgroundColor('#EDEBFA')
          .borderRadius(22)
          .onClick(() => {
            this.controller?.close();
          })

        Button('立即解锁')
          .layoutWeight(1.4)
          .height(44)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .backgroundColor('#6A5ACD')
          .borderRadius(22)
          .onClick(() => {
            this.confirm();
            this.controller?.close();
          })
      }
      .width('100%')
      .margin({ bottom: 24 })
    }
    .width('84%')
    .padding({ left: 20, right: 20 })
    .backgroundColor('#F7F5FF')
    .borderRadius(26)
    .border({ width: 1, color: '#66FFFFFF' })
    .shadow({ radius: 40, color: '#59000000', offsetX: 0, offsetY: 18 })
  }
}

@Entry
@Component
struct Bond {
  @State exp: number = 0;
  @State level: number = 1;
  @State progress: number = 0;
  @State nextNeed: number = 5;
  @State unlockedIds: string[] = [];

  @State dialogName: string = '';
  @State dialogDesc: string = '';
  @State dialogPrice: string = '';

  private pendingId: string = '';

  private payCtrl: CustomDialogController = new CustomDialogController({
    builder: PaywallDialog({
      itemName: this.dialogName,
      itemDesc: this.dialogDesc,
      itemPrice: this.dialogPrice,
      confirm: () => {
        this.doUnlock();
      }
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true
  });

  onPageShow(): void {
    this.refresh();
  }

  ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      console.error(`[HeartBox] toast failed: ${JSON.stringify(err)}`);
    }
  }

  refresh(): void {
    this.exp = BondStore.load(this.ctx());
    this.level = BondStore.levelOf(this.exp);
    this.progress = BondStore.progress(this.exp);
    this.nextNeed = BondStore.nextNeed(this.level);
    this.unlockedIds = PremiumStore.load(this.ctx()).slice();
  }

  isUnlocked(id: string): boolean {
    return this.unlockedIds.indexOf(id) >= 0;
  }

  openPay(item: PremiumItem): void {
    if (this.isUnlocked(item.id)) {
      this.toast('这份心意已经在你身边了');
      return;
    }
    this.pendingId = item.id;
    this.dialogName = item.name;
    this.dialogDesc = item.desc;
    this.dialogPrice = item.price;
    this.payCtrl.open();
  }

  doUnlock(): void {
    if (this.pendingId.length === 0) {
      return;
    }
    PremiumStore.unlock(this.ctx(), this.pendingId);
    this.unlockedIds = PremiumStore.unlocked.slice();
    this.toast('解锁成功，已放进你的收藏');
    this.pendingId = '';
  }

  stageState(stage: BondStage): string {
    if (stage.level <= this.level) {
      return '已解锁';
    }
    if (stage.premium) {
      return '需解锁';
    }
    return '再聊聊';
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

        Text('我们的羁绊')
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
        Column({ space: 14 }) {
          Column() {
            Text(`Lv.${this.level} ${BondStore.stageOf(this.level).title}`)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')

            Text(`陪伴值 ${this.exp} / ${this.nextNeed}`)
              .fontSize(11)
              .fontColor('#B3FFFFFF')
              .margin({ top: 8 })

            Stack({ alignContent: Alignment.Start }) {
              Row()
                .width('100%')
                .height(8)
                .borderRadius(4)
                .backgroundColor('#26FFFFFF')

              Row()
                .width(`${Math.round(this.progress * 100)}%`)
                .height(8)
                .borderRadius(4)
                .linearGradient({
                  direction: GradientDirection.Right,
                  colors: [[0xFFC9B8FF, 0.0], [0xFF6A5ACD, 1.0]]
                })
            }
            .width('100%')
            .margin({ top: 10 })

            Text('多聊几句，我就会多记住你一点')
              .fontSize(10)
              .fontColor('#8CFFFFFF')
              .margin({ top: 10 })
          }
          .width('100%')
          .padding(18)
          .borderRadius(22)
          .backgroundColor('#26FFFFFF')
          .backdropBlur(16)
          .border({ width: 1, color: '#33FFFFFF' })
          .alignItems(HorizontalAlign.Start)

          Column({ space: 8 }) {
            Text('成长足迹')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
              .width('100%')
              .margin({ bottom: 2 })

            ForEach(BOND_STAGES, (stage: BondStage) => {
              Row() {
                Text(`Lv.${stage.level}`)
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(stage.level <= this.level ? '#1A1B41' : '#CCFFFFFF')
                  .width(44)
                  .height(26)
                  .textAlign(TextAlign.Center)
                  .borderRadius(13)
                  .backgroundColor(stage.level <= this.level ? '#C9B8FF' : '#26FFFFFF')

                Column() {
                  Text(`${stage.title} · ${stage.reward}`)
                    .fontSize(13)
                    .fontColor(stage.level <= this.level ? '#FFFFFF' : '#99FFFFFF')
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(`需要 ${stage.need} 点陪伴值`)
                    .fontSize(10)
                    .fontColor('#73FFFFFF')
                    .margin({ top: 3 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .margin({ left: 10 })

                Text(this.stageState(stage))
                  .fontSize(10)
                  .fontColor(stage.level <= this.level ? '#8FE3B0' : (stage.premium ? '#FFD48A' : '#99FFFFFF'))
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 10, bottom: 10 })
              .backgroundColor('#14FFFFFF')
              .borderRadius(14)
              .alignItems(VerticalAlign.Center)
            }, (stage: BondStage) => `stage_${stage.level}`)
          }
          .width('100%')
          .padding(14)
          .borderRadius(22)
          .backgroundColor('#1FFFFFFF')
          .backdropBlur(14)
          .border({ width: 1, color: '#26FFFFFF' })
          .alignItems(HorizontalAlign.Start)

          Column({ space: 10 }) {
            Row() {
              Text('更多相伴方式')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
              Blank()
              Text('按需解锁')
                .fontSize(10)
                .fontColor('#8CFFFFFF')
            }
            .width('100%')
            .margin({ bottom: 2 })

            ForEach(PREMIUM_ITEMS, (item: PremiumItem) => {
              Row() {
                Column() {
                  Row() {
                    Text(item.name)
                      .fontSize(13)
                      .fontColor('#FFFFFF')
                    Text(item.tag)
                      .fontSize(9)
                      .fontColor('#1A1B41')
                      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      .backgroundColor('#C9B8FF')
                      .borderRadius(8)
                      .margin({ left: 6 })
                  }

                  Text(item.desc)
                    .fontSize(10)
                    .fontColor('#80FFFFFF')
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Button(this.isUnlocked(item.id) ? '已拥有' : item.price)
                  .height(32)
                  .fontSize(12)
                  .fontColor(this.isUnlocked(item.id) ? '#99FFFFFF' : '#FFFFFF')
                  .backgroundColor(this.isUnlocked(item.id) ? '#26FFFFFF' : '#6A5ACD')
                  .borderRadius(16)
                  .padding({ left: 14, right: 14 })
                  .enabled(!this.isUnlocked(item.id))
                  .onClick(() => {
                    this.openPay(item);
                  })
              }
              .width('100%')
              .padding(14)
              .backgroundColor('#1AFFFFFF')
              .borderRadius(16)
              .border({ width: 1, color: '#26FFFFFF' })
              .alignItems(VerticalAlign.Center)
            }, (item: PremiumItem) => `premium_${item.id}`)

            Text('基础陪伴永久免费，以上只是想要更近一点时的选择')
              .fontSize(10)
              .fontColor('#73FFFFFF')
              .margin({ top: 4 })
          }
          .width('100%')
          .padding(14)
          .borderRadius(22)
          .backgroundColor('#1FFFFFFF')
          .backdropBlur(14)
          .border({ width: 1, color: '#26FFFFFF' })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ left: 18, right: 18, bottom: 30 })
        .alignItems(HorizontalAlign.Center)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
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
