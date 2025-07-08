import LightningDatatable from 'lightning/datatable';
import carrierInfo from './carrierInfo.html';
import commissionInfo from './commissionInfo.html';
import carrierCredentialActions from './carrierCredentialActions.html';
import carrierAppointmentRequestAction from './carrierAppointmentRequestAction.html';
import carrierAttributePromotion from './carrierAttributePromotion.html';

// This lwc is customization on top of standard LightningDatatable
export default class QuotingCarrierSelectionTable extends LightningDatatable {

    /**
     * These customTypes are used in quotingCarrierSelectionController lwc COLUMNS
     * quotingCarrierSelectionController lwc will use these types with corresponding typeArributes.
     * And every custom types defined here will have custom template assigned.
     */
    static customTypes = {
        carrierInfoType: {
            template: carrierInfo,
            typeAttributes: ['imageurlvalue', 'carriernamevalue']
        },
        appointmentActionButton: {
            template: carrierAppointmentRequestAction,
            typeAttributes: ['action', 'accountId', 'recordStatus']
        },
        credentialActionButton: {
            template: carrierCredentialActions,
            typeAttributes: ['action', 'recordid', 'recordname','recordlabel']
        },
        commissionInfoType: {
            template: commissionInfo,
            typeAttributes: ['richTextContent', 'textContent']
        },
        promotionInfoType: {
            template: carrierAttributePromotion,
            typeAttributes: ['promotionContent']
        }
    };
}