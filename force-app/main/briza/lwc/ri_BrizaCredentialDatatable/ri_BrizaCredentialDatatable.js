import LightningDatatable from 'lightning/datatable';
import Ri_BrizaCredentialCrudApp from './ri_BrizaCredentialCrudApp.html';

export default class Ri_BrizaCredentialDatatable extends LightningDatatable {
    static customTypes = {
      crudAction: {
        template: Ri_BrizaCredentialCrudApp,
        typeAttributes: ['isCredentialAvailable', 'credentialId', 'brokerageId', 'credentials', 'credentialFields', 'carrierId']
      }
    };

}