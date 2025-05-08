import LightningDatatable from 'lightning/datatable';
import commissionInfo from './commissionInfo.html';
import carrierPortal from './carrierPortal.html';
export default class Ri_MarketAccessCarrierTable extends LightningDatatable {

    static customTypes = {
        commissionInfoType: {
            template: commissionInfo,
            typeAttributes: ['richTextContent']
        },
        carrierPortalUrlType: {
            template: carrierPortal,
            typeAttributes: ['carrierurlvalue']
        }
    };
}

