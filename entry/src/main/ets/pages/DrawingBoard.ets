import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { TierStore, TierInfo, TIERS } from '../common/TierStore';
import { AvatarStore, AvatarItem } from '../common/AvatarStore';

interface TemplateItem {
  id: number;
  name: string;
  hint: string;
}

/** id=0 为空白画布；1~4 为四套头像线稿，可用数量随档位 */
const TEMPLATES: TemplateItem[] = [
  { id: 0, name: '空白', hint: '自由绘制' },
  { id: 1, name: '①可爱萌系少女', hint: '免费' },
  { id: 2, name: '②清冷风少年', hint: '免费' },
  { id: 3, name: '③元气男孩', hint: '付费' },
  { id: 4, name: '④温柔御姐', hint: '付费' }
];

const COLORS: string[] = ['#1A1A1A', '#E05A6B', '#F2A65A', '#FFD86B', '#4CAF80', '#4A7BD0', '#8E6ACD', '#FFFFFF'];
const CANVAS_SIZE: number = 320;
const LINE_COLOR: string = '#141414';

@CustomDialog
struct TierDialog {
  controller?: CustomDialogController;
  @Link hint: string;
  onPick: (id: number) => void = () => {
  };

  build() {
    Column() {
      Text('解锁更多创作空间')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#2B2140')
        .margin({ top: 24 })

      Text(this.hint)
        .fontSize(12)
        .fontColor('#6A6A80')
        .textAlign(TextAlign.Center)
        .margin({ top: 8, bottom: 14, left: 8, right: 8 })

      ForEach(TIERS, (t: TierInfo) => {
        Row() {
          Column() {
            Text(`${t.name}  ${t.price}`)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#2B2140')
            Text(t.desc)
              .fontSize(10)
              .fontColor('#7A7A8C')
              .margin({ top: 3 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text('选择')
            .fontSize(11)
            .fontColor(Color.White)
            .padding({ left: 12, right: 12, top: 5, bottom: 5 })
            .backgroundColor('#6A5ACD')
            .borderRadius(12)
        }
        .width('100%')
        .padding(12)
        .margin({ bottom: 8 })
        .backgroundColor('#F2F0FA')
        .borderRadius(14)
        .alignItems(VerticalAlign.Center)
        .onClick(() => {
          this.onPick(t.id);
          this.controller?.close();
        })
      }, (t: TierInfo) => `tier_${t.id}`)

      Text('演示版本不会真实扣费')
        .fontSize(10)
        .fontColor('#B0B0C0')
        .margin({ top: 4, bottom: 16 })

      Button('暂不升级')
        .width('80%')
        .height(40)
        .fontSize(13)
        .fontColor('#5A5A6E')
        .backgroundColor('#EDEBFA')
        .borderRadius(20)
        .margin({ bottom: 22 })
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
struct DrawingBoard {
  @State templateId: number = 0;
  @State tool: string = 'brush';   // brush | eraser
  @State color: string = '#E05A6B';
  @State brushSize: number = 10;   // 画笔粗细 2~40
  @State eraserSize: number = 24;  // 橡皮大小 8~80
  @State saving: boolean = false;
  @State tierName: string = '免费档';
  @State hintText: string = '';

  private drawing: boolean = false;

  private tplSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private tplCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.tplSettings);
  private drawSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private drawCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.drawSettings);

  private tierCtrl: CustomDialogController = new CustomDialogController({
    builder: TierDialog({
      hint: this.hintText,
      onPick: (id: number) => {
        this.pickTier(id);
      }
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true
  });

  onPageShow(): void {
    TierStore.load(this.ctx());
    this.tierName = TierStore.tierName();
    this.drawTemplate();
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

  showPaywall(hint: string): void {
    this.hintText = hint;
    this.tierCtrl.open();
  }

  pickTier(id: number): void {
    TierStore.setTier(this.ctx(), id);
    this.tierName = TierStore.tierName();
    this.toast(`已切换到${TierStore.tierName()}`);
  }

  templateAllowed(id: number): boolean {
    if (id === 0) {
      return true;
    }
    return id <= TierStore.maxTemplates();
  }

  selectTemplate(id: number): void {
    if (!this.templateAllowed(id)) {
      this.showPaywall('这套线稿需要更高档位才能使用');
      return;
    }
    this.templateId = id;
    this.drawTemplate();
  }

  clearCanvas(): void {
    // 只清上层绘画，底层线稿不动
    this.drawCtx.clearRect(0, 0, CANVAS_SIZE, CANVAS_SIZE);
  }

  /** 统一的线条样式：单黑描边、圆角连接、无填充无阴影 */
  beginLine(c: CanvasRenderingContext2D): void {
    c.strokeStyle = LINE_COLOR;
    c.lineWidth = 2.6;
    c.lineCap = 'round';
    c.lineJoin = 'round';
  }

  /**
   * 底层线稿：只负责画轮廓，不填充。
   * 该函数同时被导出兜底复用（把线稿合成到上层再导出）。
   */
  drawTemplateOn(c: CanvasRenderingContext2D): void {
    if (this.templateId === 0) {
      return;
    }
    this.beginLine(c);
    if (this.templateId === 1) {
      this.drawGirl1(c);
    } else if (this.templateId === 2) {
      this.drawBoy2(c);
    } else if (this.templateId === 3) {
      this.drawBoy3(c);
    } else {
      this.drawGirl4(c);
    }
  }

  /* ---------------- 模板① 可爱萌系少女 ---------------- */
  drawGirl1(c: CanvasRenderingContext2D): void {
    // 头发外轮廓（齐肩波波头，发尾内卷）
    c.beginPath();
    c.moveTo(160, 42);
    c.bezierCurveTo(96, 40, 62, 86, 66, 150);
    c.bezierCurveTo(68, 188, 66, 210, 78, 222);
    c.bezierCurveTo(92, 236, 106, 222, 100, 206);
    c.stroke();
    c.beginPath();
    c.moveTo(160, 42);
    c.bezierCurveTo(224, 40, 258, 86, 254, 150);
    c.bezierCurveTo(252, 188, 254, 210, 242, 222);
    c.bezierCurveTo(228, 236, 214, 222, 220, 206);
    c.stroke();

    // 脸型（圆润鹅蛋脸）
    c.beginPath();
    c.moveTo(160, 70);
    c.bezierCurveTo(120, 70, 104, 102, 104, 136);
    c.bezierCurveTo(104, 178, 128, 202, 160, 202);
    c.bezierCurveTo(192, 202, 216, 178, 216, 136);
    c.bezierCurveTo(216, 102, 200, 70, 160, 70);
    c.stroke();

    // 空气碎刘海
    c.beginPath();
    c.moveTo(110, 104);
    c.bezierCurveTo(126, 86, 140, 98, 152, 84);
    c.bezierCurveTo(162, 98, 176, 84, 190, 98);
    c.bezierCurveTo(200, 88, 208, 96, 212, 106);
    c.stroke();

    // 眼睛：大圆杏眼 + 双眼皮
    this.drawRoundEye(c, 134, 132, 13, 15, 1);
    this.drawRoundEye(c, 186, 132, 13, 15, -1);

    // 鼻子与小微笑
    c.beginPath();
    c.moveTo(158, 152);
    c.quadraticCurveTo(160, 156, 163, 152);
    c.stroke();
    c.beginPath();
    c.moveTo(150, 168);
    c.quadraticCurveTo(160, 176, 170, 168);
    c.stroke();

    // 脖子与肩线
    c.beginPath();
    c.moveTo(140, 200);
    c.lineTo(138, 228);
    c.stroke();
    c.beginPath();
    c.moveTo(180, 200);
    c.lineTo(182, 228);
    c.stroke();

    // 针织上衣：肩线 + 小圆领 + 蝴蝶结
    c.beginPath();
    c.moveTo(64, 300);
    c.bezierCurveTo(74, 252, 118, 234, 138, 230);
    c.stroke();
    c.beginPath();
    c.moveTo(256, 300);
    c.bezierCurveTo(246, 252, 202, 234, 182, 230);
    c.stroke();
    c.beginPath();
    c.moveTo(138, 230);
    c.quadraticCurveTo(160, 246, 182, 230);
    c.stroke();

    c.beginPath();
    c.moveTo(160, 254);
    c.lineTo(142, 244);
    c.lineTo(142, 264);
    c.closePath();
    c.stroke();
    c.beginPath();
    c.moveTo(160, 254);
    c.lineTo(178, 244);
    c.lineTo(178, 264);
    c.closePath();
    c.stroke();
    c.beginPath();
    c.arc(160, 254, 3, 0, Math.PI * 2);
    c.stroke();
  }

  /* ---------------- 模板② 清冷风少年 ---------------- */
  drawBoy2(c: CanvasRenderingContext2D): void {
    // 中长碎发（外轮廓）
    c.beginPath();
    c.moveTo(160, 46);
    c.bezierCurveTo(102, 44, 70, 88, 74, 146);
    c.bezierCurveTo(76, 186, 70, 214, 82, 226);
    c.stroke();
    c.beginPath();
    c.moveTo(160, 46);
    c.bezierCurveTo(218, 44, 250, 88, 246, 146);
    c.bezierCurveTo(244, 186, 250, 214, 238, 226);
    c.stroke();

    // 瘦长脸型
    c.beginPath();
    c.moveTo(160, 66);
    c.bezierCurveTo(124, 66, 108, 100, 108, 138);
    c.bezierCurveTo(108, 182, 132, 208, 160, 208);
    c.bezierCurveTo(188, 208, 212, 182, 212, 138);
    c.bezierCurveTo(212, 100, 196, 66, 160, 66);
    c.stroke();

    // 散落发丝
    c.beginPath();
    c.moveTo(112, 96);
    c.bezierCurveTo(122, 82, 136, 96, 146, 78);
    c.bezierCurveTo(156, 96, 170, 82, 182, 96);
    c.stroke();
    c.beginPath();
    c.moveTo(112, 110);
    c.bezierCurveTo(104, 140, 106, 168, 112, 186);
    c.stroke();
    c.beginPath();
    c.moveTo(208, 110);
    c.bezierCurveTo(216, 140, 214, 168, 208, 186);
    c.stroke();

    // 丹凤眼：细长、眼尾微垂
    this.drawSlantEye(c, 136, 136, 1);
    this.drawSlantEye(c, 184, 136, -1);

    // 直鼻与平直薄唇
    c.beginPath();
    c.moveTo(166, 138);
    c.lineTo(164, 158);
    c.stroke();
    c.beginPath();
    c.moveTo(150, 174);
    c.lineTo(172, 174);
    c.stroke();

    // 颈与翻领衬衫
    c.beginPath();
    c.moveTo(142, 206);
    c.lineTo(140, 232);
    c.stroke();
    c.beginPath();
    c.moveTo(178, 206);
    c.lineTo(180, 232);
    c.stroke();

    c.beginPath();
    c.moveTo(72, 300);
    c.bezierCurveTo(80, 254, 116, 236, 140, 232);
    c.stroke();
    c.beginPath();
    c.moveTo(248, 300);
    c.bezierCurveTo(240, 254, 204, 236, 180, 232);
    c.stroke();

    c.beginPath();
    c.moveTo(140, 232);
    c.lineTo(160, 262);
    c.lineTo(180, 232);
    c.stroke();
    c.beginPath();
    c.moveTo(160, 262);
    c.lineTo(160, 300);
    c.stroke();
  }

  /* ---------------- 模板③ 元气阳光男孩 ---------------- */
  drawBoy3(c: CanvasRenderingContext2D): void {
    // 连帽（在肩后）
    c.beginPath();
    c.moveTo(70, 296);
    c.bezierCurveTo(64, 244, 104, 214, 160, 214);
    c.bezierCurveTo(216, 214, 256, 244, 250, 296);
    c.stroke();

    // 圆润脸型
    c.beginPath();
    c.moveTo(160, 62);
    c.bezierCurveTo(114, 62, 96, 98, 96, 138);
    c.bezierCurveTo(96, 180, 124, 204, 160, 204);
    c.bezierCurveTo(196, 204, 224, 180, 224, 138);
    c.bezierCurveTo(224, 98, 206, 62, 160, 62);
    c.stroke();

    // 短碎发 + 不规则碎刘海
    c.beginPath();
    c.moveTo(160, 50);
    c.bezierCurveTo(116, 50, 92, 76, 94, 116);
    c.stroke();
    c.beginPath();
    c.moveTo(160, 50);
    c.bezierCurveTo(204, 50, 228, 76, 226, 116);
    c.stroke();
    c.beginPath();
    c.moveTo(96, 112);
    c.lineTo(112, 96);
    c.lineTo(124, 108);
    c.lineTo(140, 90);
    c.lineTo(154, 106);
    c.lineTo(168, 88);
    c.lineTo(184, 106);
    c.lineTo(198, 92);
    c.lineTo(212, 110);
    c.stroke();

    // 圆亮杏眼（眼尾上扬）
    this.drawRoundEye(c, 134, 140, 12, 14, 1);
    this.drawRoundEye(c, 186, 140, 12, 14, -1);

    // 小鼻头与开朗笑弧
    c.beginPath();
    c.moveTo(158, 158);
    c.quadraticCurveTo(160, 161, 163, 158);
    c.stroke();
    c.beginPath();
    c.moveTo(148, 172);
    c.quadraticCurveTo(160, 184, 172, 172);
    c.stroke();

    // 颈与卫衣
    c.beginPath();
    c.moveTo(142, 202);
    c.lineTo(140, 226);
    c.stroke();
    c.beginPath();
    c.moveTo(178, 202);
    c.lineTo(180, 226);
    c.stroke();

    c.beginPath();
    c.moveTo(74, 300);
    c.bezierCurveTo(82, 250, 118, 232, 140, 226);
    c.stroke();
    c.beginPath();
    c.moveTo(246, 300);
    c.bezierCurveTo(238, 250, 202, 232, 180, 226);
    c.stroke();
    c.beginPath();
    c.moveTo(140, 226);
    c.quadraticCurveTo(160, 246, 180, 226);
    c.stroke();

    // 抽绳
    c.beginPath();
    c.moveTo(150, 246);
    c.lineTo(146, 292);
    c.stroke();
    c.beginPath();
    c.moveTo(170, 246);
    c.lineTo(174, 292);
    c.stroke();
    c.beginPath();
    c.arc(146, 294, 3, 0, Math.PI * 2);
    c.stroke();
    c.beginPath();
    c.arc(174, 294, 3, 0, Math.PI * 2);
    c.stroke();
  }

  /* ---------------- 模板④ 温柔御姐 ---------------- */
  drawGirl4(c: CanvasRenderingContext2D): void {
    // 长直发外轮廓
    c.beginPath();
    c.moveTo(160, 40);
    c.bezierCurveTo(104, 40, 76, 84, 80, 150);
    c.bezierCurveTo(82, 210, 74, 268, 70, 300);
    c.stroke();
    c.beginPath();
    c.moveTo(160, 40);
    c.bezierCurveTo(216, 40, 244, 84, 240, 150);
    c.bezierCurveTo(238, 210, 246, 268, 250, 300);
    c.stroke();

    // 中分线
    c.beginPath();
    c.moveTo(160, 44);
    c.lineTo(160, 78);
    c.stroke();
    c.beginPath();
    c.moveTo(160, 46);
    c.bezierCurveTo(140, 66, 126, 78, 118, 96);
    c.stroke();
    c.beginPath();
    c.moveTo(160, 46);
    c.bezierCurveTo(180, 66, 194, 78, 202, 96);
    c.stroke();

    // 柔和鹅蛋脸
    c.beginPath();
    c.moveTo(160, 66);
    c.bezierCurveTo(126, 66, 110, 100, 110, 138);
    c.bezierCurveTo(110, 180, 132, 206, 160, 206);
    c.bezierCurveTo(188, 206, 210, 180, 210, 138);
    c.bezierCurveTo(210, 100, 194, 66, 160, 66);
    c.stroke();

    // 长发层次线
    c.beginPath();
    c.moveTo(92, 150);
    c.bezierCurveTo(94, 200, 88, 250, 84, 292);
    c.stroke();
    c.beginPath();
    c.moveTo(228, 150);
    c.bezierCurveTo(226, 200, 232, 250, 236, 292);
    c.stroke();

    // 桃花眼（眼尾轻扬 + 少量睫毛）
    this.drawSlantEye(c, 136, 138, 1);
    this.drawSlantEye(c, 184, 138, -1);
    c.beginPath();
    c.moveTo(120, 128);
    c.lineTo(114, 122);
    c.stroke();
    c.beginPath();
    c.moveTo(200, 128);
    c.lineTo(206, 122);
    c.stroke();

    // 鼻梁与微笑唇
    c.beginPath();
    c.moveTo(162, 140);
    c.lineTo(160, 160);
    c.stroke();
    c.beginPath();
    c.moveTo(148, 174);
    c.quadraticCurveTo(154, 170, 160, 174);
    c.quadraticCurveTo(166, 170, 172, 174);
    c.stroke();

    // 颈与连衣裙
    c.beginPath();
    c.moveTo(142, 204);
    c.lineTo(140, 230);
    c.stroke();
    c.beginPath();
    c.moveTo(178, 204);
    c.lineTo(180, 230);
    c.stroke();

    c.beginPath();
    c.moveTo(78, 300);
    c.bezierCurveTo(86, 252, 118, 234, 140, 230);
    c.stroke();
    c.beginPath();
    c.moveTo(242, 300);
    c.bezierCurveTo(234, 252, 202, 234, 180, 230);
    c.stroke();
    c.beginPath();
    c.moveTo(140, 230);
    c.quadraticCurveTo(160, 248, 180, 230);
    c.stroke();

    // 收腰线
    c.beginPath();
    c.moveTo(96, 282);
    c.quadraticCurveTo(160, 296, 224, 282);
    c.stroke();
  }

  /** 圆杏眼：上眼线上扬，带双眼皮与高光 */
  drawRoundEye(c: CanvasRenderingContext2D, cx: number, cy: number, rx: number, ry: number, dir: number): void {
    c.beginPath();
    c.ellipse(cx, cy, rx, ry, 0, 0, Math.PI * 2);
    c.stroke();
    c.beginPath();
    c.moveTo(cx - rx, cy - ry * 0.35);
    c.quadraticCurveTo(cx, cy - ry * 1.15, cx + rx, cy - ry * (0.35 + 0.2 * dir));
    c.stroke();
    c.beginPath();
    c.arc(cx - rx * 0.3, cy - ry * 0.35, rx * 0.22, 0, Math.PI * 2);
    c.stroke();
  }

  /** 细长眼：丹凤/桃花眼型，眼尾方向由 dir 控制 */
  drawSlantEye(c: CanvasRenderingContext2D, cx: number, cy: number, dir: number): void {
    c.beginPath();
    c.moveTo(cx - 14, cy + 2);
    c.quadraticCurveTo(cx, cy - 8, cx + 14, cy - 6 * dir);
    c.stroke();
    c.beginPath();
    c.moveTo(cx - 14, cy + 2);
    c.quadraticCurveTo(cx, cy + 8, cx + 14, cy - 6 * dir);
    c.stroke();
  }

  drawTemplate(): void {
    this.tplCtx.clearRect(0, 0, CANVAS_SIZE, CANVAS_SIZE);
    this.drawTemplateOn(this.tplCtx);
  }

  applyBrush(): void {
    const c: CanvasRenderingContext2D = this.drawCtx;
    c.lineCap = 'round';
    c.lineJoin = 'round';
    c.shadowBlur = 0;
    if (this.tool === 'eraser') {
      // 圆头橡皮：只擦上层
      c.globalCompositeOperation = 'destination-out';
      c.globalAlpha = 1;
      c.lineWidth = this.eraserSize;
      c.strokeStyle = '#000000';
      return;
    }
    // 圆头实心画笔
    c.globalCompositeOperation = 'source-over';
    c.globalAlpha = 1;
    c.lineWidth = this.brushSize;
    c.strokeStyle = this.color;
  }

  handleTouch(event: TouchEvent): void {
    if (event.touches.length === 0) {
      return;
    }
    const x: number = event.touches[0].x;
    const y: number = event.touches[0].y;
    const c: CanvasRenderingContext2D = this.drawCtx;

    if (event.type === TouchType.Down) {
      this.applyBrush();
      this.drawing = true;
      c.beginPath();
      c.moveTo(x, y);
      c.lineTo(x + 0.1, y + 0.1);
      c.stroke();
      c.beginPath();
      c.moveTo(x, y);
    } else if (event.type === TouchType.Move && this.drawing) {
      c.lineTo(x, y);
      c.stroke();
      c.beginPath();
      c.moveTo(x, y);
    } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
      this.drawing = false;
      c.closePath();
    }
  }

  /** 抽样判断截图是否纯白（避免导出空白图） */
  async isBlankPixelMap(pm: image.PixelMap): Promise<boolean> {
    try {
      const info: image.ImageInfo = await pm.getImageInfo();
      const w: number = info.size.width;
      const h: number = info.size.height;
      const buf: ArrayBuffer = new ArrayBuffer(w * h * 4);
      await pm.readPixelsToBuffer(buf);
      const bytes: Uint8Array = new Uint8Array(buf);
      let nonWhite: number = 0;
      const step: number = 97;
      for (let p = 0; p < w * h; p += step) {
        const i: number = p * 4;
        if (bytes[i] < 245 || bytes[i + 1] < 245 || bytes[i + 2] < 245) {
          nonWhite++;
        }
        if (nonWhite > 3) {
          return false;
        }
      }
      return true;
    } catch (err) {
      console.error(`[HeartBox] blank check failed: ${JSON.stringify(err)}`);
      return true;
    }
  }

  /** 兜底导出：线稿合成到上层后走 toDataURL */
  exportViaDataUrl(): string {
    this.drawTemplateOn(this.drawCtx);
    const url: string = this.drawCtx.toDataURL('image/png');
    const idx: number = url.indexOf(',');
    return idx >= 0 ? url.substring(idx + 1) : '';
  }

  async save(): Promise<void> {
    if (this.saving) {
      return;
    }
    const ctx: common.UIAbilityContext = this.ctx();
    const max: number = TierStore.maxAvatars();
    const drawn: AvatarItem[] = AvatarStore.loadDrawn(ctx);
    if (drawn.length >= max) {
      this.showPaywall(`当前档位最多保存 ${max} 张手绘形象，升级后可继续保存`);
      return;
    }

    this.saving = true;
    try {
      const dir: string = `${ctx.filesDir}/avatars`;
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir);
      }
      const path: string = `${dir}/avatar_${Date.now()}.png`;
      let saved: boolean = false;

      // 首选：组件快照
      try {
        const pm: image.PixelMap = await this.getUIContext().getComponentSnapshot()
          .get('boardStack', { waitUntilRenderFinished: true });
        const blank: boolean = await this.isBlankPixelMap(pm);
        if (!blank) {
          const file = fileIo.openSync(path, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
          const packer: image.ImagePacker = image.createImagePacker();
          await packer.packToFile(pm, file.fd, { format: 'image/png', quality: 100 });
          fileIo.closeSync(file);
          saved = true;
        } else {
          console.error('[HeartBox] snapshot blank, fallback to toDataURL');
        }
      } catch (err) {
        console.error(`[HeartBox] snapshot failed: ${JSON.stringify(err)}`);
      }

      // 兜底：toDataURL
      if (!saved) {
        const b64: string = this.exportViaDataUrl();
        if (b64.length === 0) {
          throw new Error('empty data url');
        }
        const helper: util.Base64Helper = new util.Base64Helper();
        const bytes: Uint8Array = helper.decodeSync(b64);
        const file = fileIo.openSync(path, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
        fileIo.writeSync(file.fd, bytes.buffer);
        fileIo.closeSync(file);
      }

      const item: AvatarItem = {
        id: `draw_${Date.now()}`,
        kind: 'draw',
        name: `手绘形象 ${drawn.length + 1}`,
        path: path,
        emoji: '',
        res: ''
      };
      AvatarStore.addDrawn(ctx, item);
      this.toast('已保存到「我的手绘形象」');
      this.getUIContext().getRouter().back();
    } catch (err) {
      console.error(`[HeartBox] save drawing failed: ${JSON.stringify(err)}`);
      this.toast('保存失败，请重试');
    } finally {
      this.saving = false;
    }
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

        Text('画一个专属形象')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Button(this.saving ? '保存中…' : '保存')
          .height(34)
          .fontSize(13)
          .fontColor('#FFFFFF')
          .backgroundColor('#6A5ACD')
          .borderRadius(17)
          .padding({ left: 14, right: 14 })
          .enabled(!this.saving)
          .onClick(() => {
            this.save();
          })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 52, bottom: 8 })
      .alignItems(VerticalAlign.Center)

      Row() {
        Text(`当前档位：${this.tierName}`)
          .fontSize(11)
          .fontColor('#B3FFFFFF')
        Blank()
        Text('升级 ›')
          .fontSize(11)
          .fontColor('#C9B8FF')
          .onClick(() => {
            this.showPaywall('选择档位后立即生效');
          })
      }
      .width('100%')
      .padding({ left: 18, right: 18, bottom: 8 })

      Scroll() {
        Column({ space: 12 }) {
          Scroll() {
            Row({ space: 8 }) {
              ForEach(TEMPLATES, (t: TemplateItem) => {
                Column() {
                  Text(t.name)
                    .fontSize(11)
                    .fontColor(this.templateId === t.id ? '#1A1B41' : (this.templateAllowed(t.id) ? '#E6FFFFFF' : '#66FFFFFF'))
                    .maxLines(1)
                  Text(this.templateAllowed(t.id) ? t.hint : '🔒 锁定')
                    .fontSize(9)
                    .fontColor(this.templateAllowed(t.id) ? '#8CFFFFFF' : '#FFD48A')
                    .margin({ top: 2 })
                }
                .width(104)
                .height(48)
                .justifyContent(FlexAlign.Center)
                .borderRadius(14)
                .backgroundColor(this.templateId === t.id ? '#C9B8FF' : '#1AFFFFFF')
                .border({
                  width: 1,
                  color: this.templateId === t.id ? '#C9B8FF' : '#33FFFFFF'
                })
                .opacity(this.templateAllowed(t.id) ? 1 : 0.55)
                .onClick(() => {
                  this.selectTemplate(t.id);
                })
              }, (t: TemplateItem) => `tpl_${t.id}`)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')

          Stack() {
            Column()
              .width(CANVAS_SIZE)
              .height(CANVAS_SIZE)
              .backgroundColor('#FFFFFF')

            Canvas(this.tplCtx)
              .width(CANVAS_SIZE)
              .height(CANVAS_SIZE)
              .onReady(() => {
                this.drawTemplate();
              })

            Canvas(this.drawCtx)
              .width(CANVAS_SIZE)
              .height(CANVAS_SIZE)
              .onTouch((event: TouchEvent) => {
                this.handleTouch(event);
              })
          }
          .id('boardStack')
          .width(CANVAS_SIZE)
          .height(CANVAS_SIZE)
          .borderRadius(16)
          .clip(true)
          .border({ width: 1, color: '#33FFFFFF' })

          // 画笔粗细
          Row({ space: 10 }) {
            Text('画笔')
              .fontSize(11)
              .fontColor('#C9B8FF')
              .width(30)
            Slider({
              value: this.brushSize,
              min: 2,
              max: 40,
              step: 1,
              style: SliderStyle.OutSet
            })
              .layoutWeight(1)
              .selectedColor('#C9B8FF')
              .blockColor('#FFFFFF')
              .trackColor('#33FFFFFF')
              .onChange((value: number) => {
                this.brushSize = Math.round(value);
                this.tool = 'brush';
              })
            Text(`${Math.round(this.brushSize)}`)
              .fontSize(11)
              .fontColor('#FFFFFF')
              .width(24)
              .textAlign(TextAlign.End)
          }
          .width('100%')

          // 橡皮大小
          Row({ space: 10 }) {
            Text('橡皮')
              .fontSize(11)
              .fontColor('#C9B8FF')
              .width(30)
            Slider({
              value: this.eraserSize,
              min: 8,
              max: 80,
              step: 1,
              style: SliderStyle.OutSet
            })
              .layoutWeight(1)
              .selectedColor('#C9B8FF')
              .blockColor('#FFFFFF')
              .trackColor('#33FFFFFF')
              .onChange((value: number) => {
                this.eraserSize = Math.round(value);
                this.tool = 'eraser';
              })
            Text(`${Math.round(this.eraserSize)}`)
              .fontSize(11)
              .fontColor('#FFFFFF')
              .width(24)
              .textAlign(TextAlign.End)
          }
          .width('100%')

          Row({ space: 10 }) {
            ForEach(COLORS, (c: string) => {
              Column()
                .width(24)
                .height(24)
                .borderRadius(12)
                .backgroundColor(c)
                .border({
                  width: this.color === c ? 3 : 1,
                  color: this.color === c ? '#C9B8FF' : '#66FFFFFF'
                })
                .onClick(() => {
                  this.color = c;
                  this.tool = 'brush';
                })
            }, (c: string) => `color_${c}`)
          }
          .width('100%')

          Row({ space: 8 }) {
            Button('画笔')
              .layoutWeight(1)
              .height(38)
              .fontSize(12)
              .fontColor(this.tool === 'brush' ? '#FFFFFF' : '#CCFFFFFF')
              .backgroundColor(this.tool === 'brush' ? '#6A5ACD' : '#1AFFFFFF')
              .borderRadius(19)
              .onClick(() => {
                this.tool = 'brush';
              })

            Button('橡皮擦')
              .layoutWeight(1)
              .height(38)
              .fontSize(12)
              .fontColor(this.tool === 'eraser' ? '#FFFFFF' : '#CCFFFFFF')
              .backgroundColor(this.tool === 'eraser' ? '#6A5ACD' : '#1AFFFFFF')
              .borderRadius(19)
              .onClick(() => {
                this.tool = 'eraser';
              })

            Button('清空画布')
              .layoutWeight(1)
              .height(38)
              .fontSize(12)
              .fontColor('#FFB4B4')
              .backgroundColor('#1AFFFFFF')
              .borderRadius(19)
              .onClick(() => {
                this.clearCanvas();
                this.toast('已清空涂色，线稿还在');
              })
          }
          .width('100%')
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
