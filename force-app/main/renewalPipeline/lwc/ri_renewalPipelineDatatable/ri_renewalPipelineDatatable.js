/**
 * @description       : Datatable component for the Renewal Pipeline
 * @author            : Sumee
 * @group             :
 * @last modified on  : 09-26-2025
 * @last modified by  : Arijeet
**/
import LightningDatatable from 'lightning/datatable';
import renewalPipelineTag from './ri_renewalPipelineTag.html';
import quickActionCell from './ri_quickActionCell.html';
import policySummaryCell from './ri_renewalPipelinePolicySummaryCell.html';
import nextActionCell from './ri_nextActionCell.html';
import customStage from './ri_customStage.html';
import carrierLink from './ri_carrierLink.html';
import communicationCell from './ri_communicationCell.html';
import premiumCell from './ri_premiumCell.html';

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
            communicationButton: {
                template: communicationCell,
                standardCellLayout: false,
                typeAttributes: ['rowId']
            },
            policySummaryCell: {
                template: policySummaryCell,
                standardCellLayout: true,
                typeAttributes: [
                    'policySummary',
                    'renewalSummary',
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
            },
            carrierLink: {
                template: carrierLink,
                standardCellLayout: true,
                typeAttributes: [
                    'carrierPortalUrl',
                    'carrierDisplay',
                    'policyNumber'
                ]
            },
            premiumCell: {
                template: premiumCell,
                standardCellLayout: true,
                typeAttributes: [
                    'premiumAmount',
                    'premiumChange',
                    'changeClass',
                    'premiumAmountClass'
                ]
            }
        };
    }
}
