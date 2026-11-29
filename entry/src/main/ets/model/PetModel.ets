import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { formBindingData, formProvider } from '@kit.FormKit';

export const PREF_NAME: string = 'heartbox_store';
export const KEY_PET_STATE: string = 'pet_state';
export const KEY_PET_UNLOCKS: string = 'pet_unlocks';
export const KEY_PROFILE: string = 'profile';
export const KEY_FORM_IDS: string = 'form_ids';

export interface PetTemplate {
  id: string;
  name: string;
  emoji: string;
  body: string;
  belly: string;
  fin: string;
  free: boolean;
  price: string;
  desc: string;
}

export interface PackDef {
  id: string;
  name: string;
  free: boolean;
  price: string;
}

export interface DialoguePackDef {
  id: string;
  name: string;
  free: boolean;
  price: string;
  lines: string[];
}

export interface PetState {
  templateId: string;
  petName: string;
  level: number;
  exp: number;
  hunger: number;
  affection: number;
}

export interface ProfileData {
  nickname: string;
  age: string;
  job: string;
  hobby: string;
  mbti: string;
}

/** 4 免费 + 4 付费；三种画风（日系/软萌/厚涂） */
export const TEMPLATES: PetTemplate[] = [
  { id: 'fish_blue', name: '蓝胖鱼', emoji: '🐟', body: '#8ED6F0', belly: '#EAFBFF', fin: '#55A9CC', free: true, price: '', desc: '日系 · 圆滚滚' },
  { id: 'cat_mochi', name: '猫团子', emoji: '🐱', body: '#F7C88C', belly: '#FFF0D9', fin: '#D99B4F', free: true, price: '', desc: '软萌 · 软乎乎' },
  { id: 'slime_mint', name: '薄荷团子', emoji: '🫧', body: '#A8EFCF', belly: '#E6FFF4', fin: '#63C99B', free: true, price: '', desc: '软萌 · 果冻团子' },
  { id: 'penguin', name: '企鹅', emoji: '🐧', body: '#3A4A6E', belly: '#F7FAFF', fin: '#FFB443', free: true, price: '', desc: '厚涂 · 摇摆企鹅' },
  { id: 'shiba', name: '柴犬', emoji: '🐕', body: '#F4C563', belly: '#FFF2CC', fin: '#C79234', free: false, price: '¥2', desc: '日系 · 元气柴犬' },
  { id: 'rabbit', name: '兔兔', emoji: '🐰', body: '#F9E6F2', belly: '#FFFFFF', fin: '#E3A9C9', free: false, price: '¥2', desc: '软萌 · 长耳兔' },
  { id: 'dino', name: '小恐龙', emoji: '🦖', body: '#8ADB7A', belly: '#EBFFE3', fin: '#57A843', free: false, price: '¥2', desc: '厚涂 · 背刺小恐龙' },
  { id: 'panda', name: '熊猫', emoji: '🐼', body: '#F5F5F5', belly: '#FFFFFF', fin: '#404040', free: false, price: '¥3', desc: '厚涂 · 抱竹熊猫' }
];

/** 表情：3 免费 + 3 付费 */
export const EXPRESSIONS: PackDef[] = [
  { id: 'happy', name: '开心', free: true, price: '' },
  { id: 'calm', name: '平常', free: true, price: '' },
  { id: 'sad', name: '难过', free: true, price: '' },
  { id: 'sleepy', name: '犯困', free: false, price: '¥1' },
  { id: 'surprised', name: '惊讶', free: false, price: '¥1' },
  { id: 'angry', name: '生气', free: false, price: '¥1' }
];

/** 动作：3 免费 + 3 付费 */
export const ACTIONS: PackDef[] = [
  { id: 'walk', name: '爬行', free: true, price: '' },
  { id: 'jump', name: '跳跃', free: true, price: '' },
  { id: 'spin', name: '转圈', free: true, price: '' },
  { id: 'roll', name: '打滚', free: false, price: '¥1' },
  { id: 'sleep', name: '睡觉', free: false, price: '¥1' },
  { id: 'confetti', name: '撒花', free: false, price: '¥2' }
];

/** 台词包：3 免费 + 3 付费 */
export const DIALOGUE_PACKS: DialoguePackDef[] = [
  {
    id: 'daily', name: '日常问候', free: true, price: '',
    lines: ['今天也要一起发呆吗？', '主人，摸摸头～', '我在这里陪着你哦。', '要不要休息一下？', '嘿嘿，今天也很喜欢你。']
  },
  {
    id: 'mood', name: '心情联动', free: true, price: '',
    lines: []
  },
  {
    id: 'praise', name: '夸夸', free: true, price: '',
    lines: ['你今天也超棒的！', '{nick}最厉害了！', '偷偷告诉你，你比昨天更好看了。']
  },
  {
    id: 'tsundere', name: '傲娇', free: false, price: '¥1',
    lines: ['哼，才不是特意等你的呢。', '笨、笨蛋，别摸我头啦！', '…不过你要是想我，也可以来找我。']
  },
  {
    id: 'roast', name: '毒舌', free: false, price: '¥1',
    lines: ['今天又摸鱼了吗？', '{job}的你，今天效率好像为零哦～', '别看了，说的就是你。']
  },
  {
    id: 'night', name: '深夜电台', free: false, price: '¥2',
    lines: ['夜深了，早点睡吧。', '熬夜会变丑的，{nick}。', '晚安，明天见。']
  }
];

const MOOD_LINES_HAPPY: string[] = [
  '看到你今天心情不错，我也跟着开心！',
  '今天{mood}，像小太阳一样～'
];

const MOOD_LINES_SAD: string[] = [
  '今天有点难过吗？我陪你坐一会儿。',
  '{job}也会累的，不丢人。'
];

const MOOD_LINES_NEUTRAL: string[] = [
  '今天平平淡淡的，也挺好。',
  '不管怎样，我都在。'
];

export function moodBandOf(score: number): string {
  if (score >= 75) {
    return 'happy';
  }
  if (score >= 45) {
    return 'neutral';
  }
  return 'sad';
}

export function moodNameOf(score: number): string {
  if (score >= 75) {
    return '心情不错';
  }
  if (score >= 45) {
    return '心情平平';
  }
  return '心情低落';
}

export function findTemplate(id: string): PetTemplate {
  for (let i = 0; i < TEMPLATES.length; i++) {
    if (TEMPLATES[i].id === id) {
      return TEMPLATES[i];
    }
  }
  return TEMPLATES[0];
}

export function isFreePack(list: PackDef[], id: string): boolean {
  for (let i = 0; i < list.length; i++) {
    if (list[i].id === id) {
      return list[i].free;
    }
  }
  return true;
}

export function pickLine(list: string[]): string {
  if (list.length === 0) {
    return '';
  }
  return list[Math.floor(Math.random() * list.length)];
}

export function renderLine(line: string, nick: string, job: string, mbti: string, moodName: string): string {
  let s: string = line;
  s = s.replace(/\{nick\}/g, nick.length > 0 ? nick : '你');
  s = s.replace(/\{job\}/g, job.length > 0 ? job : '打工人');
  s = s.replace(/\{mbti\}/g, mbti.length > 0 ? mbti : 'MBTI 未设置');
  s = s.replace(/\{mood\}/g, moodName);
  return s;
}

export function moodLineFor(band: string, nick: string, job: string, mbti: string, moodName: string): string {
  let lines: string[] = MOOD_LINES_NEUTRAL;
  if (band === 'happy') {
    lines = MOOD_LINES_HAPPY;
  } else if (band === 'sad') {
    lines = MOOD_LINES_SAD;
  }
  return renderLine(pickLine(lines), nick, job, mbti, moodName);
}

export function loadUnlocks(ctx: common.Context): string[] {
  try {
    const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
    const raw: string = store.getSync(KEY_PET_UNLOCKS, '[]') as string;
    const list: string[] = JSON.parse(raw) as string[];
    return list;
  } catch (err) {
    console.error(`[Pet] loadUnlocks failed: ${JSON.stringify(err)}`);
    return [];
  }
}

export function saveUnlocks(ctx: common.Context, ids: string[]): void {
  try {
    const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
    store.putSync(KEY_PET_UNLOCKS, JSON.stringify(ids));
    store.flush();
  } catch (err) {
    console.error(`[Pet] saveUnlocks failed: ${JSON.stringify(err)}`);
  }
}

export function loadPetState(ctx: common.Context): PetState {
  const defaultState: PetState = {
    templateId: 'fish_blue',
    petName: '小蓝',
    level: 1,
    exp: 0,
    hunger: 80,
    affection: 10
  };
  try {
    const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
    const raw: string = store.getSync(KEY_PET_STATE, '') as string;
    if (raw.length === 0) {
      return defaultState;
    }
    const data: PetState = JSON.parse(raw) as PetState;
    if (data.templateId === undefined || data.templateId.length === 0) {
      return defaultState;
    }
    return data;
  } catch (err) {
    console.error(`[Pet] loadPetState failed: ${JSON.stringify(err)}`);
    return defaultState;
  }
}

export function savePetState(ctx: common.Context, state: PetState): void {
  try {
    const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
    store.putSync(KEY_PET_STATE, JSON.stringify(state));
    store.flush();
  } catch (err) {
    console.error(`[Pet] savePetState failed: ${JSON.stringify(err)}`);
  }
}

export function expNeed(level: number): number {
  return 60 + (level - 1) * 40;
}

export function buildCardData(ctx: common.Context): Record<string, string> {
  let petId: string = 'fish_blue';
  let petName: string = '蓝胖鱼';
  let level: number = 1;
  try {
    const state: PetState = loadPetState(ctx);
    petId = state.templateId;
    petName = state.petName;
    level = state.level;
    for (let i = 0; i < TEMPLATES.length; i++) {
      if (TEMPLATES[i].id === petId) {
        petName = TEMPLATES[i].name;
      }
    }
  } catch (err) {
    console.error(`[Pet] buildCardData state failed: ${JSON.stringify(err)}`);
  }
  let moodText: string = '心情：平常';
  try {
    const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
    const raw: string = store.getSync('mood_records', '[]') as string;
    const list: MoodRecordRaw[] = JSON.parse(raw) as MoodRecordRaw[];
    if (list.length > 0) {
      const score: number = list[list.length - 1].score;
      if (score >= 75) {
        moodText = '心情：不错';
      } else if (score >= 45) {
        moodText = '心情：平常';
      } else {
        moodText = '心情：低落';
      }
    }
  } catch (err) {
    console.error(`[Pet] buildCardData mood failed: ${JSON.stringify(err)}`);
  }
  const data: Record<string, string> = {
    'petId': petId,
    'petName': petName,
    'levelText': `Lv.${level}`,
    'moodText': moodText
  };
  return data;
}

interface MoodRecordRaw {
  score: number;
}

export function registerFormId(ctx: common.Context, formId: string): void {
  try {
    const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
    const raw: string = store.getSync(KEY_FORM_IDS, '[]') as string;
    const ids: string[] = JSON.parse(raw) as string[];
    if (ids.indexOf(formId) < 0) {
      ids.push(formId);
      store.putSync(KEY_FORM_IDS, JSON.stringify(ids));
      store.flush();
    }
  } catch (err) {
    console.error(`[Pet] registerFormId failed: ${JSON.stringify(err)}`);
  }
}

export function updatePetCards(ctx: common.Context): void {
  try {
    const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
    const raw: string = store.getSync(KEY_FORM_IDS, '[]') as string;
    const ids: string[] = JSON.parse(raw) as string[];
    if (ids.length === 0) {
      return;
    }
    const data: Record<string, string> = buildCardData(ctx);
    for (let i = 0; i < ids.length; i++) {
      formProvider.updateForm(ids[i], formBindingData.createFormBindingData(data)).catch((err: Error) => {
        console.error(`[Pet] updateForm failed: ${JSON.stringify(err)}`);
      });
    }
  } catch (err) {
    console.error(`[Pet] updatePetCards failed: ${JSON.stringify(err)}`);
  }
}
