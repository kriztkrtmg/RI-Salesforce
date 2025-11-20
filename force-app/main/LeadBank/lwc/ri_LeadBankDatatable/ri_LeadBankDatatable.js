import LightningDatatable from 'lightning/datatable';
import Ri_LeadBankActionCell from './ri_LeadBankActionCell.html';

export default class Ri_LeadBankDatatable extends LightningDatatable {
    static customTypes = {
        customAction: {
            template: Ri_LeadBankActionCell,
            standardCellLayout: true,
            typeAttributes: ['rowId', 'actionButtons']
        }
    };
}

