import LightningDatatable from 'lightning/datatable';
import Ri_LeadBankActionCell from './ri_LeadBankActionCell.html';
import Ri_LeadBankStatusCell from './ri_LeadBankStatusCell.html';
import Ri_LeadBankTagCell from './ri_LeadBankTagCell.html';

export default class Ri_LeadBankDatatable extends LightningDatatable {
    static customTypes = {
        customAction: {
            template: Ri_LeadBankActionCell,
            standardCellLayout: true,
            typeAttributes: ['rowId', 'actionButtons']
        },
        customStatus: {
            template: Ri_LeadBankStatusCell,
            standardCellLayout: true,
            typeAttributes: ['isClaimed', 'claimDate']
        },
        customTag: {
            template: Ri_LeadBankTagCell,
            standardCellLayout: true,
            typeAttributes: ['tagValue']
        }
    };
}

