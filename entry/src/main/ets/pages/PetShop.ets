import { common } from '@kit.AbilityKit';
import {
  PetTemplate,
  PackDef,
  TEMPLATES,
  EXPRESSIONS,
  ACTIONS,
  DIALOGUE_PACKS,
  loadUnlocks,
  saveUnlocks
} from '../model/PetModel';

@Entry
@Component
struct PetShop {
  @State unlocked: string[] = [];

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  aboutToAppear(): void {
    this.unlocked = loadUnlocks(this.ctx());
  }

  isUnlocked(id: string): boolean {
    return this.unlocked.indexOf(id) >= 0;
  }

  toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      console.error(`[PetShop] showToast failed: ${JSON.stringify(err)}`);
    }
  }

  unlock(id: string, free: boolean, price: string): void {
    if (free) {
      this.toast('这是免费内容，无需解锁');
      return;
    }
    if (this.isUnlocked(id)) {
      this.toast('已经解锁过啦');
      return;
    }
    this.unlocked.push(id);
    saveUnlocks(this.ctx(), this.unlocked);
    this.toast(`已解锁（演示）${price.length > 0 ? ' · 正式版将走支付流程' : ''}`);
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

      Text('宠物内容商店')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .layoutWeight(1)
        .textAlign(TextAlign.Center)

      Blank().width(38)
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 54, bottom: 8 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  SectionTitle(title: string, sub: string) {
    Row() {
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
      Blank()
      Text(sub)
        .fontSize(10)
        .fontColor('#8CFFFFFF')
    }
    .width('100%')
    .margin({ top: 18, bottom: 8 })
  }

  @Builder
  TemplateRow(t: PetTemplate) {
    Row() {
      Text(t.emoji)
        .fontSize(26)
        .width(40)

      Column() {
        Text(t.name)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Medium)
        Text(t.desc)
          .fontSize(10)
          .fontColor('#8CFFFFFF')
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (t.free) {
        Text('免费')
          .fontSize(12)
          .fontColor('#9FE8C8')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor('#1A9FE8C8')
      } else if (this.isUnlocked(t.id)) {
        Text('已解锁')
          .fontSize(12)
          .fontColor('#9FE8C8')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor('#1A9FE8C8')
      } else {
        Button(`解锁 ${t.price}`)
          .height(32)
          .fontSize(12)
          .fontColor('#2B2140')
          .backgroundColor('#FFD86B')
          .borderRadius(16)
          .onClick(() => {
            this.unlock(t.id, t.free, t.price);
          })
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor('#1AFFFFFF')
    .border({ width: 1, color: '#26FFFFFF' })
    .alignItems(VerticalAlign.Center)
    .margin({ bottom: 8 })
  }

  @Builder
  PackRow(p: PackDef) {
    Row() {
      Column() {
        Text(p.name)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Medium)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (p.free) {
        Text('免费')
          .fontSize(12)
          .fontColor('#9FE8C8')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor('#1A9FE8C8')
      } else if (this.isUnlocked(p.id)) {
        Text('已解锁')
          .fontSize(12)
          .fontColor('#9FE8C8')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor('#1A9FE8C8')
      } else {
        Button(`解锁 ${p.price}`)
          .height(32)
          .fontSize(12)
          .fontColor('#2B2140')
          .backgroundColor('#FFD86B')
          .borderRadius(16)
          .onClick(() => {
            this.unlock(p.id, p.free, p.price);
          })
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor('#1AFFFFFF')
    .border({ width: 1, color: '#26FFFFFF' })
    .alignItems(VerticalAlign.Center)
    .margin({ bottom: 8 })
  }

  build() {
    Column() {
      this.TopBar()

      Scroll() {
        Column({ space: 4 }) {
          Text('演示版：解锁状态仅保存在本机，正式支付需接入华为应用内购买（IAP）。')
            .fontSize(11)
            .lineHeight(18)
            .fontColor('#FFD86B')
            .width('100%')
            .padding(12)
            .borderRadius(12)
            .backgroundColor('#1AFFD86B')

          this.SectionTitle('形象模板', '4 免费 + 4 付费')
          ForEach(TEMPLATES, (t: PetTemplate) => {
            this.TemplateRow(t)
          }, (t: PetTemplate) => t.id)

          this.SectionTitle('动作', '3 免费 + 3 付费')
          ForEach(ACTIONS, (p: PackDef) => {
            this.PackRow(p)
          }, (p: PackDef) => p.id)

          this.SectionTitle('表情', '3 免费 + 3 付费')
          ForEach(EXPRESSIONS, (p: PackDef) => {
            this.PackRow(p)
          }, (p: PackDef) => p.id)

          this.SectionTitle('台词包', '3 免费 + 3 付费')
          ForEach(DIALOGUE_PACKS, (p: PackDef) => {
            this.PackRow(p)
          }, (p: PackDef) => p.id)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 28 })
        .alignItems(HorizontalAlign.Start)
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
      colors: [[0xFF1A1B41, 0.0], [0xFF4A3B52, 0.55], [0xFF2D1E3E, 1.0]]
    })
  }
}
