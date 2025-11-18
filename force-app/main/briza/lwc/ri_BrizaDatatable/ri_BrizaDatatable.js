import LightningDatatable from 'lightning/datatable';
import Ri_BrizaCredentialCrudApp from './ri_BrizaCredentialCrudApp.html';
import Ri_BrizaCarrierIcon from './ri_BrizaCarrierIcon.html';

export default class Ri_BrizaCredentialDatatable extends LightningDatatable {
    static customTypes = {
      crudAction: {
        template: Ri_BrizaCredentialCrudApp,
        typeAttributes: ['isCredentialAvailable', 'credentialId', 'brokerageId', 'credentials', 'credentialFields', 'carrierId', 'carrierSlug']
      },
      carrierIcon: {
        template: Ri_BrizaCarrierIcon,
        typeAttributes: ['carrierSlug']
      }
    };

}