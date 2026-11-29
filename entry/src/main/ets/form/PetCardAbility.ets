import { formBindingData, FormExtensionAbility } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { buildCardData, registerFormId } from '../model/PetModel';

export default class PetCardAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    let formId: string = '';
    const params: Record<string, Object> | undefined = want.parameters;
    if (params !== undefined) {
      const id: Object | undefined = params['ohos.extra.param.key.form_identity'];
      if (typeof id === 'string') {
        formId = id;
      }
    }
    if (formId.length > 0) {
      registerFormId(this.context, formId);
    }
    const data: Record<string, string> = buildCardData(this.context);
    return formBindingData.createFormBindingData(data);
  }
}
