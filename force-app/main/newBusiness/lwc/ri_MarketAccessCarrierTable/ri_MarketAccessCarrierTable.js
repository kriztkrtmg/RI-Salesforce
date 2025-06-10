import LightningDatatable from 'lightning/datatable';
import commissionInfo from './commissionInfo.html';
import carrierPortal from './carrierPortal.html';
import carrierAppointmentRequestAction from './carrierAppointmentRequestAction.html';
export default class Ri_MarketAccessCarrierTable extends LightningDatatable {

    static customTypes = {
        appointmentActionButton: {
            template: carrierAppointmentRequestAction,
            typeAttributes: ['action', 'accountId', 'recordStatus']
        },
        commissionInfoType: {
            template: commissionInfo,
            typeAttributes: ['richTextContent', 'textContent']
        },
        carrierPortalUrlType: {
            template: carrierPortal,
            typeAttributes: ['carrierurlvalue']
        }
    };
}

