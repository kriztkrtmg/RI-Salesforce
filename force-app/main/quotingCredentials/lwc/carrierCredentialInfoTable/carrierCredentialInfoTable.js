import { api, track } from 'lwc';
import LightningDatatable from 'lightning/datatable';
import carrierInfo from './carrierInfo.html';
import carrierActions from './carrierActions.html'

export default class CarrierCredentialInfoTable extends LightningDatatable {

    static customTypes = {
        carrierInfoType: {
            template: carrierInfo,
            typeAttributes: ['imageurlvalue', 'carriernamevalue']
        },
        actionButton: {
            template: carrierActions,
            typeAttributes: ['action', 'recordid', 'recordname', 'recordlabel']
        }
    };
}