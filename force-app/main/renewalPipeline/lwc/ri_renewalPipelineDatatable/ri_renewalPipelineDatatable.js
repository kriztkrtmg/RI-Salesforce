import LightningDatatable from 'lightning/datatable';
import renewalPipelineTag from './ri_renewalPipelineTag.html';
import quickActionCell from './ri_quickActionCell.html';
import policySummaryCell from './ri_renewalPipelinePolicySummaryCell.html';
import nextActionCell from './ri_nextActionCell.html';
import customStage from './ri_customStage.html';

export default class RI_RenewalPipelineDatatable extends LightningDatatable {
    static get customTypes() {
        return {
            customTag: {
                template: renewalPipelineTag,
                standardCellLayout: true,
                typeAttributes: [
                    'tagValue'
                ]
            },
            quickActionCell: {
                template: quickActionCell,
                standardCellLayout: true,
                typeAttributes: [
                    'rowId'
                ]
            },
            policySummaryCell: {
                template: policySummaryCell,
                standardCellLayout: true,
                typeAttributes: [
                    'policySummary',
                    'comparisonSummary',
                    'renewalSummaryReceived'
                ]
            },
            nextActionCell: {
                template: nextActionCell,
                standardCellLayout: true,
                typeAttributes: [
                    'rowId',
                    'actionButtons'
                ]
            },
            customStage: {
                template: customStage,
                standardCellLayout: true,
                typeAttributes: [
                    'stageValue'
                ]
            }
        };
    }
}
