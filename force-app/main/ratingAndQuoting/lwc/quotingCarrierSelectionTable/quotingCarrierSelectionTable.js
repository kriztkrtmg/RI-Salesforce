import LightningDatatable from 'lightning/datatable';
import carrierInfo from './carrierInfo.html';
import commissionInfo from './commissionInfo.html';
import carrierCredentialActions from './carrierCredentialActions.html';

export default class QuotingCarrierSelectionTable extends LightningDatatable {

    static customTypes = {
        carrierInfoType: {
            template: carrierInfo,
            typeAttributes: ['imageurlvalue', 'carriernamevalue']
        },
        credentialActionButton: {
            template: carrierCredentialActions,
            typeAttributes: ['action', 'recordid', 'recordname','recordlabel']
        },
        commissionInfoType: {
            template: commissionInfo,
            typeAttributes: ['richTextContent']
        }
    };
}