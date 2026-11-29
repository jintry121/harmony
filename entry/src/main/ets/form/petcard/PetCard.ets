let storage: LocalStorage = new LocalStorage();

@Entry(storage)
@Component
struct PetCard {
  @LocalStorageProp('petId') petId: string = 'fish_blue';
  @LocalStorageProp('petName') petName: string = '蓝胖鱼';
  @LocalStorageProp('levelText') levelText: string = 'Lv.1';
  @LocalStorageProp('moodText') moodText: string = '心情：平常';

  build() {
    Column() {
      Stack() {
        if (this.petId === 'cat_mochi') {
          Image($r('app.media.pet_body_cat'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        } else if (this.petId === 'slime_mint') {
          Image($r('app.media.pet_body_slime'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        } else if (this.petId === 'penguin') {
          Image($r('app.media.pet_body_penguin'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        } else if (this.petId === 'shiba') {
          Image($r('app.media.pet_body_shiba'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        } else if (this.petId === 'rabbit') {
          Image($r('app.media.pet_body_rabbit'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        } else if (this.petId === 'dino') {
          Image($r('app.media.pet_body_dino'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        } else if (this.petId === 'panda') {
          Image($r('app.media.pet_body_panda'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        } else {
          Image($r('app.media.pet_body_fish'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        }

        Image($r('app.media.pet_eyes_soft_calm'))
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)

        if (this.petId !== 'penguin') {
          Image($r('app.media.pet_mouth_soft_calm'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        }
      }
      .width(96)
      .height(96)

      Text(this.petName)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#2B2140')
        .margin({ top: 2 })

      Text(`${this.levelText} · ${this.moodText}`)
        .fontSize(10)
        .fontColor('#6A6A80')
        .margin({ top: 1 })
    }
    .width('100%')
    .height('100%')
    .padding(8)
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#F7F5FF')
    .borderRadius(16)
    .onClick(() => {
      postCardAction(this, {
        action: 'router',
        abilityName: 'EntryAbility',
        params: {
          targetPage: 'pet'
        }
      });
    })
  }
}
