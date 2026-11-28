import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREF_NAME: string = 'heartbox_store';
const KEY_RECORDS: string = 'mood_records';

interface MoodRecord {
  time: string;
  mood: string;
  score: number;
  icon: string;
}

@CustomDialog
struct MbtiReportDialog {
  controller?: CustomDialogController;
  @Link report: string;

  build() {
    Column() {
      Text('🧠 AI 人格分析')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#2B2140')
        .margin({ top: 26 })

      Scroll() {
        Text(this.report)
          .fontSize(14)
          .lineHeight(24)
          .fontColor('#3A3350')
          .width('100%')
      }
      .constraintSize({ maxHeight: 240 })
      .width('100%')
      .margin({ top: 14, bottom: 16 })
      .scrollBar(BarState.Off)

      Button('知道啦')
        .width('80%')
        .height(44)
        .fontSize(15)
        .fontColor(Color.White)
        .backgroundColor('#6A5ACD')
        .borderRadius(22)
        .margin({ bottom: 22 })
        .onClick(() => {
          this.controller?.close();
        })
    }
    .width('84%')
    .padding({ left: 20, right: 20 })
    .backgroundColor('#F7F5FF')
    .borderRadius(26)
    .border({ width: 1, color: '#66FFFFFF' })
  }
}

@Entry
@Component
struct History {
  @StorageLink('userMbti') mbti: string = '';
  @State records: MoodRecord[] = [];
  @State report: string = '';

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private reportCtrl: CustomDialogController = new CustomDialogController({
    builder: MbtiReportDialog({ report: this.report }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true
  });

  aboutToAppear(): void {
    this.records = this.loadRecords();
  }

  loadRecords(): MoodRecord[] {
    try {
      const ctx: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
      const raw: string = store.getSync(KEY_RECORDS, '[]') as string;
      const list: MoodRecord[] = JSON.parse(raw) as MoodRecord[];
      const reversed: MoodRecord[] = [];
      for (let i = list.length - 1; i >= 0; i--) {
        reversed.push(list[i]);
      }
      return reversed;
    } catch (err) {
      console.error(`[HeartBox] loadRecords failed: ${JSON.stringify(err)}`);
      return [];
    }
  }

  /** 最近 7 条，按时间正序，供绘图使用 */
  chartRecords(): MoodRecord[] {
    const size: number = this.records.length < 7 ? this.records.length : 7;
    const list: MoodRecord[] = [];
    for (let i = size - 1; i >= 0; i--) {
      list.push(this.records[i]);
    }
    return list;
  }

  averageScore(): number {
    if (this.records.length === 0) {
      return 0;
    }
    let sum: number = 0;
    const size: number = this.records.length < 7 ? this.records.length : 7;
    for (let i = 0; i < size; i++) {
      sum += this.records[i].score;
    }
    return Math.round(sum / size);
  }

  drawChart(): void {
    const data: MoodRecord[] = this.chartRecords();
    if (data.length === 0) {
      return;
    }
    const ctx: CanvasRenderingContext2D = this.canvasCtx;
    const w: number = 280;
    const h: number = 150;
    const padX: number = 12;
    const padTop: number = 16;
    const padBottom: number = 16;

    ctx.clearRect(0, 0, w, h);

    ctx.strokeStyle = '#26FFFFFF';
    ctx.lineWidth = 1;
    ctx.setLineDash([4, 6]);
    for (let i = 0; i <= 3; i++) {
      const gy: number = padTop + i * (h - padTop - padBottom) / 3;
      ctx.beginPath();
      ctx.moveTo(padX, gy);
      ctx.lineTo(w - padX, gy);
      ctx.stroke();
    }
    ctx.setLineDash([]);

    const xs: number[] = [];
    const ys: number[] = [];
    const span: number = data.length > 1 ? data.length - 1 : 1;
    for (let i = 0; i < data.length; i++) {
      const x: number = data.length === 1 ? w / 2 : padX + i * (w - padX * 2) / span;
      const y: number = h - padBottom - (data[i].score / 100) * (h - padTop - padBottom);
      xs.push(x);
      ys.push(y);
    }

    if (data.length > 1) {
      const grad: CanvasGradient = ctx.createLinearGradient(0, padTop, 0, h);
      grad.addColorStop(0, '#8C6A5ACD');
      grad.addColorStop(1, '#006A5ACD');
      ctx.beginPath();
      ctx.moveTo(xs[0], h - padBottom);
      for (let i = 0; i < xs.length; i++) {
        ctx.lineTo(xs[i], ys[i]);
      }
      ctx.lineTo(xs[xs.length - 1], h - padBottom);
      ctx.closePath();
      ctx.fillStyle = grad;
      ctx.fill();

      ctx.beginPath();
      ctx.moveTo(xs[0], ys[0]);
      for (let i = 1; i < xs.length; i++) {
        ctx.lineTo(xs[i], ys[i]);
      }
      ctx.strokeStyle = '#C9B8FF';
      ctx.lineWidth = 3;
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.stroke();
    }

    for (let i = 0; i < xs.length; i++) {
      ctx.beginPath();
      ctx.arc(xs[i], ys[i], 4, 0, Math.PI * 2);
      ctx.fillStyle = '#FFFFFF';
      ctx.fill();
      ctx.strokeStyle = '#8E7CFF';
      ctx.lineWidth = 2;
      ctx.stroke();
    }
  }

  buildReport(): string {
    const m: string = this.mbti;
    if (m.length === 0) {
      return '你还没有设置 MBTI 人格。\n\n先去「我的档案」里选一个类型，我才能根据你的情绪轨迹做人格分析哦。';
    }
    if (this.records.length === 0) {
      return `你还没有情绪记录。\n\n先去打卡几次，我再结合你的 ${m} 做趋势分析。`;
    }
    let trend: string = '';
    if (m === 'INFP') {
      trend = '有向 E（外向）偏移的趋势，最近你比平时更愿意表达，建议多去户外放松。';
    } else if (m === 'ENFP') {
      trend = '有向 I（内向）回摆的趋势，热闹之后记得给自己留一点独处时间。';
    } else if (m === 'INTJ') {
      trend = '有向 F（情感）松动的趋势，试着把理性之外的感受也说出口。';
    } else {
      trend = '有向 N（直觉）漂移的趋势，别只盯着待办清单，也抬头看看远处的风景。';
    }
    return `经过近期 ${this.records.length} 次情绪追踪，你的 ${m} ${trend}\n\n` +
      `· 近期平均分：${this.averageScore()}\n· 记录条数：${this.records.length}\n\n` +
      '建议：坚持每天记录一次心情，连续记录 7 天以上，趋势判断会更准确。';
  }

  openReport(): void {
    this.report = this.buildReport();
    this.reportCtrl.open();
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

        Text('我的情绪图谱')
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
          if (this.records.length === 0) {
            Column() {
              Text('🌙').fontSize(52).margin({ bottom: 16 })
              Text('还没有情绪记录').fontSize(16).fontColor('#FFFFFF')
              Text('去打卡一次，这里就会长出你的情绪曲线')
                .fontSize(12)
                .fontColor('#8CFFFFFF')
                .margin({ top: 8 })
              Button('去打卡')
                .width(140)
                .height(42)
                .fontSize(14)
                .fontColor('#FFFFFF')
                .backgroundColor('#6A5ACD')
                .borderRadius(21)
                .margin({ top: 18 })
                .onClick(() => {
                  this.getUIContext().getRouter().pushUrl({ url: 'pages/CheckIn' });
                })
            }
            .width('100%')
            .padding({ top: 60, bottom: 40 })
            .borderRadius(22)
            .backgroundColor('#1FFFFFFF')
            .backdropBlur(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .alignItems(HorizontalAlign.Center)
          } else {
            Row() {
              Text(this.records[0].icon.length > 0 ? this.records[0].icon : '💜')
                .fontSize(42)

              Column() {
                Text('最近一次心情')
                  .fontSize(12)
                  .fontColor('#99FFFFFF')
                Text(`${this.records[0].mood} · ${this.records[0].score} 分`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
                  .margin({ top: 4 })
                Text(this.records[0].time)
                  .fontSize(11)
                  .fontColor('#8CFFFFFF')
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 14 })
              .layoutWeight(1)

              Column() {
                Text(`${this.averageScore()}`)
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#C9B8FF')
                Text('近期均分')
                  .fontSize(10)
                  .fontColor('#8CFFFFFF')
                  .margin({ top: 2 })
              }
            }
            .width('100%')
            .padding(16)
            .borderRadius(22)
            .backgroundColor('#26FFFFFF')
            .backdropBlur(16)
            .border({ width: 1, color: '#33FFFFFF' })
            .alignItems(VerticalAlign.Center)

            Column() {
              Row() {
                Text('最近 7 次情绪曲线')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
                Blank()
                Text('0-100')
                  .fontSize(10)
                  .fontColor('#66FFFFFF')
              }
              .width('100%')
              .margin({ bottom: 6 })

              Canvas(this.canvasCtx)
                .width(280)
                .height(150)
                .onReady(() => {
                  this.drawChart();
                })
            }
            .width('100%')
            .padding(16)
            .borderRadius(22)
            .backgroundColor('#26FFFFFF')
            .backdropBlur(16)
            .border({ width: 1, color: '#33FFFFFF' })
            .alignItems(HorizontalAlign.Center)
          }

          Button('AI 分析我的 MBTI 变化')
            .width('100%')
            .height(48)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor('#6A5ACD')
            .borderRadius(24)
            .onClick(() => {
              this.openReport();
            })

          if (this.records.length > 0) {
            Column({ space: 10 }) {
              Row() {
                Text('情绪日记')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
                Blank()
                Text(`${this.records.length} 条`)
                  .fontSize(11)
                  .fontColor('#8CFFFFFF')
              }
              .width('100%')

              ForEach(this.records, (item: MoodRecord, index: number) => {
                Row() {
                  Text(item.icon.length > 0 ? item.icon : '💜')
                    .fontSize(22)
                    .width(34)

                  Column() {
                    Text(item.mood)
                      .fontSize(14)
                      .fontColor('#FFFFFF')
                      .fontWeight(FontWeight.Medium)
                    Text(item.time)
                      .fontSize(11)
                      .fontColor('#80FFFFFF')
                      .margin({ top: 3 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Text(`${item.score}`)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(item.score >= 60 ? '#8FE3B0' : '#FFB4B4')
                }
                .width('100%')
                .padding(14)
                .backgroundColor('#1AFFFFFF')
                .borderRadius(14)
                .border({ width: 1, color: '#26FFFFFF' })
                .alignItems(VerticalAlign.Center)
              }, (item: MoodRecord, index: number) => `${index}_${item.time}_${item.mood}`)
            }
            .width('100%')
            .padding(16)
            .borderRadius(22)
            .backgroundColor('#1FFFFFFF')
            .backdropBlur(14)
            .border({ width: 1, color: '#26FFFFFF' })
            .alignItems(HorizontalAlign.Start)
          }
        }
        .width('100%')
        .padding({ left: 18, right: 18, bottom: 20 })
        .alignItems(HorizontalAlign.Center)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)

      Row({ space: 12 }) {
        Button('心情打卡')
          .layoutWeight(1)
          .height(46)
          .fontSize(15)
          .fontColor('#FFFFFF')
          .backgroundColor('#33FFFFFF')
          .backdropBlur(10)
          .borderRadius(23)
          .border({ width: 1, color: '#40FFFFFF' })
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/CheckIn' });
          })

        Button('返回首页')
          .layoutWeight(1)
          .height(46)
          .fontSize(15)
          .fontColor('#FFFFFF')
          .backgroundColor('#33FFFFFF')
          .backdropBlur(10)
          .borderRadius(23)
          .border({ width: 1, color: '#40FFFFFF' })
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 8, bottom: 30 })
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      direction: GradientDirection.Bottom,
      colors: [[0xFF1A1B41, 0.0], [0xFF4A3B52, 0.5], [0xFF2D1E3E, 1.0]]
    })
  }
}
